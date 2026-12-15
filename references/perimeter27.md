# 2.7　校界、出入口与对街轮廓

## 放样依据

沿用项目米制坐标，Blender 的 X 正向指向游戏地图左侧，Y 正向指向下方，导入 Godot 后平面为 `(x, -y)`。先用[吉林大学虚拟校园前卫南区地图](https://map.jlu.edu.cn/)的路口、门房及建筑落地位置定位，再用 [Esri World Imagery 卫星影像](https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/export?bbox=13942847.755,5434978.459,13947495.126,5439381.232&bboxSR=3857&size=3800,3600&imageSR=3857&format=jpg&f=image)核对校外道路延伸方向、街廓和街道两侧的开敞空间。底图及实拍仅用于对照，没有打进游戏。

| 区域 | 可复核依据 | 建模处理 |
| --- | --- | --- |
| 硅谷大街、飞跃路 | 校图三级图块[西北角](https://map.jlu.edu.cn/mapdata/m/3/15_75.jpg)、[西北门](https://map.jlu.edu.cn/mapdata/m/3/19_76.jpg)、[体育馆西侧](https://map.jlu.edu.cn/mapdata/m/3/15_80.jpg)、[南苑西侧](https://map.jlu.edu.cn/mapdata/m/3/14_82.jpg) | 延续原有两条宽路及西北门两侧铁栏。保留西环路、北苑车道和两个西侧出入口。在飞跃路绿带外放少量住宅，保留对街公园方向的开敞视野。 |
| 北苑东侧、修正路 | [北门和致远街路口](https://map.jlu.edu.cn/mapdata/m/3/26_81.jpg)、[北门实拍资料](north.md)、[校方出行路线](https://www.jlu.edu.cn/xxgk/xydy/cclx.htm) | 保留原北门两侧门房、斜接道路和现有居住区，沿体育区北沿接续围墙，在支路及门岗处断开。 |
| 逸夫、东门、前进大街 | [修正路东端](https://map.jlu.edu.cn/mapdata/m/3/33_85.jpg)、[东门](https://map.jlu.edu.cn/mapdata/m/3/30_86.jpg)、[校方地理位置](https://www.jlu.edu.cn/xxgk/xydy/dlwz.htm) | 接通修正路与前进大街，延用原东门前场、弧形石屏和校名石。沿对侧补人行道，取影像中临街的平行长楼和后排住宅作为近景轮廓。 |
| 南环路与星河街 | [南门校图](https://map.jlu.edu.cn/mapdata/m/3/24_86.jpg)、[东南角](https://map.jlu.edu.cn/mapdata/m/3/27_87.jpg)、[校保卫处南门开通通知](https://bwc.jlu.edu.cn/info/1043/1704.htm)、[校方南校门报道](https://www.jlu.edu.cn/info/1339/48565.htm) | 由现有南门向外衔接星河街，延伸至蔚山路。用火炬路一带的既有院落校正外围路口，在附楼南侧收回原草皮边缘，避开新铺的车道。 |

[校方全景](https://map.jlu.edu.cn/sj/qwn/index.html)中，2025 年 5 月 10 日拍摄的[石柱和深色栏杆近景](https://map.jlu.edu.cn/sj/qwn/tiles/node336/cf_2/l_0/c_0/tile_0.jpg)与[沿树列方向的侧面](https://map.jlu.edu.cn/sj/qwn/tiles/node336/cf_3/l_0/c_0/tile_0.jpg)可见浅色方柱、压顶、深色基座与透空栏杆。新墙沿用这组特征。原西北门与东门已有围栏的地方保留旧构件，新增约 4.82 公里墙基，转角和坡面分别分段，两侧可见的铁条采用交叉薄面，墙基承担碰撞。

[校方平台说明](https://zcgl.jlu.edu.cn/info/1067/5881.htm)提示校图可能有偏差。校图采用斜视绘制，影像与游戏平面之间存在局部配准误差。校外转弯半径、车道宽度、墙柱间距、窗口数量与楼高均为外观估计。28 个周边体量只覆盖邻近街区的一部分。最南侧的远景道路延伸到角色活动边界之外。门口的通行宽度按游戏保留，不能据此判断现实校门开放状态。

## 烘焙与检查

[外围工具](../tools/perimeter27.py)在路网生成后、人行道裁剪前执行。道路并集包含已生成的校内车道和原有三条主干道的实际顶点。外围人行道和窄路缘用同一个并集做差集，交叉口不留横穿车道的高路缘。外部 Python 环境与 `paving17.py` 共用 Shapely 2.1。贴坡处理与游戏共用 `terrace.py`。

烘焙后在游戏仓库根目录执行以下检查。

```sh
python3 tools/check_perimeter27.py
godot --headless --path game --script "$PWD/tools/check_perimeter27.gd" -- --check
```

[平面检查](../tools/check_perimeter27.py)对 16 组延伸道路按约 25 厘米纵向间距布点，每个截面含 17 条采样线，避开半米栅格最容易混叠的路缘。另查 13 组新增墙基底面、占位体量之间及其与新道路的重叠。[实机检查](../tools/check_perimeter27.gd)沿实际开口检查地表类别、地面高差和玩家胶囊，绕开北门中央路柱与东门校名石，另从两侧测试 8 处围栏的阻挡效果。
