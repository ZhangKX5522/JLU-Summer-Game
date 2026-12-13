"""Rebuild only the already-signed buildings in Blender's transient scene.
The primary data is never saved. No modifications to Campus or the .blend.
"""
import bpy,os,random,re,sys,types
from pathlib import Path
sys.dont_write_bytecode=True
def regenerate(root):
 src=Path(os.environ.get("C",root.parent/"JLU-Campus-Blender"))/"source"
 sys.path.insert(0,str(src))
 font=root/"tools/typeface/MaShanZheng-Regular.ttf"
 assert font.exists()
 bpy.context.preferences.view.language="en_US"
 bpy.context.preferences.view.use_translate_new_dataname=False
 import core
 before={o.name:o for o in bpy.context.scene.objects}
 materials={m.name:m for m in bpy.data.materials}
 core.font_file=lambda chinese=True:str(font)
 def flight(module):
  path=src/(module+'.py')
  s=path.read_text().replace('/System/Library/Fonts/Supplemental/Songti.ttc',str(font))
  if module=='gym':s=s.replace("fp=next((p for p in choices if os.path.isfile(p)),None)","fp="+repr(str(font))).replace('shape.resolution_u=4','shape.resolution_u=6')
  if module=='east_core':
   s=s.replace('data.resolution_u=3','data.resolution_u=4').replace('for i,ch in enumerate(text):','print("MaShanZheng",text)\n        for i,ch in enumerate(text):')
  if module=='southeast':s=s.replace('data.resolution_u=3','data.resolution_u=4').replace('for i,ch in enumerate(text):','print("MaShanZheng",text)\n    for i,ch in enumerate(text):')
  mod=types.ModuleType(module)
  mod.__file__=str(path)
  exec(compile(s,str(path),'exec'),mod.__dict__)
  return mod
 random.seed(1213)
 print("MaShanZheng 敬信楼")
 flight("jingxin").build()
 print("MaShanZheng 宋治平体育馆")
 flight("gym").song()
 flight("east_core").build()
 flight("southeast").build()
 bpy.context.view_layer.update()
 swapped=[]
 for ob in list(bpy.context.scene.objects):
  if ob.name in before:continue
  original=re.sub(r'\.\d{3}$','',ob.name)
  if original in before and original.startswith(('敬信楼','宋治平体育馆 · 双端','中心图书馆','日新楼','逸夫教学楼 |','逸夫图书馆','唐敖庆楼 | 中央','匡亚明楼','王湘浩楼','法学楼','吕振羽楼','第三教学楼','东荣大厦')):
   target=before[original]
   for i,ma in enumerate(ob.data.materials):
    name=re.sub(r'\.\d{3}$','',ma.name)
    if name in materials:ob.data.materials[i]=materials[name]
   print("Updated",original,len(target.data.vertices),'->',len(ob.data.vertices))
   target.data=ob.data
   swapped.append(original)
  bpy.data.objects.remove(ob,do_unlink=True)
 assert len(swapped)==13,swapped
 bpy.context.view_layer.update()
