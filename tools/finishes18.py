"""Metre-scale finishes shared by the flight and the real-time exporter.
One identifier per material, independent of Blender's .001 duplicate suffixes.
"""
SCANS={12:'granite_tile_03',25:'white_plaster_02',26:'concrete_wall_004',27:'weathered_brown_planks'}
def finish(s):
    if s.startswith('清湖题石 · '):return 29
    if s.startswith(('叶脉 · 油松','叶脉 · 夏树','叶脉 · 清湖岸')):return 30
    if s.startswith(('松柏 · 鳞皮','白蜡树皮')):return 24
    if s.startswith(('北清湖 · 横铺防腐木','防腐木','木纹肋板','晨园 · 木','环凳 · 木')):return 27
    if any(k in s for k in ('字','压条','勾缝','阴缝','窗框','玻璃','灯','门锁','扶手','钢板','标线','陶砖','砖墙','面砖','白釉砖')):return 0
    if any(k in s for k in ('防水屋面','屋顶防水','水泥面','防水卷材','防水层','屋面水泥','混凝土','预制水泥','勒脚水泥')):return 26
    if any(k in s for k in ('粉刷','白灰','砂浆','涂料','白墙','浅灰外墙','暖白外墙','白色外墙','洗石子','陶土暖黄','浅灰色外墙','浅灰外墙','水刷石')):return 25
    if s.startswith(('火烧花岗岩','东区步道','广场 ·','学院步道','陶土铺装')):return 0
    if any(k in s for k in ('花岗岩','砂岩','石灰岩','石灰石','石材','石板','灰石压顶','曲面石','磨光石','石立板','路缘 · 灰石')):return 12
    return 0
