# 校园声景

成品在 `game/sound`。脚本的 `step_frame` 接受游戏状态、以米每秒计算的速度、以弧度计算的步态或曲柄角、动作进度、地表编号和世界坐标。按 M 淡出或恢复配乐，环境与交互音不受此开关影响。

* 配乐来自用户校园动画工程的完整 156 秒混音，包含原作的合成场景音。署名和许可见 `game/sound/credits.txt`。未重新分离钢琴与弦乐声部。
* 新的树冠风声、夏蝉、湖岸、小鸟和人物与单车交互音均为程序合成。声场用立体声声像及距离混音模拟。水声覆盖清湖南北两片水域周围约 44 米，采用两组近似圆形岸线，未逐段测绘岸边。
* 脚步在左右脚着地时触发，按草地、沥青、硬质铺装选取 12 个样本。车速、路面和是否踩踏控制车胎、迎面风、路面颗粒和飞轮四层声音。扫码到 64% 时的上行双音与画面中解锁成功的时刻对应。

## 源素材重建

主工程已包含所需的音频。以下操作只用于修改素材，默认仅更新当前目录的 stage/sound 独立工程。需要 Python 3、numpy、soundfile 和 Godot 4.7.2。可用 SNDFILE_PATH 指向已安装的 libsndfile 动态库代替 soundfile 包。

```sh
python3 design.py ../../../JLU-Campus-Blender/assets/score.wav
godot --headless --editor --path stage --import
godot --headless --path stage --script res://check.gd
godot --headless --path stage --script res://listen.gd
```

`check.gd` 验证配乐循环、M 键、脚步、上下车、滑行、湖岸过渡、坐下和起身。`listen.gd` 在独立工程内采集 Godot 主音轨，输出 playtest.wav，不录制系统声音。音量会随音色随机变化，首次测得混合音量约 −25.2 LUFS，真峰值 −12.2 dBTP。

更新主工程时只需同步已验证的音频文件、控制脚本和署名。分发时请保留钢琴采样来源和处理说明。
