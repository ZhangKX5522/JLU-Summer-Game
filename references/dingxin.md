# 鼎新楼的南北入口、东馆与旗台

| 北侧主入口 | 南广场一侧 |
| --- | --- |
| ![北门廊实机](../docs/1.5/dxnorth.jpg) | ![南门廊实机](../docs/1.5/dxsouthside.jpg) |
| **东侧图书馆** | **广场旗台** |
| ![东翼玻璃门厅实机](../docs/1.5/dxlibrary.jpg) | ![旗台侧面实机](../docs/1.5/dxflagpoles.jpg) |

## 题名位置

[南广场照片](https://hqserver.jlu.edu.cn/info/1021/11906.htm)和[北侧旗台照片](https://hqc.jlu.edu.cn/info/1106/4531.htm)分别展示了塔楼两面的台阶、门廊和红色题字。游戏中两面均为简体 **鼎新楼**。六根浅色石柱围出中央门洞，楼名在门洞上方，横幅在挑檐上方。

横幅按南面实拍，以白色粗黑体在红底上单行排印，三段之间留空。全文为“攻坚突破，发力冲刺，加快建设中国特色世界一流大学”。[北面早期照片](https://sg.jlu.edu.cn/info/1080/18350.htm)也可见横幅，拍摄时的文字不同。游戏两面采用同一句标语。

[吉林大学图书馆报道及正面照片](https://news.jlu.edu.cn/info/1021/44216.htm)和[图书馆开放报道](https://news.cnjiwang.com/tch_dyxw/thc_qt/201703/2370433.html)用于定位东翼的独立入口。站在北苑一侧，透过两排配楼能看到中间的玻璃门厅，**鼎新圖書館** 五个繁体字只在这里出现。馆门的灰色金属字、浅石材分缝、深色竖框、雨棚和上层窗带根据照片比例重建。门厅尺寸、灯光和五金为估算，未制作室内。

[六个魏碑风格字形](../tools/weibei.py)为本项目单独绘制，保留字孔，按笔画外沿挤出、倒角，再分别施加朱红烤漆和钛灰金属材质。横幅使用 [Noto Sans SC](../LICENSES/notosanssc.txt)。项目不包含参考照片或商业魏碑字体文件。

## 旗帜

两面蓝色校旗参照[学校公布的旗面样式](https://www.jlu.edu.cn/info/1010/7274.htm)，沿用项目内的手书校名。英文及校徽按小尺寸旗面简化绘制。标志权利归原权利人，游戏中的图案不作标准制图使用。

旗面固定在杆边，沿经向积分弯曲的切线，展开长度随波峰收拢。三幅旗共享风向变化，叠加相位不同的卷边、斜向拉褶和旗尾抖动。着色器由曲面切线求法线，分别处理背光透射、缎面反光、折边和双缝线，距离变远时滤去细纱纹。动画采用实时程序变形，未模拟纤维碰撞。

## 复查机位

运行游戏无需重新烘焙。可在仓库根目录用 Godot 4.7.2 导出固定视角截图，结果保存在 `qa/landmarks/after/`。

```sh
godot --path game --windowed --resolution 1920x1080 --audio-driver Dummy \
  --script "$PWD/tools/landmarks.gd" -- dxnorth dxsouth dxlibrary dxlibtitle dxlibdoor dxflags dxwaving dxblue dxflagback
```
