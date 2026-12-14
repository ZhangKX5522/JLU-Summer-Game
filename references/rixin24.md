# 2.4　求实路南侧的日新楼与莘子园

## 从路口认到校门

打开[吉林大学校园地图](https://map.jlu.edu.cn/)，选择前卫南区、实景，在中心运动场南侧沿求实路由东向西看。街景的时间来自[全景配置中各节点的 userdata](https://map.jlu.edu.cn/sj/qwn/pano.xml?ts=44214228)。以下是本次实际查阅的取景方向，链接为大学发布的全景切面。

| 取景 | 能够核对的细节 |
| --- | --- |
| 2025 年 5 月 9 日 17:06，[东路口西望](https://map.jlu.edu.cn/sj/qwn/tiles/node292/cf_2/l_0/c_0/tile_0.jpg) | 门厅在运动场一侧。近处为矮的深灰玻璃裙房，内侧是浅色石材、细长窗列、外推小窗、带金属圆饰的窗间板。路边有多头弧形灯杆、花岗岩球墩和自行车。 |
| 17:07，[北门东半幅](https://map.jlu.edu.cn/sj/qwn/tiles/node293/cf_0/l_0/c_0/tile_0.jpg)与[西半幅](https://map.jlu.edu.cn/sj/qwn/tiles/node293/cf_1/l_0/c_0/tile_0.jpg) | 自运动场看向日新楼，竖排楼名在右侧实墙，左右各三道竖窗。中段玻璃幕墙上有直肋、折肋和横向屏幕。店招在门洞两侧。红色方砖通向门厅，浅色分格，左右为深浅灰铺地。 |
| 17:08，[莘子园北面](https://map.jlu.edu.cn/sj/qwn/tiles/node294/cf_0/l_0/c_0/tile_0.jpg)与[向东回望](https://map.jlu.edu.cn/sj/qwn/tiles/node294/cf_3/l_0/c_0/tile_0.jpg) | 莘子园餐厅在日新楼以西。可辨识深灰色门楼、红字、半圆采光窗、下弧形雨篷、两组门、低台阶、成对小高窗与左侧玻璃楼梯间。入口砖路两侧有树和种植带。 |
| 2025 年 5 月 10 日 14:56，[朝北立面的斜俯视](https://map.jlu.edu.cn/sj/qwn/tiles/node2/cf_1/l_4/c_7/tile_7.jpg)与[相邻切面](https://map.jlu.edu.cn/sj/qwn/tiles/node2/cf_1/l_4/c_8/tile_7.jpg) | 校对两楼高差、日新楼西立面的彩色竖板、采光拱和莘子园的东侧大厅、西侧围院。 |

[校医院 2026 年 11 月 6 日的报道](https://xyy.jlu.edu.cn/info/1145/6172.htm)还包含日新楼前活动照片，拍摄方向主要朝树带和步道，可交叉核对路缘和绿化。能清晰辨认完整北立面的最新成组资料是上述 2025 年校方全景。[2.3 留存的照片出处](rixin23.md)用于比对历年屏幕、入口和楼名字形。

## 从屋顶校对体量

- [校图的日新楼一角](https://map.jlu.edu.cn/mapdata/m/4/41_165.jpg)与[莘子园所在街区](https://map.jlu.edu.cn/mapdata/m/4/40_165.jpg)来自 4 级斜视图。局部拼图取列 39–44、行 163–167，按建模仓库的 `source/geo.py` 换算墙脚和道路交点。较高屋顶存在明显的透视偏移。
- [Esri World Imagery 俯视图](https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/export?bbox=13944590.519,5437289.915,13945110.291,5437730.192&bboxSR=3857&size=1275,1080&imageSR=3857&format=jpg&f=image)覆盖运动场南部、日新楼、莘子园与南苑北部。在该纬度，导出图地面采样约 0.294 米/像素。两栋主楼的屋顶中心相距约 100 米。日新楼是长边近南北的矩形，采光拱偏南，北面中部凹进。莘子园东西向更宽，天井在西半侧。图像只作比对，未作为游戏纹理或随仓库分发。
- [共用建模脚本](https://github.com/ZhangKX5522/JLU-Campus-Blender/blob/ca924b631b4cb56b46089a0a363e1db7aa5bf0a2/source/rixin24.py)把日新楼主要体块设为 59.6 × 82.2 米，北部再伸出石材翼墙和玻璃裙房。莘子园外围约 73.5 × 66 米。两楼按现有游戏米制坐标接入路网。北门局部坐标分别为日新楼 (0, −41.1) 和餐厅 (0, −35)。模型的局部正 X 指向西，负 Y 指向北。Godot 地表平面的两个坐标对应 Blender 的 X、−Y。

这些尺寸是斜视图、俯视图和实拍合用后的外观估计，仍有米级误差。南面和楼间深处的立面分格、侧门细节、顶层设备、建筑净高以及灯具和球墩的数量与间距均未取得测绘图。主屏使用历年照片中可辨认的校名、楼名与色条，店招摘取 2025 年北门照片可见的文字。商业租户、临时广告和停放车辆会变化。工程没有制作楼内空间。

## 可复核的游戏行为

[游戏导出程序](../tools/extract.py)和 Blender 使用同一份几何。旧楼的屋面压盖已经从公共屋面网格中清除。四面门框、门把手及阶前金属收口另由[门廊工具](../tools/facade/forge.py)生成，重建时与主体同步更新 `game/facade/rixin.res`。从游戏仓根目录运行以下命令可以复核现有发布数据。

```sh
godot --headless --path game -s "$PWD/tools/check_rixin23.gd" -- --check
godot --headless --path game -s "$PWD/tools/actor/check21.gd" -- --check
```

[入口回归检查](../tools/check_rixin23.gd)保留了原命令名。它检查北楼名、折肋、横屏、餐厅字牌和南侧旧字的残留情况，用玩家胶囊检查 20 个球墩、18 个通行空隙和 4 根灯柱。日新楼的北门有一个低门槛，三处次门各两级，餐厅门前有三级。共检测 41 个落点，并实际行走至门前、与门碰撞、再下台阶。地图传送点设在求实路对面的人行道，镜头朝日新楼北门。[巡游检查](../tools/actor/check21.gd)另核对骑车和步行轨迹的路面、净空与高差。

## 求实路对面与翔远餐厅之间

[2025 年 5 月 9 日 17:03 的银行正面](https://map.jlu.edu.cn/sj/qwn/tiles/node291/cf_2/l_0/c_0/tile_0.jpg)显示双语字牌、深色竖窗、浅色洞口和右侧室外楼梯。[同一机位的对向画面](https://map.jlu.edu.cn/sj/qwn/tiles/node291/cf_0/l_0/c_0/tile_0.jpg)里可直接读到“翔远餐厅”。两门之间为方砖步道和狭长种植池。[向东转身](https://map.jlu.edu.cn/sj/qwn/tiles/node291/cf_1/l_0/c_0/tile_0.jpg)能看清院内车位和东侧附楼的红色面板、窄横窗、檐板与雨水管。[路口向北看](https://map.jlu.edu.cn/sj/qwn/tiles/node292/cf_0/l_0/c_0/tile_0.jpg)还可见银行靠运动场的一侧有木色竖向格栅和红色收口。

[校图](https://map.jlu.edu.cn/mapdata/m/4/44_165.jpg)用来核对两处平面轮廓、院内空地以及红楼朝文苑路的圆角。外墙路口有树木遮挡，侧脸开间、楼梯尺寸和停车线间距按照片估计。附楼用途未经确认，未自行添加楼名。楼梯用于表现外观，未开放二层入口和室内。院内没有固定添加当日停放的车辆。

[银行与附楼脚本](https://github.com/ZhangKX5522/JLU-Campus-Blender/blob/ca924b631b4cb56b46089a0a363e1db7aa5bf0a2/source/bank24.py)从原合并网格中单独移除占位楼，并清除旧屋面上的收边，保留文苑九公寓。院内铺地北端衔接翔远餐厅前场。对照路网的柏油面多边形，新增主铺地与柏油面无交叠。
