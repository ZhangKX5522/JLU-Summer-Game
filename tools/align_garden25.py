"""Lü Zhenyu Hall to the Mayflower walk, north of the through road.

The lawn and perimeter paths in the original landscape mesh occupied the
missing carriageway. Replace that one mesh and a small obsolete tiled apron.
See references/garden25.md for image references and the limits of the survey.
"""
from math import atan2, cos, radians, sin, tau

import bpy
from core import Batch, mat, paving, sidewalk, plinth, grass2
from align_routes import strip_mesh


def _remove_old():
    old = bpy.data.objects['老行政楼前 · 林下花坛与连通花径']
    bpy.data.objects.remove(old, do_unlink=True)
    # The old east approach was a separate slab with a rectangular grid of
    # joints. The adjacent badminton courts and distant parking lot stay put.
    def panel(face, material):
        x, y, z = face.calc_center_median()
        return (-884 < x < -843 and 901 < y < 931 and .016 < z < .033
                and material.startswith(('红陶步道', '灰石压顶')))
    strip_mesh(bpy.data.objects['学院路 · 运动草坪、运动场、园景与停车带'], panel)


def _court(b, stone, trim, hedge):
    # A paved rectangular landing with an open round planting bed. Use shared
    # radial cuts at its four corners so neither the lawn nor the walks overlap.
    u = 114.
    w, d, radius = 26., 18.5, 10.5
    markers = [atan2(v, x) % tau for v in (-d, d) for x in (-w, w)]
    angles = sorted(markers + [i*tau/80 for i in range(80)])
    def section(a):
        c, s = cos(a), sin(a)
        r = 1 / max(abs(c)/w, abs(s)/d)
        return ((u+c*r, s*r, .082),
                (u+c*(radius+.54), s*(radius+.54), .082),
                (u+c*radius, s*radius, .082))
    for i, a in enumerate(angles):
        p, q, r = section(a)
        j, k, m = section(angles[(i+1) % len(angles)])
        b.face([p, j, k, q], stone)
        b.face([q, k, m, r], trim)
    b.tube((u, 0., .02), (u, 0., .22), radius, plinth, 80)
    b.tube((u, 0., .21), (u, 0., .265), radius-.34, grass2, 80)
    for s in (-1, 1):
        # Side paving around the two beds on the eastern apron.
        b.flat(159., s*5.85, .085, 38., 4.7, paving)
        b.box(159., s*5.85, .1, 12.8, 2.32, .05, trim)
        b.box(159., s*5.85, .185, 12.3, 1.9, .13, hedge)


def apply(root):
    _remove_old()
    stone = mat('火烧花岗岩 · 林荫广场浅灰石', 'c9c5ba', .79, noise='dfdbcc', scale=7., bump=.005)
    trim = mat('火烧花岗岩 · 林荫广场围边', '908b80', .83)
    # The exporter replaces generic hedge meshes with instanced vegetation.
    # Keep these clipped beds as continuous geometry in both builds.
    hedge = mat('嫩叶 · 求实路花坛', '3a581f', .89, noise='879b41', scale=6., bump=.06)
    b = Batch('求实路 · 北侧园路和圆形花坛').at(-685., 874., 0., radians(170.4))
    # Link the zebra crossing to the red-brick walk in the western garden.
    b.flat(6.5, 0., .078, 18., 7.6, stone)
    b.flat(51.75, 0., .078, 72.5, 7.6, sidewalk)
    b.flat(50., 3., .075, 6.2, 90., sidewalk)
    for side in (-1,1):
        b.flat(50., side*19.5, .072, 74., 3.35, sidewalk)
        b.flat(27.5, side*11.6, .073, 3.4, 15.8, sidewalk)
        b.flat(86., side*12., .076, 4., 17.8, sidewalk)
        b.flat(50., side*3.57, .082, 72.4, .18, trim)
        b.box(37.5, side*10.4, .07, 15., 2.15, .18, plinth)
        b.box(37.5, side*10.4, .22, 14.7, 1.83, .14, hedge)
    b.flat(87., 33.5, .074, 3.9, 32., paving)
    b.flat(136., 34.5, .075, 5., 33., stone)
    _court(b, stone, trim, hedge)
    b.flat(159., 0., .081, 38., 7., stone)
    # Blend into the existing concentric stone rings at the Mayflower axis.
    b.line((178., 0.), (209., -5.), .086, 15.8, stone)
    b.line((162., 7.6), (171., 22.), .077, 3., stone)
    b.line((171., 22.), (214., 5.), .078, 3., stone)
    b.line((179., -7.), (191., -33.), .078, 3., stone)
    b.line((191., -33.), (208., -12.), .079, 3., stone)
    b.line((191., -33.), (196., -46.), .083, 7.2, stone)
    # Extend the existing 4 m spur from the square toward Chuangxin Road.
    b.line((245.4, 36.), (247., 45.), .075, 4., paving)
    b.finish()
    bpy.context.view_layer.update()
