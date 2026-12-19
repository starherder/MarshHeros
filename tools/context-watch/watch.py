"""Local MarshHeros context monitor. Reads Codex metadata and never submits a turn."""
import argparse
import ctypes
import json
import ntpath
import os
from pathlib import Path
import sqlite3
import sys
from contextlib import closing
from datetime import datetime

LIMIT = 100_000


def normalized(path):
    return ntpath.normcase(ntpath.normpath(path)).removeprefix("\\\\?\\")


def sessions(home, project):
    # Discover new threads on every run. Never open the live database for writes.
    db = max((p for p in home.glob("state_*.sqlite") if p.stem[6:].isdigit()),
             key=lambda p: int(p.stem[6:]))
    root = normalized(str(project))
    with closing(sqlite3.connect(db.as_uri() + "?mode=ro", uri=True, timeout=5)) as conn:
        ids = {pid for pid, path in conn.execute("SELECT project_id, path FROM project_roots")
               if normalized(path) == root}
        rows = conn.execute("""
            SELECT id, cwd, project_id, rollout_path, source, name, substr(title, 1, 48), archived
            FROM threads WHERE rollout_path IS NOT NULL
        """)
        for tid, cwd, pid, path, source, name, title, archived in rows:
            directory = normalized(cwd or "")
            if pid not in ids and directory != root and not directory.startswith(root + "\\"):
                continue
            # Internal approval reviewers have no user-facing chat to compact.
            if '"guardian"' in (source or ""):
                continue
            label = " ".join((name or title or tid).split())[:48]
            yield tid, label + ("（已归档）" if archived else ""), Path(path)


def latest_usage(path):
    # Scan from the end, ignoring large message/image lines and unfinished writes.
    # Only token_count and compaction records matter. Never sum calls in a thread.
    with path.open("rb") as stream:
        pos = stream.seek(0, os.SEEK_END)
        fragment = b""
        while pos:
            size = min(pos, 65536)
            pos -= size
            stream.seek(pos)
            lines = stream.read(size).split(b"\n")
            lines[-1] += fragment
            fragment = lines.pop(0)[:65536] if pos else b""
            for line in reversed(lines):
                prefix = line[:256]
                if not any(k in prefix for k in (b'"token_count"', b'"compacted"', b'"context_compacted"')):
                    continue
                try:
                    record = json.loads(line)
                except ValueError:
                    continue
                payload = record.get("payload") or {}
                if record.get("type") == "compacted":
                    return None
                if record.get("type") != "event_msg":
                    continue
                if payload.get("type") == "context_compacted":
                    return None
                if payload.get("type") == "token_count":
                    info = payload.get("info") or {}
                    count = (info.get("last_token_usage") or {}).get("total_tokens")
                    if type(count) is int and count >= 0:
                        return count
    return None


def notify(alerts):
    # Use a native desktop dialog. No notification registration or network required.
    lines = [f"{s['name']}  {s['tokens']:,} tokens" for s in alerts]
    message = "以下会话的上下文已超过 100,000 tokens。\n\n" + "\n".join(lines)
    message += "\n\n请在对应会话中执行 /compact 压缩上下文。\n确认后，本次超限不再提醒。"
    show = ctypes.WinDLL("user32", use_last_error=True).MessageBoxTimeoutW
    show.argtypes = [ctypes.c_void_p, ctypes.c_wchar_p, ctypes.c_wchar_p,
                     ctypes.c_uint, ctypes.c_ushort, ctypes.c_uint]
    show.restype = ctypes.c_int
    result = show(None, message, "MarshHeros · 上下文提醒", 0x40040, 0, 60000)
    if not result:
        raise ctypes.WinError(ctypes.get_last_error())
    return "acknowledged" if result == 1 else "timeout"


def scan(home, project, previous, send):
    report = {"checked": datetime.now().astimezone().isoformat(timespec="seconds"),
              "limit": LIMIT, "sessions": {}, "notification": None}
    alerts = []
    for tid, name, path in sessions(home, project):
        prior = previous.get("sessions", {}).get(tid, {})
        item = {"name": name, "tokens": None, "notified": prior.get("notified", False)}
        report["sessions"][tid] = item
        try:
            count = latest_usage(path)
        except OSError as exc:
            item["error"] = type(exc).__name__
            continue
        item["tokens"] = count
        if count is None or count <= LIMIT:
            item["notified"] = False
        elif not item["notified"]:
            alerts.append(item)
    if alerts and send:
        report["notification"] = send(alerts)
        for item in alerts:
            item["notified"] = report["notification"] == "acknowledged"
    return report


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("project", type=Path)
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    folder = Path(__file__).resolve().parent
    state = folder / "status.json"
    home = Path.home() / ".codex"
    previous = json.loads(state.read_text(encoding="utf-8")) if state.exists() else {}
    report = scan(home, args.project, previous, None if args.dry_run else notify)
    data = json.dumps(report, ensure_ascii=False, indent=2)
    if args.dry_run:
        print(data)
        return
    temp = state.with_suffix(".tmp")
    temp.write_text(data, encoding="utf-8")
    temp.replace(state)
    (folder / "error.txt").unlink(missing_ok=True)


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        if "--dry-run" not in sys.argv:
            Path(__file__).with_name("error.txt").write_text(
                f"{datetime.now().isoformat()} {type(error).__name__}: {error}", encoding="utf-8")
        raise
