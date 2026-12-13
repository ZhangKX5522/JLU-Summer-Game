# Run Blender in background with JLU.blend and -P /path/to/this_script.
import bpy, array
from pathlib import Path
base=Path(__file__).resolve().parent
data=[]
for ob in bpy.context.scene.objects:
 if not ob.name.startswith('树 · '):continue
 x,y,z=ob.location
 sx,sy,sz=ob.scale
 species=int(ob.data.name.split('· ')[1].split(' ')[0])%6
 data.append((x,z,-y,sx,sz,sy,ob.rotation_euler.z,species))
data.sort()
print(len(data), data[:4])
array.array('f',(f for row in data for f in row)).tofile(open(base/'trees.raw','wb'))

# Extract landscape plantings as connected material islands before removing
# the low-poly proxies that were intended for the high aerial Blender camera.
import numpy as np,json
shrubs=[]
for ob in bpy.context.scene.objects:
 if ob.type!='MESH' or ob.name.startswith('树 · '):continue
 slots={i:int(m.name[5]) if len(m.name)>5 and m.name[5].isdigit() else 0 for i,m in enumerate(ob.data.materials) if m and m.name.startswith('绿篱')}
 if not slots:continue
 print(ob.name, slots)
 mesh=ob.data
 groups={}
 ids=np.empty(len(mesh.polygons),'i')
 mesh.polygons.foreach_get("material_index",ids)
 for k in np.flatnonzero(np.isin(ids,list(slots))):
  face=mesh.polygons[int(k)]
  a=face.vertices
  if len(a)!=4 and len(a)<6: continue
  choices={groups[i] for i in a if i in groups}
  owner=min(choices) if choices else min(a)
  for i in a:groups[i]=owner
 # Batch.ball meshes are built in scanline order, so every face following
 # the first has an edge in the current island.
 islands={}
 for i,owner in groups.items():islands.setdefault(owner,[]).append(i)
 tag={groups[f.vertices[0]]:slots[f.material_index] for f in (mesh.polygons[int(k)] for k in np.flatnonzero(np.isin(ids,list(slots)))) if f.vertices[0] in groups}
 stats={}
 for owner,verts in islands.items():
  if len(verts)<8:continue
  p=np.array([tuple(ob.matrix_world@mesh.vertices[i].co) for i in verts])
  center=p.mean(0);half=(p.max(0)-p.min(0))*.5
  if half[2]<.055:continue
  if len(verts)==8:
   # Recover the two local half axes of rotated rectangular flower beds.
   axes=((p[1]-p[0])*.5,(p[2]-p[1])*.5)
   shrubs.append([ob.name,tag[owner],8,*center,*half,*axes[0][:2],*axes[1][:2]])
  else:shrubs.append([ob.name,tag[owner],len(verts),*center,*half])
  stats[len(verts)]=stats.get(len(verts),0)+1
 print(stats)
(base/'shrubs.json').write_text(json.dumps(shrubs,ensure_ascii=False))
print('Shrubs',len(shrubs))
