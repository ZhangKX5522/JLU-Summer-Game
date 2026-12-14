"""Yifu courts and the law school, in campus metres. See references/law17.md."""
from math import cos, sin, radians, pi
from random import Random

import bpy
import numpy as np

from align_teaching import _prune
from core import Batch, mat
from east_core import Side

LAW = (-606.08, 953.97, 0., radians(-100))
YIFU = (-902.6, 795.2, 0., radians(171))
LIBRARY = (-663.5, 714.6, 0., radians(171))
SERVICE = '逸夫教学楼 · 夹巷转向踏步'
LANDINGS = '法学楼 · 东门西馆和南门踏步'


def is_entry(name):
    return name in (LANDINGS, SERVICE)


def walkable(name, vs, norm, mi, mesh):
    return (norm[:, 1] > .99) & (vs[:, :, 1].max(axis=1) > .09)


def solid(name, vs, norm, mi, mesh, mask):
    # Only the steps are in this mesh. Jambs, railings, curtain walls and
    # door leaves remain solid in the separate architectural batch.
    return np.zeros_like(mask)


def glyphs(root, face, words, h, out, size, pitch, gold):
    font = bpy.data.fonts.load(str(root/'tools/typeface/MaShanZheng-Regular.ttf'))
    try:
        for i, ch in enumerate(words):
            data = bpy.data.curves.new('金字', 'FONT')
            data.body, data.font = ch, font
            data.extrude, data.resolution_u = .022, 4
            ob = bpy.data.objects.new('题字', data)
            bpy.context.collection.objects.link(ob)
            me = ob.to_mesh()
            points = np.array([v.co[:] for v in me.vertices])
            points -= .5 * (points.min(0) + points.max(0))
            points *= size / np.ptp(points[:, :2], axis=0).max()
            dx = (i - (len(words)-1)*.5)*pitch
            face.b.geom([face.p(dx+x, out+z, h+y) for x, y, z in points],
                        [tuple(p.vertices) for p in me.polygons], gold)
            ob.to_mesh_clear()
            bpy.data.objects.remove(ob, do_unlink=True)
            bpy.data.curves.remove(data)
    finally:
        bpy.data.fonts.remove(font)


def paving():
    """Keep street albedo in the shared paving shader for distant and close shots."""
    clay = mat('东区步道 · 赭陶方砖', 'a16e60', .75, 0, 'bf8b7e', 2.2, .006)
    rose = mat('东区步道 · 玫瑰陶砖', 'a97367', .76, 0, 'cc9182', 3., .006)
    dark = mat('东区步道 · 炭灰嵌线', '595d60', .74, 0, '787b80', 2., .005)
    ash = mat('东区步道 · 暖灰石材', '999690', .78, 0, 'bdb7ab', 2., .006)
    chalk = mat('东区步道 · 浅石材', 'bcb7ad', .78, 0, 'dbd5c5', 3., .006)
    return clay, rose, dark, ash, chalk


def yifu(palette):
    clay, rose, dark, ash, chalk = palette
    # Remove the old narrow red strip including its linework. The separate
    # granite doorstep at the west entrance ends at local x = -21.06.
    old = next(o for o in bpy.context.scene.objects if o.name.startswith('逸夫教学楼 · 西庭院'))
    _prune(old, lambda p: p, lambda lo, hi: hi[2] < -.005)
    b = Batch('逸夫教学楼 · 方砖西庭与创新路南广场').at(*YIFU)

    def field(x0, x1, y0, y1, n, m):
        # Bed, slightly inset alternate tile bays, double edge and basalt bands.
        w, d = x1-x0, y1-y0
        x, y = .5*(x0+x1), .5*(y0+y1)
        b.flat(x, y, .012, w, d, clay)
        for i in range(n):
            u = x0 + (i+.5)*w/n
            for j in range(m):
                v = y0 + (j+.5)*d/m
                if (i+j) % 2:
                    b.flat(u, v, .017, w/n-.29, d/m-.29, rose)
                b.flat(u, v, .019, .54, .54, ash, pi/4)
        for i in range(n+1):
            b.flat(x0+i*w/n, y, .023, .24, d, dark)
        for i in range(m+1):
            b.flat(x, y0+i*d/m, .026, w, .24, dark)

    # The west apron reaches the north and south roads through a widened
    # neck. One side of the tiled square rounds into the planted court.
    field(-50., -21., -19.4, 3.6, 6, 5)
    field(-73., -50., -19.4, 16., 5, 8)
    for sign in (-1, 1):
        b.flat(-35.5, -7.9+sign*11.74, .018, 29., .22, ash)
    # Fan segments and the first edge of the square meet without a T seam.
    for i in range(22):
        t = np.array([i, i+1])*pi/22
        x = -73.-12.*np.sin(t)
        y = -1.7+17.7*np.cos(t)
        b.face([(-73., -1.7, .013), (x[0], y[0], .013), (x[1], y[1], .013)], clay)
        b.line((x[0], y[0]), (x[1], y[1]), .022, .39, dark)
    # Cross bands continue around the curved return.
    for k in range(1, 8):
        v = -19.4+35.4*k/8
        length = 12.*(1.-((v+1.7)/17.7)**2)**.5
        b.flat(-73.-length*.5, v, .026, length, .24, dark)
    for u in (-77.6, -82.2):
        length = 35.4*(1.-((u+73.)/12.)**2)**.5
        b.flat(u, -1.7, .023, .24, length, dark)

    def path(u, y0, y1, w):
        b.flat(u, (y0+y1)*.5, .009, w, y1-y0, clay)
        for s in (-1, 1):
            b.flat(u+s*(w*.5-.26), (y0+y1)*.5, .015, .28, y1-y0, dark)
        n = max(1, round((y1-y0)/4.4))
        for i in range(1, n):
            b.flat(u, y0+(y1-y0)*i/n, .021, w, .24, dark)

    path(-63., 16., 51.2, 9.7)
    path(-66., -59.9, -19.4, 9.4)
    # South court and the paired short connections to Chuangxin Road.
    field(-25.3, 6.7, -54.5, -47.6, 7, 2)
    path(-15.7, -59.9, -54.5, 6.4)
    path(-1.1, -59.9, -54.5, 5.6)
    b.flat(-44., -51.1, .007, 37.5, 3.81, rose)
    # Connect the north auxiliary lobby and the side of the tiered halls.
    path(-3.4, 44.93, 51.2, 9.6)
    b.flat(49.45, -16.91, .012, 33.52, 4.2, rose)
    b.flat(30., -16.91, -.032, 8.2, 7.93, ash)
    b.flat(-17.5, -6.12, -.032, 7.6, 15.42, ash)
    b.flat(-3.4, 42.24, -.032, 10.12, 5.69, ash)
    # A narrow service alley separates the north bar from the third hall.
    # The old forward-facing stairs reached 0.625 m into the opposite wall.
    # Turn the approach ninety degrees and keep all four risers in the alley.
    wing = next(o for o in bpy.context.scene.objects if o.name.startswith('逸夫教学楼 |'))
    c, s = cos(YIFU[3]), sin(YIFU[3])
    def local(p):
        x, y = p.x-YIFU[0], p.y-YIFU[1]
        return c*x+s*y, c*y-s*x, p.z
    def old_steps(lo, hi):
        return (lo[0] > 12.9 and hi[0] < 23.1 and lo[1] > 13.19 and
                hi[1] < 16.81 and hi[2] < 1.79)
    _prune(wing, local, old_steps)
    walk = Batch(SERVICE).at(*YIFU)
    walk.box(18., 15.46, .32, 10., 2.68, .64, ash)
    for i in range(4):
        h = .64-.16*i
        x = 23.+.415*(i+.5)
        walk.box(x, 15.34, .5*h, .415, 2.28, h, ash)
        b.flat(x+.15, 15.34, h+.004, .026, 2.23, dark)
    walk.finish()
    for y in (14.2, 16.48):
        for z in (.5, .91):
            b.tube((23., y, z+.64), (24.66, y, z+.07), .031, ash, 7)
        for x, h in ((23., .64), (24.66, .07)):
            b.tube((x, y, h-.05), (x, y, h+.91), .033, ash, 7)
    for z in (1.14, 1.55):
        b.tube((13.1, 14.2, z), (23., 14.2, z), .031, ash, 7)
    for i in range(7):
        x = 13.1+i*1.41
        b.tube((x, 14.2, .64), (x, 14.2, 1.55), .031, ash, 7)
    b.flat(42.3, 15.34, .027, 36., 2.48, ash)
    b.flat(59., -.6, .021, 2.68, 33.2, ash)

    # Ground-level exits facing Chuangxin Road. Each bay has a dark
    # aluminium transom, centre meeting rail and shallow drip edge.
    frame = mat('逸夫 · 南门烤漆铝', '31373b', .38, .45)
    glass = bpy.data.materials['东区 | 外窗反射 1']
    for u, v in ((-15.7, -47.57), (-1.1, -48.075)):
        f = Side(b, u, v)
        f.box(0., .273, 1.96, 4.83, .39, 3.84, frame)
        for i in range(4):
            x = (i-1.5)*1.15
            f.sheet(x, .488, 1.47, 1.06, 2.77, glass)
            f.sheet(x, .488, 3.34, 1.06, .81, glass)
            f.sheet(x, .504, 1.17, 1.06, .081, ash)
            f.box(x+(-1)**i*.38, .56, 1.29, .048, .08, .66, ash)
        f.box(0., 1.22, 3.94, 5.22, 2.54, .17, frame)
        f.box(0., 1.24, .037, 5.22, 2.52, .089, ash)
    b.finish()

    # Yifu Library, not the teaching building. The lecture hall faces the
    # street across a hard surface. Keep the planted corners at the south.
    b = Batch('逸夫图书馆 · 报告厅和南门接道').at(*LIBRARY)
    b.flat(40.3, -15.86, .013, 11.98, 17.2, ash)
    b.flat(32.55, -15.86, -.032, 5.2, 11.82, ash)
    b.flat(0., -49.6, .012, 13.19, 19.19, clay)
    b.flat(0., -37.6, -.032, 12.83, 5.2, ash)
    for s in (-1, 1):
        b.flat(40.3, -15.86+s*8.19, .017, 11.98, .32, dark)
        b.flat(s*6.28, -49.6, .018, .33, 19.19, dark)
    b.flat(36., -.73, .009, 3.6, 27., ash)
    b.flat(30.7, 11.05, .008, 8.2, 3.52, ash)
    b.finish()


def law(root, palette):
    _, _, dark, ash, chalk = palette
    # The as-built A block replaces the preliminary design. Preserve the
    # original arched skylight, mechanicals and the separate B wing.
    old = bpy.data.objects['法学楼']
    co, si = cos(LAW[3]), sin(LAW[3])

    def local(p):
        x, y = p.x-LAW[0], p.y-LAW[1]
        return co*x + si*y, co*y - si*x, p.z

    def removed(lo, hi):
        if lo[0] > -42.:
            return hi[2] < 39. or lo[2] < 36.
        # Replace the narrow B-block stairs, not its door or canopy.
        return hi[0] < -81.1 and hi[2] < 1.82
    _prune(old, local, removed)

    shell = mat('法学楼 · 米白石灰石', 'dedbd1', .71, 0, 'f3f0e8', 2.7, .004)
    side = mat('法学楼 · 浅灰石材', 'bcb8b2', .71, 0, 'dbd9d3', 3.4, .005)
    joint = mat('法学楼 · 石材分缝', '8c8988', .72)
    gold = mat('匾额 · 法学楼拉丝金', 'efc05f', .29, .69)
    iron = mat('法学楼 · 亚光金属窗框', '25272a', .4, .48)
    reveal = mat('法学楼 · 内凹铝板', '45484a', .36, .3)
    trim = mat('法学楼 · 收边钢板', 'afafab', .35, .6)
    shades = [bpy.data.materials['东区 | 外窗反射 %d'%i] for i in (0, 1, 2, 4, 6)]
    rng = Random(1706)
    b = Batch('法学楼 · A座石材双翼与法学图书馆').at(*LAW)
    steps = Batch(LANDINGS).at(*LAW)

    def blocks(f, u, v, z, w, h, nx, nz):
        for i in range(1, nx):
            f.sheet(u+w*(i/nx-.5), v+.008, z, .017, h, joint)
        for j in range(1, nz):
            f.sheet(u, v+.011, z+h*(j/nz-.5), w, .021, joint)

    def bays(f, u, w, n, base, count, pitch, width):
        # Shadow boxes and recessed bronze spandrels between real window bays.
        for i in range(n):
            x = u+w*((i+.5)/n-.5)
            f.box(x, .042, base+count*pitch/2, width+.14, .109, count*pitch, iron)
            for j in range(count):
                z = base+pitch*(j+.52)
                f.sheet(x, .103, z, width, pitch*.68, rng.choice(shades))
                f.sheet(x, .114, z, .068, pitch*.68, iron)
                f.sheet(x, .115, z+pitch*.146, width, .058, iron)
                f.box(x, .125, z-pitch*.35, width+.07, .123, .074, reveal)
                if j:
                    f.sheet(x, .101, base+pitch*j+.07, width, pitch*.24, reveal)
            for s in (-1, 1):
                f.box(x+s*(width/2+.089), .139, base+count*pitch/2, .161, .34, count*pitch, side)

    def body(x, y, z, width, depth, h):
        b.box(x, y, z+h/2, width, depth, h, shell)
        b.box(x, y, z+h+.045, width+.25, depth+.23, .11, side)
        b.box(x, y, z+h+.12, width-.25, depth-.22, .065, joint)
        for s in (-1, 1):
            b.box(x+s*(width/2-.07), y, z+h+.31, .145, depth, .54, shell)
            b.box(x, y+s*(depth/2-.07), z+h+.31, width-.23, .145, .54, shell)

    # The western wall is straight. The east wings project past a recessed
    # seven-bay central elevation. Top lantern and plant retained on the roof.
    body(0., 4.61, 9., 59.5, 20., 29.75)
    f = Side(b, 0., -5.39)
    bays(f, 0., 26.45, 7, 9.6, 7, 4.05, 2.04)
    blocks(f, 0., 0., 23.76, 27.36, 29.48, 30, 29)
    west = Side(b, 0., 14.61, 180)
    bays(west, 0., 57.46, 17, 9.57, 7, 4.05, 1.82)
    blocks(west, 0., 0., 23.76, 59.47, 29.48, 63, 29)
    b.box(0., 0., 4.5, 59.5, 29.22, 9., shell)
    b.box(0., -.15, 9.05, 60.08, 30.12, .27, side)
    b.box(0., -.15, .295, 59.72, 29.46, .56, side)
    for s in (-1, 1):
        body(21.75*s, -10.12, 9., 15.97, 9.45, 29.75)
        f = Side(b, 21.75*s, -14.845)
        bays(f, -s*3.08, 8.91, 3, 9.57, 7, 4.05, 1.88)
        blocks(f, 0., 0., 23.95, 15.96, 29.6, 17, 29)
        inside = Side(b, 13.765*s, -10.12, -90*s)
        bays(inside, 0., 8.21, 3, 9.57, 7, 4.05, 1.55)
        flank = Side(b, s*29.75, -.115, 90*s)
        bays(flank, 0., 27.91, 9, 9.57, 7, 4.05, 1.61)
        blocks(flank, 0., 0., 19.34, 29.18, 38.64, 29, 38)
        bays(flank, 0., 24., 7, .76, 2, 3.87, 1.49)
        bays(west, s*17.64, 21.3, 6, .76, 2, 3.87, 1.44)
        b.box(21.25*s, -15.13, 4.5, 17., 1.14, 9., shell)
        b.box(21.25*s, -15.23, 9.04, 17.38, 1.41, .29, side)
        f = Side(b, 21.25*s, -15.7)
        blocks(f, 0., 0., 4.5, 16.98, 8.96, 17, 9)
        bays(f, -s*3.45, 9., 3, .62, 2, 3.91, .95)
    blocks(west, 0., 0., 4.62, 59.47, 8.6, 63, 9)

    def portal(f, width, deck, height, n):
        f.box(0., .089, (deck+height)/2, width, .182, height-deck, iron)
        for i in range(2*n):
            x = width*((i+.5)/(2*n)-.5)
            for z0, z1 in ((deck, deck+2.83), (deck+2.83, height)):
                f.sheet(x, .19, (z0+z1)/2, width/(2*n)-.08, z1-z0-.10, rng.choice(shades))
            f.box(x, .218, deck+1.39, width/(2*n)-.08, .056, .082, trim)
            f.box(x+(-1)**i*(width/(4*n)-.151), .311, deck+1.21, .046, .091, .7, trim)
        for j in range(2*n+1):
            f.box(width*(j/(2*n)-.5), .207, (height+deck)/2, .067, .132, height-deck, iron)
        f.box(0., .218, deck+2.84, width, .177, .11, iron)

    east = Side(b, 0., -14.61)
    portal(east, 17.6, .698, 6.69, 8)
    for s in (-1, 1):
        east.box(s*10.92, 1.43, 4.56, 4.16, 3.31, 9.12, shell)
        blocks(east, s*10.92, 3.085, 4.56, 4.15, 9.11, 4, 9)
    east.box(0., 2.55, 7.92, 26.02, 5.81, 2.54, shell)
    east.box(0., 2.55, 9.24, 26.24, 5.96, .113, trim)
    east.box(0., 2.55, 6.621, 26.06, 5.76, .07, reveal)
    for i in range(-7, 8):
        east.box(i*1.66, 3.76, 6.55, .35, .35, .061, trim)
    blocks(east, 0., 5.455, 7.92, 26.015, 2.54, 27, 2)
    glyphs(root, east, '法学楼', 7.97, 5.559, 1.62, 3.43, gold)
    # The west opening is a separate, lower library entrance at A, not the
    # older door facing the south street on B.
    portal(west, 9.75, .541, 4.37, 4)
    for s in (-1, 1):
        west.box(5.52*s, .67, 2.79, 1.15, 1.6, 5.56, side)
        blocks(west, 5.52*s, 1.47, 2.79, 1.15, 5.55, 2, 6)
    west.box(0., 1.6, 4.96, 12.28, 3.38, 1.19, side)
    west.box(0., 1.61, 5.59, 12.44, 3.57, .12, trim)
    west.box(0., 1.64, 4.34, 12.28, 3.33, .075, reveal)
    blocks(west, 0., 3.29, 4.96, 12.28, 1.18, 13, 1)
    glyphs(root, west, '法学图书馆', 4.97, 3.37, .73, 1.05, gold)
    for i in range(-3, 4):
        west.box(i*1.51, 2.74, 4.288, .33, .33, .055, trim)
        west.box(i*1.51, .17, 7.08, 1.36, .4, 2.63, iron)
        west.sheet(i*1.51, .381, 7.1, 1.24, 2.46, rng.choice(shades))

    def stair(x, y, angle, w, depth, level, n, ds):
        top = Side(steps, x, y, angle)
        f = Side(b, x, y, angle)
        top.box(0., depth*.5, level*.5, w, depth, level, ash)
        for k in range(n):
            h = .082+(level-.082)*(1.-k/n)
            d = depth+ds*(k+.5)
            top.box(0., d, h*.5, w, ds, h, ash)
            f.box(0., d+.5*ds, h-.022, w+.035, .029, .043, chalk)
            for off in (.045, .085):
                b.flat(*f.p(0., d+.5*ds-off, h+.003), w-.02, .017, dark, f.a)
        for s in (-1, 1):
            u = s*(w/2-.095)
            for v, h in ((depth*.31, level), (depth, level), (depth+n*ds, .082)):
                f.line(u, v, h, u, v, h+.878, .026, trim)
            for h in (.42, .87):
                f.line(u, depth*.31, level+h, u, depth, level+h, .034, trim)
                f.line(u, depth, level+h, u, depth+n*ds, .082+h, .034, trim)

    stair(0., -14.61, 0., 17.6, 4.12, .698, 4, .455)
    stair(0., 14.61, 180., 10.26, 2.68, .541, 3, .405)
    stair(-81.31, -10., -90., 12.24, 1.94, .72, 4, .41)
    steps.finish()
    # Low pale double planter curb, visible either side of the east stairs.
    foliage = mat('法学楼 · 矮篱', '455633', .87, 0, '869055', 4., .026)
    for s in (-1, 1):
        x = s*20.
        b.box(x, -17.56, .228, 15.6, 2.7, .445, side)
        b.box(x, -17.56, .45, 15.7, 2.77, .087, shell)
        b.box(x, -17.32, .577, 15.5, 1.63, .271, side)
        b.box(x, -17.32, .721, 15.56, 1.69, .072, shell)
        for i in range(22):
            b.ball(x+(i-10.5)*.684, -17.37, .815, .58, .636, .173+rng.random()*.115, foliage, 7, 4)
    b.finish()

    apron = Batch('法学楼 · A座东西门庭与B座南侧步道').at(*LAW)
    # Courtyard visible in GIS. The A and B plazas share a grid and a
    # narrow paved walk continuing to the north and east sidewalks.
    apron.flat(-5., -27.94, .082, 76.3, 27.4, ash)
    apron.flat(-45.3, -29.5, .073, 13.5, 23.3, ash)
    apron.flat(-4.7, -49.72, .076, 19.2, 17., ash)
    apron.flat(33., -3., .076, 4.25, 51., ash)
    apron.flat(21., 20.41, .073, 21., 4.17, ash)
    for i in range(-5, 6):
        apron.flat(i*7.4-5., -28.2, .095, .139, 26.64, dark)
    for y in (-23.1, -30.45, -37.83):
        apron.flat(-5., y, .099, 75.39, .137, dark)
    for s in (-1, 1):
        apron.flat(-4.7+s*8.5, -49.4, .094, .151, 16.2, dark)
    apron.flat(0., 19.7, .082, 21.21, 10.7, ash)
    apron.flat(0., 35.7, .078, 9.51, 21.6, ash)
    apron.flat(-26., 21.11, .074, 31., 3.98, ash)
    apron.flat(-40., -.94, .072, 4.13, 45., ash)
    for s in (-1, 1):
        apron.flat(s*4.39, 35.7, .092, .181, 21.47, dark)
        apron.flat(s*9.91, 19.7, .092, .181, 10.56, dark)
    # Door on the long south face of B opens onto the narrow pavement.
    apron.flat(-86.53, -10., .079, 8.45, 16.9, ash)
    apron.flat(-85.07, -10., .075, 4.1, 58., ash)
    apron.flat(-83.73, -10., .066, 4.0, 15.5, ash)
    apron.flat(-62., 17.79, .071, 45., 4., ash)
    apron.flat(-40., 17.0, .07, 4., 6.1, ash)
    apron.finish()


def apply(root):
    palette = paving()
    yifu(palette)
    law(root, palette)
    bpy.context.view_layer.update()
