# 参考资料与重建边界

游戏版见[2.0 实拍核对与十轮检查](review20.md)和[中心校区实景对照](landmarks.md)。下文记录原始校园航拍工程的资料。

## 范围和坐标

主校区的地面关系参照[吉林大学虚拟校园平台](https://map.jlu.edu.cn/)前卫南区多级示意地图，用[吉林大学新闻中心公开的卫星图](https://news.jlu.edu.cn/info/1306/56652.htm)复核整体朝向。以西北门为局部坐标原点，Z 向上，1 Blender 单位对应约 1 米。西区基础控制点见 assets/layout.json，补充地区使用 source/geo.py 的同一坐标换算。东侧沿五月花广场到东门的轴线另建局部坐标，便于调整沿线设施。

学校在[虚拟校园上线说明](https://zcgl.jlu.edu.cn/info/1067/5881.htm)中提示地图可能存在偏差。图中斜视屋顶与地面有位移，建模按墙脚、路缘、建筑照片及可识别楼层估算。没有同期现场测量、无人机点云或全套施工图，不能保证每栋楼、每扇窗、道路宽度或植物位置逐项吻合。校外未建连续城市，室内与地下空间未制作。院落、附属楼、机房、雕刻、标识和远处设施作了不同程度的简化。摄影机为艺术设计的虚拟航线，部分高空段速度较快。

## 从西北门到清湖

- [学校校名石报道](https://news.jlu.edu.cn/info/1306/43167.htm)、[学校标识](https://www.jlu.edu.cn/xxgk/xxbs.htm)和[西北门参考](https://bsh.jlu.edu.cn/_m/images/banner.png)用于校门、题字与石体尺寸。校名题字和校方照片权益归相关权利人。
- [鼎新楼正面](https://news.jlu.edu.cn/__local/B/E9/9E/976BFEEF58AC59FF9640A27A875_6EA4867B_1B5D0.jpg)、[敬信楼入口](https://news.jlu.edu.cn/__local/F/E6/91/72FAEDDD8D464371BC9D81F538D_1E23CFAB_218D2.jpg)、[后勤修缮记录](https://hqc.jlu.edu.cn/info/1066/5000.htm)及[校运动会照片](https://news.jlu.edu.cn/info/1306/59386.htm)用于屋顶、入口、跑道和清湖周围关系。
- [宋治平体育馆与南苑资料](gym-reference.md)说明长立面、悬挑、屋面天窗、沿水台阶以及各组宿舍的依据和取舍。国旗采用沿布幅控制弧长的褶皱形变，固定旗杆边，48 个风相位，每 120 帧循环。织纹、缝边、透光和星形图案随布面变化。动画采用预制形变，无需物理布料缓存。

## 东部门户与教学楼群

- [日新楼、两座图书馆、逸夫教学楼及唐敖庆楼群](east.md)和[南侧六栋及东北部生活区](southeast.md)各有建筑依据。原行政楼的名称取自[校方命名资料](https://xcb.jlu.edu.cn/info/1009/1074.htm)，工程中写作“吕振羽楼”。
- [校新闻网五月花广场资料](https://news.jlu.edu.cn/info/1037/11815.htm)、[开学迎新照片](https://news.jlu.edu.cn/info/1021/43093.htm)、[前卫南区鸟瞰](https://news.jlu.edu.cn/info/1167/29465.htm)、[南校门位置说明](https://news.jlu.edu.cn/info/1306/52059.htm)和[校园景物介绍](https://www.sohu.com/a/37033226_127466)辅助校内轴线和环境细节。东门门墙、广场铺装、花坛、石柱及纪念碑依地图和照片估形，浮雕以简化凹凸纹样表现。
- 喷泉的三组抛物线水柱与水滴根据表演性节奏变化。水面采用两层真实网格位移、三种尺度的动画法线、折射率 1.333 和 Cycles 环境反射。浅水底色近似浑浊水体的散射。喷泉启用状态和水位均为夏季情景设定。

## 天空和材质

按 [Poly Haven 授权说明](https://polyhaven.com/license)，以下摄影环境与纹理为 CC0。天空为真实摄影素材，未在校园现场采集。晚霞方向按场景的西北偏西设置，太阳约高出地平线 10°，与全景高亮处对齐。气象、树种组合及植栽密度为美术设计。

| 资源 | 作者 | 用途 |
|---|---|---|
| [Evening Road 01 Pure Sky](https://polyhaven.com/a/evening_road_01_puresky) | Sergej Majboroda、Jarod Guest | 8192 × 4096 HDR 天空与反射 |
| [Leafy Grass](https://polyhaven.com/a/leafy_grass) | Charlotte Baglioni | 草地的颜色与凹凸 |
| [Concrete Pavement 02](https://polyhaven.com/a/concrete_pavement_02) | Charlotte Baglioni | 石质步道与广场 |
| [Aerial Asphalt 01](https://polyhaven.com/a/aerial_asphalt_01) | Rob Tuytel | 车行道 |
| [Bark Brown 02](https://polyhaven.com/a/bark_brown_02) | Rob Tuytel | 主干和树皮 |
| [Brick Wall 001](https://polyhaven.com/a/brick_wall_001) | Dimitrios Savva、Rob Tuytel | 砖墙色差与接缝 |

钢琴、环境声音效及署名要求见[配乐说明](Score.md)。校内人群和车辆为程序化配景。

## 检查方法与限制

动画按 24 fps 采样三次样条，以四元数记录摄影机旋转，时间线标记指向典型位置。建模阶段按地面中心、建筑包围盒与 BVH 表面交点、部分道路及运动场范围筛除不合适的树位。对摄影机逐帧检查选定静态网格的表面距离，排除旗帜、人物等动画体。地标另在指定帧做视线抽查，每个目标周围取 15 条射线，记录第一个命中的对象分组。感光面坐标左下为 (0, 0)，右上为 (1, 1)。交点数据用于确认地标进入视野，并不表示整个立面都无遮挡。工程未做本地画面渲染和实拍对照审片。
