# 1.8 敬信楼与王湘浩楼入口

## 清湖南岸的敬信楼

从清湖一侧看向敬信楼，[吉林大学新闻中心的秋景实拍](https://news.jlu.edu.cn/__local/F/E6/91/72FAEDDD8D464371BC9D81F538D_1E23CFAB_218D2.jpg)可以辨认出靠红砖弧厅的金字主门、右侧抬升的斜墙和后面的楼梯塔。[吉林大学经济学院新生指南](https://jjxy.jlu.edu.cn/jingyuan/info/1091/8201.htm)中还有一张[朝向教育中心的照片](https://jjxy.jlu.edu.cn/__local/5/BD/DE/78B4E2051C3251D00A7D7495AB8_9519304E_160B3A.png)。以照片里共同出现的楼梯塔、窗列和檐线为参照，能找到旧版斜墙右侧空缺的第二组门厅。

本轮沿原斜墙继续建造下降的弧形檐口。教育中心入口退到石材外墙之内，左侧有上下两组深色玻璃窗，门扇上方是镶红石的窄雨篷，右侧用浅色石板嵌入两行金属字。中文沿用马善政字体，EMBA 四个拉丁字母用直段及圆弧单独制作。原主入口和新配门分别有独立的楼梯与平台。

侧翼按[后勤处修缮记录](https://hqc.jlu.edu.cn/info/1066/5121.htm)和[改造后照片](https://hqc.jlu.edu.cn/__local/3/BF/A5/F37288B68AAFE1C6525D0BEA69A_0CE810E3_DE4DD.png)核对浅色首层、红砖中层及空调外机。建筑和清湖之间的位置参见校方地图的[西侧教学翼](https://map.jlu.edu.cn/mapdata/m/4/32_163.jpg)与[圆厅](https://map.jlu.edu.cn/mapdata/m/4/33_163.jpg)。各年份的照片在墙面配色上有区别，主体采用修缮后配色，门厅保留照片所示的牌匾与分格。

## 南门内的王湘浩楼

[安同开源社区 2024 年会议指南](https://wiki.aosc.io/zh/community/aoscc/2024-guide/)和[会场指引图](https://wiki.aosc.io/zh/community/aoscc/2024-map-small.jpg)把来自校园南门的访客引向计算机楼东门，门内左手边是报告厅。[全国大学生物联网设计竞赛东北分赛区通知](https://iot.sjtu.edu.cn/ueditor/net/upload/file/20250811/6389051576941368764887459.pdf)也指定从该楼东门报到。[学校后勤处](https://hqc.jlu.edu.cn/info/1067/4760.htm)记载了楼东停车场。校图的[中央实验楼](https://map.jlu.edu.cn/mapdata/m/4/48_170.jpg)、[报告厅和前庭](https://map.jlu.edu.cn/mapdata/m/4/49_170.jpg)、[南侧边界](https://map.jlu.edu.cn/mapdata/m/4/49_171.jpg)共同用于定位入口。

原图中的实验楼中段面对停车场，前方两翼是较矮的报告厅。沿这条轴线修复原先铺满草地的入口，增设石材踏面、铝制栏杆、门廊灯、玻璃门、六扇拉手和通至道路人行面的分色铺装。保留朝向匡亚明楼的原门。[校方实拍](https://news.jlu.edu.cn/__local/8/68/FA/88B08ED083E81A02FBAA35214CA_7BF7CA4B_8AFD4.png)和[重点实验室门厅照片](https://scke.jlu.edu.cn/__local/E/23/73/4521A2EAFF69C735B6F13EC1484_28AA1B23_12FFB7.jpg)可用于辨认整栋楼的浅砂岩、竖向窗组及遮阳构件，照片正对的是西侧门厅。缺少可直接量取东侧门脸尺寸的近照，东门雨篷、字牌、门扇、踏步及铺装按相邻开间和同栋楼的材料估算，两座楼均未制作室内空间。

## 通行复核

[模型](../tools/align_portals18.py)将踏面和门框分开导出。角色根据与画面一致的踏面查询高度。楼梯竖直封边不拦截行走，玻璃门、侧墙和栏杆仍参与碰撞。从游戏仓库根目录执行以下命令，用角色分别经过两组入口的中线及左右各两条偏移路线。测试包含上阶、继续前行至门、下阶和跑步折返。

```sh
godot --headless --path game -s "$PWD/tools/check_portals.gd" -- --check
```

照片、区位图和校图仅供参照。模型中的具体弧率、进深、标牌尺寸与安装高度均为估算。
