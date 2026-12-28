"""Read-only checks on the two rendered PCM files. Run without -O."""
from pathlib import Path
import wave

import numpy as np


def db(value):
    return 20 * np.log10(value / 32768)


def read(filename, channels, frames):
    path = Path(__file__).resolve().parents[3] / "game" / "audio" / filename
    with wave.open(str(path), "rb") as stream:
        assert stream.getparams()[:5] == (channels, 2, 48000, frames, "NONE")
        pcm = np.frombuffer(stream.readframes(frames), "<i2").reshape(frames, channels)
    x = pcm.astype(float)
    peak = np.max(abs(x))
    rms = np.sqrt(np.mean(x*x))
    assert peak < 32767 and np.max(abs(x.mean(axis=0))) < 1
    print(f"{filename}: {frames} frames, peak {db(peak):.2f}, RMS {db(rms):.2f} dBFS")
    return x


if __name__ == "__main__":
    field = read("field.wav", 2, 2560000)
    step = read("step.wav", 1, 8064)
    assert not step[[0, -1]].any()
    assert np.max(abs(step[-480:])) < 32768 * .005
    for order in (1, 2):
        # Compare the seam's slope and change of slope to ordinary sample pairs.
        seam = np.vstack((field[-order:], field[:order]))
        jump = abs(np.diff(seam, n=order, axis=0)).max(axis=0)
        ref = np.percentile(abs(np.diff(field, n=order, axis=0)), 95, axis=0)
        print(f"order {order} seam {jump}, track P95 {ref} (PCM counts)")
        assert (jump <= ref).all()
    bound = np.max(abs(field)) + np.max(abs(step))
    assert bound < 32767
    print(f"One step + music at unity gain, sample peak bound {db(bound):.2f} dBFS")
