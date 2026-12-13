# 单车与长椅

原创建模。成品在 `game/street`，直接由 Godot 4.7.2 加载。玩家不需要 Python 和字体文件。车把、后锁和交互面板共用同一枚离线编号二维码，所有车的模型编号都固定为 0629。

## 接口与尺寸

* 模型以米为单位，前方为 -Z，上方为 Y，右方为 X。坐垫接触点为 (0, .868, .19)，车轮半径 .34，轴距 1.08。车身侧倾与碰撞由外层控制。
* `bike.gd` 的 `roll(wheel_angle, crank_angle, steer, parked)` 使用弧度。前进角为正，左转为正。右脚踏面中心为 (.133, .306 + .167 cos θ, .062 − .167 sin θ)，θ 为曲柄角。左脚相位相差 π。握把相对转向轴 (0, 1.087, −.416) 的偏移为 (±.267, 0, .084)，绕 Y 旋转。
* `bench.gd` 宽 2.35，座高 .46，前沿 z = −.228。原点在坐面中心正下方地面。
* 车身近景有 17,900 个三角面，18 米和 45 米换为 2,294 和 1,284 个三角面的整车，110 米隐藏。长椅近景有 3,240 个三角面，15 和 49 米换为 812 和 300 面，135 米隐藏。最远级不投影。
* 所有实例共享网格和一份 1024 × 1024 材质图集，木纹为程序化生成。金属度在蓝色通道，粗糙度在绿色通道。

## 重建与验证

在此目录下运行 `sh test.sh`。脚本依次生成网格和材质、打包场景、验证 40 辆车和 80 张长椅的资源共享、检查 640 组曲柄与转向姿态。附加 `--view` 可在独立测试场景拍摄 8 张预览，输出为 result0.jpg 至 result7.jpg。主工程不会被改写。预览灯光只用于验收模型。

重建需要 Python 3 与 numpy、Pillow、qrcode，以及 Godot 4.7.2。可用环境变量 GO 指定 Godot。贴纸使用系统已有的 Arial Black、Arial Bold Italic 和 Courier New Bold，另可通过 JLU_FONTS 指向字体所在目录。Windows 可以在此目录分别运行以下命令。

```powershell
python forge.py
godot --headless --path stage --script res://bake.gd
godot --headless --path stage --script res://check.gd
godot --path stage --script res://view.gd
```

重建结果位于 stage/street。确认无误后再按需把新生成的两个 scn、enamel.res 及 scan.png 一起更新到 game/street。
