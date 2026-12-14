# 门廊与金属细部

鼎新楼南北两面的六柱门廊共用一份细节网格，南面绕塔楼中心旋转 180°。南北两侧踏步宽度不同，防滑刻痕、分缝和灯槽由 [align_ding17.py](../align_ding17.py) 分别生成。图书馆网格沿用 [东馆入口](../align_dingxin.py) 的局部坐标，包含雨棚下的灯槽、玻璃防撞带、门把手底座及门槛。敬信楼及东区 14 个入口沿原玻璃和梯段增补细部。门灯、拉手和踏步细节为美术设计，未按施工图测绘。东区 13 处门前平台对应 tools/landforms.py 中的限草区。

11 份压缩网格共 59,820 个近景三角形，第二级细节保留 25,496 个三角形。每批最远 176 米，保留 11 米切换余量。八盏无阴影局部光源在 29 至 50 米内淡出。

工程已包含编译结果。需要重新制作时，在仓库根目录执行以下命令，将 godot 替换为本机 Godot 4.7 可执行文件路径。

```sh
python3 tools/facade/forge.py
godot --headless --path tools/facade/baker --script bake.gd
godot --headless --path game --import
godot --path game --resolution 1280x720 --script "$PWD/tools/facade/inspect.gd" -- portico steps lobby jingxin rixin central
```

最后一步只创建建筑所在的街区与镜头，画面输出在 tools/facade 目录。它不包含主场景加载的街树与人物。
