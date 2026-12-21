"""Plan before departure, compare automatic advancement across seeded expeditions."""
import json,subprocess
p=subprocess.Popen(['game/dccag-core'],stdin=-1,stdout=-1,text=True)
def step(k):
 print(k,file=p.stdin,flush=True)
 return json.loads(p.stdout.readline())
seen=set()
for seed in (42,71,999):
 for b in (1,2):
  step('new'+str(seed))
  a=step('go')
  for i in range(5):
   a=step(f'path {i} {b} 0')
   assert a['party'][i]['planned']==b,a['result']
  first=None
  for i in range(2500):
   a=step('tick')
   for h in a['party']:
    if h['path']:
     assert h['level']>=2 and h['path']==b and not h['planned']
     if first==None:first=i
     seen.update(e['Kind'] for e in a.get('events',[]) if e['Kind']==h['paths'][b-1]['Name'])
   if a['dead']:break
  print(seed,b,first,sorted(seen),flush=True)
  assert first!=None
p.stdin.close()
assert p.wait()==0 and len(seen)>=4
