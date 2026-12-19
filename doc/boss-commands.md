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
