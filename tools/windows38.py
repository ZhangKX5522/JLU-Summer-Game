"""Fit dormitory sashes to the rectangular glass actually present in the model."""
from math import atan2
import bpy
from core import Batch, mat


def apply():
    frame = mat('公寓 · 银灰窗框', 'abb1b1', .39, .38)
    edge = mat('公寓 · 窗台滴水边', 'bdbbb6', .58, .12)
    count = 0
    for ob in list(bpy.context.scene.objects):
        if ob.type != 'MESH' or not ob.name.startswith(('中区 · 生活组团', '中区 · 南排宿舍', '南苑 · ')):
            continue
        mesh = ob.data
        slots = {i for i, m in enumerate(mesh.materials)
                 if m.name.startswith(('钢化玻璃', '湖蓝反射玻璃'))}
        if not slots:
            continue
        batch = Batch('公寓窗扇 · '+ob.name)
        windows = 0
        for face in mesh.polygons:
            if face.material_index not in slots or len(face.vertices) != 4:
                continue
            p = [ob.matrix_world @ mesh.vertices[j].co for j in face.vertices]
            # The authored openings wind from bottom left to bottom right.
            # Reject doors, roof lights, thin glass returns and irregular bays.
            u, v = p[1]-p[0], p[3]-p[0]
            w, h = u.length, v.length
            if abs(u.z) > .001 or abs(v.z-h) > .001 or (p[2]-p[1]-v).length > .001:
                continue
            if not (1.46 < w < 2.32 and 1.34 < h < 2.13 and p[0].z > .62):
                continue
            mid = (p[0]+p[1])*.5
            batch.at(*mid, atan2(u.y, u.x))
            # Interior glazing bead and transom. Back edges enter the glazing
            # plane, leaving the front faces proud by 39 and 43 millimetres.
            batch.box(0, -.017, .39*h, .051, .044, .78*h, frame)
            batch.box(0, -.019, .78*h, w, .048, .054, frame)
            if p[2].z >= 10.4:  # lower flashings already exist in reveals.py
                section = [(.028,.009), (-.138,-.008), (-.131,-.066), (.028,-.066)]
                profile = [(x, y, z) for x in (-.5*w-.05, .5*w+.05) for y,z in section]
                batch.geom(profile, [(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),
                                     (2,3,7,6),(3,0,4,7)], edge)
            windows += 1
        if windows:
            obj = batch.finish(link=False)
            ob.users_collection[0].objects.link(obj)
            obj['sashes'] = windows
            count += windows
    assert count > 0
    print('Dormitory sashes', count, flush=True)
