"""Bake 1 m landscape weights from the collision survey (no aerial color maps).
Channel R added elevation in centimetres, G original level, B turf occupancy, A road edge distance.
"""
from pathlib import Path
import subprocess,numpy as np,json
read=lambda p:subprocess.check_output(['zstd','-q','-d','-c',p])
s=np.frombuffer(read('game/world/survey.jlu'),'B').reshape(4096,6144,2)
h=s[::2,::2,0];kind=s[::2,::2,1]
y,x=np.ogrid[-256:1792,-1792:1280]
def soften(z,n=1):
 z=z.astype('f')
 for j in range(n):
  for axis in range(2):
   z=z*.5+.25*(np.roll(z,1,axis)+np.roll(z,-1,axis))
 return z
def inside(z,n):
 z=z.copy()
 age=np.zeros(z.shape,'B')
 for i in range(n):
  age+=z
  a=z.copy()
  for axis in range(2):z&=np.roll(a,1,axis)&np.roll(a,-1,axis)
  if i%3==2:
   a=z.copy()
   for k in [1,-1]:
    b=np.roll(a,k,axis=0)
    z&=np.roll(b,1,axis=1)&np.roll(b,-1,axis=1)
 return soften(age,2)
def fade(a,b,v):
 t=np.clip((v-a)/(b-a),0,1)
 return t*t*(3-2*t)
valid=(kind==1)&(h<86)&(x>-1540)&(x<374)&(y>1)&(y<1355)
# Keep arid strips, stadium markings, pavements, ramps and built-up beds level.
cutouts=[(-116,620,233,86,0),(-116,729,150,113,0),(-325,717,126,188,-10.4),(-426,1146,142,201,-9),(-724,464,180,100,0),(0,188,139,161,0),(0,57,32,114,0),(54,786,27,13,-23.49)]
from court_layout import clearance
cutouts.extend(clearance())
# Footprints of the paved thresholds in the facade batches (Blender XY).
cutouts.extend([
 (-956.579,1085.67,15.1,2.71,55.6),(-888.442,1112.558,9.55,3.65,-34.4),
 (-323.154,956.956,12.5,2.03,-9),(-361.299,914.48,12.5,3.65,81),
 (-334.223,861.502,10.35,3.65,-9),(-293.859,903.799,10.35,1.37,81),
 (-906.025,751.842,10.52,3.65,-9),(-882.422,798.2,15.63,3.65,81),
 (-930.608,816.757,8.19,3.65,81),(-657.504,752.458,13.15,3.65,-9),
 (-694.492,735.566,12.05,3.65,81),(-1404.263,990.452,19.55,2.36,-32.6),
 (-1139.625,907.086,29.36,4.61,-34.4)])
for x0,y0,w,d,a in cutouts:
 c=np.cos(np.radians(a));sn=np.sin(np.radians(a))
 valid&=~((abs((x-x0)*c+(y-y0)*sn)<w*.5)&(abs((y-y0)*c-(x-x0)*sn)<d*.5))
for i in [0,1]:
 for j in [0,1]:valid&=(s[i::2,j::2,1]==1)
for u,v in json.loads(Path('game/street/willows.txt').read_text()):
 valid &= ((x-u)**2+(y-v)**2>3.58**2)
outside=inside(valid,16)
unobstructed=fade(.88,13.45,outside)
# Asymmetric hummocks at several scales, shallow enough to traverse by bicycle.
xx=x.astype('f');yy=y.astype('f')
ridge=(.43+.19*np.sin(.118*xx+.072*yy+np.sin(.048*yy))+.128*np.sin(.154*yy-.214*xx)+.142*np.cos(.21*xx+.059*yy)+.054*np.cos(.303*xx-.41*yy)+.042*np.cos(.433*xx+.236*yy))
# Low, winding crests break up the long axis of the lawn. Blend the
# smaller ripples into the interior so kerbs, seats and entries stay flat.
cross=np.sin(.319*xx+.118*yy+1.47*np.sin(.102*yy))
hummock=.059*cross*np.cos(.278*yy-.183*xx)+.026*np.sin(.602*yy+.311*xx)
elev=np.clip((ridge-.04)*2.21+hummock,0,2.12)*unobstructed
# Two broad swells replace the short meadow ripples on the south lawn.
lawn=(1-fade(128,138,np.abs(xx-6)))*(1-fade(49,55,np.abs(yy-380)))
mounds=1.36*np.exp(-((xx-66)/36)**2-((yy-378)/28)**2)+1.21*np.exp(-((xx+14)/34)**2-((yy-365)/28)**2)
elev+=lawn*(unobstructed*(.15+.17*ridge+mounds)-elev)
# Smooth out slight changes at the edges of the two underlying grass layers.
elev=soften(elev,2)*fade(.7,3.5,outside)
cover=fade(.28,1.55,soften(valid,1)*1.65)
road=inside(kind==2,9)
out=np.empty((*h.shape,4),'B')
out[:,:,0]=np.rint(elev*100)
out[:,:,1]=h
out[:,:,2]=np.rint(cover*255)
out[:,:,3]=np.rint(road*27)
buf=out.tobytes()
Path('game/world/land.jlu').write_bytes(subprocess.check_output(['zstd','-q','-7','-c'],input=buf))
print('Peak',elev.max(),'m, grass',valid.sum(),'sqm, raised',(elev>.045).sum(),'sqm')
