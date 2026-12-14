import sys
sys.path.insert(0,'tools/py')
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from pathlib import Path
f=TTFont('qa/noto.ttf',recalcTimestamp=False)
text=''.join(p.read_text() for p in Path('game').rglob('*.gd'))+''.join(map(chr,range(32,127)))
ss=subset.Subsetter()
ss.populate(text=text)
ss.subset(f)
instantiateVariableFont(f,{'wght':600},inplace=True)
f.save('game/ui/han.ttf')
