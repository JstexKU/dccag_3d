"""Fresh-process recovery against an uninterrupted reference. No player saves."""
from pathlib import Path
import tempfile,subprocess,json
tmp=tempfile.TemporaryDirectory()
path=Path(tmp.name)/'test.slot'
def launch(slot=path):
 return subprocess.Popen(['game/dccag-core','--campaign',slot],stdin=-1,stdout=-1,text=True)
def send(p,k):
 print(k,file=p.stdin,flush=True)
 a=p.stdout.readline()
 assert a,k
 return json.loads(a)
def close(p):
 p.stdin.close();assert p.wait(timeout=5)==0
p=launch()
def step(k):return send(p,k)
def visit(n):
 a=step('walk'+str(n))
 for _ in range(120):
  if a['visit']:break
  a=step('tick')
 assert a['visit'] and a['phase']==n
 return a
def equal(a,b,phase):
 for key in a:
  if a[key]!=b.get(key):raise AssertionError((phase,key,str(a[key])[:200],str(b.get(key))[:200]))
def compare(a,phase,cmds=None):
 r=step('save {"looks":[[2,1,1]],"hour":14}')
 assert r['ok'],r
 q=launch()
 b=send(q,'resume')
 assert b['view']['hour']==14
 for key in ['actor','result','manualRest','events']:a.pop(key,None)
 equal(a,b,phase)
 for i,k in enumerate(cmds or ['tick']*20):
  a=step(k);equal(a,send(q,k),(phase,i))
 close(q)
 print('PASS',phase,flush=True)
 return a
for seed,mark,mode in [(42,2,'bind'),(71,1,'free'),(4,3,'free'),(19,4,'bind'),(42,2,'leave')]:
 step('new'+str(seed))
 a=step('go')
 assert a['hunt']['stage']=='offer' and a['hunt']['mark']==mark
 a=compare(a,'curse '+str(seed),['hunt swear','tick'])
 for _ in range(310):
  a=step('tick')
  if a['hunt'].get('stage')=='prison':break
 assert a['hunt']['stage']=='prison'
 a=compare(a,'prison '+mode,['tick','hunt '+mode])
 if mode=='leave':
  assert not a['hunt'] and a['vigil']['ash']==2
  continue
 assert a['enemies'][0]['hunter']==mark
 a=compare(step('tick'),'hunter '+str(mark),['tick']*4)
 for _ in range(180):
  a=step('tick')
  if a['hunt'].get('stage')=='reward':break
 assert a['hunt']['stage']=='reward'
 a=compare(a,'coronet '+mode,['tick','hunt wear 0' if seed!=4 else 'hunt melt'])
 assert not a['hunt']
 if seed==4:
  assert a['vigil']['hearts']==2
 else:
  piece=a['party'][0]['wardrobe'][1]
  assert piece['crown']==mark and piece['bound']==(mode=='bind')
 b=compare(a,'carry '+str(mark),['hunt melt','bag list'])
 assert any(row['legend'] and row['lock'] for row in b['rows'])==(seed!=4)
for action in ['use', 'offer']:
 step('new42');step('go');step('m');step('up')
 a=step('up')
 assert a['near']['kind']=='wall'
 chart=step('atlas')['rows']
 assert chart[a['y']-1][a['x']]=='%' and 'V' not in ''.join(chart)
 a=compare(a,'undercroft door '+action,['offer','use','up','up'])
 assert a['near']['kind']=='votive'
 a=compare(a,'votive '+action,[action])
 assert not a['near'] and a['wards']==int(action=='offer')
 b=compare(a,'spent votive '+action,['use','offer','atlas'])
 assert b['rows'][a['y']-1][a['x']]==('i' if action=='offer' else 'v')
compare(step('new42'),'draft',['edit 0 race','edit 2 class','go']+['tick']*17)
step('new42');step('city')
compare(step('walk3'),'walking')
visit(3);compare(step('stock'),'supplies')
step('new42');step('city');visit(4);a=step('enter')
if a['visit'] and a['phase']==4:a=step('enter')
for _ in range(120):
 a=step('tick')
 if a['visit']:break
assert a['phase']==8 and a['visit']
a=step('enter')
if a['manual']:a=step('m')
for _ in range(1200):
 a=step('tick')
 if a['combat']:break
assert a['combat']
compare(a,'battle')
for _ in range(1800):
 a=step('tick')
 if a['town'] and a['done']:break
assert a['town'] and a['done']
if not a['manual']:step('m')
a=visit(4);b=step('enter')
assert b['gold']==a['gold']+70 and not b['done']
compare(b,'reward')
step('new42');a=step('go');last=False;tested=set()
for _ in range(4000):
 a=step('tick')
 if a['dead']:break
 tag='victory' if last and not a['combat'] else 'camp' if a['rest']>0 else 'automatic visit' if a['visit'] else 'lower floor' if a['floor']>1 else ''
 if tag and tag not in tested:
  a=compare(a,tag);tested.add(tag)
 last=a['combat']
 if len(tested)==4:break
assert 'victory' in tested
# Load between finding a site and accepting the offer. A preview or
# re-selection must never advance the RNG or make a second payout possible.
step("new42")
step("go")
for kind in ["cache", "altar", "trap"]:
 for _ in range(160):
  a=step("tick")
  if a["site"]:break
 assert a["site"]["kind"]==kind
 if kind=="altar":
  a=step("offer 0")
  assert a["site"]["slot"]==0
 commands={"cache":["site 1"],"altar":["site 3","offer 1","site 2"],"trap":["site 2"]}
 a=compare(a,kind,commands[kind])
 assert not a["site"]
# The tavern must retain the outgoing adventurer (including their equipment).
# Check previews in a separate process and replay the same trade against both.
step('new42')
step('city')
a=visit(3)
hero=a['party'][1]
def deal(a,tab,row=0):
 return 'deal %d 1 0 1086 %d %d'%(tab,row,a['city']['revision'])
a=compare(a,'recruit preview',[deal(a,0)])
assert a['party'][1]['persona'] and a['party'][1]['roster']!=hero['roster']
a=compare(a,'reserve',[deal(a,0,3)])
assert a['party'][1]==hero
a=step(deal(a,1))
a=compare(a,'contract',[deal(a,1,2)])
assert a['city']['bounty']['Land']==1 and a['city']['rumor']==1
step('back')
a=visit(8)
a=compare(a,'gate blessing',[deal(a,6)])
assert a['shroud']==3 and a['city']['omen']==2
step('new42')
step('go')
for _ in range(180):
 a=step('tick')
 if a['vigil']['stage']=='bell':break
assert a['city']['cargo']['Ore']==2
a=compare(a,'bank spoils',['bell 3'])
assert a['town'] and not a['city']['cargo']['Ore']
a=visit(5)
quote=step("cityview 2 1 0 1086")
assert quote['stock'][0]['Ore']==2
a=compare(a,'forge',[deal(a,2)])
assert a['party'][1]['items']==quote['rows'][0]['Preview']['items']
a=compare(a,'crafted gear',['back'])
assert step("cityview 2 1 0 1086")['stock'][0]['Ore']==0
# Reload the actual choice, the delayed price and the secured prize.
for seed,choice in [(42,1),(4,2),(61,3)]:
 step("new"+str(seed))
 step("go")
 for _ in range(160):
  a=step("tick")
  if a["tale"]:break
 assert a["tale"]
 original=a["tale"]
 a=compare(a,"encounter "+str(seed),["partner +","partner -"])
 assert a["tale"]==original
 a=compare(a,"offer "+str(seed),["tale "+str(choice)])
 assert not a["tale"]
 if choice==3:
  assert not a["promise"] and not step("chronicle")["worn"]
  continue
 assert a["promise"]
 a=compare(a,"promise "+str(seed),["tick"]*8)
 for _ in range(300):
  a=step("tick")
  if a["vigil"]["stage"]=="bell":break
 assert a["vigil"]["stage"]=="bell" and not a["promise"]
 a=compare(a,"outcome "+str(seed),["bell 3"])
 book=step("chronicle")
 assert len(book["entries"])==1
 if choice==1:
  assert book["worn"]==1 and any(b["rank"]==-1 for b in book["bonds"])
  compare(a,"relic in town",["attune 2","attune 1"])
 else:
  assert not book["worn"] and any(b["rank"]==2 for b in book["bonds"])
# Preserve the advertised target and the ground pattern across process restarts.
step('new42')
step('go')
for _ in range(250):
 a=step('tick')
 if 'aim' in a['danger']:break
assert 'aim' in a['danger']
a=compare(a,'ordinary warning',['tick'])
for _ in range(200):
 a=step('tick')
 if a['vigil']['stage']=='bell':break
step('bell 2')
for _ in range(50):
 a=step('tick')
 if a['danger'].get('name'):break
a=step('m')
for _ in range(20):
 if a['waiting']:break
 a=step('tick')
assert a['danger']['canMove'] and a['danger']['flanks']
target=a['danger']['main']
a=compare(a,'boss warning',['rescue'])
assert a['danger']['safe'] and a['danger']['main']==target
a=compare(a,'rescued ally',['m']+['tick']*12)
assert any(e['Kind']=='evade' for e in a['history'])
# Party decisions, one paid rescue, and the same journal after recovery.
step("new42")
assert step("pilot instinct 1")["instinct"]
a=step("go")
a=compare(a,"planned approach",["tick"]*3)
assert a["voice"]["kind"]=="Маршрут"
for _ in range(250):
 a=step("tick")
 if a["vigil"]["stage"]=="bell":break
a=step("bell black")
for _ in range(20):
 a=step("tick")
 if a["danger"].get("name"):break
a=compare(a,"pilot before rescue",["tick"])
for _ in range(15):
 if a["danger"].get("safe"):break
 a=step("tick")
assert a["danger"]["safe"] and a["voice"]["kind"]=="Отвод"
a=compare(a,"pilot journal",["pilot show","m","m","tick"])
for _ in range(150):
 if a["vigil"]["stage"]=="spoils":break
 a=step("tick")
assert a["vigil"]["etched"] and a["vigil"]["stage"]=="spoils"
assert any(d["Kind"]=="Отвод" for d in step("pilot show")["notes"])
# The flawless challenge remembers a fall even after a revive and reload.
for protect in [False, True]:
 step('new42')
 # Replay both legacy Black Bell outcomes, including the unprotected fall.
 assert not step('pilot instinct 0')['instinct']
 step('go')
 for _ in range(250):
  a=step('tick')
  if a['vigil']['stage']=='bell':break
 a=step('bell black')
 assert a['enemies'][0]['black']
 if protect:
  for _ in range(30):
   a=step('tick')
   if a['danger'].get('name'):break
  a=step('m')
  for _ in range(12):
   if a['waiting']:break
   a=step('tick')
  assert a['danger']['canMove']
  step('rescue')
  a=step('m')
 for _ in range(140):
  a=step('tick')
  if a['danger'].get('rage'):break
 assert a['danger']['need']==3 and a['enemies'][0]['second']
 assert a['enemies'][0]['fallen']!=protect
 a=compare(a,'black bell phase II '+str(protect),['tick']*4)
 for _ in range(140):
  if a['vigil']['stage']=='spoils':break
  a=step('tick')
 assert a['vigil']['wins']==1 and a['vigil']['etched']==protect
 assert a['vigil']['hearts']==int(protect)
 a=compare(a,'seal award '+str(protect),['bell 3'])
 assert a['town'] and a['vigil']['hearts']==1+int(protect)
 book=compare(step('seal 1'),'seal in capital '+str(protect),['chronicle'])
 assert book['seal']==1 and book['lords'][0]['black']==protect
step('new71');step('go');assert step('save {}')['ok'];step('tick');assert step('save {}')['ok']
close(p)
path.write_bytes(b'broken');p=launch()
assert step('status')['backup'] and step('resume')['seed']==71
assert step('save {}')['ok']
assert not step('status')['backup']
close(p)
path.write_bytes(b'broken');Path(str(path)+'.bak').write_bytes(b'broken')
p=launch();assert not step('status')['ok'];close(p)
p=launch(path/'impossible');step('new1');assert not step('save {}')['ok'];close(p)
print('Recovery and write failure PASS')
