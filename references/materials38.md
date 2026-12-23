# 3.8 校园硬质地面

本次沿用游戏内的路面、铺地和花岗岩扫描贴图。材质尺寸以地图中的米为单位，砖缝、磨耗和积水参数用于近景表现，未逐块实测校园石材。路缘的轮廓和下沉位置取自步道网格。

| 地表 | 着色方式 |
| --- | --- |
| 车道与标线（2、13） | 两种方向和比例的沥青扫描图混合，单独提取细骨料。沿路面边界距离调整路肩积灰、车辙粗糙度和雨水分布。标线磨损处露出同位置的沥青。 |
| 红陶步道、广场和庭院铺地（3） | 保留各庭院铺设方向和砖型。在扫描图的六行六列单元内取样，避开原图砖缝。按米计算灰缝与倒角，按像素覆盖率在远处逐渐混合。 |
| 连续人行道路缘（12） | 以约 90 厘米为一段，沿各个闭环均分长度。顶面和立面从同一条上沿展开，缝线沿弯道、路口和下沉坡道连续。建筑石材仍使用普通花岗岩分支。 |

`game/world/paving38.gdshaderinc` 处理地表颜色、粗糙度和法线。`city.gdshader` 按坡度与材质吸水程度调节水膜，利用局部街景采样和天空补充湿地反射。街景采样表现周边静态建筑，移动物体在画面外时不保证有实时倒影。冬季保留清扫后的车道和标线。

## 烘焙与复查

`tools/extract.py` 在地形高程拟合前调用 `tools/kerbs38.py`。仅连续步道的路缘石使用专用 UV。U 为石段编号及段内位置，加 4 后与普通粗糙度区分，每 64 段按三角形整体折回。V 为距上沿的米数。烘焙日志中的 `isolated` 表示未匹配到相邻侧面的三角形数量，出现此类面时应核对步道边界。材质展开不写入行走面或碰撞流。

在游戏仓库根目录执行下列命令，可直接读取已烘焙的 `game/world/district.jlu`，核查实际索引、材质分支、路缘顶点高差及分缝位置。需要 Python、NumPy 和 zstd。

```sh
python3 tools/check_kerbs38.py
```

使用 Godot 4.7.2 检查晴天、雨天和积雪。以下两个命令分别覆盖近距离的路缘、过街口与庭院，以及餐厅停车场、入口和雨夜反射。

```sh
godot --path game --resolution 1280x720 --disable-vsync --audio-driver Dummy --fixed-fps 60 \
  --script "$PWD/tools/views27.gd" -- "$PWD/qa/v38/paving-close" steproad ramp ramp2 edgecross pavers
godot --path game --resolution 1280x720 --disable-vsync --audio-driver Dummy --fixed-fps 60 \
  --script "$PWD/tools/views38.gd" -- --check "$PWD/qa/v38/paving-weather" lotrain nightrain wet snow
```
