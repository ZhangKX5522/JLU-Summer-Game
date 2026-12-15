# 南苑公寓入口与地图定位

2.6 按校园使用者提供的门向，以道路外侧为准。南苑七公寓朝南，一至六、八、九公寓朝北。楼体按原有校图角度放置，门扇沿各自立面开设。六公寓的折线红砖楼向北略偏东。

## 参考与取舍

- [校方校园地图](https://map.jlu.edu.cn/)用于判断四座三合院、南排连院、六公寓折线楼及七至九公寓的楼翼排列与巷道。门位取对应墙面中部的窗格。五公寓选南排连院东院的北面，使台阶与路缘之间留有平地。图上不能逐扇辨认门的位置，窗格选择及铺地宽度属于模型估计。
- [校方全景的七、八公寓间街道](https://map.jlu.edu.cn/sj/qwn/tiles/node309/cf_0/l_1/c_0/tile_0.jpg)可见两栋楼隔路相望，门前为红色铺地，外缘停放自行车。[七公寓修缮记录](https://hqc.jlu.edu.cn/info/1106/4506.htm)与[全景门厅近照](https://map.jlu.edu.cn/sj/qwn/tiles/node310/cf_2/l_3/c_2/tile_2.jpg)用于核对开间、台阶、低门厅和门楣字。六公寓的砂色腰线、砖红楼体与[修缮后实拍](https://hqc.jlu.edu.cn/info/1066/5000.htm)相符。六、九公寓外的铺地可对照[转盘路口](https://map.jlu.edu.cn/sj/qwn/tiles/node317/cf_1/l_0/c_0/tile_0.jpg)和[六公寓楼前](https://map.jlu.edu.cn/sj/qwn/tiles/node316/cf_1/l_0/c_0/tile_0.jpg)。
- 按[七、八公寓的转角外墙](https://map.jlu.edu.cn/sj/qwn/tiles/node309/cf_0/l_0/c_0/tile_0.jpg)、[九公寓方向的近景](https://map.jlu.edu.cn/sj/qwn/tiles/node315/cf_3/l_0/c_0/tile_0.jpg)区分深灰色首层与浅灰色楼层。对七至九公寓的整面外墙和折角分割赋材质，保留独立窗扇。分界高度 3.14 米沿用模型层高，勒脚按照片估为 0.44 米，板缝尺寸和石材类型为近似表现。

## 模型与检查

[入口几何](../tools/align_dorm18.py)复用模型仓原始楼翼和窗格算法，每栋保留一个有楼名的主入口。拆除紧贴外墙的旧灰板条带，避免其与新砖地在远处闪烁。重建墙面时填回先前的重复开口，同时移走旧门扇、台阶、灯和雨棚。入口采用原有三阶踏步和红砖平台，通向道路的铺地按路缘裁切。[道路生成](../tools/align_routes.py)沿路缘错开遮挡门楣的路灯。楼号和地图索引沿用原有顺序，[地图落点与朝向](../game/ui/atlas.gd)随新门调整，HUD 使用同一份位置。

[背景学生路线](../game/actor/routes.gd)中南苑对应 HOME 表的 61 至 69 项。人行回路随入口移到前院，保留原有每条路线的人数，避免转身时踏上草坪、车道或台阶。

在游戏仓根目录运行以下命令，只检查南苑九栋。校验门向、原位传送、HUD 识别、脚下材质与行走碰撞，并在每级踏步左中右采样，走到门口再返回。同时按 0.19 米以内的间距沿背景学生实际使用的回路和转弯圆弧采样，检查铺装、跨步高度和碰撞。

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path game \
  --script "$PWD/tools/check_dorms.gd" -- --south-only
```
