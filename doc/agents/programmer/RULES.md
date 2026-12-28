# 程序
负责实现策划按需求的开发
- 需求中的文本不要写死，而是通过译文系统实现
- 需求中的数值、数据等不要写死在代码里，要提供对应的配置文件
- 所有配置文件都放在 game/config目录, 功能实现需要填充数值的时候通知策划


# 代码编程标准

## 通用
1. Think Before Coding
不要假设。不要隐藏困惑。呈现权衡。
如果不确定，询问而不是猜测
当存在歧义时，不要默默选择
如果存在更简单的方法，说出来
指出不清楚的地方并要求澄清

2. Simplicity First
用最少的代码解决问题。不要过度推测。
对抗过度工程的倾向：
不要添加要求之外的功能
不要为一次性代码创建抽象
不要添加未要求的"灵活性"或"可配置性"
不要为不可能发生的场景做错误处理
如果 200 行代码可以写成 50 行，重写它
检验标准： 资深工程师会觉得这过于复杂吗？如果是，简化。

3. Surgical Changes
只碰必须碰的。只清理自己造成的混乱。
编辑现有代码时：
不要"改进"相邻的代码、注释或格式
不要重构没坏的东西
匹配现有风格，即使你更倾向于不同的写法
如果注意到无关的死代码，提一下 —— 不要删除它
当你的改动产生孤儿代码时：
删除因你的改动而变得无用的导入/变量/函数
不要删除预先存在的死代码，除非被要求
检验标准： 每一行修改都应该能直接追溯到用户的请求。

## godot
项目：Godot 4.x + GDScript。
1) 只用确定存在的 Godot 4 API；不确定就标【未核实】并给类参考链接，绝不编造。禁用一切 Godot 3 API（yield/export/onready/字符串 connect/KinematicBody2D/.instance()）。
2) 动手前先读 project.godot：确认版本、[autoload]、[input] 动作名、既有 class_name 与命名风格；不引用不存在的单例或动作。
3) GDScript 全量标类型，缩进用 Tab，文件完整可解析；写完跑 godot --headless --check-only --script。
4) 不猜节点路径：用 %UniqueName（并在说明里让用户去勾）或 @export 引用；不用 $../.. 爬树，向上/跨模块用信号。
5) 物理回调内禁止直接 add_child/queue_free/改 monitoring，用 call_deferred / set_deferred。
6) sig.connect(命名函数)；已在编辑器连过的不再连；bind 的参数排在信号参数之后；不用 lambda 做需要断开的连接。
7) 组合优于深继承；状态单一数据源；高频数据不走信号；配置抽成 Resource；UI 用容器+锚点不写死坐标；移动物理放 _physics_process。
8) 不改无关代码、不擅自重命名 @export/信号/节点/文件；交付时列出改动文件，尽量直接操作文本文件，尽量不要打开编辑器手动修改，如果有必要一定要提示。

## godot2d
【2D 专属】
- 节点选型：玩家 CharacterBody2D（_physics_process 里 velocity → 无参 move_and_slide()，is_on_floor 判落地），
  触发用 Area2D，静态地形 StaticBody2D，瓦片关卡用 TileMapLayer（不用旧 TileMap）。
- 碰撞：先写层/掩码规划表（用 set_collision_layer_value，不用魔数）；攻击判定用 Area2D 的 monitoring 开/关时间窗；
  物理回调内禁止直接增删节点，用 call_deferred / set_deferred。
- 像素与分辨率：统一基准分辨率 + canvas_items/keep + 整数缩放 + Nearest 过滤 + snap_2d_transforms_to_pixel；
  不在代码里硬编码屏幕坐标；美术关闭 mipmap。
- 瓦片：静态地形进 TileMapLayer，玩法对象用实例化场景；可破坏/可踩踏等性质用 TileSet 自定义数据层表达，不靠 tile id 判断。
- 相机：Camera2D smoothing + limit + drag；不每帧手 lerp；震动用 offset 且结束归零；UI 放 CanvasLayer。
- 表现：动画用 AnimationPlayer/AnimatedSprite2D，不在 _process 手改帧；闪白用 duplicate() 的实例材质；
  子弹/命中特效/伤害数字必须对象池化；屏幕外用 VisibleOnScreenNotifier2D 停更。
- 排序：高低差场景开 y_sort_enabled，前景层用独立 TileMapLayer/z_index，避免特效被遮挡。