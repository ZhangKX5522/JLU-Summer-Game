"""Render the print mask once. Use the same Noto Sans SC source as subset.py."""
from pathlib import Path
from io import BytesIO
import sys
sys.path.insert(0,'tools/py')
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools import subset
from PIL import Image, ImageDraw, ImageFont

TEXT='攻坚突破，发力冲刺，加快建设中国特色世界一流大学'

def main():
    font=TTFont('qa/noto.ttf')
    assert all(ord(c) in font.getBestCmap() for c in TEXT)
    use=subset.Subsetter()
    use.populate(text=TEXT)
    use.subset(font)
    instantiateVariableFont(font,{'wght':730},inplace=True)
    data=BytesIO()
    font.save(data)
    data.seek(0)
    scale=3
    face=ImageFont.truetype(data,152*scale)
    # The actual banner sets the three clauses apart with spaces.
    widths=[(.42 if c=='，' else 1.) for c in TEXT]
    pitch=3600*scale/sum(widths)
    x=248*scale
    im=Image.new('L',(4096*scale,204*scale))
    d=ImageDraw.Draw(im)
    for c,w in zip(TEXT,widths):
        if c!='，':
            left,top,right,bottom=face.getbbox(c)
            d.text((x+(pitch-left-right)*.5,(im.height-top-bottom)*.5),c,255,font=face)
        x+=w*pitch
    im.resize((4096,204),Image.Resampling.LANCZOS).save('game/facade/dingxin_banner.png',optimize=True)
if __name__=='__main__':main()
