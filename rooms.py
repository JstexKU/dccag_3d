"""Editable cutaway interiors and cavern kit for DCCAG."""
from pathlib import Path
exec(Path('capital.py').read_text().split('def house(')[0])
iron='343143';clay='a14a36';paper='fff1bb'
def flag(x,y,z,c):
 box(x,y,z,.99,.09,2,c)
 for s in [-1,1]:box(x+s*.43,y+.05,z,.032,.03,2,gold)
 box(x,y+.05,z+.48,.12,.04,1.12,gold);box(x,y+.06,z+1,.63,.03,.13,gold)
 beam((x-.65,y,z+2),(x+.65,y,z+2),.054,gold)
inside_halls=True
def candle(x,y,z):
 cyl(x,y,z,.12,.05,gold);cyl(x,y,z+.05,.064,.23,cream)
 for i in range(4):
  a=i*1.57
  cyl(x+.058*cos(a),y+.058*sin(a),z+.22-.022*i,.012,.06+.022*i,cream,1,6)
 cyl(x,y,z+.275,.011,.056,dark,1,6)
 if inside_halls:flame(x,y,z+.28,.23)
 else:gem(x,y,z+.36,.083,light)
def jar(x,y,z,c,r=.16):
 cyl(x,y,z,r*.84,r*1.35,c,1.16);cyl(x,y,z+r*1.35,r,r*.52,c,.44);cyl(x,y,z+1.85*r,.49*r,.55*r,gold)
 for level,radius in [(.22,.912),(1.21,1.002),(2.32,.559)]:
  cyl(x,y,z+level*r,r*radius,r*.089,gold,1,12)
 for s in (-1,1):
  for j in range(10):
   def ear(t):return (x+s*r*(.872+.504*sin(t*pi/10)-.267*t/10),y,z+r*(.81+.91*t/10))
   beam(ear(j),ear(j+1),.082*r,c)
def board(x):
 box(x,-4.24,1.14,3.8,.22,2.1,dark)
 box(x,-4.1,1.24,3.56,.11,1.9,oak)
 for i in range(9):
  u=x-1.42+.36*i;z=random.uniform(1.48,2.41)
  box(u,-4,z,.31,.05,.49,cream if i%2 else paper)
  gem(u,-3.94,z+.42,.048,clay)
  for j in range(3):box(u,-3.966,z+.1+.074*j,.215,.03,.019,oak)
def circle(x,y,z,r,c,w=.04,n=36):
 for k in range(n):
  a=k*2*pi/n;b=(k+1)*2*pi/n
  beam((x+r*cos(a),y+r*sin(a),z),(x+r*cos(b),y+r*sin(b),z),w,c)
def barrel(x,y,r):
 cyl(x,y,0,r,1.94*r,oak)
 for z in [.1,.55,1.72]:cyl(x,y,z*r,r*1.04,.086,iron)
def pillar(x,y,h):
 cyl(x,y,0,.32,h,cream,.86,12)
 for z in [0,.28,h-.43,h-.18]:cyl(x,y,z,.48,.16,gold)
 for k in range(12):
  a=k*pi/6
  beam((x+.315*cos(a),y+.315*sin(a),.31),(x+.279*cos(a),y+.279*sin(a),h-.29),.032,stone)
def window(x,y,h):
 for j in range(7):
  u=(j-3)*.338
  box(x+u,y,.46,.302,.13,h-abs(u)*1.31,['86eaff','338bab','54ffed','ffbe58'][abs(j-3)])
 for sign in [-1,1]:beam((x+1.35*sign,y+.09,h-1.09),(x,y+.09,h+.66),.115,gold)
def oven(x,y):
 box(x,y,0,3.55,1.43,2.52,iron)
 box(x,y,2.5,3.52,1.44,2.15,iron,.43,.65)
 box(x,y+.73,.22,2.5,.1,1.79,'471724')
 for z in [.1,2.1,2.4]:box(x,y,z,3.84,1.83,.16,stone)
def shelf(x,books):
 for k in range(4):
  box(x,-4.13,.53+k*.73,3.69,.75,.11,dark)
  for j in range(10):
   u=x-1.56+j*.342;z=.64+.73*k
   if books:
    box(u,-4,z,.311,.38,random.uniform(.35,.594),random.choice([clay,c,teal,oak,cream]))
    box(u,-3.79,z+.098,.26,.02,.034,gold)
   else:jar(u,-4,z,random.choice([teal,clay,'549982',gold,'86eaff' if n==7 else oak]))
def counter(x,y,w,col):
 box(x,y,.04,w,.74,.85,col)
 for s in (-1,1):
  for side in (-1,1):
   box(x+side*(w*.5-.087),y+.381*s,.065,.136,.076,.812,dark)
   for z in [.15,.78]:gem(x+side*(w*.5-.087),y+.426*s,z,.046,gold)
  for z in [.071,.782]:box(x,y+.373*s,z,w,.049,.079,oak)
 box(x,y,.91,w+.25,.98,.14,oak)
 box(x,y+.492,.913,w+.22,.04,.055,gold)
 for sign in [-1,1]:candle(x+sign*(w/2-.23),y,1.05)
def awning(x,y):
 for d in [-1,1]:cyl(x+d*1.86,y,.03,.075,2.69,oak)
 for j in range(10):
  col=c if j%2 else cream
  u=x-1.85+j*.41
  box(u,y,2.64,.415,1.41,.11,col)
  box(u,y+.66,2.39,.415,.13,.29,col,.86,1)
  beam((u,y-.7,2.68),(u,y-1.71,3.23),.202,col)
exec(Path("interiors.py").read_text())
for n,c in enumerate(['ae414e','3d689a','26777b','982d39','304f83','843a31','a16a38','703891','235362']):
 box(0,0,-.45,17.4,11,.4,iron)
 wood=n in [0,3,4,6]
 for j in range(20 if wood else 10):
  for i in range(6 if wood else 16):
   tone=random.choice(['855035','794234','673934','774734']) if wood else random.choice(['a59fa7','b9afaa','cdbbaf'] if n in [1,2] else ['423944','514456','35313e'])
   box(-7.07+2.83*i if wood else -7.98+1.063*i,-4.97+j*.529 if wood else -4.74+j*1.058,-.052,2.82 if wood else 1.056,.52 if wood else 1.049,.085,tone)
 if n==0:
  for i in range(14):box(i*1.25-8.1,-4.84,0,1.23,.25,1.09,oak)
  for i in [-7,-2.8,2.8,7]:tree(i,-5,1.36)
 else:
  for j in range([0,8,11,7,9,9,7,9,10][n]):
   for i in range(15):
    box(-8.38+i*1.17+.54*(j%2),-4.81,j*.534,1.155,.59,.52,['', '87776a','59596d','613838','4b475a','3a3743','815340','45395b','393952'][n])
 for side in [-1,1]:
  x=side*5.56
  if n in [3,4,6]:box(side*8.46,0,.02,.35,10.6,1.19,dark)
  if n in [1,2]:
   for yy in [-3.61,.12,3.92]:pillar(side*7.86,yy,4.35 if yy<0 else 2.93)
  if n==0:
   awning(x,-1.69);counter(x,.14,3.57,dark)
   for k in range(24):gem(x-1.39+.4*(k%8),-.17+.31*(k//8),1.2,.219,[clay,'e7b747','84af57'][k//8])
   for k in range(3):barrel(x-.83+k*.85,3.31,.41)
  elif n==1:
   shelf(x,True)
   for a in range(3):
    y=-1.24+a*1.83
    box(x,y,.04,3.16,1.12,.82,'493342')
    box(x,y,.86,3.29,1.24,.097,oak)
    for k in range(5):box(x+random.uniform(-1,.8),y,.96+.014*k,.71,.64,.015,paper)
    candle(x+side*1.09,y,.961)
   flag(x,-3.57,3.14,c)
  elif n==2:
   window(x,-4.27,4.94)
   for y in [-1.56,.19,1.94,3.69]:
    box(x,y,.42,3.65,.63,.18,oak);box(x,y+.33,.12,3.65,.18,1,dark)
   for y in [-2.57,.82,3.05]:
    cyl(side*3.27,y,0,.12,1.34,gold);candle(side*3.27,y,1.34)
  elif n==3:
   shelf(x,False)
   x=side*5.35
   cyl(x,.3,.04,.32,.78,dark);cyl(x,.3,.81,1.38,.16,oak,1,16);candle(x,.3,.97)
   for sign in [-1,1]:
    cyl(x+sign*1.71,.3,.04,.24,.41,dark);cyl(x+sign*1.71,.3,.44,.47,.13,oak)
    jar(x+sign*.91,.3,.97,teal);cyl(x+sign*.66,.85,.98,.29,.031,cream)
   barrel(x+side*1.93,-2.41,.51);barrel(x+side*.96,-2.6,.41)
  elif n==4:
   board(x)
   for k in range(6):
    u=side*7.77;y=-2.3+k*1.03
    beam((u,y,0),(u,y,2.39),.057,oak);cyl(u,y,2.4,.15,.45,stone,.01,6)
   flag(side*3.17,-4,1.84,c)
   circle(x,.54,.07,2.35,gold,.036,10)
  elif n==5:
   if side<0:oven(x,-3.71)
   else:
    for k in range(9):box(x-1.49+.37*k,-3.81,0,.22,.71,2+k%3*.41,iron)
   cyl(x,.09,0,.61,.8,oak)
   box(x,.09,.75,1.19,.73,.61,iron,1.56,1.21)
   box(x,.09,1.35,2.21,.86,.16,stone)
   for k in range(5):box(x,.09,1.52+k*.11,.91,.45,.095,light if k==4 else iron)
   for k in range(3):barrel(x-1+k,-2,.43)
   for k in range(7):box(x-.92+.28*k,3.34,.04,.254,.94,.18,stone)
  elif n==6:
   for row in range(2):
    y=-3.76+row*3.52
    for u in [-1.72,1.72]:box(x+u,y,0,.12,.17,2.82,dark)
    beam((x-1.74,y,2.74),(x+1.74,y,2.74),.079,dark)
    for k in range(9):
     h=.63+.28*sin(k*2)
     box(x-1.35+.34*k,y,h,.349,.124,2.55-h,clay if row else 'b37e46')
   cyl(x,3,.04,1.067,.81,oak);cyl(x,3,.86,.987,.04,'572724')
  elif n==7:
   shelf(x,False)
   for k in range(7):
    a=k*2*pi/7
    u=x+1.39*cos(a);v=.21+1.39*sin(a)
    cyl(u,v,.03,.29,.87,iron);jar(u,v,.91,random.choice(['54ffed','86eaff','ac54da']),.225)
   cyl(x,.2,.04,.87,.91,iron,1.27)
   cyl(x,.2,.96,.99,.065,'54ffed')
   circle(x,.2,.07,2.2,'86eaff')
 if n==0:awning(0,-3.67);counter(0,-1.34,4.72,teal)
 if n==1:
  counter(0,-1.38,4,oak)
  for k in range(4):box(.56+.07*k,-1.36,1.05+.03*k,.83,.47,.031,paper)
  for x in [-2.84,2.84]:pillar(x,-4,4.32)
  flag(0,-4,1.6,c)
 if n==2:
  window(0,-4.31,5.08)
  cyl(0,-1.13,0,.54,.67,cream,.7);cyl(0,-1.13,.65,.44,.29,gold,1.84);cyl(0,-1.13,.94,.741,.028,'86eaff')
 if n==3:
  oven(0,-3.97);counter(0,-1.31,5.32,dark)
  for x in [-1.77,-1.43,1.34,1.78]:jar(x,-1.29,1.05,teal)
 if n==4:
  board(0);cyl(0,-1.49,.05,1.23,.89,oak,1,8)
  cyl(0,-1.49,.94,1.07,.024,paper,1,8)
  for j in range(7):gem(.7*cos(j),-1.49+.65*sin(j),1.03,.095,clay if j%2 else teal)
 if n==5:
  for x in [-2.24,2.24]:box(x,-4,0,.4,.6,4.71,iron)
  counter(0,-1.4,3.4,iron)
  for j in range(4):box(-.91+j*.52,-1.38,1.05,.44,.32,.19,gold,.71,.7)
 if n==6:
  counter(0,-1.38,4.2,dark)
  for k in range(5):beam((-.89+k*.37,-1.71,1.21),(-.89+k*.37,-1,1.21),.173,[clay,cream,oak,dark,teal][k])
 if n==7:
  window(0,-4.2,3.96)
  for k in range(3):circle(0,1.64,.062,1.8+k*.24,'54ffed',.027,6)
  for x in [-1.39,1.39]:cyl(x,-1.33,0,.42,1.02,iron);jar(x,-1.33,1.03,'86eaff',.37)
 if n in [1,2,4,3]:
  width=[0,3.3,4.5,2.7,3.84][n]
  box(0,2.63,.045,width,4.95,.022,c)
  for sign in [-1,1]:box(sign*(width/2-.113),2.63,.069,.061,4.95,.008,gold)
 if n==4:circle(0,2,.084,1.2,gold,.051,8)
 details(n,c)
 store('hall'+str(n),(n*20,0,0))
inside_halls=False
assemblies()
# Night camp for the title screen.
box(0,0,-.54,39,30,.55,'262437')
for i in range(145):
 a=i*2.4;r=random.uniform(4.4,13)
 x=r*cos(a);y=r*sin(a)
 if y>1 and abs(x)<6:continue
 h=random.uniform(2,7)
 cyl(x,y,0,.18,h,dark,.72,7)
 for k in range(4):cyl(x,y,h*.28+k*h*.162,1.3-k*.244,h*.39,['163347','214451','285158','345e60'][k],.018,10)
for k in range(110):
 a=k*2.4;r=random.uniform(3.55,5.87)
 gem(r*cos(a),r*sin(a),.067,random.uniform(.061,.32),random.choice(['605061','403c53','6d5a58']))
for i in range(13):
 a=i*2*pi/13;gem(.84*cos(a),.84*sin(a),.126,.21,'544458')
for i in range(5):
 a=i*1.25
 beam((.67*cos(a),.67*sin(a),.118),(.14*cos(a),.14*sin(a),.74),.127,oak)
for i in range(12):
 a=i*2.4
 cyl(.37*cos(a),.37*sin(a),.19,.219,random.uniform(.52,1.34),light if i%2 else 'ff6628',.012,7)
for side in [-1,1]:
 x=side*3.56
 for j in range(9):
  beam((x-1,-3.22+j*.21,.04),(x,-3.22+j*.21,2.56),.17,'913e36')
  beam((x+1,-3.22+j*.21,.04),(x,-3.22+j*.21,2.56),.17,'713446')
 lantern(x,-1.17)
store('camp',(0,18,0))
for i in range(4):
 for j in range(8):
  x=random.uniform(-.72,.72);y=random.uniform(-.63,.66)
  r=random.uniform(.34,.71)
  cyl(x,y,-.4,r,random.uniform(.84,2.5),random.choice(['414053','494557','343748','5d5364']),.62,6)
  h=max(v[2] for v in V[-12:])
  cyl(x,y,h-.284,.698*r,.097,C[-1],.934,6)
  cyl(x,y,h-.125,.634*r,.194,C[-1],.72,6)
 store('crag' +str(i),(20*i,14,0))
for i in range(3):
 for j in range(13):
  gem(random.uniform(-.91,.91),random.uniform(-.85,.85),.074,random.uniform(.036,.16),random.choice(['514962','8c7469','655060']))
  x,y,z=V[-1]
  cyl(x,-y,.018,.047,.067,C[-1],.58,5)
 store('shard' +str(i),(20*i,19,0))
exec(Path('bivouacs.py').read_text())
bpy.ops.export_scene.gltf(filepath=os.path.abspath('game/Rooms.glb'),export_format='GLB',export_animations=False)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('Rooms.blend'),compress=True)
