"""Guild quarter. Local pivots are stored alongside the Blender assemblies."""
import json
runs={}
brass='cc8540'; bronze='825143'; jade='54ffed';blue='86eaff';coal='24202f'
def prop(label,x,y,z,mode,scale=1):
 runs.setdefault(str(n),[]).append([label,x,z,y,mode,scale])
def flame(x,y,z,r):
 prop('flame',x,y,z,'flame',r)
def hoop(x,y,z,r,w,col,segments=56):
 for k in range(segments):
  a=k*2*pi/segments;b=(k+1)*2*pi/segments
  beam((x+r*cos(a),y,z+r*sin(a)),(x+r*cos(b),y,z+r*sin(b)),w,col)
def petals(x,y,z,r,col):
 for k in range(8):
  a=k*pi/4
  u=x+r*cos(a);v=z+r*sin(a)
  for sign in [-1,1]:
   p=(x+r*.45*cos(a+sign*.39),y,z+r*.45*sin(a+sign*.39))
   beam((x,y,z),p,r*.038,col);beam(p,(u,y,v),r*.038,col)
def urn(x,y,z,r,col):
 rings([[(x+r*w*cos(i*pi/24),-y+r*w*sin(i*pi/24),z+r*h) for i in range(48)] for w,h in [(.54,0),(.72,.1),(.98,.65),(1,1.04),(.91,1.39),(.5,1.75),(.45,2),(.58,2.1),(.4,2.1),(.38,1.81)]],col)
 for s in (-1,1):
  for j in range(14):
   def ear(i):
    t=i*pi/14
    return (x+s*r*(.702+.47*sin(t)+.203*cos(t)),y,z+r*(1.555-.341*cos(t)))
   beam(ear(j),ear(j+1),.061*r,gold)
 for h,w in [(.14,.74),(1.2,.98),(2.05,.57)]:cyl(x,y,z+r*h,r*w,r*.074,gold,1,24)
def details(n,c):
 # Borders, inlaid rosettes, wainscoting and cornices.
 for s in [-1,1]:
  for j in range(18):
   x=s*8.15;y=-4.25+.53*j
   box(x,y,.044,.39,.492,.025,c)
   cyl(x,y,.071,.128,.018,gold,.86,4)
  if n:
   for j in range(13):
    x=s*(.31+j*.63)
    box(x,-4.223,3.461,.182,.237,.125,bronze,.93,1.16)
    box(x,-4.162,3.443,.101,.136,.049,gold)
   for z in [.21,3.54]:
    box(s*4.2,-4.42,z,8.45,.29,.16,bronze)
    box(s*4.2,-4.24,z+.065,8.45,.07,.042,gold)
  if n in [1,2,3,4,8]:
   for k in range(16):
    x=s*([0,1.43,2.03,1.09,1.71,0,0,0,1.34][n])
    cyl(x,.36+.294*k,.081,.099,.011,gold,1,4)
  if n==0:
   for k in range(3):
    x=s*(4.15+1.09*k)
    urn(x,1.45,.04,.39,[teal,clay,bronze][k])
    for j in range(6):
     a=j*pi/3
     beam((x,1.45,.77),(x+.27*cos(a),1.45+.27*sin(a),1.31),.041,'638040')
     gem(x+.27*cos(a),1.45+.27*sin(a),1.31,.114,['ffc44d','eb6771','fff1bb'][k])
   for j in range(11):
    x=s*(.38+j*.74);z=3.36+.037*(j-5)**2
    beam((x,-2.61,z),(x+s*.74,-2.61,3.36+.037*(j-4)**2),.027,oak)
    prop('pennant' if j%2 else 'silk',x,-2.61,z,'wind')
  if n==1:
   x=s*3.11
   cyl(x,-2.12,.04,.42,1.35,bronze,.72,24)
   cyl(x,-2.12,1.38,.46,.085,gold,1,24)
   prop('globe',x,-2.12,1.97,'globe')
   for k in range(3):
    for j in range(5):beam((s*5.7+j*.12,-1.47+k*1.83,1.08),(s*5.7+j*.12,-.91+k*1.83,1.08),.068,cream)
  if n==2:
   for k in range(3):
    x=s*(3.52+.39*k)
    cyl(x,-3,.03,.225,.49+.24*k,cream,1,24)
    candle(x,-3,.52+.24*k)
   hoop(s*5.56,-4,2.81,1.05,.077,gold)
   petals(s*5.56,-3.91,2.81,1.02,cream)
   for i in range(8):
    prop('mote',s*(.55+i*.24),-1.11,.96,'prayer',.72)
  if n==3:
   for k in range(3):
    y=-1.52+k*.57
    beam((s*2.7,y,3.47),(s*2.7,y,2.78),.024,iron)
    prop('hops',s*2.7,y,2.78,'wind')
   for k in range(4):
    x=s*5.35+.63*cos(k*1.57);y=.3+.63*sin(k*1.57)
    cyl(x,y,.981,.198,.043,cream,1,22)
    gem(x,y,1.074,.136,brass)
   urn(s*2.36,-1.31,1.05,.163,clay)
  if n==4:
   x=s*5.56
   for k in range(12):
    a=pi*k/6
    beam((x+1.83*cos(a),.54+1.83*sin(a),.08),(x+2.17*cos(a),.54+2.17*sin(a),.08),.035,gold)
   hoop(x,-3.78,3.35,.76,.072,brass)
   petals(x,-3.74,3.35,.72,gold)
   for k in range(3):prop('token',s*(.21+k*.19),-1.83+.24*k,1.03,'route')
  if n==5:
   x=s*5.56
   for k in range(5):
    u=x-1.12+k*.56
    beam((u,3.26,.21),(u,3.26,.55),.055,oak)
    box(u,3.26,.52,.52,.14,.091,gold)
    box(u,3.26,.6,.197,.082,1.15,'abbac9',.04,1)
   cyl(x-1.35,.09,.04,.143,2.26,iron,1,24)
   beam((x-1.35,-.18,2.26),(x-1.35,.37,2.26),.146,brass)
   prop('hammer',x-1.35,.09,2.26,'strike')
   for j in range(7):prop('spark',x,.09,2.06,'hit')
  if n==6:
   x=s*5.56
   for row in range(2):
    y=-3.76+row*3.52
    for i in range(12):
     u=x-1.51+i*.271
     beam((u,y+.052,2.76),(u+.08,y+.111,2.38),.026,cream)
     gem(u+.08,y+.103,2.38,.043,gold)
    petals(x,y+.094,1.68,.64,cream)
   for i in range(16):
    a=i*pi/8
    cyl(x+1.034*cos(a),3+1.034*sin(a),.074,.061,.736,dark,1,12)
   for h in [.14,.71]:circle(x,3,h,1.072,brass)
   prop('paddle',x,3,.89,'stir')
  if n==7:
   x=s*5.56
   for k in range(11):prop('bubble',x,.2,1.03,'bubble')
   for k in range(2):prop('orbit',x,.2,2.32,'orbit'+str(k))
   prop('prism',x,.2,2.32,'hover')
   for h in [.31,.81]:circle(x,.2,h,.89+.24*h,gold,.041,56)
  if n==8:
   flag(s*3.28,-4,1.82,c)
   for k in range(3):
    x=s*(4.63+k*1.1)
    pillar(x,-3.74,4.27)
    for h in [.6,1.55,2.5,3.45]:gem(x,-3.39,h,.121,jade)
   for k in range(2):
    x=s*5.12;y=-1.36+3.46*k
    cyl(x,y,.03,.61,1.16,iron,.6,28)
    cyl(x,y,1.19,.47,.36,brass,1.6,28)
    flame(x,y,1.51,1.13)
 if n==0:
  cyl(0,-1.34,1.05,.22,.07,gold)
  cyl(0,-1.34,1.1,.048,1.11,brass)
  prop('balance',0,-1.34,2.15,'balance')
 if n==1:
  hoop(0,-3.73,2.87,1.17,.102,brass)
  for j in range(12):
   a=pi*j/6
   gem(1.02*sin(a),-3.68,2.87+1.02*cos(a),.095,gold)
  prop('hands',0,-3.61,2.87,'clock')
 if n==2:
  prop('halo',0,-3.69,3.11,'clock')
  prop('prism',0,-1.13,1.61,'hover')
 if n in [3,5]:
  x,y=(0,-3.97) if n==3 else (-5.56,-3.71)
  for j in range(5):flame(x-.88+j*.44,y+.92,.33,1.1+.2*cos(j*3))
  for j in range(14):prop('spark',x,y+1,.43,'ember')
  for k in range(6):beam((x-.98+.33*k,y+.8,.27),(x-.71+.33*k,y+1.08,.54),.146,dark)
 if n==4:
  for k in range(6):beam((.7*cos(k),-1.49+.65*sin(k),.976),(.7*cos(k+1),-1.49+.65*sin(k+1),.976),.022,clay)
  prop('compass',0,-1.49,1.09,'compass')
 if n==8:
  for i in range(3):
   hoop(0,-4.01,2.41,1.87+i*.18,.109,[brass,iron,gold][i])
  for i in range(24):
   a=i*pi/12
   gem(2.07*cos(a),-3.84,2.41+2.07*sin(a),.13,jade)
  for k in range(5):prop('vortex',0,-3.91,2.41,'vortex',1-.19*k)
  counter(0,-1.38,3.79,iron)
  box(0,2.63,.045,3.03,4.95,.022,c)
 if n in [3,5]:
  x,y=(0,-3.97) if n==3 else (-5.56,-3.71)
  # Brick voussoirs, riveted lintel and grate around the hearth.
  for side in [-1,1]:
   for i in range(6):
    box(x+side*1.433,y+.89,.24+i*.311,.387,.34,.296,bronze if i%2 else stone)
  for i in range(9):box(x-1.6+i*.4,y+.88,2.01,.385,.34,.23,bronze if i%2 else stone)
  for h in [.35,.51]:beam((x-1.25,y+1.23,h),(x+1.25,y+1.23,h),.037,iron)
  for i in range(9):cyl(x-1.12+i*.28,y+1.23,.235,.026,.416,iron)
 if n in [3,6,5]:
  for side in [-1,1]:
   u=side*3.06 if n==3 else side*2.85
   box(u,-4.23,0,.26,.38,3.8,dark)
   beam((u,-4.18,2.71),(u+side*1.23,-4.18,3.62),.146,dark)
   if n!=3:
    for i in range(3):
     a=side*(3.74+.54*i)
     beam((a,-4.05,3.53),(a,-4.05,3.02),.026,iron)
     hoop(a,-4.05,2.81,.22,.059,gold if i%2 else brass)
 if n==3:
  for side in [-1,1]:
   for j in range(2):
    u=side*(4.56+j*1.5)
    for k in range(4):
     beam((u-.56,-1.62+k*.24,.046),(u+.56,-1.62+k*.24,.046),.091,oak)
    barrel(u,-1.37,.437)
 if n==7:
  for side in [-1,1]:
   for i in range(4):
    x=side*(2.44+.254*i)
    beam((x,-3.69,3.55),(x,-3.69,1.51+.188*i),.027,brass)
    urn(x,-3.69,1.19+.188*i,.16,blue if i%2 else jade)
 if n==6:
  for side in [-1,1]:
   for i in range(6):
    u=side*(3.86+i*.674)
    beam((u,1.05,.23),(u,2.06,.23),.19,[clay,teal,cream][i%3])
    for y in [1.24,1.87]:beam((u,y,.23),(u,y+.05,.23),.199,brass)
def assemblies():
 def save(name):store('prop_'+name,(0,14,0))
 for name,col in [('pennant',clay),('silk',cream)]:
  box(0,0,-.55,.47,.052,.55,col,1.42,1);gem(0,.036,-.32,.081,gold);save(name)
 beam((-.88,0,0),(.88,0,0),.044,gold)
 for s in [-1,1]:
  for d in [-1,1]:beam((s*.78,0,0),(s*.78+d*.27,0,-.53),.017,brass)
  cyl(s*.78,0,-.65,.21,.14,gold,1.61,24)
 save('balance')
 for j in range(15):
  a=j*2.4;gem(.11*cos(a),.11*sin(a),-.09-j*.042,.125,'98a948' if j%2 else 'd7b751')
 beam((0,0,.03),(0,0,-.69),.032,'738e36')
 save('hops')
 for j in range(16):
  a=j*pi/8;beam((.49*sin(a),.49*cos(a),0),(.22*sin(a),.22*cos(a),.436),.024,gold)
  beam((.49*sin(a),.49*cos(a),0),(.22*sin(a),.22*cos(a),-.436),.024,gold)
 hoop(0,0,0,.49,.038,brass);circle(0,0,0,.49,gold)
 for s in (-1,1):circle(0,0,s*.436,.22,brass,.019)
 gem(0,0,0,.35,teal);save('globe')
 gem(0,0,.873,.082,blue)
 gem(.606,0,.199,.074,brass)
 beam((0,0,0),(0,0,.89),.044,gold);beam((0,0,0),(.63,0,.21),.064,cream);gem(0,0,0,.13,brass);save('hands')
 for j in range(12):gem(1.23*sin(j*pi/6),0,1.23*cos(j*pi/6),.061,gold)
 petals(0,0,0,1.2,gold);hoop(0,0,0,1.23,.04,blue);save('halo')
 cyl(0,0,-.114,.002,.221,blue,1,6);gem(0,0,0,.056,blue);save('mote')
 cyl(0,0,0,.093,.27,clay,.44);gem(0,0,.29,.075,gold);save('token')
 for j in range(24):
  a=j*pi/12
  beam((.5*cos(a),.5*sin(a),0),(.392*cos(a),.392*sin(a),0),.018 if j%6==0 else .008,brass)
 circle(0,0,0,.497,gold);box(0,0,.02,.128,.46,.064,clay,.1,1);gem(0,0,.081,.108,jade);save('compass')
 beam((0,0,0),(1.52,0,0),.078,oak)
 box(1.35,0,-.2,.48,.54,.52,iron)
 for u in [1.18,1.51]:box(u,0,-.22,.066,.58,.56,brass)
 save('hammer')
 beam((.28,0,-.41),(.68,0,1.43),.069,oak);box(.32,0,-.22,.19,.39,.54,brass);save('paddle')
 gem(-.826,0,0,.066,blue)
 hoop(0,0,0,.826,.025,gold);gem(.826,0,0,.088,light);save('orbit')
 for j in range(6):
  a=j*pi/3
  beam((.33*cos(a),.33*sin(a),-.02),(0,0,.49),.014,gold)
 cyl(0,0,-.44,.015,.42,teal,22,6);cyl(0,0,-.02,.33,.51,jade,.04,6);cyl(0,0,-.043,.338,.046,gold,1,6);save('prism')
 def drop(r,tint):
  rings([[(r*cos(a)*sin(j*pi/12),r*sin(a)*sin(j*pi/12),-r*cos(j*pi/12)) for a in [i*pi/9 for i in range(18)]] for j in range(1,12)],tint)
  gem(-.44*r,.57*r,.61*r,.19*r,paper)
 drop(.091,jade);save('bubble')
 cyl(0,0,-.063,.021,.124,light,.03,8);gem(0,0,0,.044,light);save('spark')
 for k in range(3):
  for i in range(26):
   a=k*2*pi/3+i*.069;r=1.69-.018*i
   beam((r*cos(a),0,r*sin(a)),((r-.018)*cos(a+.069),0,(r-.018)*sin(a+.069)),.072,teal if i<9 else jade)
  gem(r*cos(a),0,r*sin(a),.118,blue)
 save('vortex')
 for r,h,col,dy in [(.265,1,'f44921',0),(.18,.75,light,.122),(.093,.49,'fff1bb',.213)]:
  rings([[(r*width*cos(i*pi/16)+.13*t*t,-dy+r*width*sin(i*pi/16),h*t) for i in range(32)] for t,width in [(0,.68),(.18,1),(.33,.9),(.44,.67),(.53,.49),(.71,.34),(.83,.27),(.94,.13),(1,.008)]],col)
 rings([[(.139+r*cos(a*pi/12),-.072+r*sin(a*pi/12),z) for a in range(24)] for z,r in [(.09,.057),(.23,.115),(.39,.075),(.541,.006)]],light)
 save('flame')
 cyl(.14,0,-.153,.111,.285,oak,1.18,24)
 for h in [-.148,.094]:cyl(.14,0,h,.138,.032,brass,1,24)
 cyl(.14,0,.125,.118,.024,cream,1,24)
 hoop(.017,0,0,.081,.026,gold,24)
 for j in range(8):
  a=j*pi/4
  beam((.14+.11*cos(a),.11*sin(a),-.13),(.14+.13*cos(a),.13*sin(a),.109),.006,dark)
 save('mug')
 Path('game/props.json').write_text(json.dumps(runs))
