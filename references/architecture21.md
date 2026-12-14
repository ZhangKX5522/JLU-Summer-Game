# 校园有声与光阴收藏家 · 实景近看

图书馆门前、湖边步道与宿舍车架等位置沿用原校图坐标。[Blender 主工程](https://github.com/ZhangKX5522/JLU-Campus-Blender/blob/8c30c1143b05029e25488702303421d916f10579/JLU.blend)的集合 19 与 [Godot 数据](../game/facade/architect21.jlu)共用 16 个网格、66,180 个三角形。[建模脚本](https://github.com/ZhangKX5522/JLU-Campus-Blender/blob/8c30c1143b05029e25488702303421d916f10579/source/facade21.py)和[逐项复核记录](https://github.com/ZhangKX5522/JLU-Campus-Blender/blob/8c30c1143b05029e25488702303421d916f10579/docs/Revision21.md)提供局部坐标、参考照片与估算范围。

## 实景依据与游览位置

| 位置 | 照片中可以核对的特征与游戏处理 |
| --- | --- |
| 中心图书馆 | [学校相册里的图书馆正门夜景](https://www.jlu.edu.cn/info/1111/33782.htm)、[修缮后的内厅玻璃隔断与顶灯](https://hqc.jlu.edu.cn/info/1066/5270.htm)、[东墙近景](https://commons.wikimedia.org/wiki/File:Jilin_University_Library.jpg)。沿北阶上行可见两跑踏步的石缝、四对玻璃门和拉手连接件。东面可见顶部三角撑、阳台分格和竖排馆名左侧的凹槽。 |
| 鼎新楼 | 依据[南侧门廊照片](https://hqserver.jlu.edu.cn/info/1021/11906.htm)与[北侧入口记录](https://hqc.jlu.edu.cn/info/1106/4531.htm)，沿原六柱门廊增设石板接缝、竖框和下部玻璃门。两边沿用原有坐标及 7.8 米台地。 |
| 敬信楼 | [后勤处改造后的翼楼](https://hqc.jlu.edu.cn/info/1066/5121.htm)可见浅墙深框窗、立面上的外机、托架和深色管线。[红砖弧厅实拍](https://news.jlu.edu.cn/__local/F/E6/91/72FAEDDD8D464371BC9D81F538D_1E23CFAB_218D2.jpg)用于校对砖带和挑檐。 |
| 清湖与晏湖 | [校方工程回顾](https://www.jlu.edu.cn/info/1111/31858.htm)明确清湖护岸为三层叠石。[两湖实拍](https://news.jlu.edu.cn/info/1306/53386.htm)可见晏湖的岸石与清湖浅水芦苇。沿真实网格边界布置近水带和草叶，晏湖保留较低的自然岸石。[栈道施工](https://hqc.jlu.edu.cn/info/1106/4529.htm)用于校对木板端头与低木栏，新增磨痕只落在北清湖。 |
| 南苑与北苑 | [南苑七公寓修缮记录](https://hqc.jlu.edu.cn/info/1106/4506.htm)可见蓝色窗帘和[草地旁的车架](https://hqc.jlu.edu.cn/__local/1/BD/4D/C0100A6FF2A700D487D42D493B0_9F814A22_420B1.png)，车架在原有铺地旁预留 13 个位置，部分车位接入游戏骑行系统。[北苑三、四公寓走访](https://adm.jlu.edu.cn/info/1434/29968.htm)用于核对居室横向窗扇，局部帘影颜色从已拍到的宿舍近似。根据[学校住宿说明](https://news.jlu.edu.cn/info/1080/34833.htm)及[北苑室内晾衣间记录](https://news.jlu.edu.cn/info/1306/54565.htm)，未在宿舍另加外挑阳台或室外晾衣。 |
| 五月花广场与东门 | [中轴水渠近景](https://news.jlu.edu.cn/__local/3/61/21/06C85B29A33ECDEABE09E104B31_36084DE5_16A16.jpg)可见水渠接缝和小型喷头，模型按原有六段水面补齐。沿[校歌碑台阶](https://news.jlu.edu.cn/__local/D/5C/7B/66156B53955D04701C3E95A7601_75B0CA98_12003.jpg)补齐花岗石竖缝和压边，按[东门俯瞰](https://news.jlu.edu.cn/__local/3/DA/CC/386011F3B322DCCA5E0BA94424C_F6F48C4D_1C1FD.jpg)将门墙分石延续至 16 个洞口。 |

照片与校图仅用于观察和比对。开间进深、灯头功率、设备和车位的数量与间距、驳岸单块石料及芦苇位置都按可见比例推算。中心馆顶灯色温、门厅内部纵深与柱距为近似，鼎新楼取相似的门厅光照，室内保持关闭。水渠喷头为静态金属构件，冬季无喷水。

## 渲染与复核

[加载脚本](../game/facade/architect21.gd)按地区保留索引和局部原点。镜头距离变化时沿用同一套网格，长焦拍摄不会触发该层模型替换。复用原有花岗石贴图、天空和校园反射图集。[着色器](../game/facade/architect21.gdshader)把相邻玻璃门放在同一坐标系下计算室内视差，分开处理近处方柱、后排隔断和天花灯。外景同时响应日照、雨湿、雪和风。门口灯具的坐标随模型导出。

从游戏仓库根目录执行导出与核验。Blender 5.3.1、Zstandard、Godot 4.7.2 均需可通过相应命令运行。游戏发行版只需预生成的数据。

```sh
blender -b --factory-startup --disable-autoexec ../JLU-Campus-Blender/JLU.blend --python-exit-code 1 -P tools/architect21.py
godot --headless --path game -s "$PWD/tools/check_architect21.gd"
```

本版模型 SHA-256 为 `31623b5464e62499fbced8486781f10f36df97b7767e1919053e7caffcc8b394`，导出文件为 `ef901a1cb8b67278b6b1a5b96d6288291363ab312491aca1b42198c9f5f3749e`。重新保存模型时，Blender 的文件摘要可能变化。

[自检](../tools/check_architect21.gd)覆盖网格边界、索引、28 块玻璃、3 个灯位及车架原点。实机复查时对照南苑七的自行车后轮位置，补齐原铺地悬空的侧面。中心馆在白天和夜间分别观察门面反射与厅内光线。其余近景核对敬信弧厅、东墙挑檐、清湖护岸与栈道。未对所有楼栋的每一扇窗做实测。
