"""Package the exported Windows files and self-contained Godot project."""
from pathlib import Path
from zipfile import ZipFile,ZIP_DEFLATED
from concurrent.futures import ThreadPoolExecutor
from os import chdir
chdir(Path(__file__).resolve().parents[1])
def pack(label,items):
 path=Path('build')/(label+'.zip')
 with ZipFile(path,'w',compression=ZIP_DEFLATED,compresslevel=5) as z:
  for p,name in items:
   if not p.is_file() or p.name=='.DS_Store' or '.godot' in p.parts or '__pycache__' in p.parts:continue
   z.write(p,label+'/'+str(name))
 with ZipFile(path) as z:
  assert z.testzip()==None
  print(path,path.stat().st_size,len(z.namelist()),flush=True)
def win():
 base=Path('build/Windows')
 pack('JLU-Windows-x64',((p,p.relative_to(base)) for p in sorted(base.rglob('*'))))
def source():
 paths=[Path(n) for n in ['README.md','DEVELOPMENT.md','AGENTS.md','.gitignore','.gitattributes','LICENSE','LICENSING.md']]
 for folder in ['game','LICENSES','references','results','docs']:
  paths+=sorted(Path(folder).rglob('*'))
 for f in sorted(Path('tools').rglob('*')):
  if 'py' in f.parts or f.is_relative_to('tools/facade/preview'):continue
  if f.name in ['MaShanZheng-Regular.ttf','trees.raw'] or f.suffix in ['.gd','.sh','.md','.py','.gdshader','.gdshaderinc','.html'] or f.name in ['project.godot','.gdignore']:
   paths.append(f)
 pack('JLU-Godot',((p,p) for p in paths))
with ThreadPoolExecutor(2) as pool:list(pool.map(lambda f:f(),[source,win]))
