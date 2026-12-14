# 2.4　校园道路、建筑和地表复核

配套建模提交为 [ca924b6](https://github.com/ZhangKX5522/JLU-Campus-Blender/tree/ca924b631b4cb56b46089a0a363e1db7aa5bf0a2)。

## 能确定的范围

在[校方地图](https://map.jlu.edu.cn/)中按路口、建筑墙脚、运动场弯道和花坛边缘定位，结合[前卫南区街景](https://map.jlu.edu.cn/sj/qwn/index.html)、校方实拍和卫星影像复查朝向、相邻关系、道路形状及铺装。校方的[试运行通知](https://zcgl.jlu.edu.cn/info/1067/5881.htm)提示地图可能有位置偏差和数据缺失。校图为斜视图，楼顶的水平投影会错开地基。

运动场、日新楼、体育馆和吕振羽楼附近的 [Esri World Imagery 影像元数据](https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/identify?geometry=13945282,5437788&geometryType=esriGeometryPoint&sr=3857&layers=all&tolerance=2&mapExtent=13944682,5437333,13945600,5437883&imageDisplay=2100,1260,96&returnGeometry=false&f=pjson)给出 Vantor Vivid Advanced，成像日期 2025-10-26，分辨率 0.34 米，标称定位精度 8.47 米。街景时间采用[校方全景文件](https://map.jlu.edu.cn/sj/qwn/pano.xml)。不同日期间若有整修，优先采用能确认的新状态。按项目维护者的现场反馈保留本年度整修后的湖畔餐厅。

## 分区对照

| 片区 | 主要依据与本次处理 |
| --- | --- |
| 日新楼至法学楼 | [日新、莘子园、银行](rixin24.md)和[吕振羽楼](lv24.md)记录图源与尺寸推断。消除原来求实路相隔约 31 米的断点，沿体育馆北门和法学楼北侧接到东边路口。日新楼北侧和两翼连续铺地，西侧与莘子园之间留出通道。 |
| 运动场、体育馆与文苑 | [场地多机位记录](stadium24.md)、[体育馆北门](https://map.jlu.edu.cn/sj/qwn/tiles/node287/cf_0/l_0/c_0/tile_0.jpg)、[体育馆俯视](https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/export?bbox=13944865.692,5437308.26,13945403.809,5437699.617&bboxSR=3857&size=1320,960&imageSR=3857&format=jpg&f=image)。移除东侧林带内旧车道，恢复餐厅与文苑公寓之间的南北路，调整九栋宿舍的落位、门牌和前场。 |
| 鼎新、西环、李四光、北苑 | [西北片影像](https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/export?bbox=13943459.251,5437693.502,13944621.094,5438769.736&bboxSR=3857&size=1235,1144&imageSR=3857&format=jpg&f=image)。修正西环、鼎新东侧、广场南北道路和北苑支路，北苑坡面随路心修正，鼎新南门保留台阶退让空间。 |
| 北门、逸夫、外语楼及教学区 | [中北片影像](https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/export?bbox=13944608.864,5437693.502,13945770.707,5438769.736&bboxSR=3857&size=1235,1144&imageSR=3857&format=jpg&f=image)。斜向路接入北门原有门岗车道，避免重复铺路。创新路向北回到逸夫南侧，缩短原广场与接路石带，保留草地。 |
| 清湖、敬信、湖畔及南苑 | [西南片影像](https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/export?bbox=13943459.251,5436629.499,13944621.094,5437705.732&bboxSR=3857&size=1235,1144&imageSR=3857&format=jpg&f=image)。调整南苑宿舍组团之间的支路和东缘接路，复核湖畔餐厅、清湖水岸、桥头、敬信周边楼体。 |
| 图书馆、体育馆南侧与南门 | [中南片影像](https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/export?bbox=13944608.864,5436629.499,13945770.707,5437705.732&bboxSR=3857&size=1235,1144&imageSR=3857&format=jpg&f=image)。调整体育馆南侧转折点与图书馆西侧道路，保留南门门岗和现有进出关系。 |
| 五月花广场、唐敖庆楼、东门与晏湖 | [东北片](https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/export?bbox=13945758.477,5437693.502,13946920.32,5438769.736&bboxSR=3857&size=1235,1144&imageSR=3857&format=jpg&f=image)和[东南片](https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/export?bbox=13945758.477,5436629.499,13946920.32,5437705.732&bboxSR=3857&size=1235,1144&imageSR=3857&format=jpg&f=image)。复核两侧道路、环形转弯、入口和楼群间隙，保留既有门区环路和湖岸。 |

## 逐路与网格记录

- [64 条道路](audit24/roads.csv)沿真实烘焙曲线按 1 米间隔取样。序号是生成器内部索引，表中的路段名沿用工程名称。38 条重设了控制点或连接关系。共 19,926 个中线点，19,754 点能在校图读取到非空、非近白的像素。两侧取样带在车道边沿外 3 米。
- [230 个百米方格](audit24/cells.csv)覆盖模型内含建筑、道路、水面或硬地的区域。坐标采用建模米，X 向西、Y 向南。与 2.3 的 8e665d4 对照，楼盖掩膜差异限于运动场和求实路周边 18 格，其他区域楼盖、湖畔餐厅轮廓及水体边界保持一致。地表栅格步长 0.5 米，面积增减只反映游戏中的分类变化。
- 206 张三级图幅用来筛查植被和道路。地图植被色可含树冠，灰色带可含阴影、屋面。地面草地和硬地需结合实拍判读。绿化遮挡、建筑后侧及院内小径缺少足够的多机位资料。表中未将这些像素直接当作地表实测，也无法据此证明全校基层材质逐块完全一致。
- [控制点](../tools/streets24.py)与[地面生成](../tools/align_ground24.py)在游戏和 Blender 重建时共用。校图坐标经建模仓 `source/geo.py` 的变换落地。复核可在游戏根目录运行 `python3 tools/audit24.py 本地三级图幅目录`，目录中图幅以列号、下划线、行号命名，例如 [21_82.jpg](https://map.jlu.edu.cn/mapdata/m/3/21_82.jpg)。底图、卫星影像和校方照片不随游戏发行。

## 实机回归

| 项目 | 结果 |
| --- | --- |
| 车道覆盖 | 19,894.9 米，每 0.25 米横向取 17 点，共 1,353,404 点，未命中楼盖、水面或草地 |
| 角色通行 | 86,195 次道路检查与 78,644 段双侧人行道检查，未发现阻断 |
| 求实路 | 同一角色连续步行、骑行东西双向各约 486 米，另查 1,948 处沥青覆盖 |
| 运动场 | 423 项检查，8,289 个移动帧，47 处坐席均可坐下、起身 |
| 宿舍及建筑 | 22 栋公寓入口实走，日新楼与莘子园 41 个落点、吕振羽楼 170 个采样点通过 |
| 巡游与交互 | 146 条独立路线，34,484 次净空采样，263 个停车与座位交互点均可达 |
| 玩法 | 20 张地标页、4 个限定章、信件解谜、终章和进度重载通过 |
