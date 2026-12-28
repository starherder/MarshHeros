# v0.1 小兵棋子

2026-12-23 · 3-美术-原画

| 文件 | 用途 |
| --- | --- |
| `game/piece/soldier.tscn` | 棋面样式、居中文字、碰撞形状和金色箭头 |
| `game/piece/soldier.gd` | 以格心布局、绘制双线棋面与四角、切换选中状态 |
| `docs/agents/artist/piece_preview.png` | Python 按场景参数与本机楷体模拟的三倍构图预览，左为默认，右为选中 |

## 接入

实例化 `res://piece/soldier.tscn`，将根节点 `Soldier`（`CharacterBody2D`）放在格心。棋面和碰撞矩形共用 `config/board.tres` 中的 `cell_size`，默认 64，均以原点为中心。棋盘负责点击和移动，Label 忽略鼠标事件。Label 使用 `res://art/kai.tres` 和翻译键 `SOLDIER`。

`set_selected(value: bool) -> void` 默认为未选中。传入 `true` 显示金角和浮动箭头，重复调用不会重启动画。传入 `false` 停止动画并隐藏标记。投影和选中标记可越出格子，箭头最高点距格心 57 像素。

## 核验

通过 GDScript 静态检查和棋盘交互验证。引擎实拍见 [初始状态](../test/field.png) 与 [选中状态](../test/selected.png)。

![默认与选中状态的构图预览](piece_preview.png)
