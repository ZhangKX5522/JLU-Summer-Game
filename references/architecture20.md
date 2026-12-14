# JLU Campus 2.0 窗墙和湖岸灯具

[Blender 工程](https://github.com/ZhangKX5522/JLU-Campus-Blender/blob/master/docs/Revision20.md)的集合 17 直接导出至 [architect20.jlu](../game/facade/architect20.jlu)。8 个局部批次一共 52,278 个三角形。实拍仅作造型参照，未作为贴图重分发。

- **鼎新楼**　[后勤处北面旗台照片](https://hqc.jlu.edu.cn/info/1106/4531.htm)与[后勤服务集团南广场实拍](https://hqserver.jlu.edu.cn/info/1021/11906.htm)均可辨认出中塔有七道上下贯通的窗带。原有中塔为六道。两面各加七开间窗墙，以退入的玻璃、石柱及转角砖墙覆盖旧芯体，保持原门廊、台阶、屋面与题字位置。新窗共享 [city.gdshader](../game/world/city.gdshader) 的反射、室内灯和百叶。依据[南面大图](https://hqserver.jlu.edu.cn/__local/3/98/DD/899322B51319A91CD55117E8773_ED93ACC1_62067.jpg)与[南阶斜视](https://hqserver.jlu.edu.cn/__local/7/7E/3D/DB77927CD0AA0245360AE80B2BE_129A1A82_7E9D2.jpg)细化两翼分格、挑檐、浅色柱帽及窗台滴水。保留北翼原有的中梃，细部尺寸和窗格比例按照片估算。
- **宋治平体育馆**　[校新闻中心](https://news.jlu.edu.cn/info/1021/48921.htm)的[馆名石方向实拍](https://news.jlu.edu.cn/__local/8/4F/4B/7B406D3C0E015F1269AEB233FD8_5E6F61FD_65E1B.jpg)可见窗扇下缘向外挑出。在既有短端面窗组上配上悬窗、压条和撑杆。根据一端照片估计另一端做法和打开角度，模型保持固定。
- **清湖、晏湖**　[吉林大学两湖改造记录](https://www.jlu.edu.cn/info/1111/31858.htm)明确说明清湖设置草坪灯、景观灯。[晏湖题石实拍](https://www.jlu.edu.cn/__local/F/A8/26/2A187DAE4C9F9BA3CB7478AC015_A03812F0_1D8C1.jpg?e=.jpg)可见弯臂吊灯、斜装太阳能板和暗色立杆。按现有岸线和草地退界布置 11 盏清湖草坪灯和 7 盏晏湖庭院灯。数量、间距、样式尺寸与夜间亮度都属估算，未查到灯位竣工图。灯座为小型装饰，不增加行走碰撞。灯罩中心随网格导出，供游戏调度夜间光源。

## 复查

无需重烘焙原有建筑、坡面和碰撞。安装 Blender 5.3.1 和 Zstandard 命令行程序后，可在游戏仓库根目录执行以下两步。第一步会重新生成游戏内的外景数据，第二步独立检查地形高度、七列窗带、UV、灯座落地及网格完整性。

```sh
blender -b --factory-startup --disable-autoexec ../JLU-Campus-Blender/JLU.blend --python-exit-code 1 -P tools/architect20.py
godot --headless --path game --script "$PWD/tools/check_architect20.gd" --quit-after 25
```

发布版对应的 Blender 主文件 SHA-256 为 `32cef5243465432659cfae2b15f9cf55e011ceb764e4d7d725e60ad30b335146`，外景数据为 `b8ff01116840d6f2ac7985c9330be68be0d2e8ca7c11e377a625b3c83ea028c0`。摄影机的 `gateway`、`south`、`tower` 和 `lantern` 机位见[实机复查脚本](../tools/review20.gd)。
