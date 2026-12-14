# 2.5　求实路东段与北侧花园

从吕振羽楼和法学楼之间向东过街，可以沿求实路继续向东，直到五月花广场西南侧的路口。林荫花园在车道北边，两者各有一条东西走向的通路。

## 定位依据

- [吉林大学地图](https://map.jlu.edu.cn/)的四级图幅可以逐段跟踪[法学楼北侧路口](https://map.jlu.edu.cn/mapdata/m/4/48_167.jpg)、[林下车行道和两侧红砖步道](https://map.jlu.edu.cn/mapdata/m/4/49_167.jpg)、[园内南北向小径](https://map.jlu.edu.cn/mapdata/m/4/50_167.jpg)、[求实路标注及北侧圆形花坛](https://map.jlu.edu.cn/mapdata/m/4/51_167.jpg)、[东端过街口](https://map.jlu.edu.cn/mapdata/m/4/52_168.jpg)和[五月花广场西端的步行区](https://map.jlu.edu.cn/mapdata/m/4/53_167.jpg)。
- [前卫南区全景](https://map.jlu.edu.cn/sj/qwn/index.html)的第 243 号机位拍摄于 [2025 年 5 月 10 日 11 时 15 分](https://map.jlu.edu.cn/sj/qwn/pano.xml)。[朝东](https://map.jlu.edu.cn/sj/qwn/tiles/node243/cf_1/l_0/c_0/tile_0.jpg)可见过街线和直行的林荫车道。[朝南](https://map.jlu.edu.cn/sj/qwn/tiles/node243/cf_2/l_0/c_0/tile_0.jpg)与[朝西](https://map.jlu.edu.cn/sj/qwn/tiles/node243/cf_3/l_0/c_0/tile_0.jpg)分别核对法学楼、吕振羽楼和路口的相对位置。
- [卫星影像](https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/export?bbox=13945335,5437550,13945865,5437970&bboxSR=3857&size=1450,1150&imageSR=3857&format=jpg&f=image)中可见花园西侧红砖十字步道、浅灰色圆形花坛前场及五月花广场西端的圆形铺装。前场南侧车道被成排树冠遮住，走向以校图和两端路口共同确定。

## 模型处理

坐标采用建模平面米制，X 朝西、Y 朝南。求实路从 (−677, 916) 经 (−772, 934.2) 接到 (−870, 953)，补齐约 197 米。路宽延续西段的 8.1 米。道路生成器统一处理两侧人行道、路缘和路灯。原有穿过五月花广场西端的南北向沥青路已移除。花园西端保留红砖步道，向东绕过圆形花坛后汇入既有石材广场。[校方通知](https://zcgl.jlu.edu.cn/info/1067/5881.htm)提示地图存在位置偏差，路宽、花坛尺寸和树下铺装边界均为按图估计。

在游戏仓根目录运行 `godot --headless --path game --script "$PWD/tools/check_garden25.gd"` 可复查路面分类、步行与骑行双向通行，并检查北侧花园绕行花坛后能否接入广场。
