import requests,io,zipfile,os,time
url='https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz'
from pathlib import Path
class Range(io.RawIOBase):
 def __init__(self):
  self.pos=0;self.end=1281349702
  h=requests.head(url,allow_redirects=True,timeout=25)
  print(h.status_code,h.headers['Content-Length']);self.url=h.url
 def seekable(self):return True
 def tell(self):return self.pos
 def seek(self,p,whence=0):
  self.pos=[0,self.pos,self.end][whence]+p;return self.pos
 def read(self,n=-1):
  end=min(self.end,self.pos+n) if n>0 else self.end
  data=[]
  while self.pos<end:
   up=min(end,self.pos+4*1024*1024)
   for it in range(6):
    try:
     r=requests.get(self.url,headers={'Range':f'bytes={self.pos}-{up-1}'},timeout=50,stream=True)
     print(self.pos,up,r.status_code,r.headers.get('Content-Range'),flush=True)
     if r.status_code!=206:raise Exception('range')
     b=r.content;assert len(b)==up-self.pos
     data.append(b);self.pos=up;break
    except Exception as e: print(str(e)[:65]);time.sleep(1)
   else:raise SystemExit(1)
  return b''.join(data)
with zipfile.ZipFile(Range()) as z:
 for nm in ['macos.zip','windows_release_x86_64.exe']:
  path=Path('tools')/nm
  if not path.exists():path.write_bytes(z.read('templates/'+nm))
