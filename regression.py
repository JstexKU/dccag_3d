"""Integration checks against the local JSON bridge."""
import subprocess,json,re,pathlib
def read(path):return pathlib.Path(path).read_text()
gd=read("game/main.gd")
types=json.loads(re.search(r"const SPECIES=(.*)",gd)[1])
assert len(types)==len(set(types))==38
assert set(types)==set(re.findall(r'MonsterType = "([^"]+)"',read("source/types_monster.go")))
print("Monster IDs OK")
p=subprocess.Popen(['game/dccag-core'],stdin=-1,stdout=-1,text=True)
def step(k):
 print(k,file=p.stdin,flush=True)
 return json.loads(p.stdout.readline())
def visit(n):
 a=step("walk"+str(n))
 for _ in range(100):
  if a['visit']:break
  a=step("tick")
 assert a['visit'] and a['phase']==n
 return a
start=step('new42')
step('city')
assert len(visit(4)['shop']['rows'])>=3
a=step('enter')
if a['visit'] and a['phase']==4:
 assert 'Повторите' in a['result']
 step('enter')
for _ in range(120):
 a=step('tick')
 if a['visit']:break
assert a['phase']==8 and a['visit'] and a['required']==2
a=step('enter')
if a['manual']:step('m')
for _ in range(1800):
 a=step('tick')
 if a['town'] and a['done']:break
assert a['town'] and a['done']
if not a['manual']:step('m')
a=visit(4)
b=step('enter')
assert b['gold']==a['gold']+70 and not b['done']
step('new42')
step('city')
a=visit(3)
b=step('stock')
assert b['food']==1 and b['gold']==a['gold']-10
print('Guild and supplies OK')
step('new42')
options=set()
for r in range(7):
 for g in range(2):
  for j in range(10):
   h=step('edit 0 class')['party'][0]
   options.add((h['race'],h['sex'],h['class']))
  step("edit 0 gender")
 step("edit 0 race")
assert len(options)==140
print("140 combinations OK")
step('new42')
step('city')
a=step("walk9")
for j in range(100):
 if a["goal"]<0:break
 a=step("tick")
assert (a["tx"],a["ty"])==(45,54)
for x in [4,16,30,45,59,74,84]:
 while a["tx"]!=x:
  prev=a["tx"]
  a=step("left" if prev>x else "right")
  assert a["tx"]!=prev
 for direction,y in [("up",46),("down",54)]:
  for _ in range(8):a=step(direction)
  assert a["ty"]==y
print('Seven bridges OK')
for n in [0,5,6,3]:
 step("new8" if n==0 else "new42")
 step("city")
 a=visit(n)
 if n==0:a=step("tab")
 if n==6:a=step("down")
 offer=a["shop"]["rows"][a["shop"]["sel"]]
 b=step("enter")
 assert b["gold"]==a["gold"]-offer["cost"],(offer,b["gold"])
 print(a["shop"]["title"],offer,b["gold"])
 if n==0:
  assert b["party"][0]["weapon"]!=a["party"][0]["weapon"]
  a=step("tab")
  assert len(a["shop"]["rows"])>=2
  b=step("enter")
  assert b["gold"]>a["gold"]
  print("Resale",b["gold"])
for seed in [42,71,999]:
 step('new'+str(seed));b=step('go')
 towns=fights=moves=0
 positions={}
 for i in range(2500):
  a=step('tick')
  receipt=a.get("service")
  if receipt:
   assert a["gold"]==receipt["before"]+sum(x["delta"] for x in receipt["rows"] or []),receipt
  current={}
  for index, mob in a['sightings'].items():
   row,col=divmod(int(index),25)
   id=mob['pack']
   assert id>0 and id not in current and isinstance(mob['chasing'],bool)
   current[id]=(a['x']+col,a['y']+row)
   if id in positions and positions[id]!=current[id]:
    moves+=1
    assert max(abs(u-v) for u,v in zip(current[id],positions[id]))<=1
   assert a["grid"][row][col]=="!" and mob['type'] in types and mob['count']>0
  positions=current
  if a['combat'] and not b['combat']:fights+=1
  if a['town'] and not b['town']:towns+=1
  b=a
  if a['dead']:break
 print(seed,i+1,fights,towns,a['floor'],moves,'observed moves')
 assert moves>0
 assert fights>0 and towns>0
p.stdin.close()
assert p.wait()==0
