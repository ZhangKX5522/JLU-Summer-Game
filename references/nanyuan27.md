# 南苑灰砖广场与九公寓北林

## 现场依据

- [南苑东侧校图](https://map.jlu.edu.cn/mapdata/m/3/19_83.jpg)与[南排图幅](https://map.jlu.edu.cn/mapdata/m/3/19_84.jpg)显示一、二公寓及三、四公寓之间的铺地与横向街巷相交。2.6 中贯穿两组楼的窄条来自旧模型的中央花径、两道金属条及成排树池。2.7 按在校使用者反馈改为两处狭长步行广场，主通道收至约 9.8 米，路口和中部稍宽。通道两侧设低花池与草带，每组穿过花池空隙布置两条约 2.56 米宽的横向小径，接到宿舍楼前。保留中间横街及南北两端的道路。三处衔接点降低人行道边缘，给步行者留出通道。
- [七至九公寓](https://map.jlu.edu.cn/mapdata/m/3/17_83.jpg)、[九公寓南侧](https://map.jlu.edu.cn/mapdata/m/3/16_83.jpg)、[清湖路一侧](https://map.jlu.edu.cn/mapdata/m/3/16_82.jpg)与[北侧树林及林中小径](https://map.jlu.edu.cn/mapdata/m/3/17_82.jpg)用于核对道路边界、绿地和路径分叉。九公寓沿折线楼体铺至周边步道，两处内院也铺灰砖，北侧保留林地。入口前用深一档的灰砖分格，随楼翼折转。
- [校方全景机位表](https://map.jlu.edu.cn/sj/qwn/pano.xml)记录以下照片拍于 2025 年 5 月 9 日。[楼间步行广场](https://map.jlu.edu.cn/sj/qwn/tiles/node311/cf_3/l_0/c_0/tile_0.jpg)可见深色分隔带、矮路缘与浅色砖面。[七、八公寓间](https://map.jlu.edu.cn/sj/qwn/tiles/node309/cf_0/l_0/c_0/tile_0.jpg)、[锯齿形楼角](https://map.jlu.edu.cn/sj/qwn/tiles/node315/cf_3/l_0/c_0/tile_0.jpg)和[六、九公寓之间](https://map.jlu.edu.cn/sj/qwn/tiles/node317/cf_2/l_0/c_0/tile_0.jpg)用于判断人行铺装与车道的关系。部分旧照为红色铺地。灰砖色调、楼间开敞程度及小树疏密按此次现场反馈调整。铺砖模数、树位、树高与分格间距是模型估计值。

## 实现与复查

[南苑平面](../tools/nanyuan27.py)按模型坐标绘制两处广场，每处广场两侧交错布置六个长花池，缘石约高 0.26 米。池内采用低矮绿植和淡红、乳白色花序，每处广场保留五株疏植小树。小树冠顶约 3.7 至 4.9 米。61 株树回到九公寓北侧，树干避开林中步道。共复用 71 个树木实例，三维模型和游戏共用位置数据。新砖带、树池边石与砖面由[同一份平面切分](../tools/paving26.py)生成，细窄压边做斜面。各公寓台阶前的小平台、内院旧步道和铺装连接段由[地面材质处理](../tools/align_walk17.py)统一换为灰色。

第九轮在游戏中复查。南苑步道共检查 9,791 个点，双向行走 101,628 帧，另核验 9 个门前落点和 4,015 个背景学生路线采样点，均已通过。

在游戏仓根目录执行以下局部检查。首项使用游戏中的树木、地表、碰撞和角色移动逻辑，检查十二处花池种植土与缘石、两广场各五条纵向通道、四条横向小径各三条通行线、三处横街、林中分岔和九公寓外围。第二项检查九栋宿舍的门、落点、台阶和背景学生路线。

```bash
G="${G:-/Applications/Godot.app/Contents/MacOS/Godot}"
"$G" --headless --path game --script "$PWD/tools/check_nanyuan27.gd"
"$G" --headless --path game --script "$PWD/tools/check_dorms.gd" -- --south-only
```
