import sys
sys.path.insert(0,'tools/py')
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from pathlib import Path
f=TTFont('qa/noto.ttf',recalcTimestamp=False)
text=''.join(p.read_text() for p in Path('game').rglob('*.gd'))+''.join(map(chr,range(32,127)))
# Room plaques and dials are stored alongside the instance buffers.
import json, zlib
for room in sorted(Path('game/interiors').glob('*.jlu')):
    data=room.read_bytes()
    if data[:4]==b'JIR3':
        header=json.loads(zlib.decompress(data[8:]).split(b'\n',1)[0])
        text+=''.join(label[0] for label in header['labels'])
ss=subset.Subsetter()
ss.populate(text=text)
ss.subset(f)
instantiateVariableFont(f,{'wght':600},inplace=True)
f.save('game/ui/han.ttf')

# Keep the brush face independent of the UI font and its variable axes.
pen = TTFont('tools/typeface/MaShanZheng-Regular.ttf',recalcTimestamp=False)
chars = subset.Subsetter()
chars.populate(text=''.join(p.read_text() for p in Path('game/ui/folio').glob('*.gd')))
chars.subset(pen)
pen.save('game/ui/folio/pen.ttf')
