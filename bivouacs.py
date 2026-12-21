"""Rest dioramas. +Y faces camera. Preserve a clear circle for the party."""
def arch(x,y,r,z,tint):
 for side in (-1,1):
  box(x+side*r,y,0,.47,.71,z,tint)
  for level in (.04,z-.24):box(x+side*r,y,level,.68,.86,.24,stone)
 for i in range(17):
  a=i*pi/17;b=a+.179
  def rim(d):return [(x+u*cos(v),-y+d,z+u*sin(v)) for u,v in [(r-.22,a),(r+.25,a),(r+.25,b),(r-.22,b)]]
  solid(rim(.32),rim(-.32),stone if i==8 else tint)
  for radius in [r-.18,r+.21]:
   beam((x+radius*cos(a),y+.321,z+radius*sin(a)),(x+radius*cos(b),y+.321,z+radius*sin(b)),.047,stone)
  if i%2==0:gem(x+r*cos((a+b)/2),y+.337,z+r*sin((a+b)/2),.081,gold)
def shard(x,y,h,tint,lean):
 rings([[(x+lean*t+.18*h*w*cos(a*pi/3),-y+.16*h*w*sin(a*pi/3),h*t) for a in range(6)] for t,w in [(0,.72),(.68,1),(1,.012)]],tint,False)
def fungus(x,y,h,tint):
 cyl(x,y,0,h*.125,h*.74,cream,.63,14)
 cyl(x,y,h*.66,.14*h,h*.08,'86eaff',2.93,16)
 cyl(x,y,h*.74,.43*h,h*.22,tint,.48,18)
 cyl(x,y,h*.96,.21*h,h*.04,tint,.36,18)
 for j in range(20):
  a=j*pi/10
  beam((x+.091*h*cos(a),y+.091*h*sin(a),h*.66),(x+.402*h*cos(a),y+.402*h*sin(a),h*.74),.012*h,cream)
 for j in range(7):
  a=j*2*pi/7
  gem(x+.27*h*cos(a),y+.27*h*sin(a),h*.9,.05*h,paper)
def upright(x,y,z,r,color,thick=.04):
 for i in range(40):
  a=i*pi/20;b=a+pi/20
  beam((x+r*cos(a),y,z+r*sin(a)),(x+r*cos(b),y,z+r*sin(b)),thick,color)
def bedroll(x,y,tint):
 box(x,y,.031,1.14,1.87,.07,tint)
 for s in [-1,1]:
  box(x+.49*s,y,.102,.034,1.8,.008,gold)
 beam((x-.54,y-.75,.24),(x+.54,y-.75,.24),.186,tint)
 for s in [-1,1]:
  beam((x+.33*s,y-.75,.24),(x+.398*s,y-.75,.24),.195,dark)
  # Straps and folded blanket bound to the roll.
  box(x+.364*s,y-.75,.425,.089,.129,.026,gold)
  box(x+.364*s,y-.75,.451,.052,.086,.009,oak)
  for k in range(13):
   t=k/13
   beam((x+s*.437,y-.514+1.29*t,.109),(x+s*.46,y-.46+1.29*t,.109),.008,cream)
 for j in range(3):
  box(x,y+.704+j*.063,.104,1.045,.045,.009,cream if j==1 else gold)
def hearth():
 for i in range(16):
  a=i*pi/8
  gem(.855*cos(a),.855*sin(a),.105,.171,random.choice([iron,'70616b','514453']))
 for i in range(7):
  a=i*2.4
  beam((.72*cos(a),.72*sin(a),.138),(.24*cos(a+.85),.24*sin(a+.85),.46),.107,dark)
 for i in range(31):
  a=i*2.4;r=.59*random.random()
  gem(r*cos(a),r*sin(a),.16,.093,light if i%3 else clay)
 for i in range(10):
  a=i*2.4;h=.71+.53*(i%3)*.5
  rings([[(.29*cos(a)*(1-t)+.167*w*cos(k*pi/9)+.107*sin(a+6*t),.29*sin(a)*(1-t)+.16*w*sin(k*pi/9),.18+h*t) for k in range(18)] for t,w in [(0,.54),(.22,1),(.48,.78),(.76,.39),(1,.012)]],light if i%2 else 'ff6628')
for b,base in enumerate('514951 445866 4b3640 463f69 315448 44354e 674345 302c43 514260 31325f 422737'.split()):
 random.seed(301+b)
 box(0,0,-.55,26,25,.35,iron)
 if b==1:
  box(0,0,-.24,24,24,.14,'40bdd2')
  for i in range(-9,10):
   box(i*.49,0,-.15,.472,8.52,.17,oak if i%3 else dark)
   for y in [-3.88,3.88]:cyl(i*.49,y,.02,.036,.012,iron)
 elif b in [4,5,9]:
  cyl(0,0,-.21,5.13,.23,base,.98,36)
  if b==9:
   for r in [1.18,3.35,3.45,4.81]:circle(0,0,.022,r,gold,.021,64)
  else:
   for j in range(230):
    a=j*2.4;r=random.uniform(1.05,5)
    cyl(r*cos(a),r*sin(a),.018,.094,.008,random.choice([base,'787345','825144']),.75,5)
 else:
  if b in [2,7]:box(0,0,-.236,23,23,.119,'f34622' if b==2 else '141329')
  for i in range(-8,9):
   for j in range(-7,8):
    if b in [2,7] and abs(i)>3 and random.random()<.54:continue
    box(i*1.07+.53*(j%2),j,-.19,1.052,.983,.201,random.choice([base,base,'433a49']),.99,.99)
 if b==0:
  for x in [-5,-2.5,0,2.5,5]:
   arch(x,-5,1.25,1.47,'665b66')
   for k in range(3):
    box(x,-5.45,.65*k,1.75,1.09,.54,'514650',.91,.95)
    box(x,-5.45,.65*k+.54,1.89,1.15,.093,stone)
   for j in [-.53,.1,.38]:candle(x+j,-5,1.95)
 if b==6:
  for x in [-5.64,-1.88,1.88,5.64]:
   box(x,-4.58,0,3.74,.22,3.89,dark)
   for u in [-1.81,1.81]:box(x+u,-4.12,0,.142,.74,3.9,oak)
   for k in range(5):
    box(x,-4.12,.73*k,3.67,.76,.09,oak)
    for j in range(15):
     y=.09+.73*k;h=random.uniform(.38,.62)
     box(x-1.6+j*.226,-4.08,y,.212,.48,h,random.choice([clay,teal,'694061',dark]))
     box(x-1.6+j*.226,-3.83,y+.084,.198,.018,.026,gold)
  for x in (-5.1,4.85):
   for k in range(6):box(x,1,k*.133,1-k*.065,.71,.13,clay if k%2 else paper)
 if b==8 or b==10:
  arch(0,-5,2.43,2.55,iron)
  for k in range(5):box(0,-5.7+.35*k,.176*(4-k),4.4,.74,.18,'736279')
  if b==10:
   box(0,-5.1,.71,2.18,1.46,.56,iron)
   box(0,-5.22,1.27,1.97,.41,.72,'981831')
   for j in range(-4,5):shard(.247*j,-5.38,2.52-.16*abs(j),gold,.13*j)
  else:
   box(0,-4.63,.93,.21,.21,1.96,gold)
   box(0,-4.63,2.19,1.7,.22,.19,gold)
   upright(0,-4.51,2.19,.61,light)
 if b==9:
  for r in [.97,1.24,1.32]:upright(0,-4.58,1.66,r,gold if r!=1.24 else '86eaff')
  for j in range(16):gem(1.111*cos(j*pi/8),-4.58,1.66+1.111*sin(j*pi/8),.123,'86eaff')
  gem(0,-4.58,1.66,.57,'54ffed')
 for s in [-1,1]:
  bedroll(s*3.94,.97,'963e3c' if s<0 else teal)
  jar(s*3.56,-.36,.04,clay,.23)
  lantern(s*3.68,-2.23)
  if b==1:
   for i in range(5):
    x=s*4.44;y=i*1.86-3.72
    cyl(x,y,-.25,.134,1.19,dark)
    if i:beam((x,y,.77),(x,y-1.86,.77),.047,cream)
   arch(s*2.8,-6,2.44,1.71,'466177')
   barrel(s*3.34,-3.44,.37)
  if b in [2,3]:
   for i in range(20):
    x=s*random.uniform(4.9,7.8);y=random.uniform(-6,2)
    h=random.uniform(.66,3.4)
    if b==2:
     cyl(x,y,-.2,.53,h,iron,.89,6)
     cyl(x,y,h-.22,.472,.06,light,.95,6)
    else:shard(x,y,h,random.choice(['86eaff','a160dd','764ed2','5488c0']),s*random.uniform(.32,.85))
   for j in range(8):
    x=s*(.38+j*.64)
    if b==2:cyl(x,-5,-.2,.57,1.46+.76*cos(j),iron,.87,6)
    else:shard(x,-5,1.24+j*.23,'7362bd',s*.73)
  if b==4:
   for x,y in [(s*2.93,-5.11),(s*5.77,-1.32),(s*6.28,2.17)]:
    garden_tree(x,y)
    for j in range(9):beam((x,y,.82),(x+1.36*cos(j),y+1.36*sin(j),.02),.135,dark)
   for j in range(14):fungus(s*random.uniform(4.96,6.42),random.uniform(-4,3),random.uniform(.22,.6),clay)
  if b==5:
   for i in range(31):
    x=s*random.uniform(4.89,7.55);y=random.uniform(-5.4,2.6)
    fungus(x,y,random.uniform(.29,2.56),random.choice(['c03d52','9862a3','438579']))
   for i in range(6):fungus(s*(.55+i*.83),-5.23,1.69+.67*sin(i),clay)
  if b==7:
   for y in [-4.94,-1.21]:
    box(s*4.63,y,0,.48,.51,3.9,oak)
    beam((s*4.63,y,2.21),(s*3.43,y,3.79),.19,dark)
   for x in [5,6.2]:box(s*x,0,0,.12,12,.14,stone)
   for j in range(-7,8):box(s*5.61,j*.74,.01,2.1,.24,.093,dark)
   box(s*5.61,.14,.15,1.63,2,1.03,iron,1.17,1.15)
   for i in range(13):shard(s*5.61+random.uniform(-.72,.72),random.uniform(-.61,.91),random.uniform(1.35,1.85),'6c5284',.16)
   box(0,-4.94,3.71,10.36,.53,.42,oak)
  if b==10:
   for j in range(3):
    x=s*(4.88+.67*j)
    shard(x,.4-j*.85,2.49+.44*j,'92283c',s*.54)
    shard(x,.51-j*.85,1.65+.31*j,iron,s*.73)
   for i in range(7):
    x=s*(1.15+.46*i)
    beam((x,-4.32,1.71+.28*cos(i)),(x+s*.46,-4.32,1.71+.28*cos(i+1)),.039,gold)
   for j in range(2):
    box(s*(1.18+3.22*j),-4.32,.68 if j==0 else .03,.27,.32,1.44 if j==0 else 2.12,gold)
   for j in range(6):
    x=s*(.75+j*.76)
    box(x,3.64,.015,.73,1.36,.018,'7c1e39')
    box(x,3.03,.034,.74,.052,.01,gold)
  if b==8:
   for j in range(2):
    x=s*(3.28+1.89*j)
    box(x,-3.96,0,1.64,.96,.8,iron)
    box(x,-3.96,.79,1.81,1.07,.126,stone)
    for k in range(4):candle(x-.48+.319*k,-3.96,.917)
  if b==1:
   for k in range(11):
    circle(s*(5.2+.49*(k%4)),k*.74-3.98,-.092,.27+.21*sin(k),'7fccc8',.012,18)
  if b in [0,8,9]:
   for y in [-3.11,.48,3.75]:
    x=5.56*s
    pillar(x,y,3.61 if y<1 else 1.13)
    if y<1 and b in [8,10]:flag(x,y+.43,1.31,'6c2663' if b==8 else '941c31')
    if y>1:candle(x,y,1.13)
 if b not in [1,9]:
  for s in [-1,1]:
   for k in range(22):
    x=s*random.uniform(3.13,4.84)
    y=random.uniform(2.48,4.96)
    if b==4:fungus(x,y,random.uniform(.13,.41),'db8d3e')
    else:gem(x,y,.036,random.uniform(.05,.18),random.choice([base,'776576','605460']))
 hearth()
 store('rest_'+str(b),(b*30,48,0))
