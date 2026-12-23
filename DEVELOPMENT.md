# JLU Campus 制作和画面检查记录

## 运行与维护

主工程在 game 目录，已包含编辑所需的模型、动画、贴图、字体、声音、着色器、地表数据、碰撞几何和导出配置。使用 Godot 4.7.2 标准版打开 game/project.godot，可按 F5 运行。无第三方游戏插件、外部数据服务、实时定位和付费接口。

默认导出配置使用 Godot 官方模板。需要重新导出时，在编辑器中安装匹配版本的模板，选择 macOS 或 Windows Desktop。保留导出筛选器中的 *.jlu 与 *.txt。使用 macOS 命令行可从根目录执行 bash tools/release.sh 。如果 tools 文件夹里放有同版本 macos.zip 和 windows_release_x86_64.exe，它会优先使用这两份模板，结束后还原预设文件。仓库不附带官方模板和 Godot 编辑器。

## 3.8 外景

餐厅、路口和窗扇共用 `tools/scene17.py`。参见[门向依据](references/dining38.md)、[铺装材质](references/materials38.md)和[复查记录](references/review38.md)。跨仓重建须先运行游戏端离线烘焙，再把 `qa/aligned-trees.raw` 复制到建模仓的 `assets/trees17.raw`，运行建模仓 `tools/rebuild38.py`。保留 3.0 室内工程。

## 3.8 公开版与调试入口

「校园漫游」在所有构建中开放。正式导出时，`tools/release.sh` 给两个平台的资源包加上 `campus_public` 标记，结束后还原预设。即使编辑器读取公开资源包，主菜单也会锁定「下课以后」。Release 可执行程序始终锁定此入口。

只有维护者的 Debug 构建在当前用户持有匹配的本地授权文件时才开放「下课以后」。授权文件存放在 Godot 的用户目录，独立于存档、仓库和安装包。仓库只保留校验值。请勿提交或分发授权文件。此限制用于分发版本的功能控制，无法限制第三方修改开源代码后自行编译的版本。

`game/ui/navigation.gd` 处理键盘、鼠标和页面跳转，`game/ui/arrival.gd` 在读取存档及启动游戏前复核权限。锁定时不会读取旧进度。暂停菜单保留原有四项。下文中「下课以后」的玩法与测试记录针对已授权调试环境。

在游戏仓库根目录运行以下图形检查，预期值只用于断言。脚本用隔离存档验证菜单、漫游、暂停设置和返回标题。

```sh
godot --path game --max-fps 60 --script "$PWD/tools/gate37.gd" -- --check --menu-test --expect-locked
```

在已授权的本地调试环境中，将最后一个参数换成 `--expect-open`。复查发布包时，将 `--path game` 换成 `--main-pack` 和解压后的 PCK 路径，预期始终为 `--expect-locked`。

## 3.6 装备工坊

武器模型、持握动作和表面材质见 `game/after/weapon_rig.gd` 和 `weapon_finish.gdshader`。输入与碰撞由 `weapons.gd` 处理，装备库存、巡检机和目击反应分别由 `armory.gd`、`repair_flight.gd`、`weapon_response.gd` 管理。旧存档首次读取时补齐装备数据。测试脚本、按键与十轮检查见[装备工坊](references/armory.md)。

## 3.4 与 3.5 校园圈

任务数据、路网、车辆、值勤点、玩家移动和迁移见[校园圈开发与验收](references/after35.md)。两阶段使用同一份进度，随 3.5.0 一起分发。所有带存档的检查都要传入 `-- --check` 以隔离玩家数据。

## 3.3 轮上校园

日新楼、莘子园、中心运动场的站点、车辆、交通、警戒与存档迁移见[玩法和验证记录](references/after33.md)。新玩法只在「下课以后」加载。

## 结构

| 文件或目录 | 作用 |
| --- | --- |
| game/arrival.tscn | 游戏入口、加载进度和暂停菜单 |
| game/main.gd | 输入、胶囊体、步行与骑行动力学、互动状态和镜头 |
| game/interiors | 十处内景、门前落点、碰撞、室内光照、窗景与出入提示 |
| game/world | 城市几何和高度查询、HDR 天空、湖水、布旗、阴影、清湖桥、跌水、飞鸟 |
| game/facade | 门廊、入口平台、灯具、墙面五金与分级网格 |
| game/heritage | 西北门校名石、广场旱喷泉、路缘石、雨水篦子及检查井盖 |
| game/actor | 主角蒙皮、21 根骨骼、关节求解、步态、手机、骑行与坐姿、背景学生 |
| game/street | 共享单车、长椅、二维码和停车点 |
| game/nature | 分区植被、实例化、风动和树干碰撞 |
| game/ui | 校园地图、传送、小地图、提示键、地域字体、模拟扫码卡片、速度表 |
| game/ui/folio | 纸本绘制、来信、取景叠合、照片可见性与独立进度 |
| game/sound | 循环配乐、环境分层、材质相关脚步和机械音效 |
| tools | 检查脚本、可选的离线几何、音频及字体处理工具 |
| references | 原校园动画工程的参考记录。原文所述离线渲染、图像合成与相对路径只适用于原工程。 |
| results | 实机与自动化测试的原始数据 |

## 从航拍模型到地面漫游

世界单位为米，Godot 的 X、Y、Z 来自 Blender 的 X、Z、−Y。2.7 版地标和街道经三角化后拆成 816 个批次，按约 112 米的平面网格、材质及显示距离组织。单块大地面常驻。静态文件中有 4,496,119 个外观三角形，274,030 个碰撞三角形，另有树干和交互物体碰撞。模型压缩保存在 world/district.jlu。角色用悬浮胶囊体处理横向碰撞，骑行时增加前后轮碰撞。大地形由 world/grade.jlu 提供，局部路面高度和地类来自 world/survey.jlu，分辨率为每米两个采样点，贴地位置平滑过渡。

校园内 6,613 棵树使用分级网格和实例化，清湖周围少量与岸线或步道冲突的树做了移位。补充花境、低矮灌木和草丛。树冠、国旗、湖面和喷泉采用顶点动画。光照使用 Forward+、随时刻和季节变化的方向光、级联阴影、环境遮蔽、屏幕空间反射、HDR 天空与 ACES 色调映射。水面包含几何微波、叠加法线和天空反射近似。受屏幕空间反射限制，离开视野的物体无法持续正确倒映。

扫码时先对候选接近路线做胶囊扫掠，必要时从两侧绕行。人物掏出手机、完成模拟扫码，再跨上车。骑行根据车轮半径、曲柄传动比、转角和轴距计算运动，最高设计车速约 35 km/h。下车前会刹停并检查车左侧空间。座椅使用前方接近点、转向及坐姿混合。角色动作由程序求解，未使用动作捕捉或实时衣物解算。

## 3.0 室内建模与检查

[十处内景、照片依据和实机对照](references/review30.md) · [同版 Blender 源文件](https://github.com/ZhangKX5522/JLU-Campus-Blender/tree/c363f116b77b028f8df0d4bace164c045bcfd1bf/source/interiors)

入口表位于 `game/interiors/doors.gd`。坐标顺序为校园 X、−Z，后接门前朝向、室内朝向和窗外地面至室内基准面的估算高差。地图「室内」和步行检测读取同一张表。门前需同时通过水平范围、地面高差和视线检查。切换由 `game/ui/arrival.gd` 驱动，切换遮挡期间验证房间数据，通过后释放室外场景。返回时重新载入校园并验证落点。除必要的数值、设置、单车变换和摄影机位草稿外，不保留室外节点。

`game/interiors/room.tscn` 逐室加载。每个 `JIR3` 文件在 8 字节标头后使用 zlib 压缩，首行 JSON 储存门、视角、碰撞盒和标注，其后是按材质与形状分组的 MultiMesh 变换和颜色。室内走动用半径 0.255 米的胶囊体和脚下射线处理横向碰撞与阶梯，眼高 1.62 米。太阳方向由 `game/world/solar.gd` 统一计算。九处窗景只取附近地表、相邻建筑和原有树位，楼外地面按当地标高简化。逸夫五阶的高窗采用不透视衬板。

已经提交游戏可直接读取的数据。需要修改时，把两个仓库放到同一目录，在游戏仓根目录执行相应命令。第一条使用 Python 3 标准库，可在末尾追加房间名只更新一处。只有外景、窗向或门前定位变更时才需要第二条，依赖 NumPy、Pillow 和 zstd。

```bash
python3 ../JLU-Campus-Blender/source/interiors/rooms.py game/interiors
python3 tools/garden30.py
```

新增中文标注时，准备 `qa/noto.ttf` 和 fontTools，执行 `python3 tools/subset.py` 再重建 Blender 工程。不要直接修改二进制模型。[Blender 重建和逐顶点校验](https://github.com/ZhangKX5522/JLU-Campus-Blender/blob/c363f116b77b028f8df0d4bace164c045bcfd1bf/docs/Revision30.md)

以下命令只检查入口和内景。首次运行先导入资源，图形检查输出到 `qa/v30/`。`views30.gd` 的参数依次是输出子目录、从零开始的机位编号或 all、小时、季节、天气，可继续追加房间名与 hud。季节从春到冬为 0 至 3，晴、雨、雪为 0 至 2。`visit30.gd` 默认走完十处，可在末尾追加房间名指定路线，允许重复。

```bash
G=/Applications/Godot.app/Contents/MacOS/Godot
"$G" --headless --path game --import
"$G" --headless --path game --script "$PWD/tools/check_doors30.gd" -- --check
"$G" --headless --fixed-fps 60 --path game --script "$PWD/tools/check_rooms30.gd" -- --check
"$G" --path game --windowed --resolution 256x144 --disable-render-loop --fixed-fps 60 --disable-vsync --audio-driver Dummy --script "$PWD/tools/views30.gd" -- --check final all 9.5 1 0
"$G" --path game --windowed --resolution 960x540 --fixed-fps 60 --disable-vsync --audio-driver Dummy --script "$PWD/tools/visit30.gd" -- --check --menu-test dingxin central law hupan shenzi jingxin lisiguang yifu third cuiwen dingxin
```

将上方截图命令的 `final all` 改为 `seal-close seals`，可按每枚校徽的实际法线和直径检查 12 个近景。校徽源文件是建模仓的 `source/interiors/jlu-seal.svg`。重建含有校徽的房间时，生成器把原始 SVG 同步到 `game/interiors/`。Godot 以 2048 × 2048 导入并生成多级纹理，运行时按材质选取浅色或蓝色。仅教室使用该纹理。

## 2.8 御风

`game/actor/flight.gd` 管理独立的飞行速度、云台、镜头和锁定点。起飞时保存原镜头，暂停角色的移动和交互。飞行中按相机位置更新附近的场景、声场与地图。地图移位先由上向下探测屋面或湖面，人物与单车留在原地。飞行高度上限为世界坐标 Y = 120 米。界面显示的离地高度按采样地表或水面计算。

`game/world/camera_clearance.gd` 使用半径 0.19 米的球体扫掠。镜头与地表、水面至少相隔 0.34 米。跟随镜头沿整段摇臂采样，遇阻时收回，离开障碍后逐渐伸展。飞行镜头碰墙时保留切向分量。碰撞层掩码 8 留给相机外壳，不参与角色行走。更新建筑或水面后，用 `tools/bake.sh` 重建场景。只更新相机数据时可执行 `python3 tools/camera28.py`，从现有游戏几何和地形生成 `game/world/airspace.jlu`。压缩文件包含 226,498 个三角形和水面高度索引。

`game/world/campus_boundary.gd` 按围墙和校门连线计算最近距离。外侧 32 米起逐渐削弱外向速度，保留悬停与侧移，72.5 米处有异常位移保护。轮廓调整后，在建模仓运行 `python3 tools/boundary28.py --game ../JLU-Summer-Game` 核对两端。详见[校界与航线](https://github.com/ZhangKX5522/JLU-Campus-Blender/blob/master/docs/Revision28.md)。

从游戏仓库根目录运行以下专项检查。最后一条需要图形环境，可将末尾的 10 换成 1 至 9 复拍对应机位。第 10 组可追加 `--record` 保存连续环绕序列。输出在 `qa/v28/`，详见[十轮记录](references/review28.md)。

```sh
G=/Applications/Godot.app/Contents/MacOS/Godot
for item in flight camera boundary; do
  "$G" --headless --path game --script "$PWD/tools/check_${item}28.gd" -- --check || break
done
"$G" --path game --windowed --resolution 256x144 --disable-render-loop --fixed-fps 60 --disable-vsync --audio-driver Dummy --script "$PWD/tools/views28.gd" -- --check 10
```

## 2.7 花园与庭院

[实机检查记录](references/review27.md)收录本版主要机位。南苑一至四公寓之间改成两组灰砖步行广场，约 9.8 米宽的主通道两侧设低花坛，九公寓北面的林间分岔与楼外步道相接。地图增加「鼎新大讲堂」与「中心体育馆东侧花园」两个落点。场景与游戏共用[南苑平面](references/nanyuan27.md)、[两处新地标](references/sites27.md)、[外围道路与围栏](references/perimeter27.md)和[入口铺地](references/aprons27.md)的定位数据。

全图院落与人行道的交界由 `tools/joints27.py` 按实际路缘高程裁切接坡。讲堂西广场与体育馆东侧园路由 `tools/siteplan27.py` 读取同一份路缘数据，避开既有车道和树位。离线烘焙时，`tools/index27.py` 对每个场景批次单独建立顶点索引，仅合并坐标、法线、颜色和纹理坐标逐字节相同的顶点。索引展开后与原数据逐项校验，保持三角面顺序和碰撞数据。重建后的批次若占用更大，仍保留原有存储方式。

在仓库根目录完成文末的离线重建后，可运行这些局部检查。`check_sites27.gd` 需要本轮生成的 `qa/sites27.json` 与 `qa/sites27-routes.json`。最后一条命令需图形窗口，省略机位名可拍摄全部 2.7 机位。

```bash
G="${G:-/Applications/Godot.app/Contents/MacOS/Godot}"
python3 tools/check_perimeter27.py
python3 tools/check_paving27.py
python3 tools/aprons27.py
python3 tools/check_courts26.py
for area in nanyuan27 sites27 aprons27 perimeter27
do
    "$G" --headless --path game --script "$PWD/tools/check_${area}.gd" -- --check || exit 1
done
"$G" --headless --path game --script "$PWD/tools/check_dorms.gd" -- --south-only
"$G" --path game --windowed --resolution 1280x720 --audio-driver Dummy \
    --script "$PWD/tools/views27.gd" -- "$PWD/qa/v27/out" \
    court12 court34 cross nineair wood silver stairs hallnight eastbend gardenrain nw east
```

### 双平台打包与发行

在 macOS 上使用 Git、Python 3、Godot 4.7.2 及匹配的导出模板。可用 `JLU_TEMPLATES` 指定存放 `macos.zip` 和 `windows_release_x86_64.exe` 的目录。工作区和暂存区干净时，运行 `bash tools/publish_38.sh --build-only` 从当前提交离线打包并解压核验。产物存入 `build/GitHub-v3.8.0/` 下按提交编号区分的目录。

正式发行由维护者手动执行。确认本地 `master` 已推送到公开仓库、工作区干净并登录 GitHub CLI 后，在游戏仓库根目录运行 `bash tools/publish_38.sh`。脚本使用 [3.8 发行说明](references/release-3.8.md)，检查远端分支、标签和草稿，核验 Windows、macOS 两份应用包和校验文件后公开发行版。

## 2.6 林荫道、砖石地面和南苑入口

按下文流程烘焙地表后运行局部检查。树池与道路的几何检查需要本次烘焙的 `qa/` 中间文件。Godot 检查可直接使用已提交资源。最后一行打开图形窗口拍摄指定机位，省略机位名称可拍摄全部局部视角。见[区域依据和实机检查记录](references/sites26.md)。

```bash
G=/Applications/Godot.app/Contents/MacOS/Godot
python3 tools/check_courts26.py
"$G" --headless --path game --import
"$G" --headless --path game --script "$PWD/tools/check_dorms.gd" -- --south-only
"$G" --headless --path game --script "$PWD/tools/check_roads26.gd" -- --check
"$G" --headless --path game --script "$PWD/tools/check_canopy26.gd" -- --check
"$G" --path game --windowed --resolution 1280x720 --audio-driver Dummy --script "$PWD/tools/views26.gd" -- "$PWD/qa/v26/out" lakepath autumn eve bed tangair songair seven lane patio qi east stand caferain labside cuiwalk
```

## 2.5 局部道路与广场

沿用下方的场景烘焙流程。以下检查对应求实路东段与花园、北苑两处前庭及宿舍横路、北门至逸夫图书馆的通道与视线。俯视图由游戏正交相机直接渲染，为看清路网关闭雾效与界面，固定远景树冠层级。

```bash
G=/Applications/Godot.app/Contents/MacOS/Godot
"$G" --headless --path game --import
for c in garden25 beiyuan25 yifu25
do
    "$G" --headless --path game --script "$PWD/tools/check_${c}.gd" -- --check || exit 1
done
mkdir -p qa/v25/final
"$G" --path game --windowed --resolution 640x480 --script "$PWD/tools/overview25.gd" -- --check "$PWD/qa/v25/final" 2400
```

## 2.4 道路与建筑复核

把两个仓库放在同级目录。地面、道路和公寓在 `scene17.apply` 中按模型米生成。校正必须发生在生成门牌、泛水和裁切地砖之前。银行、日新楼、吕振羽楼与运动场用建模仓的同一套脚本生成，游戏流程见 `tools/extract.py`。模型重建和游戏重烘分别需要 Blender 5.3.1 和 Godot 4.7.2。另需 Python 3、NumPy、Pillow、Shapely 2.1 以上与 zstd。

```sh
export B=/Applications/Blender.app/Contents/MacOS/Blender
export G=/Applications/Godot.app/Contents/MacOS/Godot
export JLU_PYTHON="$(command -v python3)"
bash tools/bake.sh
"$G" --headless --path game --import
for c in network sidewalks qiushi24 fields grade stadium24 dorms entrances portals rixin23 lv24 map lakes swans23
do
  "$G" --headless --path game --script "$PWD/tools/check_$c.gd" -- --check || exit 1
done
"$G" --headless --path game --script "$PWD/tools/actor/check21.gd" -- --check
"$G" --path game --windowed --resolution 1440x810 --script "$PWD/tools/views24.gd" -- "$PWD/qa/views24"
```

地表分类、旧版对比和校图采样见[逐段说明](references/geo24.md)。更改道路后，先用 `qa/aligned-trees.raw` 更新建模仓的 `assets/trees17.raw`，再按建模仓的 `docs/Revision24.md` 重建。请勿把已做过高度校正的成品再作为未校正底模。

## 2.3 校园往事

本版使用[建模仓 2ef6346](https://github.com/ZhangKX5522/JLU-Campus-Blender/tree/2ef6346a54d8ab187f44ebc2868369ca87f532b5)。参见[实拍与日新楼烘焙](references/rixin23.md)、[天鹅的路径、声音和互动](references/swans23.md)、[十轮复核与限制](references/review23.md)和[插图资料表（剧透）](references/art23.md)。

测试用 `--check` 隔离用户设置、手册和相册。先导入项目，以下命令在仓库根目录执行。图形部分请保留窗口及 GPU。负片工具只写指定目录，可将它的输出与内置照片对照。

```sh
godot --headless --path game --import
for check in check_bindings check_climate check_rixin23 check_swans23 check_photo_studio check_map; do
  godot --headless --path game -s "$PWD/tools/$check.gd" -- --check || exit 1
done
mkdir -p qa/v23/sites
godot --path game --resolution 1600x900 -s "$PWD/tools/negatives23.gd" -- --check "$PWD/qa/v23/prints"
godot --path game --resolution 1280x720 -s "$PWD/tools/check_sites23.gd" -- --check "$PWD/qa/v23/sites"
godot --path game --resolution 1280x720 -s "$PWD/tools/check_folio23.gd" -- --check "$PWD/qa/v23/regular" --regular
godot --path game --resolution 1280x720 -s "$PWD/tools/check_folio23.gd" -- --check "$PWD/qa/v23/complete" --art
godot --path game --resolution 960x540 --disable-vsync --audio-driver Dummy -s "$PWD/tools/check_continuity22.gd" -- --check ../v23/motion
godot --path game --resolution 1920x1080 --disable-vsync --audio-driver Dummy -s "$PWD/tools/check_roam22.gd" -- --check --v23
```

手册使用 `user://Folio/`。照片写入成功后再按取景镜头重建低分辨率可见表面，检查主体投影、占比及成片明暗差。普通留影不检查人物所在地。故事还会核对机位、轴线、横滚、等效焦距、季节和时刻。索引先写临时文件，保留上次可读副本，缩略图独立于相册。保存进度使用固定图版号，调整地标表时不要重新排序。修改中文字后用本地完整 Noto Sans SC 字体 `qa/noto.ttf` 和 fontTools 运行 `python3 tools/subset.py`，更新两种字形子集。

## 2.1 与 2.2 验收

2.2 模型来自[建模仓 8c30c11](https://github.com/ZhangKX5522/JLU-Campus-Blender/tree/8c30c1143b05029e25488702303421d916f10579)。[门厅与护岸](references/architecture21.md)独立导入，沿用 2.0 的基础几何，不需要用户重做模型。修改校园环境后，按[路线说明](references/life21.md)复查教学楼、餐厅、宿舍、场地和车位，校准 [3D 音效与两条配乐](tools/sound/README.md)。

[十轮记录](references/review22.md)列出渲染机位、限制与测量方法。[工作室](references/studio22.md)附带从 720p 到 4K 的验证步骤。游戏运行时从用户目录读取机位和笔记，测试时写入 qa/v22。摄影用的图片、影片和原有控制配置互不覆盖。

```sh
godot --headless --path game --import
for check in check_climate check_architect21 actor/check21 check_photo_studio check_map all_stops; do godot --headless --path game -s "$PWD/tools/$check.gd" -- --check || exit 1; done
for check in check_sound22 check_memories; do godot --path game --resolution 1280x720 --audio-driver Dummy -s "$PWD/tools/$check.gd" -- --check || exit 1; done
godot --path game --resolution 960x540 --audio-driver Dummy --fixed-fps 60 -s "$PWD/tools/check_continuity22.gd" -- --check motion
godot --path game --resolution 1920x1080 --audio-driver Dummy --disable-vsync -s "$PWD/tools/check_roam22.gd" -- --check
godot --path game --resolution 1920x1080 --audio-driver Dummy --disable-vsync -s "$PWD/tools/review22.gd" -- --check timing --measure pair garden gateway lantern rain north
godot --path game --resolution 1920x1080 --audio-driver Dummy --fixed-fps 60 -s "$PWD/tools/review22.gd" -- --check views prom gold rack library21 frost fountain --actors
```

以下段落记录旧版资源与里程碑。当前发行脚本见[双平台打包与发行](#双平台打包与发行)。

## 2.0 实时环境和摄影

[画面记录](references/review20.md)列出机位、光照、分区实拍依据与已知误差。Blender 版本对应 [05c897f](https://github.com/ZhangKX5522/JLU-Campus-Blender/tree/05c897f1b3c0f2c973b887eadbbb7d9439b6a541)。日常运行直接读取预制数据。修改底层布局时先看文末重建步骤，再更新以下增量资源。

- [新增立面](references/architecture20.md)单独读入 8 个批次。基底地形和通行网格沿用原坐标。同步底层灯位后运行 `python3 tools/lanterns.py`，需要 NumPy 及 zstd。另有 18 个灯位来自立面数据。亮灯时只启用附近最多 36 个点光源，远景仍保留自发光。
- [树位与物候](references/botany20.md)在原树位上叠加 23 株花木，程序生成花枝、裸枝、落叶和冬日雪人。荷花、天鹅与足迹在运行时生成。雨声由 `python3 tools/sound/rain.py` 用 NumPy 和 ffmpeg 合成。
- `world/climate.gd` 按长春纬度和模型北向近似计算四季代表日太阳高度。日历每游戏日推进一季。天气由面板选择。时间、季节权重、日光和雨雪参数由全局着色器变量传给天空、建筑、植被、湖泊和道路。夜间月光取太阳反向。
- `ui/photo.gd` 保留人物镜头与界面，暂停人物和时钟。植被、降水及光源围绕取景位置更新。点击对焦查询碰撞和地面高度，细花与羽毛需手动微调。普通拍摄直接读取视口，高清拍摄共享同一场景与镜头参数，在独立视口绘制后释放。

下列检查在游戏仓库根目录运行。前两行只需无窗口模式，后续命令需要图形桌面。检查开关隔离按键配置和相册。最后一行省略机位名称可渲染全部预设。追加 `--gallery` 会改写文档配图，只在更新展示图时使用。

```sh
godot --headless --path game --import
for test in check_climate check_photo check_architect20 check_swans nature/check20; do godot --headless --path game -s "$PWD/tools/$test.gd" -- --check || exit 1; done
godot --path game --resolution 1280x720 -s "$PWD/tools/check_photo.gd" -- --check
for phase in title window reader geometry play paused photo journal movie; do godot --path game --resolution 1280x720 -s "$PWD/tools/check_close.gd" -- --check --menu-test "$phase" || exit 1; done
godot --path game --resolution 1920x1080 --fixed-fps 60 -s "$PWD/tools/review20.gd" -- --check review gateway garden pair frost fountain lantern
```

## 地图、地形与地标

[场景依据与检查方法](references/atlas.md)记录地图操作、北苑高程、树下环凳与各地块的实景资料。离线脚本在内存里调整原始 Blender 模型，游戏和航拍工程分别导出。地形、树位或建筑改动后，重新烘焙并以 768 × 768 的方形窗口运行 tools/reflections.gd，再重新导入资源。

## 1.8 建筑、题名与地图

[照片与实机核对](references/review18.md)记录入口、湖石与材质来源。场景生成顺序由 `tools/scene17.py` 管理，`align_portals18.py`、`align_dorm18.py`、`align_garden18.py` 与 `align_fabric18.py` 在人行道裁切前执行。公寓楼名字形随模型导出，地图界面的中文用 `tools/subset.py` 生成。地图选点由稳定的编号和坐标关联，新增地标时追加到 `game/ui/atlas.gd` 的 NAMES，检查分类与默认朝向。缩放后被隐藏的点仍可从分类列表进入。

图像资源位于 `game/world/materials/`，每组包括颜色、OpenGL 法线和粗糙度。Blender 端按同名材质使用同一批影像。离线反射工具用 20 个建筑机位与 3 个湖面机位采集四向视图，生成 `local_sky.jpg` 与 `waterline.jpg`。换过模型后按文末步骤重新烘焙。地图检查工具加 `--snapshot` 并在窗口模式下运行，会额外保存总览、宿舍、晏湖与清湖桥截图。

## 路面与楼梯

游戏与[航拍工程](https://github.com/ZhangKX5522/JLU-Campus-Blender/blob/e5507e062448cbb0ddc64871e6e04850bacb8645/docs/Revision18.md)共用 `tools/scene17.py` 的场景生成步骤。车道和人行道使用同一组弯道采样点。人行面在平面上扣除车道、出入口与栈道后再生成路缘。四米见方的稀疏索引 `world/footways.jlu` 保存 93,210 个实际可走三角面，补充半米地表。角色按脚下三角面和地势求高，踏步的竖直封边退出横向阻挡，门框、围栏和扶手仍参与碰撞。

[分区实拍、误差和本版测试](references/review18.md)记录 64 条道路、两侧人行道及 85 段矩形楼梯的通行情况。完成文末的离线重建并导入 Godot 资源后，在仓库根目录执行以下命令。根据安装位置设置 `C`，并将 `blender` 和 `godot` 换成对应可执行文件。

```sh
blender --factory-startup -b "$C/JLU.blend" --disable-autoexec --python-exit-code 1 -P "$PWD/tools/check_roads.py"
python3 tools/check_flights.py
for test in network sidewalks flights entrances portals dorms grade fields lakes library jingxin willows map; do
  godot --headless --path game -s "$PWD/tools/check_$test.gd" -- --check || exit 1
done
godot --headless --path game -s "$PWD/tools/reach.gd" -- --check
```

## 1.6 启动与设置

启动图与首屏使用同一张鼎新楼旗台游戏截图，标题和印章由 `tools/title_font.py` 从仓库内的马善政字体生成。启动场景不预加载校园。选择开始后，工作线程读取资源，主线程实例化场景。地形数据由独立线程解压，主线程分帧创建网格，首帧绘制完成后淡出封面。暂停菜单复用主菜单的设置与键位逻辑，配置分别存在 `user://presentation.cfg` 和 `user://bindings.cfg`。

按[1.6 场景核对记录](references/review16.md)检查模型、通行与脚下高度。地图落点和人物共用地表高度查询，中心馆、敬信楼入口按踏步补充半米网格无法表达的高差。普通运行走启动页，检查脚本加 `-- --check` 可直达校园。下列命令从仓库根目录执行，交互界面检查需要图形窗口，场景脚本中使用的离线坐标应先按文末步骤生成。

```sh
godot --path game --windowed --resolution 1920x1080 --script "$PWD/tools/check_arrival.gd" -- --check --menu-test
for test in check_bindings check_map check_fields check_library check_lakes check_jingxin reach; do
  godot --headless --path game --script "$PWD/tools/$test.gd" -- --check || exit 1
done
```

## 1.5 鼎新楼与旗台

- [实景对照和复查机位](references/dingxin.md)记录南北门廊、东侧图书馆和旗台的取舍。执行 `tools/bake.sh` 时，`tools/align_dingxin.py` 在 Blender 内存中重新布置三处门厅，将 `tools/weibei.py` 中的轮廓制成立体字。原始航拍文件保持不变。
- 横幅文字由 `python3 tools/dingxin_banner.py` 输出为灰度遮罩。重制时需 Pillow、fontTools 和与 `tools/subset.py` 相同的 Noto Sans SC 可变字体文件 `qa/noto.ttf`。门廊及雨棚细件见 [门廊工具](tools/facade/README.md)。
- `python3 tools/flag_ink.py` 生成校旗的白色印花，需 Pillow。校名、五星图形和旗面投影在 `game/world/cloth.gdshaderinc` 中随顶点一起运动。游戏已包含生成的资源。

## 1.2 夕照、街景与草坡

本轮把夏日黄昏作为固定美术方向，地标与道路沿用原校园模型。太阳角度、云色、门廊五金、灯具、街道设施、草坡与植被分布均为画面设计，未逐项实地测绘。1.1 版的楼名与校名题字保留。没有增加玩法或修改角色控制。

- 太阳仰角约 10.4°。天空、窗户、车漆和水面共用 world/horizon.gdshaderinc，将已有的 Evening Road 01 HDR 天空分成晴空、云影和向光云边。主光产生长阴影，树隙散射只在太阳位于视野内时按屏幕深度估算。光线方向与云的整体分布固定。
- tools/reflections.gd 在 20 处建筑周围和 3 处水域各拍摄四个方向，生成两张静态反射图。窗户按分区和视线校正视差，部分高层窗扇模拟灯光和室内遮挡。湖面以近似椭圆岸线校正倒影，叠加动态水波、太阳闪光与屏幕空间反射。非实时镜面，远景、个别角度和移动物体的倒影仍可能有偏差。
- game/facade 增加 11 份分级网格，覆盖鼎新楼、敬信楼及东区 14 处门厅。13 处门前铺装在 tools/landforms.py 同步限草。game/heritage 依据路网补充约 28.23 公里的路缘和铺地边界、793 处排水篦与 468 处检查井盖。旧版停车位、座椅和行走边界保留。
- 原有 6,590 棵树增加偏转、冠幅变化、叶缘透光与根部苔色，保留原来的距离过渡。清湖替换旧三角形芦苇，按原岸线布置 2,506 组风动苇丛。tools/riprap.py 圆润岸石棱角，表层叠加湿痕和苔色。
- 风动草叶由三圈网格覆盖约 9、21、40 米，另有一层小花。每层复用同一份实例缓冲，划分成 5 × 5 个独立可剔除区域。最近一层在完整覆盖区的名义密度从每平方米 15 / 0.228² ≈ 289 片增为 17 / 0.168² ≈ 602 片。基础长度从 8.2–20.4 厘米调整为 14.2–31.8 厘米。实际草高随成簇变化、风力、远近和修剪区域改变。
- land.jlu 的 R 通道为厘米。CPU 高程、草坡网格、树木和草叶使用同一标尺。坡面峰值约 2.08 米，原为 1.165 米。路面、门前、运动场和台阶保持平坦。草坪轮廓属于美术调整，不代表校园实际高程。

## 1.2 画面与交付检查

本机 Apple M5，Godot 4.7.2，Metal Forward+，1920 × 1080，垂直同步开启。每个机位预热 18 帧后采集 80 帧，开场运行原摄像机逻辑，其余机位向 X 轴缓移 1.44 米。P95 为采样帧间隔的第 95 百分位数。原始日志见 [results/1.2/visual-1080p.log](results/1.2/visual-1080p.log)。

| 机位 | 平均 FPS | P95 帧间隔（毫秒） |
| --- | ---: | ---: |
| 开场 | 60.0 | 17.49 |
| 西北门校名石 | 58.1 | 18.68 |
| 东门 | 60.0 | 17.56 |
| 开阔草坡 | 60.0 | 17.5 |
| 敬信楼 | 60.0 | 17.82 |
| 林荫路 | 60.0 | 17.56 |
| 砖墙与玻璃 | 59.9 | 17.79 |
| 鼎新楼入口 | 59.9 | 17.55 |
| 日新楼 | 60.0 | 17.95 |
| 清湖夕照 | 60.0 | 17.64 |
| 草甸远景 | 59.9 | 17.89 |
| 树下逆光 | 60.0 | 17.7 |

西北门视角同时覆盖大面积花境和树影。分块剔除草丛并降低柔影过滤采样，保留 4096 阴影贴图、级联过渡和草叶密度。局部阴影边缘可能有细粒感。以上数据只代表短时场景抽查，未做完整玩法回归或 Windows 实机帧率测试。Windows 资源包在本机做了无窗口加载检查，macOS 应用做了本地签名校验。编辑器首次并行导入字体曾出现崩溃，项目已改为单线程导入，运行时不受该选项控制。

```sh
godot --headless --path game --import
godot --path game --resolution 1920x1080 --script "$PWD/tools/details.gd" -- --check --measure play north east green avenue glazing steps cloud jingxin backlit rixin grove
```

去掉 `--measure` 获得固定机位图片。输出位置为 qa/detail。可将 tools/compare.html 和新版原图放在同一目录，旧版原图按相同文件名放在其下的 previous 目录。PNG、导出程序和临时检查缓存都在本地 Git 跟踪范围之外。

## 1.1 近景制作记录

- 通过 tools/signs.py 在 Blender 内存中重建原来已合入建筑网格的题字。保持原建筑的空间变换、楼名和排版位置。使用 [Ma Shan Zheng](https://github.com/google/fonts/tree/main/ofl/mashanzheng)，字体与许可随源码提供。范围为敬信楼、宋治平体育馆、日新楼三处、两座图书馆、逸夫教学楼、报告厅、唐敖庆楼、匡亚明楼、王湘浩楼、法学院、吕振羽楼、第三教学楼和学术交流中心，共 13 个建筑对象、16 处题字，44 个不同汉字。原先无题字的建筑沿用现状。鼎新楼原有文字及两处“吉林大学”题字保留。
- 校名石依据原模型和 insc.jpg 题字制作。西北门加粗糙天然边缘、凹刻和英文，东门重建石质台基、倒角和朱红刻字。风化、刻槽深度和街道设施按近景效果设计。
- 玻璃使用八处四方向的静态环境捕捉，依观察方向和窗格位置采样，叠加窗帘、局部遮阳和玻璃色差。倒影是区域近似，不能精确反射移动人物。tools/reveals.py 生成低层窗框侧边与窗台滴水沿，tools/normals.gd 从原工程高度素材生成四种法线贴图。
- 树木在 24–38 米和 87–117 米两段范围内逐帧互补过渡，阴影沿用相同的视点。放大看时仍可能见到抖动颗粒和枝叶密度差异。地形使用 world/land.jlu 的 1 米采样网格，最高起伏约 1.16 米。空草坪使用两圈风动草簇，草叶按世界位置固定。树木、花草、玩家和车辆随草坡高度对齐。
- 主角单表面网格 36,811 顶点、70,936 个三角面。披挂、衣料、面部、发束和眼镜采用分材质处理。改进足部支撑锁定、转弯时的肩胯响应和急停时的分步收脚。服饰与关节仍存在半写实造型及极端姿势下少量穿插的局限。

## 1.1 画面抽查

1.1 版只检查指定场景和打包，不做完整游戏回归。M5、Metal Forward+、1920×1080、垂直同步开启。tools/details.gd 对每个视角预热 18 帧，再取 80 帧的平均帧率。开场按正常人物与镜头逻辑更新，其余视角固定主场景并缓慢移动摄影机。详情见 results/visual-1080p.log 。

| 位置 | 平均 FPS |
| --- | ---: |
| 开场 | 60.0 |
| 西北门校名石 | 60.0 |
| 东门校名石 | 60.0 |
| 草坪 | 60.0 |
| 道路 | 59.9 |
| 窗户近景 | 60.0 |

此数据仅代表六个短时视角。Windows x64 资源包在本机完成无窗口启动检查，未在 Windows 上验证 EXE、显卡兼容性及帧率。macOS 为本地临时签名，Windows 版未签名。results/1.0 下为前一版的历史记录，不代表 1.1 的测试结果。

可在 1.1 版代码中使用 Godot 4.7.2 复现这组检查。

```sh
godot --headless --path game --import
godot --path game --resolution 1920x1080 --script "$PWD/tools/details.gd" -- --check --measure play north east green glazing avenue
```

## 可选的离线重建

游戏仓库已包含可游玩的资源。修改底层场景时，使用 Blender 5.3.1、Python 3（NumPy、Pillow、Shapely 2.1 以上）、zstd 和 Godot 4.7.2。将完整的 JLU-Campus-Blender Git 仓库放在同级目录。当前航拍工程已应用截至 3.8 的场景校正。默认情况下，`tools/bake.sh` 将历史基底 [3dbeddd](https://github.com/ZhangKX5522/JLU-Campus-Blender/commit/3dbeddd928273eebe1508e1c208535146ab0057a) 解包到临时目录，避免重复施加地势和新增建筑。脚本结束后自动清理临时目录。下面的命令不改变航拍仓库的工作区。

```sh
godot --headless --path game --import
B="$(command -v blender)" G="$(command -v godot)" bash tools/bake.sh
godot --headless --path game --import
godot --path game --resolution 768x768 --disable-vsync --fixed-fps 60 --script "$PWD/tools/reflections.gd" -- --check
godot --headless --path game --import
```

脚本会更新本仓库中的场景、植被、地图和街道资源。停车候选点由 `tools/relocate17.py` 避开车行道和两湖环路。tools/furniture.py 仅用于重新生成停车与长椅候选点，会覆盖经过人工避障调整的 stops.jlu。可用 `B` 和 `G` 指定 Blender 与 Godot 可执行文件，用 `JLU_MODELS` 指定建模仓库目录。若已单独解包上述历史基底，可将 `C` 设为该目录，跳过自动解包。主角、植被、单车、长椅和声音分别见 tools 下的说明。添加新中文文案时要重新生成 ui/han.ttf 字形子集，tools/subset.py 使用 fontTools 和 qa/noto.ttf 中的完整 Noto Sans SC。游戏运行和日常代码调试无需这些构建步骤。

如果替换贴图或重建反射，设置 C 为上文解压的基底目录后，用 Godot 从 game 运行 tools/normals.gd 生成法线，再以方形窗口运行 tools/reflections.gd 捕捉反射。tools/nature/trees.raw 保存树木初始位置供 tools/treebase.py 离线计算树下明暗和地面散落物。校名石与排水设施见 tools/heritage/README.md 。
