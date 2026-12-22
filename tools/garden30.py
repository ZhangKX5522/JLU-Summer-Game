"""Bake only the horizon visible through each room's windows.

Run after updating doors.gd, district.jlu or survey.jlu. Requires the same
NumPy, Pillow and zstd as camera28. +X, -X, +Z, -Z bits denote glazed sides.
Heights and placement within each host building are estimates, so omit its
entire connected footprint. The horizon has no collision or gameplay data.
"""
import ast
from math import sin, cos, radians
import struct
import subprocess
import zlib

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from camera28 import WORLD, batches

ROOMS = WORLD.parent/'interiors'
FRONTAGE = {'dingxin':4, 'central':1, 'law':9, 'hupan':1, 'shenzi':11,
            'jingxin':2, 'lisiguang':2, 'third':1, 'cuiwen':7}


def neighbourhood():
    survey = subprocess.check_output(['zstd', '-dqc', str(WORLD/'survey.jlu')])
    survey = np.frombuffer(survey, 'u1').reshape(4096, 6144, 2)[:, :, 1]
    grade = np.frombuffer(zlib.decompress((WORLD/'grade.jlu').read_bytes()), '<f4')
    grade = grade.reshape(833, 1153)
    sites = ast.literal_eval((ROOMS/'doors.gd').read_text().split('SITES := ')[1].split('\n\n')[0])
    for key, _, x, z, heading, rotation, _ in sites.values():
        if key not in FRONTAGE:
            continue
        # Project seven metres behind the outdoor threshold, on a half-metre grid.
        px, pz = round(x*2)+3584, round(z*2)+512
        i = round(2*(x-7*sin(radians(heading))))
        j = round(2*(z+7*cos(radians(heading))))
        row, col = j+512, i+3584
        crop = survey[row-256:row+256, col-256:col+256]
        mask = Image.fromarray((crop == 4).astype('B')).filter(ImageFilter.MaxFilter(7))
        v, u = np.where(mask)
        k = ((u+col-256-px)**2+(v+row-256-pz)**2).argmin()
        ImageDraw.floodfill(mask, (int(u[k]), int(v[k])), 2)
        host = np.asarray(mask) == 2
        soil = crop.copy()
        soil[host] = 3  # continuation of the apron beneath the clipped building
        altitude = grade[round(128+z), round(x+704)] if -704<x<448 and -128<z<704 else 0.
        yield key, radians(rotation), np.array([i/2, altitude, -j/2], '<f4'), soil[::-1], host


def architecture():
    # Keep painted walls, window panes and roofs. Drop signage, individual
    # mullions, pavement, vehicles, vegetation and the other small details.
    buildings = []
    for kind, triangles, mat, paint in batches(palette=True):
        if kind != 0 and kind != 1:
            continue
        ok = (triangles[:, :, 1].max(axis=1)>2.) & ~np.isin(mat,[1,2,3,7,13,16,18,19,29,30,31])
        t = triangles[ok]
        cross = np.cross(t[:, 2]-t[:, 0], t[:, 1]-t[:, 0])
        area2 = np.linalg.norm(cross, axis=1)
        keep = area2 > .71
        tint = np.clip(paint[ok], .015, 1.)**2.2
        buildings.append((t[keep], cross[keep]/area2[keep,None], tint[keep], area2[keep]))
    return tuple(np.concatenate(chunk) for chunk in zip(*buildings))


def build():
    t, normal, rgb, area = architecture()
    centres = t.mean(axis=1)
    for key, yaw, origin, soil, host in neighbourhood():
        bits = FRONTAGE[key]
        delta = centres - origin
        inside = (abs(delta[:,0])<127.5) & (abs(delta[:,2])<127.5)
        ix = np.flatnonzero(inside)
        dx, _, dz = delta[ix].T
        own = host[np.rint(256-2*dz).astype(int),np.rint(256+2*dx).astype(int)]
        # Require every point to be beyond a glazed wall. This also prevents
        # long roof faces at the edge of the survey mask intersecting a room.
        tri = t[ix]-origin
        x = tri[:,:,0]*cos(yaw)-tri[:,:,2]*sin(yaw)
        z = tri[:,:,0]*sin(yaw)+tri[:,:,2]*cos(yaw)
        exposed = np.zeros(len(ix),bool)
        for flag, distance in ((1,x),(2,-x),(4,z),(8,-z)):
            if bits & flag:
                exposed |= distance.min(axis=1)>16
        radius = np.hypot(dx,dz)
        ix = ix[~own & exposed & (area[ix]>.71+np.maximum(radius-50,0)*.034)]
        tint = np.column_stack((rgb[ix],np.ones(len(ix)))).astype('<f4')
        data = struct.pack('<3fII',*origin,bits,len(ix)*3) + soil.tobytes()
        data += (t[ix]-origin).tobytes()
        data += normal[ix].repeat(3,axis=0).tobytes()
        data += tint.repeat(3,axis=0).tobytes()
        compressed = struct.pack('<4sI',b'JVG3',len(data))+zlib.compress(data,7)
        (ROOMS/(key+'_vista.jlu')).write_bytes(compressed)
        print(key, len(ix), 'faces,',len(compressed),'bytes')


if __name__ == '__main__':
    build()
