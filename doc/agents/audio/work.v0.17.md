# MarshHeros v0.17 挥砍音效

2026-12-25 · 4-音频

交付 [slash.wav](../../../game/audio/slash.wav)，技能命中时单次播放 `res://audio/slash.wav`，建议技能增益 −3 dB。流血持续期间无需重复触发挥砍声。

[合成脚本](render_slash.py) 使用固定种子 17025，复用 [render_audio.py](render_audio.py) 的噪声、包络与 WAV 写入函数。刀刃切入和短促的低音同时起声，破风声随刀锋掠过而降调，叠加四组非谐波金属余振。末尾 38 毫秒淡出。相较撞击，挥砍在 500–2000 Hz 频段的 RMS 高约 5.7 dB，低频更轻，便于区分随机触发的两种技能。

## 离线自检

48 kHz 单声道 16 位 PCM，9504 帧，198 毫秒。峰值在 1.65 毫秒处，首尾采样为零，直流偏移约 0.00000014，无削波。

| 实测项目 | 撞击 | 挥砍 |
| --- | ---: | ---: |
| 采样峰值（dBFS） | −2.55 | −2.55 |
| 8 倍插值估计峰值（dBTP） | −2.55 | −2.51 |
| 全段 RMS（dBFS） | −12.50 | −16.88 |
| 补静音至 400 毫秒的 K 加权 RMS（dBFS） | −17.31 | −18.81 |

## 复现

在仓库根目录用 PowerShell 和 NumPy 2.3.5 执行。脚本仅渲染挥砍。

```powershell
$py = 'C:/Users/Administrator/.cache/codex-runtimes/codex-primary-runtime/dependencies/python/python.exe'
& $py -B docs/agents/audio/render_slash.py
Get-FileHash -LiteralPath game/audio/slash.wav -Algorithm SHA256
```

两次渲染 SHA-256 均为 `D4CBF324348DE850B8455EC3FE5E0D66E7A573BD1175C86E1DE03E24BCB46DD0`。未人工试听，Godot 导入与实机混音由制作人验收。
