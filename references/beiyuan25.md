# 2.5　北苑南横路和三、四公寓前庭

按[吉林大学校园地图](https://map.jlu.edu.cn/)中的路口、宿舍楼脚和斑马线对齐。工程采用 X 向西、Y 向南的建模米坐标。截图二中箭头位于北苑三公寓东南角，约为 `(-292, 445)`。向左对应向西。

## 路口复核

- [三公寓东南角](https://map.jlu.edu.cn/mapdata/m/4/43_159.jpg)、[楼南段](https://map.jlu.edu.cn/mapdata/m/4/42_159.jpg)、[北苑西路交叉口](https://map.jlu.edu.cn/mapdata/m/4/41_159.jpg)和[鼎新东路交叉口](https://map.jlu.edu.cn/mapdata/m/4/40_159.jpg)可连续追踪这条横路。校方 2025 年 5 月 9 日从[楼西南角向东](https://map.jlu.edu.cn/sj/qwn/tiles/node264/cf_3/l_0/c_0/tile_0.jpg)及[东南角向西](https://map.jlu.edu.cn/sj/qwn/tiles/node265/cf_2/l_0/c_0/tile_0.jpg)的街景显示宿舍墙脚与林带之间是通行车道。
- 从截图位置沿南墙向西接到北苑西路，再顺着西端的错位路口转向鼎新东路。沿用原北苑南横路宽度，保留东段车道。北苑西路在工程内沿用“东支路”名称。
- [车场北侧](https://map.jlu.edu.cn/mapdata/m/4/42_155.jpg)及[南侧](https://map.jlu.edu.cn/mapdata/m/4/41_157.jpg)均可看到北苑西路通往鼎新东路的接驳。路网沿用泊位和宿舍模型现有基准，北侧弯接原车道，南侧从停车区外缘接通。两支路之间保留校图可见的[林带和步道](https://map.jlu.edu.cn/mapdata/m/4/42_156.jpg)。

## 前庭复核

[三公寓图幅](https://map.jlu.edu.cn/mapdata/m/4/41_158.jpg)和[四公寓图幅](https://map.jlu.edu.cn/mapdata/m/4/43_154.jpg)显示两处对称的铺装中轴。[校方全景记录](https://map.jlu.edu.cn/sj/qwn/pano.xml)中的[三舍门外](https://map.jlu.edu.cn/sj/qwn/tiles/node263/cf_2/l_0/c_0/tile_0.jpg)、[三舍对面](https://map.jlu.edu.cn/sj/qwn/tiles/node192/cf_0/l_0/c_0/tile_0.jpg)、[四舍门外](https://map.jlu.edu.cn/sj/qwn/tiles/node303/cf_3/l_0/c_0/tile_0.jpg)和[四舍对面](https://map.jlu.edu.cn/sj/qwn/tiles/node219/cf_1/l_0/c_0/tile_0.jpg)拍摄于 2025 年 5 月 9 日至 10 日。浅灰铺石、深色横带、两端斜向石带、狭长嵌草格和方形灯柱据此简化。两处入口保留原有门槛和引道，广场排除程序散树。地面沿坡度分片，统一裁切车道并衔接人行道。

另用 [Esri World Imagery](https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/export?bbox=13944100,5437820,13944661,5438466&bboxSR=3857&size=1738,2001&imageSR=3857&format=jpg&f=image)复核两座前庭的朝向、面积关系及中间停车区。[当地元数据](https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/identify?geometry=13944402,5438163&geometryType=esriGeometryPoint&sr=3857&layers=all&tolerance=2&mapExtent=13944100,5437820,13944661,5438466&imageDisplay=1738,2001,96&returnGeometry=false&f=pjson)给出 Vantor Vivid Advanced，成像日期 2025-10-26，分辨率 0.34 米，标称定位精度 8.47 米。路宽、转角、砖缝和灯柱尺寸按校图、照片及游戏楼门比例推算。校图与影像均未随包分发。

## 回归

烘焙后在游戏仓根目录执行 `godot --headless --path game --script "$PWD/tools/check_beiyuan25.gd"`，用游戏角色双向走过三条横向通路以及鼎新东路至两栋宿舍的入口。另以 0.5 米间距抽查两座前庭，避免窄石带在地表索引中退回草地。
