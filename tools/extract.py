"""Run in Blender with JLU.blend open. Export static surfaces, colliders and the survey for the game."""
import bpy,os,numpy as np
from collections import defaultdict
from pathlib import Path
root=Path(__file__).resolve().parent.parent
tmp=root/'qa'
bpy.context.scene.frame_set(1)
import sys
sys.dont_write_bytecode=True
sys.path.insert(0,str(root/'tools'))
import signs,reveals,riprap,terrace,finishes18
terrace.write(root)
import steps17
walking=steps17.Walking()
windows=0
import scene17
scene17.apply(root)
# Share the north facade and the two blocks on Qiushi Road with the flight.
sys.path.insert(0,str(Path(os.environ.get('JLU_MODELS',root.parent/'JLU-Campus-Blender'))/'source'))
import rixin23
rixin23.replace(root)
import rixin24,lv24,stadium24,bank24
rixin24.apply(root)
bank24.apply(root)
lv24.apply(root)
stadium24.apply(root)
import align_central,align_ding17,align_law17,align_grade17,align_portals18
(tmp/'palette.txt').write_text('\n'.join(x.name for x in bpy.data.materials if x.users))
chunks=defaultdict(list);coll=[];mapdata=[];car_bodies=[]
def params(m):
 s=m.name
 n=m.node_tree.nodes.get("Principled BSDF")
 rgb=m.diffuse_color[:3];rough=m.roughness;met=m.metallic
 if n:
  rough=n.inputs['Roughness'].default_value;met=n.inputs['Metallic'].default_value
  rgb=n.inputs[0].default_value[:3]
  for l in n.inputs[0].links:
   if l.from_node.type=='VALTORGB':
    rgb=np.mean([x.color[:3] for x in l.from_node.color_ramp.elements],axis=0)
 t=0
 if s.startswith('南苑花序 · '):t=31
 elif s.startswith('柳树 · 黑褐老枝'):t=24
 elif s.startswith('球场 · 包塑菱网'):t=23
 elif s.startswith('北清湖 · 横铺防腐木'):t=22
 elif s.startswith(('草甸','修剪的草地','球场人造草皮','鼎新楼 | 阶边草坡')):t=1
 elif s.startswith(('柏油','沥青路')):t=2
 elif s.startswith(('火烧花岗岩','红陶步道','东区步道','学院步道','广场 ·','陶土铺装')):t=3
 elif any(a in s for a in ['砖','米色面砖','红陶墙']):t=4
 elif s.startswith('车漆'):t=20
 elif s.startswith(('茶灰色玻璃','汽车夹层玻璃')):t=21
 elif any(a in s for a in ['乳白玻璃','灯管','灯罩','门灯']):t=14
 elif any(a in s for a in ['铜字','鎏金楼名','匾额 ·','楼名字牌']):t=16
 elif any(a in s for a in ['木纹铝板','木纹肋板']):t=17
 elif any(a in s for a in ['玻璃','外窗反射','中空幕墙','深蓝曲面','蓝色幕墙','体育馆幕墙']) and '灯' not in s:t=5
 elif '微澜' in s:t=6
 elif s.startswith(('叶脉','绿篱','夏草','苇 ','嫩叶')):t=7
 elif '泰山石' in s:t=8;rgb=(.62,.586,.50)
 elif '五星红旗' in s:t=9
 elif '方阵旗' in s:t=10
 elif '喷泉 · 水滴' in s:t=11
 elif any(a in s for a in ['黄石','挑檐','花岗岩','墙','砂岩','暖灰','板岩','外墙','曲面石','石材','水泥','混凝土','灰石','涂料','石灰','石子','陶板','勒脚','细凿基座','灰白','白灰','灰色磨光石','檐口','压顶','石板']):t=12
 elif any(a in s for a in ['标线','交通黄']):t=13
 elif any(a in s for a in ['乳白玻璃','灯管','灯罩','门灯']):t=14
 scan=finishes18.finish(s)
 if scan and t in (0,4,7,12,17,24):t=scan
 return [*rgb,t,rough,met]
def fetch(col,field,n,dtype='f'):
 out=np.empty(len(col)*n,dtype=dtype);col.foreach_get(field,out);return out.reshape(-1,n)
for ob in bpy.context.scene.objects:
 name=ob.name
 if ob.type!='MESH' or name.startswith(('校园人物','树 ·','长椅','篮球 ·','足球 ·','草叶 ·')):continue
 mesh=ob.data
 if not len(mesh.polygons):continue
 p=fetch(mesh.vertices,'co',3)
 mat=np.asarray(ob.matrix_world,'f')
 p=p@mat[:3,:3].T+mat[:3,3]
 p=p[:,[0,2,1]].copy();p[:,2]*=-1
 f=fetch(mesh.loop_triangles,'vertices',3,np.int32)
 vs=p[f];e1=vs[:,1]-vs[:,0];e2=vs[:,2]-vs[:,0]
 norm=np.cross(e1,e2);area=np.linalg.norm(norm,axis=1)
 norm/=np.maximum(area,1e-10)[:,None]
 mi=fetch(mesh.loop_triangles,'material_index',1,np.int32).ravel()
 mdata=np.array([params(m) for m in mesh.materials],np.float32)[mi]
 ids=mdata[:,3]
 uv=np.zeros((len(f),3,2),np.float32)
 if mesh.uv_layers:
  uv=fetch(mesh.uv_layers.active.data,'uv',2)[fetch(mesh.loop_triangles,'loops',3,np.int32)]
  uv[:,:,1]=1.-uv[:,:,1]
 if '风浪位移' in name:
  # Border loop guards the water. It has no visible geometry.
  n=(len(p)-1)//104
  edge=p[-n:];q=np.roll(edge,-1,axis=0)
  lo=edge.copy();hi=edge.copy();a=q.copy();b=q.copy()
  lo[:,1]=a[:,1]=-.6;hi[:,1]=b[:,1]=1.6
  coll.extend([np.stack([lo,hi,a],1),np.stack([hi,b,a],1)])
 y=vs[:,:,1];bot=y.min(1);top=y.max(1);cen=vs.mean(1)
 # Project only static vehicle bodywork, excluding glass and animated traffic.
 shell=(ids==20)&(bot<1.3)&(top>.32)&(area>.015)
 if shell.any():car_bodies.append(vs[shell][:,:,[0,2]]*[1,-1])
 solid=(top>.37)&(bot<3.6)&(top-bot>.32)&(area>.018)&(abs(norm[:,1])<.72)&~np.isin(ids,[6,7,9,10,11,13,30])
 if name.startswith(('南清湖 · 清湖题石','晏湖 · 晏湖题石')):
  solid=(top>.03)&(area>.0000001)
 # Exact silhouettes for motion, including the full kerb and ramp profile.
 treads=None
 entry=next((mod for mod in (align_ding17,align_law17,align_portals18) if mod.is_entry(name)),None)
 if entry:
  treads=entry.walkable(name,vs,norm,mi,mesh)
  walking.add(name,vs[treads],5)
  solid=entry.solid(name,vs,norm,mi,mesh,solid)
 elif name.startswith(('北清湖 · 环湖木栈道面层','球场 · 曲线木栈道','北清湖 · 接驳步阶')):
  walking.add(name,vs[norm[:,1]>.8],3)
 elif name==align_grade17.STONE:
  walking.add(name,vs[norm[:,1]>.6],6)
  solid[:]=False
 elif name.startswith('院落 · '):
  # Only the inclined approach triangles override the regular height grid.
  ramps=(top-bot>.001)&(norm[:,1]>.90)&(top<.32)&(bot>.015)
  walking.add(name,vs[ramps],3)
 elif name.startswith(('校园路网 · 人行道','校园路网 · 铺地顺坡收口')):
  walking.add(name,vs[norm[:,1]>.55],3)
 elif name.startswith('校园路网 · 变宽'):
  walking.add(name,vs[(ids==2)&(norm[:,1]>.7)],2)
 elif name.startswith(('中心运动场 · 上台步阶','鼎新大讲堂 · 西入口踏步')):
  treads=norm[:,1]>.995
  walking.add(name,vs[treads],5)
  solid[:]=False
 elif name.startswith('中心图书馆 · 北侧'):
  solid[:]=False
  coll.append(align_central.collision())
 else:treads=walking.standard(name,vs,norm,mi,mesh,f,solid)
 # Remove the aerial bicycle silhouettes embedded in Jingxin's building mesh.
 old_bikes=np.zeros(len(f),dtype=bool)
 if name.startswith('敬信楼 ｜'):
  local=fetch(mesh.vertices,'co',3)[f].mean(1)
  old_bikes=(np.abs(local[:,1]+80.39)<1.33)&(local[:,2]<1.28)&(np.abs(local[:,0])>3.58)&(np.abs(local[:,0])<15.51)
  # The three short risers are walkable, the actual door remains solid.
  stairs=(np.abs(local[:,0]+.55)<4.3)&(local[:,1]<-77.51)&(local[:,1]>-79.45)&(top<=.481)
  solid &= ~(old_bikes|stairs)
  print('Jingxin bike replacement',int(old_bikes.sum()))
 if name.startswith(('外围 · 栏杆','外围 · 标线')):
  # Continuous plinths carry collision. Individual balusters add no detail
  # to the swept capsule but would add thousands of redundant test faces.
  solid[:]=False
 if not name.startswith(('湖岸 ·','西北门 · 细叶','五月花 · 水柱','老行政楼前')):
  coll.append(vs[solid][:,::-1])
 # The ground sampling mask also drives minimap, AO and prop placement.
 wall=(top>3.45)&(top<81)&(area>.6)&(abs(norm[:,1])>.57)&(ids!=7)&(ids!=30)&(ids!=11)
 ground=(ids!=30)&(top<.35)&((area>.76)|(ids==6))&(abs(norm[:,1])>.85)
 # Narrow joints and stone borders must still register as paved ground.
 if (name.startswith(('校园路网 · 铺地顺坡收口','校园路网 · 人行道','校园路网 · 变宽','明志路 · 球场',
                      '求实路 · 北侧园路','逸夫图书馆 · 东侧停车带','院落 · ','外围 · '))
     or name.endswith('舍 · 鼎新东路石材前庭')):
  ground|=(top<.36)&(area>.003)&(norm[:,1]>.57)&np.isin(ids,[2,3,12])
 if treads is not None:
  # Keep the walking footprint clear of turf but do not extend the first
  # two risers by the half-metre survey's rounding error.
  ground[treads]=False
  floor=vs[treads][:,:,[0,2]].reshape(-1,6)
  if len(floor):mapdata.append(np.column_stack((floor,np.full(len(floor),3),np.full(len(floor),.054))))
 l=wall|ground
 if l.any():
  surface_ids=ids[l].copy()
  if name.startswith('南苑花坛 · 磨面'):
   # Keep the raised soil walkable and plantable, without tinting it like lawn.
   soil=np.array([m.name.startswith('南苑 · 种植土') for m in mesh.materials])
   surface_ids[soil[mi[l]]]=1
  mapdata.append(np.column_stack((vs[l][:,:,[0,2]].reshape((-1,6)),surface_ids,top[l])))
 if name.startswith(('吉大校名石','JILIN UNIVERSITY','东门 · 中央题名石','东门 · 四字校名')):continue
 # Rework the low-poly rock border without touching the survey or collision.
 gravel=name.startswith('清湖 · 环湖步道 · 北岸浅滩')
 if name.startswith('清湖 · 环湖步道'):
  rocks=np.array([m.name.startswith(('灰白花岗岩','灰石压顶')) for m in mesh.materials])[mi]&(cen[:,1]<.83)
  ids[rocks]=18.
  ids[np.array([m.name.startswith('覆盖木屑') for m in mesh.materials])[mi]]=19.
  print('Shore rock faces',int(rocks.sum()))
 # Single layer ground, no sides. Stream high and low detail separately.
 small=(ids==30)|(ids==18)|(area<.016)|(ids==7)|(ids==11)
 if name.startswith(("南苑花坛 · 磨面","鼎新 · 魏碑","清湖题石","校园路网 · 铺地顺坡收口","院落 · ","外围 · ")):small[:]=False
 small[ids==29]=False
 if '公寓' in name:
  small[ids==16]=False
 if name.startswith(('草叶','西北门 · 细叶','湖岸 ·','老行政楼前')):small[:]=True
 if name.startswith(('五月花 · 水柱',)):small[:]=True
 special=np.select([ids==22,ids==5,ids==6,np.isin(ids,[8,9,10]),ids==11,small],[7,5,2,3,4,1],default=0)
 # The small stones have their own smooth normals. Keep them in the
 # short-range detail pass and reserve curved subdivision for boulders.
 if gravel:special[:]=6
 if name.startswith('公寓窗扇 · '):special[:]=6
 special[ids==23]=1
 cell=np.floor(cen[:,[0,2]]/112.).astype(int)
 windows+=reveals.panes(vs,norm,ids,bot,top,area,uv,mdata,cell,chunks)
 val=(cell[:,0]+32)*1024+(cell[:,1]+32)*8+special
 norm3=np.repeat(norm[:,None,:],3,axis=1)
 if name.startswith(('南苑花坛 · 林下矮植','五星红旗','蓝旗','清湖南岸','清湖北岸','东区湖面')):
  norm3=fetch(mesh.vertices,'normal',3)[f][:,:,[0,2,1]].copy();norm3[:,:,2]*=-1
 if name.startswith('清湖 · 环湖步道'):
  smooth=fetch(mesh.vertices,'normal',3)[f][:,:,[0,2,1]].copy();smooth[:,:,2]*=-1
  norm3[rocks]=smooth[rocks]
 if (ids==29).any():
  smooth=fetch(mesh.vertices,'normal',3)[f][:,:,[0,2,1]].copy()
  smooth[:,:,2]*=-1
  # Keep the cut inscription planar. Sharing normals with the walls of the
  # recessed strokes would send dark fans across the polished face.
  rim=(ids==29)&np.asarray([m.name.startswith('清湖题石 · 风化侧棱') for m in mesh.materials])[mi]
  norm3[rim]=smooth[rim]
 if name.startswith(('五星红旗','蓝旗')):
  # Store local drape reference, then animate in the wind shader.
  width=3.8 if '五星' in name else 3.18
  vs[:,:,0]=round(float(p[:,0].min()))+.062+width*uv[:,:,0]
  vs[:,:,2]=-136.-uv[:,:,0]*.47
  vs[:,:,1]=(20.79 if '五星' in name else 18.04)-uv[:,:,1]*width*2/3.-.24*uv[:,:,0]
  norm3[:]=[0,0,1]
 rgb=np.clip(mdata[:,:3],.0001,1.)**(1/2.2)
 colors=np.column_stack([rgb,mdata[:,3]/255.]).astype('f')
 uv0=mdata[:,4:]
 kerb_uv=None
 if name.startswith('校园路网 · 人行道'):
  # Only the Batch of continuous walk rings. Keep granite ID 12 and the
  # standard roughness/metalness pair for unrelated architectural stone.
  import kerbs38
  sides=np.array([m.name.startswith('路缘 · 灰石立面') for m in mesh.materials])
  index=fetch(mesh.polygons,'material_index',1,np.int32).ravel()
  first=fetch(mesh.polygons,'loop_start',1,np.int32).ravel()[sides[index]]
  loops=fetch(mesh.loops,'vertex_index',1,np.int32).ravel()
  if len(first):
   edges=p[loops[first[:,None]+[0,1]]]
   kerb=(ids==12)&np.array([m.name.startswith('路缘 · ') for m in mesh.materials])[mi]
   kerb_uv=np.repeat(uv0[:,None,:],3,1)
   kerb_uv[kerb]=kerbs38.coordinates(edges,vs[kerb])
 # Court faces use the existing UV pair for pattern and laying angle.
 # A value above 1 distinguishes this from ordinary roughness/metalness.
 if name.startswith('院落 · ') or (name.startswith('南苑') and
          any(m.name.startswith('火烧花岗岩 · 南苑灰地砖') for m in mesh.materials)):
  axis=next((deg for key,deg in [('鼎新大讲堂',0.),('宋治平',6.),('唐敖庆',-34.4),('湖畔',-10.3),
   ('匡亚明',-10.),('南苑6',-31.),('南苑7',-19.),('南苑8',-13.),
   ('南苑9',-14.)] if key in name),-9.)
  kinds=np.array([3. if m.name.startswith(('红陶步道','火烧花岗岩 · 南苑灰地砖')) else
                  4. if '压边' in m.name or '砾带' in m.name else 2.
                  for m in mesh.materials])
  local=ids==3
  if not name.startswith('院落 · '):
   local&=np.array([m.name.startswith('火烧花岗岩 · 南苑灰地砖') for m in mesh.materials])[mi]
  uv0[local,0]=kinds[mi[local]]
  uv0[local,1]=np.radians(axis)
  if name.startswith('院落 · 南苑'):
   # The paving fields follow the diagonal through the paired blocks.
   centre=local&np.array([m.name.startswith('火烧花岗岩 · 南苑庭心') for m in mesh.materials])[mi]
   uv0[centre,1]=np.arctan2(-44.9,202.)
   uv0[centre,0]=5.
 # Flat triangles mapped to Godot clockwise winding.
 skip=np.array([m.name.startswith(('绿篱','金盏菊','百日菊','矮牵牛','一串红','鼠尾草')) or (name.startswith('湖岸 ·') and m.name.startswith(('覆盖木屑','铸铁','苇 '))) for m in mesh.materials])[mi]
 for v in np.unique(val):
  keep=~skip&~old_bikes&(val==v)&(area>.000004)
  if name.startswith('清湖 · 环湖步道') and not gravel and (keep&rocks).any():
   k=keep&rocks
   riprap.weather(vs[k],norm3[k],chunks[int(v)])
   keep &= ~rocks
  if keep.any():
   kind=int(v)%8
   surface_uv=uv[keep][:,::-1] if kind==7 else np.repeat(uv0[keep,None,:],3,1)
   if kerb_uv is not None:surface_uv=kerb_uv[keep][:,::-1]
   if (ids[keep]==30).any():
    leaf=ids[keep]==30
    surface_uv[leaf]=uv[keep][:,::-1][leaf]
   chunks[int(v)].append((vs[keep][:,::-1],norm3[keep][:,::-1],np.repeat(colors[keep,None,:],3,1),surface_uv,uv[keep][:,::-1] if kind in (3,5) else None))
walking.write(root)
# Local ground replaces the full-campus plane after it has populated the survey.
ground=terrace.ground()
part=0
for key,items in chunks.items():
 updated=[]
 for data in items:
  if np.ptp(data[0][...,0])>9500:
   points=ground[part::2,::-1].copy()
   part+=1
   terrace.lift(points)
   updated.append((points,*(None if a is None else np.broadcast_to(a[:1],(len(points),3,a.shape[2])) for a in data[1:])))
   continue
  updated.extend(terrace.fit(data))
 chunks[key]=updated
assert part==2
with open(tmp/'campus.raw','wb') as out:
 def num(i):out.write(int(i).to_bytes(4,'little'))
 num(len(chunks))
 for v,group in sorted(chunks.items()):
  num(v%8);num(sum(len(data[0])*3 for data in group))
  for i in range(5 if v%8 in (3,5) else 4):
   for item in group:out.write(item[i].astype('<f').tobytes())
 solid=np.concatenate(coll)
 terrace.lift(solid)
 num(len(solid)*3);out.write(solid.astype('<f').tobytes())
 np.save(tmp/'mapdata.npy',np.concatenate(mapdata))
 np.save(tmp/'cars38.npy',np.concatenate(car_bodies))
 print('Window returns',windows)
 print('Chunks',len(chunks),'Triangles',sum(len(x[0]) for g in chunks.values() for x in g),'Collision faces',len(solid))
