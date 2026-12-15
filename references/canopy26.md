# 2.6　中心运动场及清湖行道树

## 实景依据

[吉林大学全景](https://map.jlu.edu.cn/sj/qwn/index.html)的[机位表](https://map.jlu.edu.cn/sj/qwn/pano.xml)标明下列街景摄于 2025 年 5 月 9 日至 10 日。树高、冠幅和倾斜幅度由相对比例估计，现场没有逐株测高数据。

- 明志路取北清湖与足球场以北一段，清湖路取两湖与足球场、篮球场之间的弯道。[后勤处木栈道工程记录](https://hqc.jlu.edu.cn/info/1106/4529.htm)描述了高大杨树和林中穿行的步道。[路口](https://map.jlu.edu.cn/sj/qwn/tiles/node275/cf_0/l_0/c_0/tile_0.jpg)与[球场侧视](https://map.jlu.edu.cn/sj/qwn/tiles/node276/cf_2/l_0/c_0/tile_0.jpg)可见树列之间的空隙。按实际位置选取旧路网内的「鼎新前三路」与「湖畔东路」局部折线。
- [图强路沿看台向南](https://map.jlu.edu.cn/sj/qwn/tiles/node276/cf_2/l_0/c_0/tile_0.jpg)可见树干下段涂白，冠层向路中聚拢。[场内向看台](https://map.jlu.edu.cn/sj/qwn/tiles/node278/cf_2/l_0/c_0/tile_0.jpg)可辨树冠高过顶棚。[场内向东](https://map.jlu.edu.cn/sj/qwn/tiles/node278/cf_0/l_0/c_0/tile_0.jpg)和[转角](https://map.jlu.edu.cn/sj/qwn/tiles/node278/cf_3/l_0/c_0/tile_0.jpg)可见前排较低的阔叶树和后排瘦高树列。东侧按离球场的远近分两层。
- [宋治平体育馆东侧](https://map.jlu.edu.cn/sj/qwn/tiles/node343/cf_3/l_0/c_0/tile_0.jpg)与[沿湖回望](https://map.jlu.edu.cn/sj/qwn/tiles/node344/cf_2/l_0/c_0/tile_0.jpg)可辨双排树、广场和窄步道。靠楼侧采用窄冠树，靠湖侧保留较宽的树荫，西岸铺地与树位共用一份树池中心表。

## 生成与检查

[行道树生成脚本](../tools/canopy26.gd)按路段与距中线的距离筛选植株，保留原有垂柳和花树。由新广场腾出的 55 个树位编号用于填补清湖路和图强路原有缺口。其余绿带内，根盘过近的树在同一段内就近调整，避开栈道、硬质路面和相邻树干。西岸两排直接使用[铺地脚本](../tools/paving26.py)输出的 42 个树池。

各树型分别按近景网格冠顶计算高度。每株的原始朝向和固定编号控制局部变化，沿道路的缓慢起伏形成相邻树群的高度差。三轴比例、位置和树型同步给 Blender 的树木实例。游戏另在现有树木实例数据中记录枝梢向光方向，根部保留原点，白灰按距地高度着色。近、中、远三层沿用同一组参数与原来的交叉淡化，不增加树木总数、单株物理节点或纹理。

在游戏仓根目录烘焙后运行局部校验。检查包含树干中心地类、地面高差、看台高度、树位编号与重复生成结果，以及五段道路镜头移动和变焦时的树冠显示层级。

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path game --script "$PWD/tools/check_canopy26.gd"
```
