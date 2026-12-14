"""Build the title seal from the bundled OFL font."""
from pathlib import Path
import sys
sys.path.insert(0,'tools/py')
from fontTools import subset
from fontTools.ttLib import TTFont
font=TTFont("tools/typeface/MaShanZheng-Regular.ttf",recalcTimestamp=False)
ss=subset.Subsetter()
ss.populate(text="吉大")
ss.subset(font)
font.save("game/ui/title.ttf")
