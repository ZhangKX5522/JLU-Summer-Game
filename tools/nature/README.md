# 校园植被

Godot 工程使用 `game/nature` 中的成品资源。运行和导出游戏无需执行下面的离线处理。场景中的植被从 `res://nature/groves.gd` 创建，自动加载 `garden.gd`。世界坐标原点与校园主体一致。主循环调用 `update_view(eye)` 切换近、中、远三级树冠，`tree_clear(point,radius)` 按米计算水平树干净距。

## 重新生成

以下命令在 `tools/nature` 目录执行。生成过程需要本机的 Blender、Godot 4.7.2、Python 3、Pillow、NumPy 和 zstd。`JLU-Campus-Blender` 目录和游戏仓库放在同一级。预览采用游戏工程中的当前 `survey.jlu` 判断路面、水面和草地区域。

```sh
/Applications/Blender.app/Contents/MacOS/Blender -b ../../../JLU-Campus-Blender/JLU.blend -P extract.py
zsh preview.sh
```

`preview.sh` 默认使用系统应用程序目录中的 Godot。也可通过变量 `G` 设置其他 Godot 可执行文件路径。

- `extract.py` 读取 6,590 个树实例和绿篱连通分量，在 Blender 中只读处理。输出 `trees.raw` 和 `shrubs.json`。
- `grow.py` 生成树干、树枝、弧形叶簇、柳条、远景树冠和叶簇图集。树干纹理沿用原校园资源中的 Poly Haven Bark Brown 02。叶片、草和花卉纹理由这里的程序生成。
- `understory.py` 按湖岸曲线和原花坛形状安排灌木、羊茅和野菊。清湖附近 24 株与水面及硬质路面冲突的原树移至岸边相邻草地。步道和木栈道区域留空。
- `reeds.py` 沿清湖南岸四次细分轮廓生成 2,506 组曲叶芦苇和绒穗。分布遵循原有水草断带，避开木栈道，远端逐渐淡出。
- `blossom.py` 按原场景 `refine.py` 的西北门花坛曲线生成有茎叶的花序。为控制面数，各花色使用同一类菊状花形。
- `lab/bake.gd` 保存紧凑的 Godot 网格库和 MultiMesh 数据。`lab/check.gd` 检查所有树位、66 个采样碰撞体、预留地点、距离裁剪和花坛数量。`lab/shots.gd` 在单独场景中生成七张仅含基础测试地面和植被的预览。

预览输出在 `lab/nature`。检查后可将新资源同步回游戏，再执行工程导入。

```sh
cp lab/nature/{garden.res,grove.res,spray.png,sedge.png,trunk.jpg,zinnia.png} ../../game/nature/
/Applications/Godot.app/Contents/MacOS/Godot --headless --editor --path ../../game --import
```

树木按 80 米方格分块，CPU 每移动 3.5 米刷新一次网格集合，提前 4.25 米载入相邻级别。观察点逐帧传给着色器，在 24 至 38 米之间由近景枝叶过渡到简化网格，在 87 至 117 米之间过渡到投影树冠。两级网格共用互补的固定屏幕像素掩码和一致的风动相位。最远的树冠在 393 至 456 米之间消隐。过渡区放大观察时可见少量细颗粒，远景树冠采用交叉贴图。

林下植被按约 40 米或 56 米分块，以距离剔除。树干采用静态圆柱碰撞体，植物叶片、低草和花坛只做视觉表现。若运动场景提供 `town.rise(p)`，树木、碰撞体及花草在初始化时按世界坐标采样同一地形增量。资源中的原始摆放数据保持不变。

## 独立验证

在 `tools/nature` 中执行，验证过程仅启动独立工程。第一个脚本模拟起伏地形并在内存中隔离一棵树，保持静止相机和风，逐次改变用于 LOD 计算的距离，输出 `seam_00.png` 至 `seam_10.png` 和树皮特写。第二个脚本在湖岸和花坛各预热 12 帧，记录 64 帧平均耗时，结果仅代表独立植被场景。

```sh
G=/Applications/Godot.app/Contents/MacOS/Godot
"$G" --headless --editor --path lab --import
"$G" --path lab --windowed --resolution 1280x720 --audio-driver Dummy -s res://seams.gd
"$G" --path lab --windowed --resolution 1920x1080 --audio-driver Dummy --disable-vsync -s res://perf.gd
```

若只需重新生成网格并保留独立工程的现有摆位，可在 `grow.py` 后使用 `"$G" --headless --path lab -s res://bake.gd -- --keep-sites`。

## 2.0 四季植被与回归检查

主游戏继续读取原有 6,590 个树位和 18 个树木模板。新增的 23 个小乔木树位由 `game/nature/orchard.gd` 依据 [植树记录](../../references/botany20.md)摆放，依赖完整游戏的地形与道路采样。独立的 lab 工程仍只检查原有树库。运行 `preview.sh` 时会先将当前脚本、着色器和枝条图集同步到 lab。若只需要运行现成游戏的植被检查，可直接在游戏仓库根目录运行以下命令。

```sh
G=/Applications/Godot.app/Contents/MacOS/Godot
"$G" --headless --path game -s ../tools/nature/check20.gd -- --check
"$G" --headless --path game -s ../tools/check_willows.gd -- --check
```

需要重绘枝条、五瓣花和针簇图集时，在仓库根目录执行下列命令。生成器读取当前 `grove.res` 内中景树干与侧枝的结构，将冬季投影与近景细梢写入 `game/nature/branches.res`。正常运行游戏无需重绘。

```sh
"$G" --headless --path game -s ../tools/nature/phenology.gd
```
