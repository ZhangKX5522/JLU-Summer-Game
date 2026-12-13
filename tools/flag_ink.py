"""Draw the white print layers on the blue university flags, in a 3:2 field.

The original project inscription is applied separately by the material. Draw
the fine seal and lettering from curves so no photograph or font is bundled.
Visual reference: https://www.jlu.edu.cn/info/1010/7274.htm
"""
from math import sin, cos, radians
from pathlib import Path
from PIL import Image, ImageDraw

S = 8
image = Image.new("L", (720*S, 480*S))
p = ImageDraw.Draw(image)
x0, y0 = 157, 110


def line(pts, width):
    p.line([(round(u*S),round(v*S)) for u,v in pts],255,round(S*width),joint="curve")


# Single-stroke capitals in a 10 by 14 unit design square.
glyphs = {
    "J":[[(2,0),(8,0),(8,11),(7,13),(5,14),(3,14),(1,13),(0,11)]],
    "I":[[(5,0),(5,14)]],
    "L":[[(1,0),(1,14),(10,14)]],
    "N":[[(0,14),(0,0),(10,14),(10,0)]],
    "U":[[(0,0),(0,10),(1,13),(3,14),(7,14),(9,13),(10,10),(10,0)]],
    "V":[[(0,0),(5,14),(10,0)]],
    "E":[[(10,0),(0,0),(0,14),(10,14)],[(0,7),(9,7)]],
    "R":[[(0,14),(0,0),(7,0),(10,2),(10,5),(7,7),(0,7)],[(5,7),(10,14)]],
    "S":[[(10,3),(9,1),(7,0),(3,0),(1,1),(0,3),(0,5),(2,6),(8,8),(10,9),
          (10,11),(9,13),(7,14),(3,14),(1,13),(0,11)]],
    "T":[[(0,0),(10,0)],[(5,0),(5,14)]],
    "Y":[[(0,0),(5,8),(10,0)],[(5,8),(5,14)]],
    "C":[[(10,4),(9,1),(7,0),(3,0),(1,1),(0,4),(0,10),(1,13),(3,14),(7,14),(9,13),(10,10)]],
    "H":[[(0,0),(0,14)],[(0,7),(10,7)],[(10,0),(10,14)]],
    "A":[[(0,14),(5,0),(10,14)],[(2,9),(8,9)]],
    "1":[[(1,4),(6,0),(6,14)]],
    "9":[[(0,14),(7,14),(9,12),(9,2),(7,0),(2,0),(0,2),(0,6),(2,8),(9,8)]],
    "4":[[(8,14),(8,0),(0,10),(10,10)]],
    "6":[[(9,0),(3,0),(0,3),(0,12),(2,14),(7,14),(9,12),(9,8),(7,6),(1,6)]],
}


def letter(c,x,y,w,h,d=0.,stroke=1.65):
    a,b=cos(d),sin(d)
    if c==" ":
        return
    if c=="•":
        p.ellipse(((x-1.5)*S,(y-1.5)*S,(x+1.5)*S,(y+1.5)*S),255)
        return
    for segments in glyphs[c]:
        pts=[]
        for i,j in segments:
            u,v=(i-5)*w/10,(j-7)*h/14
            pts.append((x+u*a-v*b,y+u*b+v*a))
        line(pts,stroke)


word="JILIN UNIVERSITY"
for i,c in enumerate(word):
    letter(c,380+(i-(len(word)-1)*.5)*24,330,11.7,14.4,stroke=1.79)
for r,width in [(55.,3.3),(30.,2.4)]:
    p.ellipse(((x0-r)*S,(y0-r)*S,(x0+r)*S,(y0+r)*S),outline=255,width=round(width*S))
ring="JILIN UNIVERSITY • CHINA"
for i,c in enumerate(ring):
    a=radians(-104.+208.*i/(len(ring)-1))
    letter(c,x0+sin(a)*41.5,y0-cos(a)*41.5,5.35,11.95,a,1.2)
for i,c in enumerate("1946"):
    letter(c,x0+(i-1.5)*6,y0-20.9,3.2,5.45,stroke=.93)
line([(x0-17,y0),(x0-17,y0-14),(x0+17,y0-14),(x0+17,y0-6)],1.75)
line([(x0,y0-14),(x0,y0+16)],1.65)
p.arc(((x0-17)*S,(y0-9)*S,(x0+17)*S,(y0+25)*S),0,180,255,round(1.8*S))
wing=[(-23,-2),(-12,3),(-8,3),(-3,-3),(3,-4),(0,1),(7,-4),(23,-8),
      (16,0),(6,5),(22,1),(17,6),(6,9),(-7,8),(-18,4)]
p.polygon([((x0+x)*S,(y0+y)*S) for x,y in wing],255)
p.ellipse(((x0+11)*S,(y0-2)*S,(x0+14)*S,(y0+1)*S),0)
image.resize((2160,1440),Image.Resampling.LANCZOS).save(
    Path(__file__).resolve().parents[1]/"game/world/school_ink.png",optimize=True)
