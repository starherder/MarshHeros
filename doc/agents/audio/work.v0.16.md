# MarshHeros v0.16 撞击音效

2026-12-24 · 4-音频

## 设计与交付

[impact.wav](../../../game/audio/impact.wav) 供小兵、土匪、流氓的撞击技能共用。单声道，48 kHz、16 位 PCM，7,488 帧，156 毫秒，文件中无循环标记。

命中时直接起音。短促的中高频敲击突出接触瞬间，低频从 213 Hz 下落至 88 Hz，随后混入轻微衣料摩擦。沿用脚步声的带限噪声与衰减手法，省去脚步的第二次落点。末尾 28 毫秒渐隐，包络两端归零。

合成时全段 RMS 为 −19.50 dBFS，比 [v0.1 脚步](work.v0.1.md) 高 3 dB，峰值为 −8.33 dBFS。以上为写入 PCM 前的数据。多枚棋子同时命中仍可能叠加过响，实际音量由制作人结合场景确认。

## 复现

在仓库根目录使用 Python 3.12.16 和 NumPy 2.3.5 执行以下命令。随机种子为 16024。[合成脚本](render_impact.py) 复用同目录下 [render_audio.py](render_audio.py) 的函数，仅写入 `game/audio/impact.wav`，无需外部采样。

```powershell
$py = 'C:/Users/Administrator/.cache/codex-runtimes/codex-primary-runtime/dependencies/python/python.exe'
& $py -B docs/agents/audio/render_impact.py
Get-FileHash -LiteralPath game/audio/impact.wav -Algorithm SHA256
```

本机两次渲染均得到 15,020 字节，SHA-256 均为 `DE961FDF9664208143EFF5514259A3DA96C7BA55E626D311EB5A27F95076FBAC`。未人工试听，未运行 Godot、项目测试或导出。
