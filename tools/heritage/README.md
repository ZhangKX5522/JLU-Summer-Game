# 校名石与路面细节

当前游戏沿用西北门石刻。[东门题字和门墙](../../references/may.md)已随校区一起生成，独立重建步骤中的旧东门石刻只用于历史对照。执行主烘焙脚本时会同步生成道路曲线、边石与雨水篦。

## 早期两座校名石的制作记录

成品在 `game/heritage`。主工程加载 `gates.gd`，原校名石的碰撞由校区静态网格导出流程保留。石材色差、风化凹凸和刻槽深度依据视觉效果设计，未实地测量。

## 几何与原始资料

* 使用原校园工程 `source/gate.py` 的 17 点轮廓及横纵缩放，西北门朝向 +Z，中心 (0, 0, −32)。外缘连续细分，叠加三维扰动。正面保留原中英文行高规划，中文题字取自用户工程 `assets/insc.jpg`，与游戏内 `game/world/insc.jpg` 同源。英文根据原工程字体 Times New Roman 烘焙，玩家无需安装字体。
* 东门依据 `source/east.py`，在以 (−1067.797, 1023.844) 为原点、旋转 146.762° 的平面中取 (372, 0)，再由 Blender 坐标系转换到 Godot。字面向局部 +u 方向，向右为 +v 方向。主石及两层台基保留原尺寸。
* 自适应细分集中于笔画，最大凹刻深度西北门 14 毫米、东门 23 毫米。材质使用 2048 × 1024 刻槽数据纹理记录朱砂色区、深度及坡度。石料由 1024 × 1024 程序材质分两种尺度做三向投射。底部接触阴影配合实时日照投影。
* 两座石各只有一个实体网格和一片接触阴影。近景三角面为 55,350 和 46,238，远景分别为 13,782 和 4,356，保留笔画坡度着色。最远可见距离 410 米。

## 独立重建与验证

在此目录下运行以下命令。需要 Python 3、numpy、Pillow、Godot 4.7.2 和系统 Times New Roman。非 macOS 环境通过 JLU_SERIF 指向已安装的字体文件。

```sh
python3 mill.py
godot --headless --path stage --script res://bake.gd
godot --headless --path stage --script res://check.gd
godot --path stage --script res://view.gd
```

脚本仅生成 stage/heritage 下的场景资源，以及此目录下的独立预览图。check.gd 检查题字方向、刻槽顶点、退化面及反向法线。view.gd 使用接近游戏日照参数的独立环境拍摄六个角度。确认后再按需将 stage/heritage 内的四个 res、两个 gdshader 和 gates.gd 更新到 game/heritage。

## 西北门至鼎新楼地面设施

`streetworks.gd` 先在一个网格批次内绘制 172 块带倒角的花岗岩路缘、20 处排水篦和 22 个圆井盖，共 4,556 个三角面。设施为按原道路尺度布置的美术细节，没有逐个实地测绘。铸铁盖面的 JLU 1946 花纹由本项目设计。井盖与篦子的孔洞通过高度和法线贴图着色，全部没有额外物理体。

```sh
python3 road.py
godot --headless --path stage --script res://works.gd
```

基础网格更新后同步 `stage/heritage` 下的 iron.res 与 works.res。材质复用校名石的 stone.res。

可选几何核验脚本 `python3 surface.py` 需要主工程 Blender 导出的 qa/mapdata.npy 中间数据。程序直接在原始路面三角形上检查所有井盖和篦子的中心及四角，共 210 个测试点，正常情况下表面高出路面 4.8 毫米，减少斜视角闪烁。

## 1.2 街道与广场

新增场景 `streets.scn` 继续由 `streetworks.gd` 加载。它利用原道路平面三角形推算边线和朝向，按地表类型、接近道路的可交互物位置及路口变化留出间隔。细部为基于源模型的美术布置，未实地逐一核实。现有路面高度采样、通行和交互碰撞保持不变。

* 匹配 435 段路缘。总计约 28.23 公里倒角收边，含人行道和广场花坛。西北门至鼎新楼两侧原有的 10 根路灯增设石质基脚、压板及锚栓。广场边缘增加线性排水槽。
* 补入 793 处篦子与 468 个圆井盖。所有新增铸铁件使用同一张图集。在每个中心及四角检查离地高度，共 6,305 个采样点。避开高差明显的位置。
* 薄层着色模拟路缘积尘、铸件嵌缝、沥青封缝与小面积修补痕迹，距离超过 52 米后完全淡出。实体几何和薄层按 134 米网格分别合批，新增 98,180 个三角面。脚本只做初始化，无逐帧脚本和物理物体。

重建需要 Blender 提取的 qa/mapdata.npy、game/world/survey.jlu、game/street/stops.jlu 和可通过命令行调用的 zstd。玩家无需这些工具。若只检查已有成品，可先将 game/heritage 的四个 res 文件、iron.res、works.res 和 streets.scn 复制到 stage/heritage，再直接执行下列最后一个命令。

```sh
python3 streets.py
python3 fittings.py
godot --headless --path stage --script res://streets.gd
godot --path stage --script res://roadview.gd
```

独立检查使用简化地面和低角度光照，临时截图输出到 qa/paving_0.jpg 至 qa/paving_6.jpg。重建后同步 stage/heritage 下的 streets.scn、repairs.gdshader、works.gdshader 和 streetworks.gd 到游戏工程。
