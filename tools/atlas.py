"""Render the overhead map from the same ground survey used for walking."""
from pathlib import Path
import subprocess
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
import math

def load(name,shape):
    return np.frombuffer(subprocess.check_output(['zstd','-q','-dc',str(Path('game/world')/name)]),'B').reshape(shape)

s=load('survey.jlu',(4096,6144,2))[...,1]
shade=load('crown.jlu',(2048,3072))
# Separate roads, footpaths, building shadows and shoreline before reducing.
base=Image.fromarray(s)
def mask(code):
    return base.point(lambda i:255 if i==code else 0)
paper=Image.new('RGB',base.size,'#233d39')
water=mask(6)
street=mask(2)
house=mask(4)
walk=mask(3)
paper.paste('#425852',mask=walk)
paper.paste('#30545e',mask=water.filter(ImageFilter.MaxFilter(5)))
paper.paste('#257486',mask=water)
paper.paste('#162f32',mask=street.filter(ImageFilter.MaxFilter(5)))
paper.paste('#a9b7a9',mask=street)
paper.paste('#15292f',(6,9,6150,4105),house)
paper.paste('#859493',mask=house.filter(ImageFilter.MaxFilter(3)))
paper.paste('#5a6d6e',mask=house)
im=paper.resize((3072,2048),Image.Resampling.LANCZOS)
out=np.asarray(im).astype('f')
out*=1.-.54*shade[:,:,None]/255.
im=Image.fromarray(out.astype('uint8'))
draw=ImageDraw.Draw(im)
def point(x,y):return (round(x+1792),round(y+256))
def field(x,y,a,full=False):
    c=math.cos(a);t=math.sin(a)
    def pt(u,v):return point(x+u*c-v*t,y+u*t+v*c)
    def poly(pts,color):draw.polygon([pt(*q) for q in pts],fill=color)
    if full:
        for r,col in [(47,'#507c90'),(37,'#3e6056')]:
            poly([(r*math.cos(k*math.pi/32),r*math.sin(k*math.pi/32)+(42 if k<=32 else -42)) for k in range(66)],col)
    def rect(w,l):return [(-w,-l),(w,-l),(w,l),(-w,l)]
    poly(rect(34,52),'#47705c')
    for path in [rect(34,52)+[(-34,-52)],[(-34,0),(34,0)]]+[[(-20,k*52),(-20,k*36),(20,k*36),(20,k*52)] for k in [-1,1]]:
        draw.line([pt(*q) for q in path],fill='#779789')
    u,v=pt(0,0)
    draw.ellipse((u-9,v-9,u+9,v+9),outline='#779789')
field(-325,717,math.radians(-10.4),True)
for x in [-171,-61]:field(x,620,math.pi/2)
def court(x,y,a):
    c,t=math.cos(a),math.sin(a)
    def pt(u,v):return point(x+u*c-v*t,y+u*t+v*c)
    draw.polygon([pt(-7.5,-14),pt(7.5,-14),pt(7.5,14),pt(-7.5,14)],fill='#34566a',outline='#697e79')
    draw.line([pt(-7.5,0),pt(7.5,0)],fill='#697e79')
for i in range(8):
    for j in range(3):court(-177.25+17.5*i,697+j*33,0.)
for i in range(6):
    for j in range(2):court(-495+18*i+5*j,575+j*33,-.13)
im.save('game/ui/atlas.png',optimize=True)
