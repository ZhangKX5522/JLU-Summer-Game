"""Dingxin west auditorium infill and the small garden east of the central gym.

Blender XY = west, south. All heights are local to the terrace. This stage
runs after walk17, so the garden paths can terminate exactly at its kerbs.
"""
import json
import os
import subprocess
from math import pi, cos, sin, tau
from random import Random
from core import Batch, mat, line
from align_sports import letter


def hall():
    # The paired wings leave an open notch 26.8 m across. Only insert the
    # missing auditorium between them. The transverse facade is proud of
    # their return walls and the original tower remains visible behind.
    anchor = (122., 224., 0., pi/2)
    b = Batch('鼎新大讲堂 · 砖翼与玻璃门厅').at(*anchor)
    cast = Batch('鼎新 · 魏碑西厅').at(*anchor)
    stairs = Batch('鼎新大讲堂 · 西入口踏步').at(*anchor)
    cream = mat('大讲堂 · 米黄石灰岩', 'd4c3a8', .68)
    pale = mat('大讲堂 · 浅石檐口', 'f3e6cc', .58)
    joint = mat('大讲堂 · 石材阴缝', '948370', .75)
    brick = mat('大讲堂 · 烧结红砖', '853d35', .78, noise='ad6252', scale=2.8)
    frame = mat('大讲堂 · 钛黑铝框', '232933', .33, .52)
    glass = mat('大讲堂 · 蓝灰玻璃', '477e9d', .18, .36)
    metal = mat('大讲堂 · 楼名字牌银色铸字', '637888', .29, .47)
    tread = mat('灰石 · 大讲堂踏步', 'b0a598', .81)
    panel = mat('大讲堂 · 墙面红褐色衬板', '803e33', .45, .17)
    roof = mat('大讲堂 · 灰色磨光石屋面', '928c82', .82)
    cap = mat('大讲堂 · 板岩压顶', '4f6574', .51)
    # The back face terminates at the pre-existing tower wall.
    b.box(0, 17.52, 9.11, 26.82, 34.32, 18.4, brick)
    b.box(0, 16.53, 18.64, 26.96, 34.95, .77, roof)
    for sign in (-1, 1):
        b.box(sign*12.94, 15.98, 19.27, 1.07, 33.71, .71, cap)
    b.box(0, 1.8, 17.68, 32.8, 5.62, 2.55, cream)
    for i in range(-5, 6):
        b.box(i*2.72, -1.08, 17.77, .2, .29, 2.38, joint)
    # Broad oversailing cream cornice above the central bay.
    b.box(0, .49, 19.2, 36.4, 7.15, .55, cream)
    b.box(0, .52, 19.52, 36.5, 7.17, .15, pale)
    b.box(0, .52, 19.67, 36.45, 7.08, .18, cap)
    for sign in (-1, 1):
        x = sign*15.87
        b.box(x, .78, 2.17, 8.04, 3.0, 4.43, cream)
        b.box(x, .83, 10.3, 8.04, 2.84, 11.93, brick)
        for z in (4.42, 8.35, 12.28, 16.21):
            b.box(x, .8, z, 8.16, 2.96, .17, cream)
        b.box(x, .80, 16.62, 8.19, 3.07, .71, cream)
        b.box(x, .8, 17.03, 8.28, 3.18, .17, pale)
        for z in (1.04, 2.11, 3.18):
            b.box(x, -.731, z, 8.04, .039, .024, joint)
        for i in range(-3, 4):
            b.box(x+i*1.086, -.733, 2.18, .024, .04, 4.33, joint)

    def panes(x, w, bottom, top, cols, rows):
        b.box(x, .27, (bottom+top)/2, w, .33, top-bottom, frame)
        # One continuous curtain wall behind actual mullions. The night
        # shader now lights the foyer in broad zones across several panes.
        b.box(x, .071, (bottom+top)/2, w, .084, top-bottom, glass)
        for j in range(1, rows):
            b.box(x, .012, bottom+j/rows*(top-bottom), w, .118, .072, frame)
        for i in range(1, cols):
            b.box(x+(i/cols-.5)*w, .025, (bottom+top)/2, .064, .197, top-bottom, frame)

    panes(0, 11.43, 6.27, 13.28, 14, 6)
    for sign in (-1, 1):
        panes(sign*10.17, 3.42, .14, 16.89, 3, 11)
        b.box(sign*7.12, -.39, 8.41, 3.15, 2.64, 16.84, cream)
        b.box(sign*8.49, -1.77, 8.34, .25, .4, 16.79, pale)
        b.box(sign*5.72, -1.53, 8.32, .26, .54, 16.56, pale)
        for i in range(1, 15):
            b.box(sign*7.12, -1.723, 1.1*i, 3.08, .045, .025, joint)
    b.box(0, -.94, 15.04, 17.39, 1.64, 3.87, cream)
    for z, w, d, h, m in [(13.11, 11.94, 2.51, .25, pale),
                          (16.71, 17.51, 2.49, .22, joint),
                          (16.97, 17.82, 2.88, .32, pale),
                          (17.21, 18.07, 3.1, .17, cream)]:
        b.box(0, -.83, z, w, d, h, m)
    letter(cast, '鼎新大讲堂', 0, -1.828, 14.98, 11.84, 1.83, metal, -1)
    # Five paired leaves behind the staircase. The rear wall extends to
    # below 3.6 m to block the player even on the raised landing.
    deck = 3.33
    b.box(0, .05, 3.16, 11.24, .42, 6.32, frame)
    for i in range(5):
        for s in (-1, 1):
            x = (i-2)*2.21
            b.box(x+s*.55, -.20, 4.84, 1.034, .068, 2.86, glass)
            b.box(x+s*.133, -.28, 4.65, .045, .075, 1.03, metal)

    # Opposed lateral stairs. The outward-facing parapet has a level
    # stone cap in the middle and a falling edge over each flight.
    stairs.box(0, -4.19, deck*.5, 16.4, 8.39, deck, tread)
    n = 19
    run = 9.5 / n
    for sign in (-1, 1):
        for i in range(n):
            h = .122 + (deck-.122)*(1+i)/n
            x = sign*(17.7-(i+.5)*run)
            stairs.box(x, -4.68, h*.5, run, 7.44, h, tread)
            stairs.box(x+sign*.257, -4.68, h-.047, .014, 7.456, .074, pale)
        x = sign*12.95
        b.box(x, -8.55, .50, 9.5, .4, 1., cream)
        # Sloping triangular cheek and its coping, both faces closed.
        p = [(sign*u, y, z) for y in (-8.75, -8.35)
             for u, z in ((8.2, 1.), (17.7, 1.), (8.2, 4.27))]
        f = [(0, 1, 2), (3, 5, 4), (2, 1, 4, 5), (0, 2, 5, 3)]
        b.geom(p, f if sign > 0 else [v[::-1] for v in f], cream)
        b.tube((sign*8.2, -8.55, 4.28), (sign*17.7, -8.55, 1.01), .235, pale, 8)
    b.box(0, -8.55, 2.135, 16.4, .4, 4.27, cream)
    b.box(0, -8.55, 4.29, 16.46, .51, .155, pale)
    for x in range(-8, 9):
        b.box(x, -8.759, 2.14, .018, .027, 4.12, joint)
    for z in (.97, 1.8, 2.63, 3.46):
        b.box(0, -8.759, z, 16.42, .027, .018, joint)
    b.box(0, -8.92, 3.44, 10.24, .36, 1.67, panel)
    for z in (2.61, 4.27):
        b.box(0, -9.109, z, 10.33, .056, .045, frame)
    for mesh in (b, stairs, cast):
        mesh.finish()['area'] = '02 · 鼎新楼'


def grounds(q):
    palette = [
        ('火烧花岗岩 · 素色园路', 'c2b699', 'e6dfcb'),
        ('红陶步道 · 花园透水面层', '905248', 'bb8071'),
        ('火烧花岗岩 · 磨面浅灰石', 'aaa6a1', 'c8c6bb'),
        ('火烧花岗岩 · 深灰压边石', '807d79', '968e85'),
        ('火烧花岗岩 · 灰蓝砾带', '55636a', '82989b'),
        ('火烧花岗岩 · 大讲堂浅砂岩', 'bfb3a0', 'd8cfc2'),
        ('柏油细骨料 · 西侧停车带', '555657', '777670'),
        ('火烧花岗岩 · 花园磨面压边', 'aba79a', 'c4beb1'),
        ('灰石 · 收口立面', '78746e', '908b81'),
    ]
    mats = [mat(name, base, .82, noise=top, scale=6, bump=.006) for name, base, top in palette]
    garden = Batch('院落 · 中心体育馆东侧小花园')
    court = Batch('院落 · 鼎新大讲堂西广场')
    for i, points in json.loads((q/'sites27-faces.json').read_text()):
        (garden if points[0][0] < 0 else court).face(points, mats[i])
    for y in (193, 242):
        for i in range(12):
            for j in (0, 8):
                court.flat(136.5+i*2.47, y+2.5+j, .135, .097, 5., line)
        for dy in (.1, 12.9):
            court.flat(150.08, y+dy, .135, 27.26, .104, line)
    garden.finish()
    garden_beds(q)
    court.finish()


def garden_beds(q):
    # Use the existing seasonal foliage class, avoiding non-seasonal meshes
    # or camera-facing screens. Offset the rings for irregular silhouettes.
    b = Batch('中心体育馆东侧 · 花园灌丛与汀石')
    foliage = [mat('叶脉 · 花园'+shade, shade, .84) for shade in ('36562b', '4b6e36', '355037', '5a793c')]
    pebbles = [mat('灰石 · 花园'+shade, shade, .8) for shade in ('5e6364', '787e84', '858b8c')]
    rng = Random(2759)
    def mound(x, y, base, r, h, m, n):
        vertices = []
        faces = []
        for j, (width, z) in enumerate([(.64, 0), (1., .46), (.66, .84)]):
            for i in range(n):
                angle = tau*(i+.38*j)/n
                size = r*width*rng.uniform(.90, 1.09)
                vertices.append((x+size*cos(angle), y+.88*size*sin(angle),
                                 base+h*z*rng.uniform(.935, 1.067)))
                a = n*j+i
                c = n*j+(i+1)%n
                faces.append((a, c, c+n, a+n) if j < 2 else (a, c, n*3))
        vertices.append((x, y, base+h))
        b.geom(vertices, faces, m)
    beds, stones = json.loads((q/'sites27-planting.json').read_text())
    for x, y, r in beds:
        height = r*rng.uniform(.91, 1.43)
        mound(x, y, -.06, r, height, rng.choice(foliage), 10)
        # Break the outline with slightly smaller sprays, preserving the
        # envelope used to keep the clipped shrubs back from the footpath.
        for a in (0., 2.11, 4.25):
            mound(x+.51*r*cos(a), y+.51*r*sin(a), .17*height, .47*r,
                  height*rng.uniform(.49, .8), rng.choice(foliage), 6)
    for x, y in stones:
        r = rng.uniform(.138, .33)
        mound(x, y, -.033, r, r*rng.uniform(.65, .88), rng.choice(pebbles), 6)
    b.finish()


def apply(root):
    q = root/'qa'
    subprocess.run([os.getenv('JLU_PYTHON', 'python3'), str(root/'tools/siteplan27.py'), str(q)], check=True)
    hall()
    grounds(q)
