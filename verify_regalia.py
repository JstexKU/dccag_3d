import json,numpy as np,struct
def glb(name):
 with open('game/'+name+'.glb','rb') as f:
  f.seek(12); s=json.loads(f.read(struct.unpack('<II',f.read(8))[0]));f.read(8);buf=f.read()
 def read(i):
  a=s['accessors'][i];b=s['bufferViews'][a['bufferView']]
  return np.frombuffer(buf,dtype={5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']],offset=b.get('byteOffset',0),count=a['count']*(3 if a['type']=='VEC3' else 1)).reshape(-1,3)
 return {n['name']:s['meshes'][n['mesh']]['primitives'] for n in s['nodes']},read
from mathutils.bvhtree import BVHTree
from functools import lru_cache

access={};meshes={}
for name in ['Regalia','Atelier','Champions']:
 meshes[name],access[name]=glb(name)
@lru_cache(60)
def surface(group,key):
 v=[];t=[]
 for p in meshes[group][key]:
  pos=access[group](p['attributes']['POSITION'])
  idx=access[group](p['indices'])
  t.extend((idx+np.int32(len(v))).tolist())
  v.extend(pos.tolist())
 return BVHTree.FromPolygons(v,t,all_triangles=True,epsilon=0.00001)
tests=0;bad=[]
for group in ['Atelier','Champions']:
 for name in meshes['Regalia']:
  if name.startswith('mill_'):continue
  kind,race=name.split('_')
  if kind=='instep':
   keys=['shoe_'+race] if race!='human' else ['boot_'+j for j in json.load(open('game/millinery.json'))]
  if kind=='cuff':keys=['vambrace'] if race!='olongr' else ['rock_bracer0','rock_bracer1']
  if kind=='temple':
   keys=['mill_'+j+('_full' if race in ['human','dwarf'] else '_open') for j in sorted(set(sum(json.load(open('game/millinery.json')).values(),[]))-{'crown','tiara','circlet','wrap','ribbon'})]
  if kind=='gorget':keys=['bib_'+k+str(j) for k in ['heavy','medium','light'] for j in range(1,5)]
  reg=surface('Regalia',name)
  for key in keys:
   if race=='elf' and kind=='temple' and key.replace('_open','_elf') in meshes['Regalia']:
    obj=surface('Regalia',key.replace('_open','_elf'))
   else:obj=surface(group if key in meshes[group] else 'Atelier',key)
   tests+=1
   if not reg.overlap(obj):bad.append((name,key,group))
print('Regalia contacts',tests,'misses',len(bad),bad[:12],flush=True)
assert not bad

# Compare the two real exported detail levels after the vertex shader motion.
@lru_cache(40)
def geometry(group,key):
 v=[];t=[]
 for p in meshes[group][key]:
  pos=access[group](p['attributes']['POSITION'])
  t.extend((access[group](p['indices'])+np.int32(len(v))).tolist())
  v.extend(pos.tolist())
 return np.array(v),t

def moving(group,key,frame,depth):
 src,indices=geometry(group,key)
 x,y,z=src.T.copy()
 phase=frame*np.pi/4
 clock=phase*1.41
 walk=float(frame<8)
 attack=1.-walk
 if key.startswith("tail_"):
  t=np.clip((-z-.19)/1.04,0,1)
  bend=.22*np.sin(clock-3*t)+.24*walk*np.sin(phase-2.6*t)+.23*attack
  x+=t*bend
  y+=t*(.055*np.cos(clock-4*t)+.048*walk)
  z=(z+.32*t*bend*bend)/depth
 elif key.startswith("mantle_"):
  t=np.clip((.495-y)/.38,0,1)
  def smooth(u):
   v=np.clip(u,0,1)
   return v*v*(3-2*v)
  panel=(1-smooth((y+.125)/.285))*smooth((np.abs(x)-.15)/.11)
  x+=np.sign(x)*panel*.084
  y+=panel*.073
  fold=np.sin(clock-3.1*t+x*8)
  z-=t*t*(.035+.09*walk+.10*attack+.024*fold+.041*walk*np.sin(phase*2.-4*t))
  x+=t*t*(.028*fold+.055*walk*np.sin(phase-2.7*t))
  y+=t*t*(.015+.25*.055*walk+.01*fold)
 return BVHTree.FromPolygons(np.stack((x,y,z),axis=1).tolist(),indices,all_triangles=True)

checks=0
for group in ['Atelier','Champions']:
 for frame in range(12):
  tails={r:moving(group,'tail_'+r,frame,d) for r,d in [('beastman0',1.06),('beastman1',1.02),('dragonkin0',1.1),('dragonkin1',1.06)]}
  for job in json.load(open('game/millinery.json')):
   cloak=moving(group,'mantle_'+job,frame,1.)
   for race,tail in tails.items():
    if cloak.overlap(tail):bad.append((group,frame,race,job))
    checks+=1
print('Tail and mantle',checks,'misses',len(bad),bad[::10],flush=True)
assert not bad
