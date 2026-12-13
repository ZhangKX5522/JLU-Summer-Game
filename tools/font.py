from pathlib import Path
import requests,concurrent.futures as cf,time
def get(x):
 for i in range(4):
  try:
   r=requests.get("https://raw.githubusercontent.com/google/fonts/main/ofl/"+x[0],timeout=50)
   if r.status_code==200:
    Path(x[1]).write_bytes(r.content);print(x[0],len(r.content),flush=True);return
   print(x,r.status_code)
  except:pass
names={'yellowtail':'Yellowtail-Regular.ttf','barlowcondensed':'BarlowCondensed-SemiBold.ttf','notosanssc':'NotoSansSC%5Bwght%5D.ttf'}
with cf.ThreadPoolExecutor(6) as e:list(e.map(get,[(k+'/'+v,'game/ui/'+k+'.ttf' if k!='notosanssc' else 'qa/noto.ttf') for k,v in names.items()]+[(k+'/OFL.txt','game/ui/'+k+'.txt')for k in names]))
