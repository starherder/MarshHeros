# 助理文件清单

| 创建时间 | 文件 | 用途 |
| --- | --- | --- |
| 2026-12-24 18:31 | [playthrough_v016.gd](playthrough_v016.gd) | 通过 Godot 输入事件从开局连续实战、重开、阵亡和返回，桌面模式保存两张命中截图 |
| 2026-12-24 18:33 | [HAND_OVER.md](HAND_OVER.md) | 交接玩法验证步骤、配置变更实验和发行版复核范围 |
| 2026-12-24 18:33 | [filelist.md](filelist.md) | 助理工作目录索引 |
| 2026-12-24 18:34 | [v016_Bandit.png](v016_Bandit.png) | 向上撞击土匪，复核血条、箭头与飘字 |
| 2026-12-24 18:34 | [v016_Rogue.png](v016_Rogue.png) | 向左撞击流氓，复核伤害飘字与受击回弹 |
| 2026-12-24 18:48 | [playthrough_v0161.gd](playthrough_v0161.gd) | 四向撞击、重开与可选的满血乌龟 334 次连续受击复测 |
| 2026-12-24 18:50 | [impact_v0161.gif](impact_v0161.gif) | 从 Godot 实际渲染帧裁取接近乌龟和连续三次撞击的画面 |
| 2026-12-24 19:06 | [impact_v0161_heavy.gif](impact_v0161_heavy.gif) | 撞击热修后的三连击实录，保留三次命中白闪和镜头反馈 |
| 2026-12-25 10:29 | [GodotGAS](../../../game/addons/GodotGAS/) | 上游 v1.1.2、MIT 许可与 Godot 4.8 兼容修改，见交接 |
| 2026-12-25 10:30 | [插件配置](../../../game/config/godot_gas/) | cue_registry.tres、tag_registry.tres、自动生成的 gameplay_tags.gd 与 UID |
| 2026-12-25 10:32 | [playthrough_v017.gd](playthrough_v017.gd) | 双技实战、动态红光、三次跳伤和重开验收 |
| 2026-12-25 10:33 | [skills_v017.gif](skills_v017.gif) | 实机录制从接近乌龟到流血结束的画面 |
| 2026-12-25 12:01 | [run_formal_project_acceptance.ps1](resource_manager_acceptance_20261225/run_formal_project_acceptance.ps1) | ResourceManager 本地 4.8 补丁实装后，由助理在正式 game 工程执行无界面导入和编辑器加载冒烟，保存前后清单、日志、退出码与改动差异 |
| 2026-12-25 12:03 | [resource_manager_acceptance_20261225](resource_manager_acceptance_20261225/) | 正式工程验收报告目录：两次 Godot 原始日志与 stdout/stderr、退出码、导入前后 git 状态和 318 文件 SHA-256 清单 |
| 2026-12-25 12:03 | [acceptance_summary.md](resource_manager_acceptance_20261225/acceptance_summary.md) | 助理正式工程验收结论、版本/哈希、命令、退出码、诊断和改动边界 |

独立验证在 Git 忽略的 `.work/assistant-v016/`、`.work/assistant-v0161/` 和 `.work/assistant-v017/` 下进行。临时工程副本、插件原包、隔离的用户设置、时序探针、导入日志和观察截图不参与游戏导出。
