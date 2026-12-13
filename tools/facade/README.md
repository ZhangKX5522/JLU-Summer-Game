# 门廊与金属细部

新增构件沿用原建筑局部坐标。鼎新楼两侧阅览楼的排水管、泄水口、石基、窗台和门廊五金分别编入静态网格。鼎新图书馆、敬信楼及东区 14 个入口沿原玻璃和梯段增补细部。门灯、拉手、踏步和磨砂防撞带为美术设计，未按现场施工图测绘。原题字、碰撞、建筑入口方向和路网保持原样。东区 13 处门前平台在 tools/landforms.py 中对应限草区，调整位置后需同步更新该表。

11 份压缩网格共 62,058 个近景三角形，第二级细节保留 26,784 个三角形，每批最远 176 米，并保留 11 米切换余量。四盏无阴影局部光源在 29 至 50 米内淡出。

工程已包含编译结果。需要重新制作时，在仓库根目录执行以下命令，将 godot 替换为本机 Godot 4.7 可执行文件路径。

```sh
python3 tools/facade/forge.py
godot --headless --path tools/facade/baker --script bake.gd
godot --headless --path game --import
godot --path game --resolution 1280x720 --script "$PWD/tools/facade/inspect.gd" -- portico steps lobby jingxin rixin central
```

最后一步只创建建筑所在的街区与镜头，画面输出在 tools/facade 目录。它不包含主场景加载的街树与人物。
