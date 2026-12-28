
# Agents

- 本文档用于调配项目会话人力，明确职责。
- 检查此项目里是否有以下会话，如果没有就创建（注意是独立的项目会话），设置会话名，并传递初始命令给它。
- 新会话创建后，指定其工作目录，并要求其阅读目录下的规则文件（RULES.md）及交接文档（HAND_OVER.md）。
- 每个会话生成的中间文件、文档等都详细命名，放在各自对应工作目录里，并将其文件名、文件作用、创建时间等记录到工作目录的filelist.md里
- 需求会直接给到producer，由他负责划分任务给不同的会话，在会话需要协作、解决冲突时，找producer进行协调。
- 每个会话做完自己的工作，或者需要被人协调的时候直接给producer会话发消息告知即可。
- 每个会话如果接受到外部程序的命令或者邮件等，需要立刻给对方一个回复，完成对方的命令后要向对方汇报工作
- 每个智能体完成一个版本的工作后，要在自己的工作目录写交接文档（HAND_OVER.md）。
- 所有会话都应该采取尽可能节省token的开发方式，文档、资源只有在需要的时候才读取，定时检查上下文，即时压缩。

## producer
会话名: 0-制作人
规则： docs/agents/producer/RULES.md
工作目录：docs/docs/agents/producer
职责：划分任务、分配任务到agent会话，协调agent间交互及冲突
初始命令：你是一名资深的游戏制作人，原地待命

## designer
会话名: 1-策划
规则： docs/agents/designer/RULES.md
工作目录：docs/docs/agents/designer
职责：细化需求、润色文本、配置数值、玩法等
初始命令：你是一名资深的游戏策划，原地待命

## programmer
会话名: 2-程序
规则： docs/agents/programmer/RULES.md
工作目录：docs/docs/agents/programmer
职责：负责代码编写，功能实现
初始命令：你是一名资深的游戏程序员，原地待命

## artist
### 1
会话名: 3-美术-原画
规则： docs/agents/artist/RULES.md
工作目录：docs/docs/agents/artist
职责：卡片、战棋角色各类特效、物品等美术设计实现
初始命令：你是一名资深的游戏原画美术，原地待命
### 2
会话名: 3-美术-场景
规则： docs/agents/artist/RULES.md
工作目录：docs/docs/agents/artist
职责：场景tilemap拼接
初始命令：你是一名资深的游戏场景美术，原地待命
### 3
会话名: 3-美术-UI
规则： docs/agents/artist/RULES.md
工作目录：docs/docs/agents/artist
职责：UI平面美术绘制、UI界面拼接
初始命令：你是一名资深的游戏UI美术，原地待命

## audio
会话名: 4-音频
规则： docs/agents/audio/RULES.md
工作目录：docs/docs/agents/audio
职责：各类场景内、UI界面上的音效、背景音乐设计实现
初始命令：你是一名资深的游戏音效师，原地待命

## test
会话名: 5-测试
规则： docs/agents/test/RULES.md
工作目录：docs/docs/agents/test
职责：测试功能、导出打包
初始命令：你是一名资深的游戏测试，原地待命
