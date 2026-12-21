"""Build the interchangeable meshes used by every DCCAG scene. Coordinates right, forward, up."""
from pathlib import Path
import json,re
exec(Path('capital.py').read_text().split('def house(')[0])
black='201c30';steel='52617b';edge='c1d9e3';bone='e8d8ae';red='a9393c';mint='54ffed';ice='86eaff';violet='9552d8'
def oval(x,y,z,a,b,h,c,n=10):
 n=max(12,n*(3 if max(a,b,h)>.19 else 2))
 if max(a,b,h)>.044:n=max(36,n*2)
 if max(a,b,h)>.25:n=max(64,n)
 steps=(36 if n>45 else 19) if n>=32 else (16 if n>=21 else 9)
 rows=[]
 for j in range(steps+1):
  lat=(j/steps-.5)*3.11
  rows.append([(x+a*cos(lat)*cos(i*2*pi/n),-y+b*cos(lat)*sin(i*2*pi/n),z+h*sin(lat)) for i in range(n)])
 rings(rows,c)
# Curved tapered sections, with an elliptical cross section and a swept ridge.
def sweep(a,mid,b,r,c,q=.035,aspect=1.,bulge=.18,steps=14,n=24):
 a,m,b=[Vector((x,-y,z)) for x,y,z in (a,mid,b)]
 # Carve longitudinal ridges into tapered locks, horns and scales.
 ridged=q<.12 and r>=.029 and (b-a).length>r*1.35
 if ridged:
  n=max(20,n)
  steps=max(10,steps)
 u=(m-a).normalized()
 v=u.orthogonal().normalized()
 rows=[]
 for k in range(steps+1):
  t=k/steps
  pos=a.lerp(m,t).lerp(m.lerp(b,t),t)
  tangent=(m-a).lerp(b-m,t).normalized()
  w=tangent.cross(v).normalized();v=w.cross(tangent)
  radius=r*((1-t)+q*t+bulge*sin(pi*t))
  if ridged:
   row=[]
   for i in range(n):
    angle=i*2*pi/n
    depth=.095 if aspect<.9 else .051
    fluting=1+depth*sin(pi*t)*cos(5*angle+1.6*t)
    row.append(pos+radius*fluting*(v*cos(angle)+w*aspect*sin(angle)))
   rows.append(row)
   continue
  rows.append([pos+radius*(v*cos(i*2*pi/n)+w*aspect*sin(i*2*pi/n)) for i in range(n)])
 rings(rows,c)
def tip(a,b,r,c,q=.02):
 mid=Vector(a).lerp(Vector(b),.47)
 if r>.075:mid.y-=.24*r
 sweep(a,mid,b,r,c,q,1,.135,10 if r>.06 else 6,24 if r>.06 else 16)
# Record the authored tonal ramps, including highlights and shadow layers.
ramps={}
def shade(h,f):
 out=''.join('%02x'%min(255,int(v*f)) for v in bytes.fromhex(h))
 if h in ramps:
  channel,amount=ramps[h]
  ramps[out]=[channel,round(amount*f,4)]
 return out
def arc(points,r,c):
 for a,b in zip(points,points[1:]):beam(a,b,r,c)
def loop(x,y,z,r,thick,c,n=16):
 arc([(x+r*cos(i*2*pi/n),y,z+r*sin(i*2*pi/n)) for i in range(n+1)],thick,c)
def save(key):
 obj=store(key)
 obj.location=((len(sc.objects)-1)%12*3,-int((len(sc.objects)-1)/12)*3,0)
 return obj
sides=[-1,1]
hero=True
exec(Path("countenance.py").read_text())
exec(Path("sculpt.py").read_text())
exec(Path("finishing.py").read_text())
exec(Path("dragonkin.py").read_text())
exec(Path("tailoring.py").read_text())
exec(Path("lineage.py").read_text())
exec(Path('dwarf.py').read_text())
exec(Path('heraldry.py').read_text())
races=['human','elf','dwarf','beastman','demonkin','dragonkin','olongr']
pigments={}
for k,race in enumerate(races):
 for sex in [0,1]:
  skin=['e8a577','f7c395','c27b46','767489','ab74bd','c47636','736d88'][k]
  hair=['543038','be6834','c54a24','49425d','322644','814531','565274'][k] if not sex else ['f0b648','e7d5b9','a73823','c8c0c6','d2bde9','f1b03a','9688c5'][k]
  if k==5:skin="ce6537" if sex else "ac492c"
  iris=['398cb8','20bd87','58bdc1','f6961d','f85d96','68f2c9' if sex else 'ffaf20','ffa754' if sex else '54ffed'][k]
  ramps={skin:[0,1],hair:[1,1],iris:[2,1]}
  pigments[race+str(sex)]=ramps
  if k in [0,1,2,4]:
   ramps['372030']=[1,.52]
   for j,key in enumerate([['e2946d','dc8465'],['f6b08b','f69f82'],['bb7246','ae6247'],[],['b56cac','bd65a2']][k]):
    ramps[key]=[0,.98-j*.05,.10+j*.11]
   if k==1:ramps['bf705b']=[0,.79,.27]
  if k==3:
   ramps.update({'827589':[0,1],'7e778c':[0,1],'b4a2a3':[0,1.25],'d9c8b3':[0,1.46],'ffc250':[2,1.45]})
  if k==5:
   ramps.update({'bb592f':[0,1],'d57034':[0,1.2],'a44726':[0,.93],'c68b51':[1,1],'ffe2a7':[1,1.58],'ffc250':[2,1.45]})
  if k==6:
   ramps.update({'807590' if sex else '52657a':[0,1],'504760' if sex else '344158':[0,.65],'897cb2':[1,1]})
  beast=k in [3,5];stoneborn=k==6
  if race=="dragonkin":
   drake_face(sex,skin)
  elif stoneborn:
   basalt(sex)
  else:
   if beast:oval(0,0,.165,.271,.237,.283,skin,12)
   else:portrait(k,sex,skin,hair)
   if beast:
    muzzle()
    oval(0,.209,.083,.15,.197,.101,cream)
    oval(0,.372,.129,.072,.055,.046,black)
    for i in sides:
     tip((i*.108,.305,.089),(i*.112,.324,-.016),.036,bone)
     for j in range(3):tip((i*.19,-.023,.22-j*.074),(i*(.43-j*.04),-.105,.24-j*.15),.13,hair)
   elif k==2:
    dwarf_hair(sex,hair)
   elif not stoneborn:
    oval(0,-.045,.323,.289,.264,.198,hair)
    fringe(race,sex,hair)
   for i in sides:
    if beast:
     gaze(i,.115,.202,.079,curved_face(0,.165,.271,.237,.283),'f6961d','wolf',sex)
     pelt(i,hair,skin)
    if k==3:
     tip((i*.16,0,.31),(i*.281,-.06,.617),.145,hair)
     tip((i*.18,.072,.35),(i*.265,.037,.532),.065,'cc8682')
    if sex and k<5 and k!=2:
     oval(i*.225,-.12,.096,.116,.118,.292,hair)
     cyl(i*.239,-.12,-.11,.091,.042,gold)
     tip((i*.245,-.119,-.107),(i*.295,-.185,-.33),.095,hair)
   if not beast and not stoneborn:
    for side in sides:
     oval(side*.245,.002,.131,.055,.054,.099,skin)
     if k!=1:auricle(side,skin)
     if sex:gem(side*.259,.026,.046,.032,gold)
     if k==2:continue
     for lock in range(4):
      tip((side*(.183+.017*lock),.059,.341),(side*.262,.127-lock*.056,.154-lock*.03),.067,hair)
   # Separate upper eyelid, iris rim, lower lashes, ear ridges and temple locks.
   for side in sides:
    if beast:
     for row in range(4):
      x=side*(.22+.014*row)
      tip((x,.078,.18-row*.045),(x+side*.096,-.068,.064-row*.055),.063,hair)
     oval(side*.039,.413,.159,.014,.009,.011,'090917')
    elif not stoneborn:
     if k==2:continue
     for strand in range(8):
      a=.33+.161*strand
      arc([(side*.29*sin(a)*cos(v),-.042+.264*cos(a)*cos(v),.321+.201*sin(v)) for v in [.22,.52,.79,1.08,1.34]],.006,hair)

    else:
     for t in range(3):gem(side*(.15+t*.024),.186-t*.021,.091-t*.026,.022,ice)
   if not stoneborn and not beast and k!=2:
    for lock in range(-4,5):
     u=lock/4
     x=.231*u
     y=-.24+.12*u*u
     sweep((x*.55,-.11,.424),(x*1.25,y-.108,.221),(x+.043,y+.032,.006+.064*abs(u)),.082,shade(hair,1.12 if lock%2 else .89),.05,.81,.28)
    if sex:
     sweep((0,-.214,.274),(-.17,-.483,.241),(-.074,-.39,-.089),.106,hair,.12,1.,.34)
     oval(0,-.291,.262,.074,.058,.065,gold)
   for i in sides:
    if beast:
     for row in range(3):
      sweep((i*.166,.127,.256-row*.071),(i*.318,.19,.184-row*.079),(i*.368,.107,.173-row*.095),.071,shade(skin,1.27 if row==1 else 1.08),.018,.76)
  heritage(race,sex,skin,hair)
  if k in [0,2]:clipped_head(race,sex)
  else:save('face_'+race+str(sex))
  if race=='dragonkin':
   drake_face(sex,skin,covered=True)
   heritage(race,sex,skin,hair)
   save('helmed_dragonkin'+str(sex))
  oval(0,0,.31,.23 if sex else .25,.18,.33,skin)
  # Profile the neck and trapezius where the character meets the collar.
  loft([(.435,.184,.131,0,0),(.514,.157,.141,0,-.006),(.56,.126,.118,0,-.009),(.626,.121,.121,0,.004),(.65,.142,.124,0,0)],skin,n=32)

  save('base_'+race+str(sex))
  if race=="dragonkin":
   drake_tail(skin)
   save('tail_'+race+str(sex))
  elif beast:
   # The root lives on the same transform as the cloak. Its highest vertex stays below the hem.
   def tailframe(t,a):
    radius=max(.0025,(.079+.052*sin(pi*t))*(1-t**4))
    return (.119*sin(t*3.4)+radius*cos(a),.142+.902*t,-.029-.24*sin(t*2.7)+radius*sin(a))
   guard_hairs(tailframe,hair)
   tail_skin(lambda t:[tailframe(t,a*pi/20) for a in range(40)],40,72,lambda j:hair if j<54 else cream)
   for seg in range(8):
    for side in sides:
     x,y,z=tailframe((seg+.34)/8,0 if side==1 else pi)
     tip((x,-y,z),(x+side*.039,-y-.127,z-.026),.043,hair if seg<6 else cream)
   save('tail_'+race+str(sex))
exec(Path('armoury.py').read_text())
ramps={}
for race in races:
 if race!='human':
  boot(race)
  save('shoe_'+race)
 for i in sides:
  gauntlet(race,i)
  save('grip_'+race+('L' if i<0 else 'R'))
lithic_kit()
for f in [0,1]:stone_knee(f)
for race in races[1:]:
 for style in ['plate','trail','mystic']:
  headgear(race,style)
  save('crown_'+race+'_'+style)
exec(Path('embroidery.py').read_text())
classes=['tank' ,'warrior','rogue','mage','cleric','paladin','ranger','monk','bard','warlock','civil']
for j,prof in enumerate(classes):
 color=['40536d','9c302a','453754','3356a5','ecc67a','315799','31644f','c04124','137b80','5a307d','3d82a6'][j]
 trim=[edge,gold,'bcb4c9',ice,cream,gold,'b6b069','ffa442',gold,'d09fe2',oak][j]
 heavy=j in [0,1,5];robe=j in [3,4,9]
 plate=steel if heavy else color
 sleeve(j,plate,trim,heavy,robe)
 insignia(j,color,trim)
 save('sleeve_'+prof)
 torso(j,plate,color,trim,heavy,robe)
 if j!=10:

  for i in sides:

   beam((0,.26,.282),(i*.198,.147,.499),.026,trim)
  gem(0,.252,.333,.077,mint if robe else trim)
 if j==6:
  for h in [.135,.384]:
   sweep((.162,-.106,h),(.261,-.201,h+.026),(.327,-.324,h),.036,oak,.97)
   cyl(.302+h*.11,-.318,h,.111,.032,trim,1,24)
  sweep((.309,-.31,.064),(.331,-.321,.28),(.357,-.34,.5),.098,oak,1.08,bulge=.022)
  for i in range(4):beam((.3+i*.038,-.32,.46),(.37+i*.047,-.36,.71+i*.034),.014,cream)
 if j==2:beam((-.156,.198,.088),(.242,.193,.521),.047,oak)
 if j==7:cyl(0,0,.093,.253,.087,gold)

 if j==9:
  for i in sides:tip((i*.241,0,.456),(i*.463,-.11,.881),.102,black)
 for i in sides:
  for k in range(4):
   a=.29+k*.34
   gem(i*.237*sin(a),.237*cos(a),.14,.015,trim)
  # Articulated plates, laced leather or embroidered surcoats.
  if heavy:
   for row in range(4):
    path=[(i*(.025+.208*u/12),.249-.108*(u/12)**2,.206+row*.049+.074*u/12) for u in range(13)]
    arc(path,.017,trim if row%3==0 else edge)
  elif j!=10:
   for row in range(5):
    u=.196+row*.051
    beam((i*.051,.245,u),(i*.137,.215,u+.044),.008,trim)
    gem(i*.137,.215,u+.044,.013,trim)
  for row in range(3):
   a=.49+.279*row
   box(i*.241*sin(a),.234*cos(a),.102,.021,.022,.073,trim)
  gem(i*.202,.161,.46,.033,trim)
 loop(0,.27,.141,.047,.009,trim)
 gem(0,.279,.141,.027,mint if robe else red)
 belt(j,color,trim)
 harness(j,color,trim)
 regalia(prof,color,trim)
 # Keep the original profession details, cut an arched vent into the back skirt.
 V0,F0,C0,S0=V[:],F[:],C[:],smooth.copy()
 save('coat_'+prof)
 V.extend(V0);F.extend(F0);C.extend(C0);smooth.update(S0)
 hem=-.438 if robe else (-.222 if j in [2,6,8] else -.163)
 for idx in vent_vertices:
  x,y,z=V[idx]
  if y>0:
   amount=max(0,min(1,(.126-z)/(.126-hem)))
   h=max(0,min(1,(.294-abs(x))/.093,y/.105))
   V[idx]=(x,y,z+amount*(.077-hem)*h*h*(3-2*h))
 for i in sides:
  sweep((i*.102,-.207,.084),(i*.223,-.224,.073),(i*.258,-.148,.029),.019,trim,.84)
  gem(i*.191,-.21,.059,.023,gold)
 save('vent_'+prof)
 if j!=10:
  for short in [False,True]:
   # Pleated fabric with a raised arch over the tail and contrasting piping.
   def drape(u,t):
    edge_height=.156-.053*abs(u) if short else -.41+.07*abs(u)
    z=.495+(edge_height-.495)*t
    x=u*(.206+.119*t)
    y=.242+.122*t+.015*sin(5*pi*u)*(.4+t)-.045*u*u
    return (x,-y,z)
   for i in sides:
    for row in range(5):
     u=.89*i
     t=.61+.068*row
     sweep(drape(u,t),drape(.75*i,t+.023),drape(.84*i,t+.06),.011,trim,.31,n=10,steps=6)
   # Fine raised cord follows the folds and never spans the tail opening.
   for i in sides:
    for k in range(24):
     def knot(t):
      x,y,z=drape(i*(.76+.04*sin(t*pi/3)),.12+.745*t/24)
      return x,y-.009,z
     beam(knot(k),knot(k+1),.005,trim)
   cloth_shell(drape,color,trim)
   for i in sides:
    arc([drape(i*(1-r/15),.17+.31*r/15) for r in range(16)],.014,trim)
   x,y,z=drape(0,.48)
   oval(x,y-.009,z,.062,.025,.062,trim)
   gem(x,y-.029,z,.04,mint if robe else red)
   for i in sides:
    sweep((i*.159,-.146,.494),(i*.206,-.224,.518),drape(i*.81,.05),.038,trim,.84)
    gem(*drape(i*.81,.05),.047,gold)
   if short:
    for side in sides:
     for step in range(12):
      def skirt(t):
       a=.254+.056*t
       b=.341+.058*t
       return [(side*a,.335+.042*t,.168-.294*t),(side*b,.335+.042*t,.143-.263*t)]
      p,q=skirt(step/12);r,u=skirt((step+1)/12)
      vs=[p,q,u,r]
      solid(vs,[(x,y+.01,z) for x,y,z in vs],color if step<11 else trim)
   embroidery(prof,drape)
   save(('mantle_' if short else 'cape_')+prof)
 if heavy:
  loft([(.279,.319,.316,0,0),(.349,.321,.317,0,0),(.44,.278,.276,0,-.016),(.498,.197,.202,0,-.019),(.531,.044,.047,0,-.022)],plate)
  cyl(0,0,.283,.34,.052,trim)
  sweep((0,.318,.288),(0,.349,.508),(0,.012,.533),.026,trim,.65)
  for t in range(9):
   u=t/8
   sweep((0,.164-.301*u,.396),(0,.184-.508*u,.671),(0,.073-.574*u,.716-.188*u*u),.062,color if t%2 else shade(color,1.3),.18)
  for side in sides:
   for q in range(4):
    a=side*(.29+q*.339)
    oval(.335*sin(a),.335*cos(a),.306,.018,.018,.018,gold)
  for s in sides:
   for q in range(3):
    a=s*(.57+.56*q)
    sweep((.316*sin(a),.313*cos(a),.326),(.296*sin(a),.293*cos(a)-.018,.523),(.033*sin(a),.037*cos(a)-.022,.53),.013,trim,.31)
  gem(0,.337,.332,.048,ice)
 elif j==3:
  cyl(0,0,.304,.425,.055,color,.93);tip((0,0,.328),(-.193,-.06,.922),.302,color)
 elif j in [2,6,9]:
  oval(0,-.116,.267,.335,.283,.29,color)
  sweep((0,-.096,.398),(0,-.296,.618),(.054,-.516,.478),.176,color)
  for side in sides:
   sweep((side*.249,.006,.241),(side*.302,.164,.25),(side*.241,.175,.344),.064,color,.7)
   sweep((0,.209,.419),(side*.316,.215,.443),(side*.318,.041,.082),.028,trim,.88)
  gem(0,.219,.425,.046,trim)
 elif j==8:
  cyl(0,0,.32,.377,.071,color);tip((.18,0,.33),(.378,-.176,.73),.073,cream)
 else:
  brow_band(lambda u,h,d:((.297+d)*sin(u*pi),(.281+d)*cos(u*pi),.295+h),color,trim,.026)
  gem(0,.281,.292,.04,mint)
 if j in [3,8]:
  for k in range(24):
   a=k*pi/12
   gem((.401 if j==3 else .357)*sin(a),(.401 if j==3 else .357)*cos(a),.349 if j==3 else .384,.013,trim)
 elif j in [2,6,9]:
  for s in sides:
   for k in range(7):
    t=(k+1)/9
    gem(s*.318*(2*t-t*t),.209*(1-t)**2+.43*t*(1-t)+.041*t*t+.029,.419*(1-t)**2+.886*t*(1-t)+.082*t*t,.016,trim)
 else:
  r=.335 if heavy else .294
  for s in sides:
   for k in range(5):
    a=s*(.17+.162*k)
    gem(r*sin(a),(r if heavy else .281)*cos(a)+.015,.303,.016,trim)
 save('crown_'+prof)
 footwear(plate,trim,heavy)
 save('boot_'+prof)
# Sculpted fabric sleeves, bracers and fitted trousers.
for part_name in ['trouser','vambrace']:
 if part_name=='trouser':
  loft([(-.36,.096,.113,0,0),(-.298,.107,.116,0,.008),(-.155,.124,.144,0,0),(-.031,.127,.148,0,-.008),(.026,.11,.124,0,0)],'47364d',.004)
  for z in [-.23,-.27]:cyl(0,0,z,.111,.021,oak)
 if part_name=='vambrace':
  loft([(-.247,.068,.074,0,0),(-.189,.079,.078,0,0),(-.097,.102,.107,0,.005),(-.035,.107,.103,0,0),(.034,.083,.086,0,0)],oak)
  for z in [-.05,-.161]:cyl(0,0,z,.097,.022,gold)
  for z in [-.055,-.121,-.187]:cyl(0,0,z,.096,.024,steel if z!=-.121 else gold,1,18)
  oval(0,.014,-.244,.079,.077,.081,oak)
 for i in sides:
  if part_name=='trouser':
   sweep((.117*i,.018,-.016),(.144*i,.002,-.107),(.099*i,.006,-.28),.008,oak,.68)
  else:
   beam((.085*i,.034,-.174),(.095*i,.034,-.044),.015,steel)
   gem(.095*i,.034,-.044,.021,gold)
 save(part_name)
# Layered gloves with fingers wrapped around the weapon grip
for side in [-1,1]:
 gloves(side)
 save('glove_'+('L' if side<0 else 'R'))
for w in ['blade' ,'thrust','dagger','knives','claw','axe','hammer','mace','spell','song','book','bow','fist','shield']:
 if w in ['blade','thrust','dagger','knives']:
  short=w in ['knives','dagger']
  forged(0,0,.172,.72 if short else 1.16,.071 if w=='thrust' else .108,.106 if short else 0)
 elif w=='axe':
  cleaver(0,0,.767,-.196,1,True)
 elif w in ['hammer','mace','spell']:
  low=-.58 if w=='spell' else -.19
  cyl(0,0,low,.057,.96-low,oak,1,24)
  grip(0,0,-.186,.179,.061)
  for z in [.18,.57,.79]:cyl(0,0,z,.078,.049,gold)
  if w=='hammer':
   box(0,0,.646,.66,.342,.32,steel)
   for i in sides:box(.29*i,0,.626,.093,.379,.372,gold)
  if w=='mace':
   gem(0,0,.839,.205,steel)
   for i in sides:tip((0,0,.84),(i*.33,0,.84),.127,gold)
  if w=='spell':
   loop(0,0,1.09,.211,.039,gold,36)
   for sign in sides:sweep((0,0,.67),(.31*sign,0,.95),(.211*sign,0,1.238),.052,gold,.24)
   cyl(0,0,.873,.054,.17,gold,.78,18)
   gem(0,0,1.09,.152,mint)
 elif w=='shield':
  kite()
 elif w=='bow':
  grip(0,0,-.14,.14)
  for i in sides:
   sweep((0,0,0),(0,.163,i*.548),(0,-.27,i*.883),.051,oak,.44,1,.08)
   sweep((0,0,i*.101),(0,.074,i*.426),(0,-.079,i*.628),.062,gold,.32)
   gem(0,-.27,i*.883,.045,gold)
  beam((0,-.27,-.883),(0,-.27,.883),.009,cream)
 elif w=='song':
  oval(0,0,-.389,.213,.13,.281,oak);beam((0,0,-.29),(0,0,.397),.049,gold);grip(0,0,-.124,.142)
  oval(0,.13,-.354,.086,.013,.087,black)
 elif w=='book':
  grip(0,0,-.139,.139)
  for t in [-.12,.12]:beam((0,0,t),(0,.164,t),.024,gold)
  box(0,.191,-.26,.369,.156,.52,violet);box(0,.275,-.22,.325,.035,.43,gold);gem(0,.296,.107,.081,mint)
 else:
  knuckle(w=='claw')
 save('item_'+w)
exec(Path('foundry.py').read_text())
exec(Path('millinery.py').read_text())
hero=False
exec(Path('bestiary.py').read_text())
exec(Path('hides.py').read_text())
species=json.loads(re.search('const SPECIES=(.*)',Path('game/main.gd').read_text())[1])
rigs={}
def part(key='core',pivot=(0,0,0),parent='core'):
 global V,F,C,smooth
 if key not in pieces:
  pieces[key]=([],[],[],set())
  rig[key]=[list(pivot),parent]
 V,F,C,smooth=pieces[key]
def sidepart(key,i,x,y,z,parent='core'):
 part(key+('L' if i<0 else 'R'),(i*x,y,z),parent)
for j,m in enumerate(species):
 pieces={};rig={};rigs[m]=rig;part()
 c='685054 6c983b eadfbf 34cb9a 4f9386 67943a be4526 708342 ef6032 6c6171 6c84a8 62add2 bfc795 54814a 694934 ae4041 924487 77a333 754191 caaf75 426b99 503f76 6b775c 696055 9e273c 40253b 535373 6846a7 5b91bd 883589 5a3967 41445a b83832 493828 662733 6a737c a13b27 412960'.split()[j]
 eye=mint if j in [2,4,10,11,12,14,20,28,33] else light
 def eyes(y,z,r=.11):
  for i in sides:
   beast=j in [0,5,8,9,17,21,27,32]
   spirit=j in [2,11,12,22,24,25,28,34,37]
   mode='soft' if j==3 else 'cap' if j==15 else 'fire' if spirit else 'hunter' if beast else 'fang'
   if beast:
    r=.158
    depth=curved_face(.676,z-.028,.324,.36,.272)
    z0=z+.045
   elif j in [3,15]:
    depth=curved_face(0,.34,.681,.6,.496) if j==3 else curved_face(0,.52,.309,.333,.496)
    z0=z
   elif j in [18,19,14,33]:
    depth=lambda x,t:y+(.048 if j in [14,33] else 0)
    z0=z
   else:
    depth=curved_face(0,1.542,.316,.311,.347) if not spirit else (lambda x,t:.335-.63*(x-.122)**2)
    z0=z
   if beast:
    for n in range(3):
     x=.109+.057*n
     zz=z0+.082+.019*n
     u=depth(x,zz)
     sweep((i*x,u-.026,zz),(i*(x+.035),u+.041,zz+.046),(i*(x+.079),u-.047,zz+.079),.031,shade(c,1.24),.03,.69)
   if j==18:part('pageL' if i<0 else 'pageR')
   if j in [18,19]:
    # Ink ridges sit on the moving leaves or on the fixed vellum.
    depth=lambda x,t:.124 if j==18 else .063
    sweep((i*.078,depth(0,0)-.02,.884),(i*.166,depth(0,0)+.03,.957),(i*.27,depth(0,0)-.02,.938),.023,oak,.53)
   gaze(i,r,z0,.091 if not spirit else .067,depth,'78fcff' if eye==mint else 'ff8523',mode)
 def wings(y,z):
  for i in sides:
   part()
   if j in [6,30,31,36]:
    # Scapula and ball on opposite sides of the actual animation pivot.
    sweep((i*.083,-.085,z-.137),(i*.171,y+.02,z-.122),(i*.13,y,z),.146,c,.8)
    oval(i*.13,y+.047,z,.133,.123,.14,shade(c,.84))
   sidepart("wing",i,.13,y,z)
   if j in [6,30,31,36]:
    oval(i*.13,y,z,.097,.122,.106,c)
    for k in range(3):
     sweep((i*.135,y-.047,z),(i*.228,y-.137,z+.036),(i*(.255+.041*k),y-.07,z+.21-.054*k),.044,shade(c,1.22),.09,.61)
   shoulder=(i*.14,y,z)
   hook=(i*.69,y+.035,z+.51)
   ends=[(i*1.39,y-.32,z+.64),(i*1.27,y-.36,z+.02),(i*.97,y-.41,z-.43),(i*.45,y-.27,z-.36),shoulder]
   arc([shoulder,hook,ends[0]],.057,c)
   tip(hook,(i*.78,y+.013,z+.785),.069,bone)
   for k in range(4):
    a=Vector(ends[k]);b=Vector(ends[k+1]);v=Vector(hook)
    beam(hook,a,.033,gold if j==32 else c)
    membrane(v,a,b,i,"942e42" if j==32 else "613962")
    tip(a,a+(a-v).normalized()*.11,.041,bone)
  part()
 def claws(x,y,z):
  for q in [-1,0,1]:tip((x+.08*q,y,z),(x+.11*q,y+.21,z-.09),.058,bone)
 if j in [0,5,8,9,17,21,27,32]:
  oval(0,0,.49,.42,.702,.39,c)
  bug=j in [21,27]
  if bug:oval(0,-.339,.658,.535,.581,.536,c)
  for i in sides:
   for y in ([-.425,0,.425] if j==21 else [-.51,-.171,.174,.512] if bug else [-.4,.389]):
    sidepart("foot"+str(int(round((y+1)*10))),i,.21,y,.43)
    if bug:carapace_leg(i,y,c)
    else:paw(i,y,c)
   sidepart("fang",i,.15,.74,.46) if bug else part()
   if bug:rig["fang"+("L" if i<0 else "R")][1]="head"
   if bug:tip((i*.15,.74,.461),(i*.103,1.06,.096),.076,bone)
  part()
  z=1.09 if j in [9,32] else .6
  beam((0,.318,.437),(0,.62,z),.239,c)
  part("head",(0,.48,z-.1))
  oval(0,.676,z,.324,.36,.272,c)
  oval(0,.957,z-.091,.204,.221,.136,black if j==0 else c)
  eyes(.982,z+.028,.123)
  if j==32:
   for i in sides:
    oval(i*.083,1.139,z-.034,.039,.037,.026,black)
    tip((i*.16,1.041,z-.11),(i*.176,1.092,z-.25),.042,bone)
    for k in range(4):oval(i*.118,.776-.085*k,z+.232,.072,.089,.056,'842531')
  for i in sides:
   if j in [32,9,8]:
    tip((i*.172,.59,z+.143),(i*.392,.165,z+.571),.114,bone)
    for k in range(3):tip((i*.232,.59,z+.117-k*.084),(i*.444,.32,z+.163-k*.144),.084,gold if j==32 else c)
   if j==0:
    for k in range(3):beam((i*.112,1.085,z-.106),(i*.548,1.11-k*.066,z-.017-k*.084),.009,cream)
  part("jaw",(0,.742,z-.139),"head")
  oval(0,.765,z-.149,.164,.142,.089,c)
  oval(0,.931,z-.187,.182,.234,.072,c)
  oval(0,.962,z-.147,.155,.184,.041,red)
  for i in sides:
   for k in range(3):tip((i*.124,.92+.078*k,z-.149),(i*.138,.931+.078*k,z-.067),.034,bone)
  part("head")
  if j==0:
   for i in sides:oval(.249*i,.559,.794,.151,.078,.164,'c5817a')
   part("tail",(0,-.49,.427))
   sweep((0,-.49,.427),(-.088,-1.088,.065),(.317,-1.15,.087),.065,'b35e69',.64)
   sweep((.317,-1.15,.087),(.813,-1.22,.11),(.672,-.879,.164),.042,'d48888',.18)
  elif not bug:
   part("tail",(0,-.428,.412))
   sweep((0,-.428,.412),(-.031,-1.24,.249),(.483,-1.727,.175),.291,c,.044,bulge=.079,steps=32,n=36)
   for f in [.43,.56,.69,.82]:
    x=.483*f*f-.062*f*(1-f)
    y=-.428-1.624*f+.325*f*f
    z=.412-.326*f+.089*f*f+.246*(1-f)
    tip((x,y,z),(x+.034,y-.126,z+.206*(1-f)),.088*(1-f),eye)
   part()
   for q in range(5):tip((0,.22-.223*q,.704-.162*(q/4)**6),(0,.12-.223*q,1.03-q*.05),.102,eye)
   if j in [32,9]:wings(0,.72)
   if j==32:
    for i in sides:
     for k in range(6):
      oval(i*.339,.345-.131*k,.67,.092,.13,.076,gold if k%3==0 else red)
   if j==17:
    part("head")
    for i in sides:tip((.18*i,.57,.629),(.568*i,.28,1.27),.184,gold)
  else:
   part()
   for i in sides:tip((.1*i,-.41,.84),(.29*i,-.688,1.386),.126,eye)
 elif j in [3,15,16,18,19,29]:
  if j==3:
   oval(0,0,.34,.681,.6,.496,c);part("face",(0,.4,.34));oval(0,.468,.377,.316,.13,.177,c);eyes(.558,.426,.16)
   for i in sides:sidepart("bud",i,.29,.15,.19);oval(i*.44,.2,.13,.32,.282,.18,c)
   part()
   gem(-.231,.381,.64,.088,ice)
  elif j==15:
   oval(0,0,.52,.309,.333,.496,bone);eyes(.313,.53)
   part("cap",(0,0,.754))
   loft([(.735,.28,.28,0,0),(.76,.632,.632,0,0),(.807,.691,.691,0,0),(.864,.637,.637,0,0),(1.06,.448,.448,0,0),(1.193,.276,.276,0,0),(1.236,.051,.051,0,0)],c,.012,96)
   for a in range(32):
    t=a*pi/16
    sweep((.246*cos(t),.246*sin(t),.763),(.403*cos(t),.403*sin(t),.684),(.647*cos(t),.647*sin(t),.78),.018,cream,.49,n=10)
   for a in range(8):gem(.469*cos(a*pi/4),.469*sin(a*pi/4),1.01,.108,cream)
  elif j in [16,29]:
   oval(0,0,.14,.42,.42,.21,c)
   for i in range(6):
    part("tendril"+str(i),(0,0,.08))
    a=pi*i/3
    sweep((0,0,.08),(.585*cos(a),.585*sin(a),.27),(.669*cos(a),.669*sin(a),1.0),.139,c,.91,bulge=.07)
    tip((.669*cos(a),.669*sin(a),1.),(.35*cos(a),.35*sin(a),1.48),.132,c)
   if j==29:
    part()
    loft([(.183,.309,.32,0,0),(.34,.26,.273,0,0),(.578,.351,.338,0,0),(.742,.327,.313,0,0)],c,.019)
    part("maw",(0,0,.92))
    oval(0,0,.929,.538,.411,.527,black)
    loop(0,.396,.89,.395,.077,violet)
    for i in range(12):
     a=i*pi/6
     tip((.34*cos(a),.4,.89+.34*sin(a)),(.21*cos(a),.41,.89+.21*sin(a)),.067,bone)
  else:
   if j==18:
    cyl(0,0,.473,.079,.849,gold,1,24)
    for i in sides:
     part()
     sweep((0,0,.931),(.056*i,-.192,.95),(.162*i,-.226,.958),.066,oak,.95)
     oval(i*.13,-.23,.95,.072,.077,.081,gold)
     sidepart("page",i,0,0,.78)
     box(i*.285,0,.5,.564,.174,.777,c)
     sidepart("page",i,0,0,.78)
     box(i*.285,.099,.535,.501,.046,.701,bone)
     gem(.58*i,.06,1.26,.084,gold)
    wings(-.23,.95)
   else:
    box(0,0,.26,.735,.12,.868,bone)
    for i in sides:sidepart("roller",i,0,0,.701+i*.416);beam((-.461,0,.701+i*.416),(.461,0,.701+i*.416),.11,oak)
    for i in sides:
     part("rollerL" if i<0 else "rollerR")
     box(0,0,.701+i*.416-(.212 if i>0 else .015),.683,.082,.227,bone)
    part("teeth",(0,.042,.639))
    # Pleated gums reach into the parchment even at full extension.
    oval(0,.096,.642,.303,.114,.059,'7a3744')
    for k in range(5):
     oval(-.266+.128*k,.089,.639,.081,.099,.061,'ae4e58')
    for i in range(5):tip((-.266+.128*i,.107,.639),(-.266+.128*i,.214,.431),.071,bone)
   part()
   eyes(.148,.859,.172)
 elif j in [14,33]:
  loft([(.014,.54,.49,0,0),(.335,.389,.39,0,0),(.81,.344,.324,0,0),(1.205,.395,.346,0,0),(1.63,.304,.283,0,0)],c,.026,72)
  sweep((0,0,1.39),(-.084,-.103,1.68),(0,-.071,1.998),.233,c,.54)
  for s in sides:
   sweep((0,-.04,1.542),(s*.184,-.133,1.689),(s*.213,-.073,1.98),.102,shade(c,1.14),.41)
  bough(0,-.071,1.988,j==33)
  oval(0,.363,1.004,.167,.051,.081,black)
  for n in range(-2,3):
   tip((n*.052,.4,1.062),(n*.05,.427,1.004+.013*(n%2)),.022,bone)
  for i in sides:
   sweep((i*.037,.377,1.27),(i*.171,.476,1.359),(i*.418,.195,1.415),.048,shade(c,1.5),.44)
   sweep((i*.109,.33,1.097),(i*.327,.354,1.04),(i*.289,.249,.64),.043,shade(c,1.29),.25)
  eyes(.33,1.198,.175)
  for i in sides:
   sidepart("branch",i,0,0,.761)
   sweep((0,0,.761),(i*.696,0,1.12),(i*.768,0,1.989),.169,c,.38)
   for k in range(3):
    tip((i*.575,0,1.43),(i*(.46+.33*k),.043,2.01-.18*k),.082,c)
    gem(i*(.46+.33*k),.043,2.01-.18*k,.264,'779849' if j==14 else '856084')
    part()
    tip((0,0,.46),(i*(.49+k*.139),.3*k-.2,0),.199,c)
    sidepart("branch",i,0,0,.761)
  part()
  if j==33:gem(0,.304,.726,.265,mint)
 else:
  skeletal=j in [2,12,22];ghost=j in [11,20,28];huge=j in [10,23,35]
  if ghost or j in [13,24,25]:
   cyl(0,0,0,.511,1.149,c,.53)
   for n in range(7):
    a=n*2*pi/7;tip((.19*cos(a),.19*sin(a),.85),(.6*cos(a),.6*sin(a),.04),.162,c)
  if skeletal:
   for i in sides:
    sweep((0,0,1.194),(i*.18,-.045,1.268),(i*.36,0,1.19),.056,bone,.87)
    sweep((0,0,.654),(i*.132,-.04,.672),(i*.149,0,.771),.076,bone,.9)
  if not skeletal:
   w=.55 if huge else .366
   loft([(.554,.55*w,.19,0,0),(.718,.77*w,.236,0,0),(.888,.72*w,.24,0,.009),(1.086,.92*w,.311,0,.021),(1.238,w,.294,0,.01),(1.333,.83*w,.224,0,0),(1.447,.49*w,.173,0,0)],c)
  else:
   beam((0,0,.522),(0,0,1.374),.085,c)
   oval(0,0,.668,.241,.124,.11,c)
   for n in range(4):
    pts=[(.275*cos(a*pi/12)*(1+n*.08),.177*sin(a*pi/12),.833+n*.122+.034*cos(a*pi/6)) for a in range(25)]
    arc(pts,.033,c)
   beam((0,.166,.81),(0,.184,1.224),.042,c)
   cyl(0,0,.62,.235,.114,dark)
   box(0,.224,.633,.118,.049,.097,gold)
  for i in sides:
   r=.22 if huge else (.062 if skeletal else .123)
   if not ghost:
    sidepart("leg",i,.149,0,.771)
    sweep((i*.149,0,.771),(i*.246,.036,.606),(i*.248,.109,.409),r*1.12,c,.82)
    sidepart("knee",i,.248,.109,.409,"leg"+("L" if i<0 else "R"))
    sweep((i*.248,.109,.409),(i*.242,-.036,.284),(i*.24,0,.119),r,c,.74)
    oval(i*.248,.109,.409,r*1.3,r*1.29,r*1.28,c)
    # The kneecap and tendons move with the lower leg.
    knee_tint=steel if j in [26,31,34,36] else shade(c,1.18)
    oval(i*.248,.109+r*1.04,.407,.83*r,.44*r,.9*r,knee_tint)
    for d in sides:
     sweep((i*.248+d*.57*r,.109+r*.72,.417),(i*.242+d*.68*r,.039+r*1.33,.292),(i*.24+d*.32*r,.058,.142),.21*r,knee_tint,.51,.71)
    if skeletal:
     sweep((i*.195,.093,.391),(i*.169,.016,.214),(i*.199,.041,.117),.029,c,.81)
     oval(i*.24,.014,.089,.092,.118,.074,c)
     for n in range(4):
      x=i*(.163+n*.045)
      sweep((i*.24,.045,.09),(x,.159,.05),(x,.246-.021*n,.042),.028,c,.72)
      oval(x,.25-.02*n,.038,.019,.036,.023,c,7)
    else:oval(i*.24,.093,.092,r+.046,.209,.101,c)
    if j in [1,7]:
     loft([(.022,.172,.208,i*.24,.093),(.087,.182,.218,i*.24,.092),(.172,.159,.175,i*.24,.063),(.271,.139,.149,i*.24,.016)],oak,n=28)
     cyl(i*.24,.026,.228,.151,.039,gold,1,16)
   sidepart("arm",i,.36,0,1.19)
   oval(.364*i,0,1.209,r+.081,.196,.181,steel if j in [26,31,34,36] else c)
   sweep((.36*i,0,1.19),(.498*i,-.028,1.11),(.526*i,.061,.9),r,c,.87,bulge=.26)
   sidepart("hand",i,.526,.061,.9,"arm"+("L" if i<0 else "R"))
   oval(.526*i,.061,.9,r*1.1,r*1.1,r*1.1,c)
   beam((.526*i,.061,.9),(.538*i,.37,.721),r,c)
   oval(.54*i,.39,.721,r+.043,.17,.126,c)
   # Radius and ulna run from the elbow to the heel of the hand.
   for d in sides:
    sweep((i*.526+d*.57*r,.061,.9),(i*.53+d*1.37*r,.236,.834),(i*.54+d*.67*r,.368,.745),r*.29,shade(c,1.14) if not skeletal else bone,.68,.78)
   if huge or j==30:claws(.54*i,.43,.714)
  part()
  oval(0,0,1.321,.143,.142,.154,c)
  part("head",(0,0,1.32))
  if skeletal:skull(c,j)
  else:
   if j in [1,7]:goblin(c,j==7)
   elif not ghost:oval(0,.283,1.467,.062,.07,.057,c)
   oval(0,0,1.542,.316,.311,.347,c,8)
  if skeletal:
   oval(0,-.013,1.725,.335,.325,.228,steel)
   cyl(0,0,1.683,.352,.062,gold,1,16)
   for k in range(9):gem(.344*sin(k*.72),.344*cos(k*.72),1.713,.022,bone)
   for k in range(7 if j==2 else 0):tip((0,.19-.06*k,1.86),(0,.144-.091*k,2.095-k*.022),.081,red)
  if j in [24,25,34,37,11,28]:oval(0,.146,1.531,.264,.198,.278,black)
  eyes(.32,1.567)
  if j in [1,6,7,13,23]:
   for i in sides:tip((.22*i,0,1.578),(.661*i,-.13,1.799),.137,c)
  if j in [6,30,31,36]:wings(-.29,1.28)
  part("head")
  if j in [6,13,28,30,31,36,35]:
   for i in sides:tip((.193*i,0,1.696),(.431*i,-.082,2.231),.113,eye)
  if j in [10,12,35,4,22]:
   for n in range(6):gem(.24*cos(n),.24*sin(n),1.79,.139,mint if huge else '728045')
  if j in [7,23]:
   for i in sides:tip((i*.161,.262,1.33),(i*.21,.336,1.554),.062,bone)
  if j in [25,26,31]:cyl(0,0,1.642,.481,.21,steel,.47)
  if j in [24,20,28,13,25]:
   part("handL")
   cyl(-.54,.39,.012,.046,1.954,oak,1,18)
   grip(-.54,.39,.519,.927,.048)
   loop(-.54,.39,1.967,.235,.034,gold,32)
   for i in sides:sweep((-.54,.39,1.479),(-.54+i*.282,.39,1.805),(-.54+i*.238,.39,2.067),.048,gold,.27)
   gem(-.54,.39,1.967,.173,violet if j!=13 else mint)
  if j in [1,2,7,12,22,26,31,34,36,37]:
   for i in (sides if j in [36,37] else [-1]):
    part("handL" if i<0 else "handR")
    if j in [7,22,34,36]:cleaver(.54*i,.39,1.336,.45,i)
    else:forged(.54*i,.39,.938,.731 if j in [1,37] else .93,.107,.079*i if j in [1,37] else 0)
   if j in [2,12,26,31]:
    part("handR")
    oval(.526,.556,.808,.341,.111,.402,steel)
    loop(.526,.631,.808,.29,.037,gold)
    oval(.526,.667,.808,.126,.069,.126,gold)
    for k in range(10):gem(.526+.235*cos(k*pi/5),.648,.808+.235*sin(k*pi/5),.025,bone)
 # Secondary forms live in the space of the moving joint.
 part()
 rim=shade(c,1.32)
 shadow=shade(c,.64)
 if j in [0,5,8,9,17,21,27,32]:
  for side in sides:
   for row in range(3):
    for col in range(6):
     y=.37-.146*col
     a=.37+.41*row
     x=side*.393*sin(a)
     z=.49+.369*cos(a)*(1-y*y)
     if j==0:
      sweep((x,y,z),(x*1.18,y-.101,z+.067),(x*1.16,y-.224,z-.073),.071,rim if row==0 else c,.04,.62)
     elif j in [21,27]:
      if row==0:
       # Elliptical ridges hug the abdomen at each latitude.
       v=y-.2
       scale=(1-((v+.339)/.581)**2)**.5
       for q in range(5):
        def shell(t):
         a=t*pi/10
         return (side*.535*scale*sin(a),v,.658+.536*scale*cos(a))
        sweep(shell(q),shell(q+.5),shell(q+1),.027,gold if col==2 else shadow,.97,.85,.05,8,14)
     else:
      sweep((x,y,z),(x*1.22,y-.107,z+.091),(x*1.18,y-.23,z-.039),.096,rim if (row+col)%3==0 else c,.06,.65)
   part("head")
   if j==0:
    oval(side*.248,.611,.801,.112,.046,.128,'8c414a')
    tip((side*.053,1.127,.49),(side*.045,1.163,.347),.046,bone,.62)
   else:
    for k in range(3):
     sweep((side*.166,.701,.64+k*.054+(.49 if j in [9,32] else 0)),(side*.372,.694,.73+k*.057+(.49 if j in [9,32] else 0)),(side*.428,.48,.69+k*.114+(.49 if j in [9,32] else 0)),.075,rim)
   part()
 elif j in [14,33]:
  for n in range(13):
   a=2*pi*n/13
   sweep((.368*cos(a),.368*sin(a),.012),(.476*cos(a+.25),.476*sin(a+.25),.73),(.259*cos(a),.259*sin(a),1.53),.083,shadow if n%3==0 else rim,.45)
  for side in sides:
   sidepart("branch",side,0,0,.761)
   for x,y,z in [(.475,.047,1.92),(.865,-.054,1.772),(.63,.076,1.619)]:
    bough(side*x,y,z,j==33)
 elif j in [3,15]:
  part('face') if j==3 else part()
  z=.301 if j==3 else .405
  y=.596 if j==3 else .342
  oval(0,y,z,.089,.028,.056,black)
  oval(0,y+.024,z-.027,.061,.013,.026,'ec6e7c')
  if j==15:
   part('cap')
   for k in range(16):
    a=pi*k/8
    sweep((.24*cos(a),.24*sin(a),.768),(.48*cos(a),.48*sin(a),.686),(.677*cos(a),.677*sin(a),.765),.037,cream,.17)
  else:
   part()
   for k in range(5):oval(-.33+.061*k,.42,.587+.024*k,.056,.031,.047,ice)
 elif j in [16,29]:
  for k in range(6):
   part("tendril"+str(k))
   a=pi*k/3
   for h in range(6):
    r=.376+.029*h
    oval(r*cos(a),r*sin(a),.45+.096*h,.062,.062,.053,rim)
 elif j in [18,19]:
  for side in sides:
   if j==18:sidepart("page",side,0,0,.78)
   for k in range(5):
    x=side*(.307 if j==18 else .17)
    y=.125 if j==18 else .064
    beam((x-.095,y,.705-.054*k),(x+.097-k*.012,y,.705-.054*k),.008,oak)
 else:
  if ghost or j in [13,24,25,37]:
   part('head')
   for side in sides:
    sweep((0,.192,1.888),(side*.438,.244,1.873),(side*.248,.249,1.253),.091,rim,.8,.82)
   part()
   for k in range(15):
    a=2*pi*k/15
    sweep((.23*cos(a),.23*sin(a),1.122),(.32*cos(a+.19),.32*sin(a+.19),.641),(.556*cos(a),.556*sin(a),.041),.045,rim if k%3==0 else shadow,.42)
  if not skeletal:
   cyl(0,0,.757,.338 if not huge else .531,.123,oak,1.05,24)
   box(0,.348,.774,.156,.054,.108,gold)
   for side in sides:
    sweep((0,.342,.866),(side*.227,.338,1.057),(side*.372,.104,1.304),.047,gold if ghost else shadow,.72)
    if huge or j in [4,30,36]:
     for k in range(3):oval(side*(.198-k*.02),.266,1.236-.143*k,.207,.117,.127,rim if k==0 else c)
  for side in sides:
   sidepart("arm",side,.36,0,1.19)
   if not skeletal:
    for k in range(3):
     oval(side*(.407+.027*k),.013,1.31-k*.069,.212,.232,.098,(steel if k!=1 else gold) if j in [1,7,26,31,34,36,37] else (rim if k==0 else shadow))
   sidepart("hand",side,.526,.061,.9,"arm"+("L" if side<0 else "R"))
   armed=(side<0 and j in [1,2,7,12,13,20,22,24,25,26,28,31,34,36,37]) or (side>0 and j in [1,2,12,26,31,36,37])
   if armed:
    # Knuckles stacked along the handle, thumb opposing the curled fingers.
    x=side*.54
    skin=bone if skeletal else rim
    if side>0 and j not in [36,37]:
     beam((x,.39,.584),(x,.39,.868),.048,oak)
     for z in [.584,.868]:beam((x,.39,z),(x,.566,z),.039,steel)
    for k in range(4):
     z=.633+.061*k
     sweep((x+side*.074,.374,z),(x+side*.159,.515,z),(x,.533,z),.041,skin,.87,steps=11)
     sweep((x,.533,z),(x-side*.101,.528,z),(x-side*.069,.423,z),.036,skin,.81,steps=10)
    sweep((x-side*.091,.326,.761),(x-side*.174,.483,.895),(x-side*.043,.515,.784),.054,skin,.76)
   for k in range(0 if armed else 4):
    x=side*(.436+.068*k)
    sweep((x,.42,.775),(x,.603,.733),(x,.501,.639),.044,bone if skeletal else rim,.76)
   for k in range(2):beam((side*.532,.178+.082*k,.831-.046*k),(side*.533,.216+.082*k,.81-.046*k),.087 if skeletal else (.241 if huge else .146),gold if k else shadow)
   part('head')
   if j in [1,6,7,23,30,34,36]:
    sweep((side*.031,.312,1.403),(side*.197,.338,1.353),(side*.237,.186,1.456),.022,black,.32)
    tip((side*.118,.301,1.37),(side*.144,.374,1.484),.037,bone)
    for k in range(3):tip((side*.164,.075,1.78),(side*(.297+.05*k),-.22,1.97-.089*k),.095,rim)
 if j in [1,7,23,34,37,4]:
  part("head")
  if j in [7,34]:
   for k in range(9):
    u=k/8
    sweep((0,.136-.365*u,1.792),(0,.154-.45*u,2.073),(.065,-.028-.48*u,2.137-.15*u),.097,'d44331' if k%2 else '8e2133')
  if j in [1,7,23,4]:
   oval(0,.277,1.418,.173,.082,.062,black)
   for k in range(-2,3):
    tip((.053*k,.345,1.448),(.056*k,.367,1.389+.013*(k%2)),.025,bone)
   for side in sides:
    sweep((side*.214,.07,1.584),(side*.424,.066,1.665),(side*.582,-.058,1.763),.065,'b58061')
  part()
  if j in [1,7]:marauder(j==7)
  if j in [1,7,34,37]:
   cyl(0,0,.61,.387,.174,'5c342f',.82,24)
   for k in range(10):
    t=k*pi/5
    tip((.306*sin(t),.306*cos(t),.726),(.406*sin(t),.406*cos(t),.494),.081,oak if k%2 else '793934',.45)
   gem(0,.373,.799,.083,gold)
  if j==7:
   part('head')
   for i in sides:
    sweep((i*.159,.252,1.302),(i*.243,.443,1.427),(i*.214,.346,1.565),.063,bone,.027)
    oval(i*.173,.235,1.394,.082,.082,.065,shadow)
  if j==1:
   part('handR')
   oval(.541,.558,.767,.284,.09,.309,oak)
   loop(.541,.599,.767,.262,.036,gold)
   gem(.541,.655,.767,.084,steel)
 if j==27:
  part()
  for k in range(8):
   a=k*pi/4
   gem(.351*sin(a),-.31+.341*cos(a),1.045,.076,ice)
 if j in [10,35,4,23]:
  for side in sides:
   part("armL" if side<0 else "armR")
   for k in range(3):
    tip((side*.481,.085-k*.097,1.287),(side*(.651+.074*k),.13-.155*k,1.645-.061*k),.115,ice if j in [10,35] else bone)
 signature(m,c)
 relief(j,m,c)
 point=(j%7*4,-36-j//7*4,0)
 nodes={}
 for key in sorted(rig,key=lambda k:k.startswith("fang")):
  part(key)
  assert len(V),(m,key)
  nodes[key]=store("mob_"+m+("" if key=="core" else "__"+key))
  pivot,parent=rig[key]
  vec=Vector((pivot[0],-pivot[1],pivot[2]))
  nodes[key].data.transform(__import__('mathutils').Matrix.Translation(-vec))
  if key=="core":nodes[key].location=point
  else:
   nodes[key].parent=nodes[parent]
   x,y,z=rig[parent][0]
   nodes[key].location=vec-Vector((x,-y,z))
Path("game/hides.json").write_text(json.dumps(finishes,indent=1))
Path("game/articulation.json").write_text(json.dumps(rigs,indent=1))
# Architectural pieces occupy a two metre cell. Project the atlas onto bevelled stone.
for key,h in [('floor',.16),('wall',2.55)]:
 box(0,0,-.18,2,2,h,steel)
 # Rounded upper arris with a narrow border. Original 2 m footprint.
 def slab(t,cut):
  a=1-cut
  r=.034
  return [(u,v,h-.18+t) for u,v in [(-a+r,-a),(a-r,-a),(a,-a+r),(a,a-r),(a-r,a),(-a+r,a),(-a,a-r),(-a,-a+r)]]
 rings([slab(t,r) for t,r in [(0,0),(.028,.004),(.053,.014),(.07,.029),(.077,.037),(.079,.042)]],steel,False)
 obj=save(key)
 mesh=obj.data
 uv=mesh.uv_layers.new()
 for face in mesh.polygons:
  for i in face.loop_indices:
   x,y,z=mesh.vertices[mesh.loops[i].vertex_index].co
   u,v=(x,y) if key=='floor' or abs(face.normal.z)>.5 else (x if abs(face.normal.y)>.5 else y,2*(z+.18)/(h+.079)-1)
   uv.data[i].uv=(u*.498+.5,v*.498+.5)
for b in range(11):
 if b in [0,6,8,10]:
  cyl(0,0,0,.543,2.95,[steel,'785038','ccb3a8',black][[0,6,8,10].index(b)],.8,8)
  for z in [0,.28,2.32,2.76]:cyl(0,0,z,.64,.162,gold if b else stone,1,8)
  if b==6:
   for j in range(6):
    z=.59+j*.223
    box(.021*j,.49,z,.741,.383,.18,[red,teal,oak][j%3])
    box(.021*j,.5,z-.054,.802,.432,.062,dark)
    for s in sides:
     box(.021*j+s*.291,.678,z+.012,.023,.024,.154,gold)
  elif b==0:oval(0,.433,1.14,.236,.234,.246,bone)
  else:box(0,.511,.591,.623,.134,1.885,red);gem(0,.576,1.79,.187,gold)
 elif b==4:
  tree(0,0,1.21)
  for k in range(9):
   a=k*2*pi/9
   sweep((0,0,.81),(.133*cos(a),.133*sin(a),.128),(.686*cos(a+.19),.686*sin(a+.19),.057),.096,oak,.09,.74)
 elif b==5:
  for i in range(4):
   a=i*1.57;z=1+i*.36
   cyl(.5*cos(a),.5*sin(a),0,.14,z,'91647c',.67)
   for g in range(14):
    u=g*pi/7
    beam((.5*cos(a)+.082*cos(u),.5*sin(a)+.082*sin(u),z-.041),(.5*cos(a)+.436*cos(u),.5*sin(a)+.436*sin(u),z+.009),.014,cream)
   cyl(.5*cos(a),.5*sin(a),z,.46,.32,violet if i%2 else mint,.39)
 elif b==7:
  for i in sides:box(.711*i,0,0,.22,.35,2.45,oak)
  box(0,0,2.28,1.92,.454,.26,oak)
  lantern(0,.25)
 else:
  for i in range(6):
   a=i*1.047
   tip((.28*cos(a),.28*sin(a),0),(.858*cos(a),.858*sin(a),1.2+(i%3)*.769),.324,[ice,'e85621',violet,'4661aa'][[1,2,3,9].index(b)])
 if b in [0,6,8,10]:
  for j in range(12):
   a=j*pi/6
   if cos(a)>.69:continue
   beam((.524*sin(a),.524*cos(a),.401),(.451*sin(a),.451*cos(a),2.388),.053,stone if b!=6 else oak)
  for level in [.419,2.411,2.863]:
   for k in range(16):gem(.623*sin(k*pi/8),.623*cos(k*pi/8),level,.044,steel if b else cream)
 elif b==7:
  for s in sides:
   beam((s*.711,0,1.663),(s*.172,0,2.338),.095,oak)
   for z in [.141,1.58,2.297]:
    box(s*.711,0,z,.255,.39,.122,steel)
    gem(s*.711,.199,z+.06,.039,gold)
 elif b in [1,2,3,9]:
  for k in range(12):
   a=k*pi/6
   gem(.563*cos(a),.563*sin(a),.136,.186,[ice,'e85621',violet,'4661aa'][[1,2,3,9].index(b)])
 save('pillar'+str(b))
exec(Path("relics.py").read_text())
Path('game/pigments.json').write_text(json.dumps(pigments,indent=1))
for color in eye_colors:mats[color].name="gaze_"+color
for m in mats.values():
 m.use_backface_culling=True
bs=sc.world
bpy.ops.export_scene.gltf(filepath=os.path.abspath('game/Atelier.glb'),export_format='GLB',export_animations=False)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('Atelier.blend'),compress=True)
