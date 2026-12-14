# JLU Campus 实机漫游

在游戏开发仓库根目录运行。依赖 Godot 4.7.2 标准版、Python 3、FFmpeg 和 ffprobe，编码使用 libx264 和 AAC。首次使用请先导入 `game/project.godot`。默认查找 PATH 中的 godot 和 macOS 标准安装位置，也可以用环境变量 `GODOT` 指定可执行文件。

```sh
python3 tools/roam/record.py
```

录制会依次开启三个游戏窗口。在此期间请避免在这些窗口内操作游戏。需要正常图形环境，不能用 headless 录制。成片在 `build/JLU Campus-实机漫游.mp4`，中间的 AVI、日志和视频分段在 `qa/roam/`。为临时文件和成片预留约 5 GB 空间。

| 成片时间 | 段落 | 内容 |
| --- | --- | --- |
| 0–18.4 秒 | stone | 西北门、校名石、花坛前步行 |
| 18.4–52 秒 | avenue | 鼎新楼前走向单车、扫码、上车、沿林荫路骑行 |
| 52–120 秒 | shore | 沿清湖骑行、制动下车、步行至木平台、坐下 |

`play.gd` 载入正常的 `campus.tscn`，设置每一段的起点，用按键事件控制行走、转向、刹停和交互，调整玩家第三人称视角。每段内的移动、碰撞、动作、地图和交互提示均由游戏运行时处理。最后一段骑行开始前的准备过程在剪辑时去掉。保留原生 UI，关闭并停止配乐播放器。Godot Movie Maker 以每秒 60 帧采集 1920×1080 画面和游戏原声，不使用麦克风。合成时按视频帧和音频采样点同步裁切，调整整体音量和首尾淡变，不改变播放速度。

已有素材时可用 `--reuse` 跳过录制。局部重录时，先运行 `python3 tools/roam/record.py --only shore`（也可指定 `stone` 或 `avenue`），再运行 `python3 tools/roam/record.py --assemble-only` 合成全部三段。
