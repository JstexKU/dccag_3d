"""Blender source for the vault fittings. Local +Y points out of the wall."""
from pathlib import Path
exec(Path("capital.py").read_text().split("def house(")[0])
iron="343144"
brass="b6753b"
for b in range(11):
 # Cast rosette, forged support and scalloped oil cup.
 for radius,y,c in [(.22,.015,iron),(.166,.05,brass),(.137,.08,iron)]:
  beam((0,y-.04,1.28),(0,y+.045,1.28),radius,c)
 for j in range(8):
  a=j*pi/4
  gem(.18*cos(a),.067,1.28+.18*sin(a),.022,gold)
 beam((0,0,1.14),(0,.32,1.45),.048,iron)
 beam((0,0,1.4),(0,.32,1.4),.042,brass)
 for h,r,k,c in [(1.37,.066,1.48,gold),(1.425,.096,1.9,iron),(1.48,.18,1.,brass),(1.535,.168,.8,iron)]:
  cyl(0,.32,h,r,.058,c,k,20)
 for j in range(10):
  a=j*pi/5
  cyl(.154*cos(a),.32+.154*sin(a),1.52,.032,.13,brass,.05,6)
 for side in (-1,1):
  for k in range(12):
   def scroll(i):
    t=i*pi/24
    return (side*.069,.33*sin(t),1.44-.42*cos(t))
   beam(scroll(k),scroll(k+1),.018,brass)
 for k in range(12):
  a=k*pi/6
  gem(.18*cos(a),.32+.18*sin(a),1.506,.019,gold)
 store('brazier'+str(b))
 if b==6:
  # Flush carcass and individually bound volumes.
  box(0,.02,.08,1.36,.1,2.25,dark)
  for s in [-1,1]:
   box(.65*s,.106,.08,.096,.2,2.29,oak)
   for z in [.21,2.18]:box(.65*s,.11,z,.117,.23,.065,gold)
  for j in range(6):
   z=.15+j*.428
   box(0,.135,z,1.25,.25,.056,oak)
   if j==5:break
   x=-.59
   while x<.49:
    w=random.uniform(.07,.135);h=random.uniform(.235,.366)
    y=random.uniform(.147,.164)
    box(x+w/2,y,z+.055,w-.004,.19,h,random.choice(['902f37','4c665c','b57038','5d3d58','674033','365074']))
    for t in [.042,h-.045]:box(x+w/2,y+.097,z+.055+t,w*.89,.009,.014,random.choice([gold,cream,brass]))
    if w>.089:
     box(x+w*.5,y+.098,z+.055+h*.6,w*.64,.013,.055,'e6c27b')
     box(x+w*.5,y+.106,z+.055+h*.6+.021,w*.46,.004,.009,dark)
    x+=w
 elif b in [0,8,10]:
  c=['837886','d8bba4','613949'][[0,8,10].index(b)]
  for s in [-1,1]:
   x=.49*s
   cyl(x,0,.035,.087,1.495,c,1,16)
   for z in [.1,1.39,1.49]:cyl(x,0,z,.125,.095,brass if b else stone,1,16)
   for ring in range(7):
    cyl(x,0,.252+ring*.168,.092,.02,brass if ring in [0,6] else c,1,14)
   for j in range(12):
    def arch(t):return (s*(.49-.49*t*t),.02,1.54+.71*t)
    beam(arch(j/12),arch((j+1)/12),.071,c)
  gem(0,.08,2.23,.14,gold if b else stone)
  if b==10:
   box(0,.07,.45,.55,.055,1.32,'781930')
   for s in [-1,1]:beam((0,.11,1.45),(.19*s,.11,1.1),.024,gold);beam((0,.11,.75),(.19*s,.11,1.1),.024,gold)
 elif b==7:
  box(0,.068,.04,.22,.21,2.3,oak)
  for s in [-1,1]:beam((0,.065,1.57),(.64*s,.065,2.27),.089,oak)
  for z in [.17,1.47,2.19]:
   box(0,.07,z,.26,.245,.1,iron)
   for x in [-.07,.07]:gem(x,.2,z+.05,.027,brass)
 elif b in [4,5]:
  for n in range(5):
   x=(n-2)*.24+random.uniform(-.056,.056)
   extra=random.uniform(-.044,.044)
   for j in range(8):
    def vine(t):return (x+.076*sin(t+n),.065,2.34-t*(.11+.032*n+extra))
    beam(vine(j),vine(j+1),.025,'56462e')
    u,v,w=vine(j+1)
    if b==4:beam((u,v,w),(u+.092*cos(j),v+.056,w-.064),.018,'759841')
    if b==4:gem(u,v+.04,w,.092,random.choice(['486334','759841','386041']))
    elif random.random()<.57:
     r=random.uniform(.09,.176)
     for q in range(9):beam((u,v,w),(u+r*cos(q*2*pi/9),v+r*sin(q*2*pi/9),w+.012),.008,'df947e')
     cyl(u,v,w+.013,r*1.03,.024,'f5ba88',.99,13)
     cyl(u,v,w,r,.034,'df947e',1.,15)
     cyl(u,v,w+.034,r,.081,random.choice(['a24982','823868','c45a75']),.25,15)
 else:
  c={1:'6fbcd3',2:'572e36',3:'a567d8',9:'6163bd'}[b]
  for j in range(13):
   h=random.uniform(.19,.98)*(1.26 if j<7 else .47)
   x=((j%7)-3)*.153
   y=.065 if j<7 else .193
   z=2.36 if b==1 else .043
   sign=-1 if b==1 else 1
   r=random.uniform(.074,.141)
   lean=x*.39+random.uniform(-.116,.116)
   def layer(t,sz):
    return [(x+lean*t+sz*r*cos(a*pi/3),-y-.064*t+sz*r*sin(a*pi/3),z+sign*h*t) for a in range(6)]
   rows=[layer(0,1.1),layer(.19,1.12),layer(.57,1.02),layer(.7,.87),layer(.74,.82),layer(1,.008)]
   if sign<0:rows.reverse()
   rings(rows,c,False)
   if b in [3,9]:
    for q in range(12):
     C[-2-q]=random.choice(['ad7ee1','7949bb','5f388d','ba90f3','8254b6'] if b==3 else ['425089','7b8acb','57549d'])
 store('relief'+str(b))
bpy.ops.export_scene.gltf(filepath=os.path.abspath('game/Vault.glb'),export_format='GLB',export_animations=False)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('Vault.blend'),compress=True)
