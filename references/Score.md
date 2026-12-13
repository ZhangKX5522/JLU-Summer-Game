# 《夏日吉大》配乐与环境声

[完整混音](../assets/score.wav)长 2 分 36 秒，按 24 fps 对齐 3,744 帧。WAV 采用 48 kHz、16 位 PCM 双声道，每声道 7,488,000 个采样点。成品音轨测得综合响度约 −15.2 LUFS，真峰值约 −1.5 dBTP。

## 声音与航线

| 片中时间 | 音乐与场景声 |
|---|---|
| 0 至 40 秒 | 钢琴保留前版 A、升 F、E、D 下行主题。校门附近穿插车轮与鸟鸣，掠过旗杆时加入轻微布面声，26 至 30 秒加入远处球场回弹声，接近清湖时混入岸边水声。 |
| 40 至 78 秒 | 穿过敬信楼、南苑、日新楼和东侧楼群时，钢琴下移音区，低音弦乐与主旋律交替。 |
| 78 至 115 秒 | 经过逸夫教学楼与中心图书馆时，以三连音伴奏和弦乐叠入高声部。在东区湖畔短暂回落，留出水声。 |
| 115 至 156 秒 | 五月花广场附近收疏钢琴，约第 109 至 125 秒穿插多层水柱、弥散水雾与离散落水声。林荫道之后以主题变奏、车流和鸟鸣衔接东门回望，最终在 D 大调收束。 |

乐曲共 48 小节，为本次航拍重新编排。风声、车轮、鸟鸣、球场、水岸、喷泉和道路声由程序合成，未在校园现场录音。

## 生成视频

`encode.cmd` 默认把音轨加入 MP4，`encode.cmd prores` 将原始 PCM 加入 MOV。执行 `encode.cmd --silent` 或 `encode.cmd prores --silent` 可单独生成无声版本。编码脚本仅使用 Blender 自带的 Python、FFmpeg 和随附 WAV。音频在编码时合入，Blender 时间线不含这段音乐。

## 钢琴采样与署名

随附的 [17 个源采样](../assets/piano/) 来自 Alexander Holm 的 [Salamander Grand Piano v3](https://github.com/sfzinstruments/SalamanderGrandPiano)，经由 [Tone.js 采样库](https://github.com/Tonejs/audio/tree/master/salamander) 获取，使用 [Creative Commons Attribution 3.0 Unported](https://creativecommons.org/licenses/by/3.0/) 许可。项目保留原 MP3，制作混音时进行了重采样、移调、力度和包络调整、滤波、混响与声像处理。

带声音的 WAV 和视频中加入了采样署名元数据。发布平台可能清除元数据，建议将下列署名同时保留在发布说明或片尾。

> Piano samples by Alexander Holm, *Salamander Grand Piano v3*, via [Tone.js](https://github.com/Tonejs/audio/tree/master/salamander), [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/). Transposed, filtered, enveloped, reverberated and mixed with synthesized ambience.

## 可选的音轨再创作

[tools/score.py](../tools/score.py) 保存每个小节的起点、和弦、力度、旋律、合成声部和环境事件。仅在需要重新生成 WAV 时，另用安装了 NumPy 的 Python 和可从 PATH 找到的 FFmpeg，在工程目录执行 `python tools/score.py`。也可设置 `FFMPEG_EXE` 指定程序路径。命令将更新 `assets/score.wav`，建议先备份现有混音。正常渲染及合成视频不执行此脚本。
