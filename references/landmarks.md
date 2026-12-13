# 中心校区实景对照

本轮修正用于 Godot 的夏日校园场景。以[前卫南区校园图](https://map.jlu.edu.cn/)核对地块与道路，用地面实拍辨认入口、檐口、窗列、题字与铺地。在同一地点有不同年代的照片时，优先采用能够确认地点的较新外观。照片只用来比对，未打入游戏。下述尺寸是建模值，缺少实测图纸的立面、背面与院落按比例估计。

## 清湖

- **北清湖**。沿现有湖岸构造闭合木栈道。曲线、横向铺板、支承间距和低矮木栏参考[吉林大学后勤处的木栈道工程记录和施工照片](https://hqc.jlu.edu.cn/info/1106/4529.htm)。该记录涉及多个场地，不能从工程总长度推出单个湖的环线长度。按在校使用者提供的现场说明，仅北湖做环形木栈道。游戏内中心线约 273 米，面宽 2.16 米，两侧栏杆中心相距约 1.93 米。水线旁疏密相间的莎草和浅滩小石按岸线程序化布置。七处接驳口依现有地形和路网布置，数量及确切位置未实测。
- **南清湖**。依据[校方秋景照片](https://news.jlu.edu.cn/__local/B/FF/D9/C216D829ECCAAC55D59A97DAF60_4D8C12A5_269D3.jpg)和[夏日湖岸照片](https://jxjlwwsz.cnjiwang.com/wwsz/202408/W020240803546629560008.jpg)保留石岸、柳树、芦苇及开阔水面。南湖不用环湖木栈道。以原场景中的红色步道、浅色石铺地为基础，按水岸重新放线。原来脱离水面的长椅木平台改成铺石休憩区，保留三张长椅。
- **两湖之间**。依据现场说明、[校园图](https://map.jlu.edu.cn/mapdata/m/4/30_158.jpg)、[校方清湖照片](https://www.jlu.edu.cn/info/1111/31858.htm)与[不同角度的岸边影像](https://commons.wikimedia.org/wiki/Category:Qing_Lake)，原平台位置改成横跨两岸的微拱木桥，保留六角膜亭。北湖出水经桥后窄渠及跌水流向南湖。桥面约 20 米长、4 米宽，水位差约 0.82 米。桥栏、落差和溅水形态按画面估计，未取得跌水正面近照。
- [建模脚本](../tools/align_qing.py)输出两条中心线供地表及通行检查使用。[木材着色器](../game/world/pier.gdshader)按沿线坐标生成板缝、木纹及钉头。靠近路面的树木、灌草在[离线植被调整](../tools/grounds.gd)中处理。

## 湖畔餐厅与中心体育馆

- **湖畔餐厅**。以[艺术学院的餐厅位置说明](https://art.jlu.edu.cn/old/info/1010/7709.htm)及校园图确定地块。[旧照](https://5b0988e595225.cdn.sohucs.com/images/20190824/64ca083584d84ea598fd0953977a6bf3.jpeg)用于辨认建筑体量，[后勤处改造记录](https://hqc.jlu.edu.cn/info/1066/5924.htm)与[后勤服务集团 2026 年 10 月照片](https://hqserver.jlu.edu.cn/__local/F/AC/11/92909B35DAFD7F5CB581A93CFA5_1CCE1B34_29BA96.jpg)用于确定新入口。重建双侧红砖塔、顶端白色竖片、竖排金字、弧形玻璃、雨篷、转门和台阶。侧翼窗距及后场附房保留近似处理。
- **中心体育馆**。按[吉林大学新闻中心的正面照片](https://news.jlu.edu.cn/info/1166/29436.htm)与[俯瞰照片](https://news.jlu.edu.cn/info/1167/29473.m.htm)，从原有合并楼群中分离出主馆和附馆。主馆采用圆形体量、浅坡银色挑顶、环形高窗、两侧圆形楼梯间和对外大台阶。两翼使用圆角收头和外挑檐口。背面的办公用房按校园图与正面层高推算。此处与[清湖旁的宋治平体育馆](gym-reference.md)是两座建筑。
- 两处的[几何替换脚本](../tools/align_sports.py)只处理指定地块，其他楼体沿用原场景。

## 其他地点

| 实景依据 | 本轮主要变化 |
| --- | --- |
| [北门、外语楼](north.md) | 修正路接入口、斜顶石塔与两侧门房、折角门廊、三穹顶、通高拱窗 |
| [敬信楼、逸夫教学楼](teaching.md) | 入口红砖弧墙、折面、窗眉、庭院主入口与北翼配门 |
| [晨园、萃文教学楼](legacy.md) | 月洞门与漏窗、牡丹园、折翼立面、阶梯教室与方格广场 |
| [第三教学楼、麦克德尔米德实验室](east-check.md) | 架空通廊、双侧玻璃楼梯间、玻璃锥厅和斜撑 |
| [李四光楼](lisiguang.md) | 陶红墙面与浅色檐线、六组跨层窗、凹入门厅及金字，颜色待竣工照核实 |
| [东门与五月花广场](may.md) | 门墙、金属校名、碑柱、花坛与旱喷 |
| [餐厅](dining.md) | 基础园、鹏程、鸿鹄、翔远 |
| [运动区](routes.md) | 弯道、钢丝围网和林间木道 |
| [鼎新南广场](atlas.md) | 两处柳荫环凳与起伏草坪 |

## 重建和检查

Godot 项目已包含烘焙好的数据。常规游玩无需 Blender。重新生成时安装 Blender、Godot、zstd 及带 NumPy 和 Pillow 的 Python 3。环境变量 B、C、G 分别指向 Blender 可执行文件、含 JLU.blend 和 source 子目录的校园工程、Godot 可执行文件。执行以下命令时工作目录为游戏仓库根目录。

```sh
bash tools/bake.sh
"$G" --headless --path game --import
"$G" --headless --path game --script "$PWD/tools/check_lakes.gd"
"$G" --path game --windowed --resolution 768x768 --audio-driver Dummy --script "$PWD/tools/reflections.gd"
"$G" --headless --path game --import
"$G" --path game --windowed --resolution 1920x1080 --audio-driver Dummy --script "$PWD/tools/landmarks.gd" -- --measure
```

导出过程在内存中的 Blender 场景上操作，不会回写原航拍工程。地表检查读取 qa 下的路径，用游戏里的步行碰撞体检查北湖中心及左右四条平行轨迹、南湖步道中心线。机位脚本只检查场景，隐藏人物与界面。去掉 --measure 可缩短等待，追加 trail、southbank、hupandoor 等机位名可只检查这些地点。结果位于 qa/landmarks/after。对同一组机位在旧场景中使用 --before，并将旧图放在 qa/landmarks/before，运行 `python3 tools/landmark_review.py` 可生成本地对比页。
