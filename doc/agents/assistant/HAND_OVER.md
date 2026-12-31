# 助理交接

## ResourceManager v0.1.0 · Godot 4.8 本地兼容补丁

2026-12-25 · [正式工程验收](resource_manager_acceptance_20261225/acceptance_summary.md) · [制作人记录](../producer/work.resource_manager_v0.1.0.md) · [独立验收报告](../test/resource_manager_acceptance_20261225/REPORT.md)

按用户需求协调制作人完成安装并在 `game/project.godot` 启用。实装为上游 IMP1/godot-resource-manager 的预发布 **v0.1.0**（tag `v0.1.0` → commit `a1aff49f526566dfa7fd39c4511466be68b890bf`，MIT）四个运行文件、同 tag `LICENSE.md`，加 **MarshHeros 本地 Godot 4.8 收尾兼容补丁**；`plugin.cfg` 版本仍为 0.1.0、不是官方新发布。未发布的 main/0.2.0 未安装。

原版在 4.8 能显示并读取表格，但启动报无效 UID 警告，退出报旧主屏 `remove_child`、`property_edited` 断开错误和 ObjectDB 泄漏。最终仅改 [resource_manager.gd](../../../game/addons/resource_manager/resource_manager.gd) 与 [resource_editor.gd](../../../game/addons/resource_manager/resource_editor.gd) 的 4.8 收尾清理并补两个匹配 `.gd.uid`，头注释明确本地补丁；tscn、plugin.cfg、LICENSE 不动。升级时不要直接覆盖为未验证版本，需重新核对 EditorDock 生命周期、UID、退出诊断和表格回归。

助理用项目自带 Godot `4.8.stable.official.6b1d9928d` 在**正式 game 工程**跑真实无界面 `--import` 与 `--editor --quit-after 60`，实际退出码均 0，日志无 ERROR/WARNING/leak，排除 `.godot` 的 318 文件哈希前后一致，Git 状态未新增破坏。测试在完整隔离副本用 Windows GUI 注入真实左键点击 ResourceManager 标签、Reload ImpactSkill 得 2 行/22 表头，禁用释放、重启用新 dock、再次点击与出表通过，四套既有游戏回归全 PASS。验收为只读 Reload，不含编辑保存或人工试玩；上游原有表头标题仍显示 `Attribute Data`（行数据正确）未改。未提交、未推送。

## v0.17 技能与流血

2026-12-25 · [实战动图](skills_v017.gif) · [测试步骤](playthrough_v017.gd) · [数值](../designer/work.v0.17.md) · [版本记录](../producer/work.v0.17.md)

选中小兵，向下走一格，长按 D 走近乌龟并攻击。每次出手随机选择撞击或挥砍。看到刀光后松开，乌龟会泛红光，每秒掉 2 点血，第三次后恢复原色。连续挥砍刷新剩余次数，下一跳的时间不变。土匪只用撞击，流氓只用挥砍。

### GodotGAS 安装与兼容

从 [YulRun 的 GodotGAS v1.1.2](https://github.com/yulrun/godot-gas/tree/466b877d368c9fb817586992756fc8e8bbc4f67d/GodotGAS) 安装到 [game/addons/GodotGAS](../../../game/addons/GodotGAS/)。保留 MIT 许可、编辑器、运行库及其调试器，省去示例、上游测试和迁移工具。工程启用插件与 GameplayCueManager 自动加载。[注册表](../../../game/skills/godot_gas/tag_registry.tres)与自动生成的 GameplayTags 放在 game/skills/godot_gas 下。升级插件时需复核以下五个脚本。

| 文件 | Godot 4.8 适配 |
| --- | --- |
| godot_gas_plugin.gd | 无窗口导入时不注册主屏幕，避免退出时遗留 EditorDock，桌面编辑器保留面板 |
| managers/gameplay_cue_manager.gd、utilities/project_settings.gd | 编辑器分支动态获取 EditorInterface，Windows 发行模板可直接解析 |
| components/ability_system_component.gd | 按需从根节点取得 GameplayCueManager，支持命令行脚本先于自动加载解析 |
| effects/gameplay_effect.gd | 溢出效果数组保留 GameplayEffect 检视器提示，元素类型使用 Resource，避免脚本自引用导致退出时遗留三个资源 |

### 实战与发布

在仓库根目录执行下列命令。使用鼠标和键盘事件，不改棋子位置和属性。测试脚本固定随机种子 19 以复现先撞击再挥砍，游戏本身不固定种子。去掉第二行的 `--headless` 可在 Godot 用户数据的 v017 下录制画面。

```powershell
$engine = '.\.godot_v4.8\Godot_v4.8-stable_win64_console.exe'
& $engine --headless --path game --fixed-fps 60 --script ../docs/agents/assistant/playthrough_v017.gd
```

隔离工程无缓存首次导入通过。源码与 Windows 内嵌资源都完成了双技实战、重开、两敌连战与阵亡返回。实录取自 259 帧 OpenGL 画面。乌龟从 9999 血依次降至 9969、9945、9943、9941、9939。红光强度在 0.24 和 1 之间变化，结束后归零。

Windows 目录含 7 个文件。文件与产品版本均为 0.17.0.0。核对了 LimboAI 发行 DLL、两份 LimboAI 许可、GodotGAS 及字体许可。实际 EXE 无窗口启动 60 帧，退出码为 0。音效检查覆盖资源和播放状态，未人工试听。

早期联调各有一次额外直伤和连续撞击断言失败，未确定原因。干净副本连续 40 轮流血刷新、停手和致死场景通过。独立复跑完整战斗时，正常时钟下的无窗口源码和 OpenGL 内嵌资源均通过。固定帧率加速的 OpenGL 测试也通过了断言，但退出时有资源未释放提示，正常时钟下未复现。

## v0.161 撞击热修

2026-12-24 · [三连击实录](impact_v0161_heavy.gif) · [当前配置](../../../game/config/skill_impact.tres)

60 Hz 第 6 帧命中，前冲 28 像素、受击后移 22 像素。两枚棋面定住 0.05 秒后分别回位。实录连续命中间隔 23 帧。伤害与属性不变。下文的第 15 帧数据和旧动图仅供对比。

源码与 Windows 内嵌资源均通过战斗回归。发行版通过四向实战和 334 击耐久测试，程序无窗口运行 60 帧后正常退出。加速执行战斗测试时退出曾报告资源仍占用，按正常时钟复测通过。撞击声经过波形与播放检查，未人工试听。

## v0.161 战斗效果优化

2026-12-24 · [制作人记录](../producer/work.v0.161.md) · [实战脚本](playthrough_v0161.gd) · [乌龟三连击实录](impact_v0161.gif)

开局选中小兵，向右走两格，按住 S 即可向下撞击乌龟。也可向下走一格后长按 D，从左侧接近并持续撞击。乌龟位于 (35, 32)，静止占格，不还手。默认每击 30 点，相对 9999 点总血量较小，单次伤害看飘字更清楚。

在已导入的工程上从仓库根目录运行以下命令。脚本继承上一版的鼠标与键盘操作，未修改坐标或属性。移除 `-- --endurance` 可仅检查四向攻击和重开。桌面模式移除 `--headless` 后，会将三连击画面保存到 Godot 用户数据的 `v0161/` 子目录。

```powershell
$engine = '.\.godot_v4.8\Godot_v4.8-stable_win64_console.exe'
& $engine --headless --path game --fixed-fps 60 --script ../docs/agents/assistant/playthrough_v0161.gd -- --endurance
```

- 60 Hz 物理时钟下，首击第 14 帧小兵向前偏移 14.69 像素，乌龟仍满血。第 15 帧前冲至 16 像素，乌龟同帧后移 10 像素、闪白并降至 9969 血。之后回弹偏移由 8.40、6.94、5.63 像素逐步减到零。三连击动图取自 147 帧实机渲染，保留三次白闪峰值。
- 源码和 Windows 内嵌资源均完成右向三击、下左上各一击，乌龟剩 9819 血，重开后恢复满血。另一局持续命中 334 次，最后一击扣 9 点，乌龟淡出，小兵可进入原格。沿用上一版的实战脚本复测两名敌人，击败双方后小兵剩 144 血。
- 发行版文件和产品版本均为 0.161.0.0。6 个文件齐全，已比对 LimboAI 发行库、两份插件许可及字体许可。使用 Godot 输入事件，未人工试听。

## v0.16 战斗

2026-12-24 · [制作人记录](../producer/work.v0.16.md) · [数值与配置](../designer/work.v0.16.md)

### 从开局复测

使用项目自带 Godot 4.8 导入工程后，在仓库根目录运行以下 PowerShell 命令。

```powershell
$engine = '.\.godot_v4.8\Godot_v4.8-stable_win64_console.exe'
& $engine --headless --path game --fixed-fps 60 --script ../docs/agents/assistant/playthrough_v016.gd
```

移除 `--headless` 可查看实际渲染。首击画面写入 Godot 用户数据目录中的 `v016_Bandit.png` 和 `v016_Rogue.png`。脚本用独立设置路径，输入经 Godot 事件系统传递，未修改棋子坐标、血量或行为树。站位基于 v0.16 的出生点和巡逻路线。

1. 点击开始、选中小兵，到 (34, 30) 等土匪经过正上方，长按 W。4 次撞击后土匪淡出，小兵剩 156 血。
2. 到 (31, 32) 等流氓经过左侧，长按 A。3 次撞击后流氓淡出，小兵剩 144 血。
3. Esc 返回后重开，核对三枚棋子满血。在 (33, 29) 向右撞击土匪一次即停手，等待土匪持续攻击直至小兵阵亡。核对取消选中、阵亡提示和 Esc 返回。

### 独立配置验证

在隔离副本复制一份撞击资源，只给小兵使用。改为基础伤害 16、前摇 0.30 秒，小兵血量、攻击、防御改为 196、23、11。实测两场分别需 3 击和 2 击，剩余血量依次为 182 和 177。主工程保留策划的默认配置。

### 复核结果

- [向上撞击土匪](v016_Bandit.png)和[向左撞击流氓](v016_Rogue.png)均取自游戏窗口。血条跟随棋面，上方有敌人时箭头移到下方，向左攻击时伤害字从流氓的左上角飘出。
- 另在默认配置下，先击中土匪再走至 (31, 32) 攻击左侧流氓。土匪追到 (31, 31)，两敌分别从正上方、左侧反击，停手后小兵血量从 148 降至 134，再降至 120。
- 源码与 Windows EXE 内嵌资源均通过实战脚本。内嵌资源使用 [v0.14 临时引擎方法](../producer/work.v0.14.md)，传入 `--fixed-fps 60` 和本目录的实战脚本。发行目录共 6 个文件，程序与产品版本均为 0.16.0.0。已逐一比对发行 DLL、字体许可及两份 LimboAI 许可与工程文件的 SHA-256。
- 输入来自引擎事件，未使用实体键盘。声音检查以自动化验证为准，未人工试听。
