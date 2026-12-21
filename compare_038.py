"""Optional cross-version replay. Requires the 0.38 folder next to this build."""
import json,subprocess,tempfile,pathlib
def send(p,k):
 print(k,file=p.stdin,flush=True)
 a=json.loads(p.stdout.readline())
 return a
with tempfile.TemporaryDirectory() as d:
 path=pathlib.Path(d)/'profile'
 def start(version):
  exe='../DCCAG-0.38/game/dccag-core' if version==38 else 'game/dccag-core'
  return subprocess.Popen([exe,'--campaign',path],text=True,stdin=-1,stdout=-1)
 old=start(38)
 send(old,'new999');send(old,'go')
 for _ in range(100):
  before=send(old,'tick')
  if before['combat']:break
 assert before['combat']
 assert send(old,'save {"looks":[[2,6,3],[1,5,1],[3,1,4],[1,9,6],[1,3,2]],"slot":0,"camp":0,"auto":false,"count":0,"hp":0,"mp":0,"hour":9,"speed":1,"trading":false}')['ok']
 new=start(39)
 r=send(new,'resume')
 assert r['combat'] and r['gold']==before['gold'] and r['seed']==999 and r['queue']
 def hp(a):
  return {**{-1-i:max(0,h['hp']) for i,h in enumerate(a['party'])},**{m['id']:m['hp'] for m in a['enemies'] or []}}
 count=0;events=0
 for i in range(1500):
  a,b=send(old,'tick'),send(new,'tick')
  for key in ['floor','town','combat','round','grid','gold','steps','count','done','food','x','y','dead']:
   assert a[key]==b[key],(i,key)
  assert hp(a)==hp(b),i
  if r['combat'] and b['combat']:
   prior=hp(r)
   for e in b.get('events',[]):
    if e['Amount']:
     prior[e['Target']]+=e['Amount']
     events+=1
   assert {k:v for k,v in prior.items() if v}=={k:v for k,v in hp(b).items() if v},(i,b.get('events'),prior,hp(b))
   count+=1
  r=b
  if b['journey']['paid']:
   assert b['journey']['paid']==1 and b['town'] and b['phase']==4
   assert b['journey']['investment']>=180
   break
 assert b['journey']['paid']==1 and count>0
 for p in (new,old):p.stdin.close();p.wait()
 print("0.38 combat resume PASS",i+1,"ticks,",count,"combat ticks,",events,"HP changes")
