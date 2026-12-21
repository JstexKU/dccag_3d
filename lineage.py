"""Race-specific sculpting in Blender coordinates (x, forward, height)."""
def tablet(outline,front,thick,tint,bevel=.13):
 # Carved polygon with an inset table, shoulders and rough darker side planes.
 x=sum(p[0] for p in outline)/len(outline)
 z=sum(p[1] for p in outline)/len(outline)
 def row(scale,dy):
  return [(x+scale*(a-x),-(front(a,b) if callable(front) else front)-dy,z+scale*(b-z)) for a,b in outline]
 start=len(C)
 rings([row(.86,-thick),row(1,-thick*.36),row(.985,-thick*.23),row(1-bevel*.7,-thick*.035),row(1-bevel,0)],tint,False)
 n=len(outline)
 for j in range(n):
  C[start+1+3*n+j]=shade(tint,1.08 if outline[j][1]>z else .91)
  C[start+1+j]=shade(tint,.71)
  C[start+1+2*n+j]=shade(tint,1.22 if outline[j][1]>z else .82)

def mineral(x,y,z,w,h,lean,tint):
 rows=[]
 for t,r in [(0,.75),(.26,1),(.73,.84),(.79,.71),(.926,.31),(1,.028)]:
  rows.append([(x+t*lean+w*r*cos(a*pi/4),-y+w*.76*r*sin(a*pi/4)+.034*t,z+t*h) for a in range(8)])
 start=len(C)
 rings(rows,tint,False)
 for k in range(40):C[start+1+k]=shade(tint,[.81,1.06,1.24,.98][k%4]*(1.15 if k>23 else 1))
 
def basalt(f):
 slab='807590' if f else '52657a'
 slate='504760' if f else '344158'
 seam='ffa754' if f else '54ffed'
 eye_colors.update([seam,'fcfff1'])
 # Stepped jaw, temples and occipital rock strata.
 for j,(z,w,d,h) in enumerate([(-.115,.186,.192,.15),(.009,.289,.224,.183),(.169,.315,.241,.179),(.316,.273,.226,.103)]):
  rows=[]
  for t,r in [(0,.87),(.21,1),(.82,.98),(1,.79)]:
   rows.append([(w*r*cos(a*pi/8),d*r*sin(a*pi/8)+.018,z+t*h+.013*sin(3*a*pi/8+j)) for a in range(16)])
  rings(rows,slate if j<3 else slab,False)
 for s in sides:
  def tile(points,y,d,c):
   tablet([(s*x,z) for x,z in points],lambda x,z:y-.34*abs(x),d,c)
  tile([(.025,.205),(.043,.354),(.198,.407),(.29,.326),(.27,.232),(.113,.195)],.281,.123,slab)
  tile([(.038,.127),(.083,.218),(.244,.237),(.238,.129),(.11,.088)],.298,.093,'1a1b31')
  for q in range(3):
   x=.145+.036*q
   tile([(x,.074+.018*q),(x+.028,.098+.018*q),(x+.039,.066+.018*q),(x+.021,.046+.018*q)],.294,.047,shade(slab,1.22 if q==1 else .94))
  tile([(.063,.163),(.198,.201),(.177,.155),(.102,.132)],.31,.038,seam)
  tile([(.103,.163),(.158,.183),(.145,.153),(.112,.147)],.316,.015,'fcfff1')
  tile([(.01,.201),(.07,.279),(.216,.318),(.295,.263),(.199,.219),(.094,.193)],.335,.106,shade(slab,1.14))
  tile([(.102,.099),(.21,.14),(.296,.202),(.321,.09),(.235,.017),(.142,.044)],.283,.137,slab)
  tile([(.108,.025),(.202,.012),(.296,.067),(.272,-.041),(.158,-.123),(.079,-.096)],.267,.149,shade(slab,.85))
  for j in range(3):
   mineral(s*(.161+.054*j),-.079,.289-.038*j,.079,.283-.022*j if f else .18-.019*j,s*(.058+.034*j),slab if j!=1 else slate)
  for j in range(3):
   mineral(s*(.198+.024*j),-.15,.012+.091*j,.095,.15,s*.027,slab)
  # Quartz branching down the brow ridge and fine chips along the jaw.
  def crack(path,y,r,tone):
   arc([(s*x,y-.34*x,z) for x,z in path],r,tone)
  crack([(.074,.262),(.123,.249),(.164,.285),(.21,.261)],.337,.005,slate)
  crack([(.123,.249),(.141,.221),(.168,.229)],.337,.003,seam)
  crack([(.128,.009),(.183,-.026),(.176,-.068)],.268,.005,slate)
  arc([(s*.246,.21,.115),(s*.232,.22,.094),(s*.256,.211,.075),(s*.24,.215,.056)],.005,seam)
 tablet([(-.092,.235),(-.072,.365),(.027,.441),(.102,.34),(.061,.239),(0,.208)],.283,.128,slab)
 tablet([(-.029,.31),(0,.364),(.029,.31),(0,.262)],.294,.023,seam)
 tablet([(-.032,.22),(.032,.22),(.071,.077),(0,.052),(-.071,.077)],.324,.11,shade(slab,1.1))
 tablet([(-.174,.069),(.168,.067),(.142,.002),(.016,.017),(-.126,-.002)],.253,.122,slab)
 tablet([(-.137,-.009),(.014,.007),(.149,-.008),(.11,-.115),(.019,-.153),(-.109,-.122)],.25,.134,slab)
 for k in range(5):
  x=(k-2)*.083
  mineral(x,-.081,.299,.082,.14+.058*(2-abs(k-2))+.029*sin(k*2),x*.38,shade('897cb2',1.11 if k%2 else .91))
 for s in sides:
  for z in [.015,.114,.217]:
   tablet([(s*.014,z),(s*.145,z+.024),(s*.213,z+.128),(s*.081,z+.105)],lambda x,z:-.275+.45*abs(x),-.086,slab)
  arc([(s*.08,-.242,.224),(s*.061,-.258,.173),(s*.103,-.232,.105),(s*.086,-.256,.058)],.006,seam)
 for k in range(3):
  mineral(.066*(k-1),-.196,.1,.049,.186,0,seam if k==1 else slate)

def ring_horn(a,b,c,r,root,tipcolor):
 # Swept keratin taper with circumferential growth rings.
 a,b,c=map(Vector,(a,b,c))
 rows=[]
 for k in range(73):
  t=k/72
  p=a.lerp(b,t).lerp(b.lerp(c,t),t)
  tangent=(b-a).lerp(c-b,t).normalized()
  v=tangent.cross(Vector((1,0,0))).normalized()
  w=tangent.cross(v)
  radius=r*(.009+(1-t)**.74)*(1+.055*sin(48*t))
  row=[]
  for j in range(32):
   x,y,z=p+radius*(v*cos(j*pi/16)+w*sin(j*pi/16))
   row.append((x,-y,z))
  rows.append(row)
 start=len(C)
 rings(rows,root)
 for k in range(72):
  col=shade(root if k<43 else tipcolor,[.69,.86,.98,1.13][min(3,k//14)] if k<43 else 1.)
  if k in [12,13,14]:col=gold
  elif k%10==0:col=shade(col,.78)
  C[start+1+k*32:start+1+(k+1)*32]=[col]*32

def portrait(k,f,skin,hair):
 # Sample the same facial surface for the cranium, nose, eyelids and mouth.
 def shape(x,z):
  a=.271*(1-(.126 if f else .067)*max(0,(.134-z)/.239))
  d=.237*max(.0001,1-(x/a)**2-((z-.165)/.283)**2)**.5
  def g(u,v,w,h):return math.exp(-((abs(x)-u)/w)**2-((z-v)/h)**2)
  return d+.026*g(.133,.098,.091,.064)-.016*g(.112,.173,.07,.044)+.025*g(0,.026,.117,.068)+(.041 if k==2 else .025)*g(0,.149,.032,.076)
 rows=[]
 for n in range(73):
  t=-1.548+n*3.096/72
  z=.165+.283*sin(t)
  w=.271*cos(t)*(1-(.126 if f else .067)*max(0,(.134-z)/.239))
  row=[]
  for i in range(128):
   a=i*pi/64;x=w*sin(a)
   y=.237*cos(t)*cos(a)
   if cos(a)>0:y+=min(1,cos(a)*4)*(shape(x,z)-y)
   row.append((x,-y,z))
  rows.append(row)
 start=len(C)
 rings(rows,skin)
 # Warm cheek and nose tones baked into the facial surface.
 for band in range(72):
  for j in list(range(22))+list(range(106,128)):
   x,y,z=rows[band][j]
   d=((abs(x)-.144)/.067)**2+((z-.086)/.037)**2
   if d<1.38:
    C[start+1+band*128+j]=['e2946d','f6b08b','bb7246','','b56cac'][k] if d>.51 else ['dc8465','f69f82','ae6247','','bd65a2'][k]
 for s in sides:
  iris=['398cb8','20bd87','58bdc1','f6961d','f85d96'][k]
  gaze(s,.111,.174,.071,shape,iris,'hero',f)
  def surface(x,z,d=.002):return (s*x,shape(x,z)+d,z)
  sweep(surface(.047,.154),surface(.108,.11),surface(.175,.153),.005,shade(skin,.72),.46)
  sweep(surface(.166,.19),surface(.185,.2),surface(.195,.22),.008,'241531',.04)
  # Alar folds at the base of the bridge, with a warmer underside.
  sweep(surface(.006,.107),surface(.022,.094,.006),surface(.036,.105),.004,shade(skin,.61),.3,.66)
  sweep(surface(.024,.121),surface(.039,.108,.008),surface(.034,.1),.006,shade(skin,1.06),.24)
  if k in [0,1]:
   for i in range(4):
    x=.105+.021*i;z=.088+.011*sin(i*2.7)
    oval(*surface(x,z),.004,.003,.004,shade(skin,.69))
  if f:
   sweep(surface(.13,.21,.012),surface(.189,.19,.012),surface(.209,.226,.007),.008,'281c32',.03)
  if k==1:
   sweep((s*.239,.057,.118),(s*.33,.095,.105),(s*.447,-.018,.266),.017,shade(skin,1.11),.18)
   sweep((s*.26,.051,.178),(s*.321,.083,.208),(s*.406,.005,.226),.012,shade(skin,.79),.13)
   sweep((s*.213,-.014,.145),(s*.38,-.045,.178),(s*.531,-.116,.351),.093,skin,.019,.61)
   sweep((s*.244,.044,.14),(s*.364,.031,.18),(s*.48,-.064,.296),.039,'bf705b',.025,.69)
   sweep((s*.247,.038,.203),(s*.373,.022,.217),(s*.514,-.094,.33),.023,shade(skin,1.19),.1)
  if k==4:
   ring_horn((s*.217,-.082,.298),(s*.556,-.283,.474),(s*(.314 if f else .372),.034,.708 if f else .655),.1,'543452','ffcd8d')
  if k==4:
   for j in range(3):
    gem(*surface(.147+.017*j,.106-.014*j,.008),.012-.002*j,'e1a1f2')
  for j in range(4):
   x=.205+j*.015
   sweep((s*x*.8,-.091,.434),(s*.334,-.112-j*.012,.307),(s*(.238-.029*j),-.21,.046-.036*j),.057,shade(hair,1.12-.071*j),.06,.83)
 oval(0,shape(0,.116)-.011,.115,.057 if k==2 else .032,.05 if k==2 else .036,.036 if k==2 else .027,skin)
 for s in sides:oval(s*.018,shape(.018,.1)+.012,.1,.008,.006,.004,shade(skin,.57))
 lips(shape,skin,f)

def pelt(s,hair,skin):
 # Guard hairs over the shorter undercoat, with a warm inner ear.
 for row in range(3):
  for j in range(5):
   x=.08+.039*j
   z=.373-.043*row-.014*j
   y=.148-.019*j+.021*row
   sweep((s*x,y-.031,z),(s*(x+.046),y+.025,z+.054),(s*(x+.088),y-.029,z+.018),.028,shade(hair,1.31 if j%2 else 1.08),.035,.63)
 for j in range(6):
  sweep((s*(.146+.015*j),.091,.328),(s*.232,.134,.412),(s*.266,.033,.566-.016*j),.019,shade(hair,1.42),.038,.78)
 for j in range(5):
  x=s*(.096+.033*j)
  sweep((x,.173,.123),(x+s*.077,.25,.081),(x+s*.144,.144,.048-.022*j),.037,'d9c8b3' if j<3 else shade(skin,1.23),.019,.65)
 for k in range(4):
  sweep((s*.111,.32,.067+k*.013),(s*.218,.336,.068+k*.031),(s*(.365+.019*k),.275,.038+.026*k),.004,cream,.08,steps=9,n=8)
 for j in range(3):
  oval(s*(.055+.023*j),.39-j*.013,.088+.009*(j%2),.007,.006,.006,'694958')
 sweep((0,.405,.071),(s*.041,.402,.049),(s*.117,.33,.06),.008,'392532',.25)
 
def scales(s,skin):
 for row in range(4):
  for k in range(7):
   a=1.42+.222*k+.104*(row%2)
   v=-.36+row*.262
   def point(u,w,depth):
    return (s*(.28+depth)*sin(u)*cos(w),-.013+(.261+depth)*cos(u)*cos(w),.191+(.239+depth)*sin(w))
   sweep(point(a,v,.001),point(a+.114,v+.03,.02),point(a+.25,v-.14,.008),.031,shade(skin,1.18 if (k+row)%3 else .89),.012,.56,.11,9,14)

def headgear(race,style):
 # Open temples. Each band follows its own arc and stops before the root of the ear or horn.
 metal=style=='plate'
 cloth='3d82a6'
 base=steel if metal else cloth
 trim=gold if style!='trail' else 'ba905f'
 span,z,w,d={
 'elf':(1.38,.331,.312,.301),'dwarf':(1.81,.312,.311,.304),
 'beastman':(.94,.296,.294,.252),'demonkin':(1.21,.338,.316,.311),
 'dragonkin':(1.06,.359,.295,.259),'olongr':(1.17,.339,.349,.32)
 }[race]
 def pos(u,h,delta=0):
  a=span*u
  return ((w+delta)*sin(a),(d+delta)*cos(a),z+h+.036*abs(u))
 brow_band(pos,base,trim,.039 if metal else .027)
 for s in sides:
  for k in range(8):
   u=s*(.11+.098*k)
   beam(pos(u,.008,.038 if metal else .026),pos(u+.044*s,-.008,.038 if metal else .026),.005,trim)
  if race=='elf':
   for j in range(3):
    sweep(pos(.58*s,.012),pos(.91*s,.105-j*.026,.022),pos(1.15*s,.196-.048*j),.029,trim if j!=1 else base,.02,.46)
   sweep(pos(.94*s,0),(s*.347,.04,.274),(s*.31,.029,.162),.018,trim,.62)
   loop(s*.31,.029,.127,.039,.009,trim)
   gem(s*.31,.028,.079,.023,mint)
  if race=='beastman':
   sweep(pos(.5*s,.014),(s*.11,.131,.429),(s*.048,-.22,.378),.049,base,.69,.72)
   sweep(pos(.97*s,0),(s*.317,.076,.287),(s*.293,-.172,.244),.038,trim,.84)
  if race=='demonkin':
   sweep(pos(.72*s,.019),(s*.169,.147,.471),(s*.104,-.219,.474),.043,base,.68)
   for i in range(4):gem(*pos(s*(.6+.1*i),0,.034),.014,trim)
  if race=='dragonkin':
   sweep(pos(.61*s,.015),(s*.164,.022,.517),(s*.062,-.229,.321),.057,base,.42,.71)
   for i in range(3):gem(*pos(s*(.44+.211*i),0,.035),.017,trim)
  if race=='dwarf':
   sweep(pos(.92*s,.011),(s*.351,.047,.186),(s*.289,.126,.017),.067,base,.55,.72)
   for j in range(3):gem(*pos(.23*s*(j+1),.003,.034),.022,trim)
  if race=='olongr':
   for j in range(3):
    x=.092*j
    def face(x,z):return .35-.47*abs(x)
    tablet([(s*(x+.008),.323+x*.18),(s*(x+.092),.328+x*.18),(s*(x+.099),.414),(s*(x+.049),.472-.14*x),(s*(x+.008),.401)],face,.085,base)
    gem(s*(x+.045),face(x+.045,0),.38,.021,trim)
 if race=='dwarf':
  loft([(.318,.319,.336,0,-.013),(.399,.302,.317,0,-.023),(.518,.189,.19,0,-.045),(.559,.053,.069,0,-.034)],base)
 if style=='plate':
  tablet([(-.063,z+.032),(0,z+.175),(.063,z+.032),(0,z-.045)],d+.062,.068,trim)
 elif style=='mystic':
  loop(0,d+.038,z+.061,.067,.012,trim)
  gem(0,d+.044,z+.067,.04,violet)
 else:
  sweep(pos(-.41,0),pos(-.207,.056,.067),pos(.28,.11),.029,cloth,.035)
 gem(0,d+.068,z+.012,.044,mint if race!='dwarf' else red)

def lithic_kit():
 for sex in [0,1]:
  slab='807590' if sex else '52657a'
  seam='ffa754' if sex else '54ffed'
  for s in sides:
   tablet([(s*.013,.374),(s*.234,.39),(s*.292,.48),(s*.162,.572),(s*.015,.512)],lambda x,z:.294-.39*abs(x),.144,slab)
   sweep((s*.19,.173,.504),(s*.241,.186,.344),(s*.117,.255,.164),.035,oak,.88,.67)
   gem(s*.167,.244,.367,.037,gold)
   beam((s*.078,.242,.493),(s*.094,.236,.453),.008,seam)
   beam((s*.094,.236,.453),(s*.058,.267,.422),.006,seam)
  loft([(.38,.141,.129,0,0),(.56,.19,.16,0,0),(.699,.157,.157,0,0)],slab,n=16)
  save('rock_chest'+str(sex))
  for s in sides:
   for j in range(3):
    mineral(s*(.04+j*.056),-.029,.022-j*.039,.098,.199-j*.01,s*(.027+j*.052),slab)
   for j in range(3):
    z=-.153+j*.052
    loft([(z,.188,.18,0,0),(z+.026,.21,.205,0,0),(z+.093,.171,.16,0,0)],'3d82a6' if j!=1 else steel,n=16)
    cyl(0,0,z,.203,.016,gold,1,16)
   gem(0,.202,-.044,.053,seam)
   save('rock_arm'+str(sex)+('L' if s<0 else 'R'))
  loft([(-.277,.074,.081,0,.012),(-.192,.114,.117,0,0),(-.092,.128,.116,0,0),(.019,.087,.089,0,0)],slab,n=12)
  for z in [-.206,-.064]:cyl(0,0,z,.127,.031,gold,1,12)
  tablet([(-.082,-.119),(0,-.218),(.082,-.112),(0,-.038)],.139,.084,steel)
  gem(0,.142,-.119,.04,seam)
  save('rock_bracer'+str(sex))

def clipped_head(race,sex):
 # Tuck hair into the liner without touching the eyes or lower jaw.
 vertices=V[:];faces=F[:];tones=C[:];normals=smooth.copy()
 save('face_'+race+str(sex))
 for x,y,z in vertices:
  t=min(1,max(0,(z-.23)/.119))
  factor=1-.23*t
  V.append((x*factor,y*factor,z-max(0,z-.27)*.49))
 F.extend(faces);C.extend(tones);smooth.update(normals)
 save('helmed_'+race+str(sex))

def guard_hairs(tailframe,hair):
 for n in range(10):
  for i in range(11):
   t=.079+n*.079
   a=(i+.5*(n%2))*2*pi/11
   def p(v,h):
    x,y,z=tailframe(v,a)
    return (x+h*cos(a),-y,z+h*sin(a))
   col=hair if n<8 else cream
   sweep(p(t,-.024),p(t+.049,.032),p(t+.127,.016),.029,shade(col,1.14 if (i+n)%3 else .86),.015,.64,.12,7,10)

def stone_knee(f):
 tint='807590' if f else '52657a'
 seam='ffa754' if f else '54ffed'
 for s in sides:
  tablet([(s*.013,.023),(s*.117,.035),(s*.134,-.067),(s*.071,-.182),(s*.018,-.133)],lambda x,z:.179-abs(x)*.29,.082,tint)
  sweep((s*.123,.065,-.013),(s*.144,.144,-.056),(s*.047,.162,-.171),.014,gold,.67)
 tablet([(-.073,-.015),(0,.061),(.073,-.015),(0,-.116)],.191,.063,steel)
 gem(0,.193,-.014,.042,seam)
 save("rock_knee"+str(f))
