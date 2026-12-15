# 2.6　清湖西岸与匡亚明楼东侧通路

## 依据与控制点

使用[吉林大学校园地图](https://map.jlu.edu.cn/)的前卫南区四级图幅和[校方全景](https://map.jlu.edu.cn/sj/qwn/index.html)，再对照 Esri World Imagery 俯视影像。图幅按建模仓的 `source/geo.py` 换算。投影由校图给出，既有墙脚、台阶、开口和道路交点约束最终落点。本文涉及的街景拍于 2025 年 5 月 10 日，时间见[机位表](https://map.jlu.edu.cn/sj/qwn/pano.xml)。路宽、构件尺度和铺装间距为估计值，坐标均为模型米，X 向西、Y 向南。

- **清湖西岸**　[校图 33_160](https://map.jlu.edu.cn/mapdata/m/4/33_160.jpg)、[校图 33_162](https://map.jlu.edu.cn/mapdata/m/4/33_162.jpg)和[体育馆与两清湖俯视图](https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/export?bbox=13944050.714,5437142.61,13944539.911,5437631.807&bboxSR=3857&size=1100,1100&imageSR=3857&format=jpg&f=image)给出馆、湖、明志路的相邻关系。[路口向南](https://map.jlu.edu.cn/sj/qwn/tiles/node339/cf_2/l_0/c_0/tile_0.jpg)、[路口向东](https://map.jlu.edu.cn/sj/qwn/tiles/node339/cf_1/l_0/c_0/tile_0.jpg)、[临湖广场](https://map.jlu.edu.cn/sj/qwn/tiles/node343/cf_3/l_0/c_0/tile_0.jpg)可见石球、过街线、树池及方石板。保留从 (160, 517) 到 (155, 564) 的北段并衔接明志路，按两条路各自宽度求外缘交点，消除转角方形缺口。原先向南直抵 (131.2, 793.9) 的车行道连同其路灯、双侧白线和路缘一并撤除。入口六个石球留出五个通行空隙，湖边红色步道与临湖铺装见 [paving26.py](../tools/paving26.py)。
- **匡亚明楼与王湘浩楼之间**　[校图 47_169](https://map.jlu.edu.cn/mapdata/m/4/47_169.jpg)、[校图 46_171](https://map.jlu.edu.cn/mapdata/m/4/46_171.jpg)和[两楼及南环路俯视图](https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/export?bbox=13945365.311,5437166.15,13945854.508,5437655.347&bboxSR=3857&size=1100,1100&imageSR=3857&format=jpg&f=image)可见两侧街口及停车场接入位置。核对[北口](https://map.jlu.edu.cn/sj/qwn/tiles/node247/cf_2/l_0/c_0/tile_0.jpg)、[匡亚明楼一侧](https://map.jlu.edu.cn/sj/qwn/tiles/node248/cf_0/l_0/c_0/tile_0.jpg)、[王湘浩楼门前](https://map.jlu.edu.cn/sj/qwn/tiles/node248/cf_1/l_0/c_0/tile_0.jpg)和[停车场中部](https://map.jlu.edu.cn/sj/qwn/tiles/node249/cf_1/l_0/c_0/tile_0.jpg)。沿两楼共同轴线，在王湘浩楼局部坐标 v = 44.5 处补约 210.12 米长、6.6 米宽的南北通路。路心北端约 (−677.39, 1058.27)，南端约 (−640.90, 1265.20)。保留单黄虚线、匡亚明楼中庭花坛与原停车位排列。沿停车带续接低绿篱，灰石收边过渡到草坪。红砖停车带和中间沥青通道延伸到新路边，在台阶和停车场一侧断开高路缘。通路名称仅用于定位。

## 局部检查

[道路生成脚本](../tools/roads26.py)供游戏与 Blender 共用。重新烘焙后在游戏仓根目录运行以下脚本，实机检查南北路及横路接驳、匡亚明楼前庭、明志路转角、石球碰撞和清湖西岸旧车道位置。

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path game --script "$PWD/tools/check_roads26.gd" -- --check
```
