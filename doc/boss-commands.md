# MarshHeros 指令与工作记录

按收到的先后顺序记录项目指令原文和工作结果。后续指令追加到文件末尾。

## 001 · 2026-12-19 · 配置 Git 忽略规则并检查扩展

> 现在我在此项目里存放了一个defold引擎，写一个一个gitignore文件，这个引擎需要druid和imgui扩展，现在这个扩展能用吗？ 是否需要从D:\Code\defold-demo\ColorDemo目录里拷贝？

**工作结果**

- 完善了仓库根目录的 [`.gitignore`](../.gitignore)，验证了 Git 会忽略本机 `Defold/`、缓存和构建产物，同时保留扩展源码及许可证。
- 核对了两个项目的 Defold 版本，均为 1.14.2，编辑器 JAR 的 SHA256 一致。ColorDemo 有 Windows 和 Web 构建成功的记录。
- 确认 Druid 和 ImGui 需要在游戏工程中接入。ColorDemo 的 Druid 还依赖 Event，建议一并拷贝。

## 002 · 2026-12-19 · 拷贝扩展并报告进度

> 直接拷贝过来，然后给我发个邮件报告工作进度

**工作结果**

- 从 ColorDemo 拷贝了 `druid/`、`event/`、`imgui/` 和四份许可证到 `Game/`。共 138 个文件，逐一核对 SHA256 均与源文件一致，当时 Git 可识别全部文件。
- 已登记一次性 QQ 邮件进度通知，未开启持续通知。未单独核实邮件投递状态。
- 当时尚未创建 `Game/game.project`，未在 MarshHeros 中编译或运行扩展。

## 003 · 2026-12-19 · 建立项目文档目录和指令记录

> 新建一个文件夹doc，用于存放各类文档，然后在其中新建一个boss-commands.md存放所有我给你的指令和你的工作结果概述，包括此条命令

**工作结果**

已在仓库根目录创建 `doc/`，用于存放项目文档。新建了 `doc/boss-commands.md`，按顺序收录本次会话的三条项目指令及对应的工作结果，包含本条指令。

## 004 · 2026-12-19 · 忽略本地扩展并提交到 GitHub

> 把所有defold的插件扩展都记入gitignore。然后把本项目提交GitHub仓库

**工作结果**

- 将 `Game/` 下的 Druid、Event、ImGui 和四份随附许可证加入 [`.gitignore`](../.gitignore)。138 个文件均保留在本机，忽略规则不影响后续的 `Game/game.project` 和游戏源码。
- 本次提交包含 `.gitignore` 和 `doc/boss-commands.md`，目标分支为 [starherder/MarshHeros 的 main 分支](https://github.com/starherder/MarshHeros/tree/main)。本机的 Defold 安装目录和扩展不随仓库分发。

## 005 · 2026-12-19 · 本地巡检会话上下文

> 给我实现个功能，本地写个脚本，定时5分钟巡查所有本项目的会话，包括以后的新会话，检查它们上下文是否超过十万token，超过就提醒他们进行压缩，注意是本地实现，这些检查不要消耗token

**工作结果**

- 已安装 Windows 计划任务 `MarshHeros-ContextWatch`。用户登录期间每 5 分钟重新查找本项目的会话，自动纳入新会话，跳过 Codex 内部审批记录。
- [巡检脚本](../tools/context-watch/watch.py) 只读本机 Codex 索引和会话日志，以最近一次 `last_token_usage.total_tokens` 估算上下文。巡检和提醒不联网、不向会话发消息、不调用模型。
- 超过 100,000 tokens 时，Windows 弹窗列出会话和用量，提示手动执行 `/compact`。60 秒未确认则下轮仍超限时重试。确认后，巡检观察到用量降回阈值以内再超限才会重新提醒。
- 已验证任务运行成功，实际扫描从 2 个会话增加到 3 个。模拟测试覆盖阈值、重复提醒、超时重试和压缩后恢复提醒。验证时没有实际超限会话。

**本机维护**

- 最新结果保存在 `%LOCALAPPDATA%\MarshHeros\ContextWatch\status.json`。修改脚本后，在仓库根目录运行 `& .\tools\context-watch\install.ps1` 更新本地副本。
- 可在 Windows 任务计划程序中禁用或重新启用 `MarshHeros-ContextWatch`。

## 006 · 2026-12-19 · 创建程序角色并运行最小 Defold 工程

> 创建“程序”agent，给我先实现一个最简单的defold程序，要求可运行即可

**工作结果**

- “程序”agent（`programmer`）创建了 [Defold 工程](../Game/game.project)，使用内置字体居中显示 `Hello, World!`。本版通过 `Game/.defignore` 排除本地 Druid、Event 和 ImGui，保留扩展原文件。
- 使用 Defold 1.14.2 构建 Windows x64 版。双击本机的 `Windows/MarshHeros/MarshHeros.exe` 即可运行，需保留同目录的游戏数据文件。
- 实际启动两次，核对了窗口响应和文字居中效果，两次关闭后的退出码均为 0。
