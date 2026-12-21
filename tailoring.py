"""Cross-section modelling in joint-local coordinates."""
def loft(stations,tint,folds=0,n=48,sub=4,caps=True):
 if sub==4 and len(stations)>=4:
  sub=5
 # Interpolate centre, depth and breadth independently along the body.
 rows=[]
 for q in range((len(stations)-1)*sub+1):
  k=min(q//sub,len(stations)-2)
  t=q/sub-k
  def curve(a,b,c,d):
   return b+.5*t*(c-a+t*(2*a-5*b+4*c-d+t*(3*b-a-3*c+d)))
  z,w,d,x,y=[curve(*v) for v in zip(*[stations[max(0,min(i,len(stations)-1))] for i in [k-1,k,k+1,k+2]])]
  row=[]
  for j in range(n):
   a=2*pi*j/n
   fluting=folds*cos(12*a+q*.036)*(1-.68*q/((len(stations)-1)*sub))
   row.append((x+(w+fluting)*cos(a),-y+(d+fluting)*sin(a),z))
  rows.append(row)
 if caps:
  rings(rows,tint)
 else:
  # Open rows leave both the bottom hem and the tail channel clear.
  start=len(V)
  for row in rows:V.extend(row)
  for index in range(len(rows)-1):
   base=start+index*n
   for k in range(n):
    a=base+k;b=base+(k+1)%n
    smooth.add(len(F))
    F.append((a,b,b+n,a+n));C.append(tint)

def torso(job,base,cloth,trim,heavy,robe):
 loft([(.078,.235,.185,0,0),(.143,.215,.183,0,.005),(.26,.236,.19,0,.016),(.396,.288,.217,0,.021),(.458,.297,.204,0,.014),(.513,.241,.179,0,0),(.556,.144,.13,0,0)],base)
 hem=-.438 if robe else (-.222 if job in [2,6,8] else -.163)
 flare=.38 if robe else .299
 global vent_vertices
 start=len(V)
 loft([(hem,flare,.82*flare,0,0),(hem+.047,flare-.006,.82*flare-.008,0,0),(.03,.259,.218,0,0),(.126,.223,.181,0,0)],cloth,.014 if not heavy else .004,72,caps=False)
 loft([(hem,flare+.005,.82*flare+.004,0,0),(hem+.026,flare,.82*flare+.002,0,0)],trim,.012,72,caps=False)
 vent_vertices=range(start,len(V))
 loft([(.089,.243,.223,0,.001),(.104,.25,.23,0,0),(.174,.239,.21,0,0),(.185,.223,.196,0,0)],'452c34')
 loft([(.481,.247,.202,0,.008),(.516,.293,.224,0,0),(.564,.226,.183,0,0),(.602,.176,.144,0,0)],base if heavy else shade(cloth,1.14))
 if heavy:
  for i in sides:
   sweep((0,.228,.319),(i*.163,.292,.414),(i*.258,.094,.474),.06,base,.73,.68,.28)
   for k in range(3):
    x=i*(.072+.063*k)
    sweep((x,.227-.021*k,.108),(x*1.41,.271-.012*k,-.045),(x*1.48,.216-.025*k,-.195+.034*k),.054,base,.68,.51,.17)
    oval(x*1.3,.25-.02*k,.056,.014,.017,.014,trim)
 if job in [2,6,7,8,9]:
  scarf=['ce7438','66a366','bc2922','258386','742b82'][[2,6,7,8,9].index(job)]
  for i in sides:
   sweep((i*.244,.062,.562),(i*.169,.29,.524),(-i*.118,.25,.426+.029*i),.071,scarf,.42,.71,.12)
  gem(.174,.213,.503,.048,trim)
 if job in [2,6,8,10]:
  for side in sides:
   x=.234*side
   loft([(-.06,.062,.057,x,.11),(-.035,.09,.071,x,.11),(.092,.086,.061,x,.11),(.134,.072,.054,x,.11)],oak,n=24)
   oval(x,.158,.068,.091,.042,.054,dark)
   gem(x,.199,.063,.021,gold)

def sleeve(job,plate,trim,heavy,robe):
 # Built around the humerus pivot, including the protective arm plates.
 loft([(-.314,.084,.085,0,0),(-.245,.11,.114,0,.005),(-.141,.135,.122,0,.011),(-.038,.132,.133,0,0),(.054,.098,.102,0,0),(.097,.03,.037,0,0)],'3d82a6',.007 if robe else 0)
 for k in range(9):
  a=k*2*pi/9
  sweep((.11*cos(a),.11*sin(a),-.244),(.141*cos(a+.13),.128*sin(a+.13),-.162),(.126*cos(a+.24),.114*sin(a+.24),-.093),.009,trim,.18,steps=7,n=10)
 for z in [-.262,-.218]:cyl(0,0,z,.122,.022,trim,1,16)
 if heavy:
  for k in range(3):
   z=-.186+k*.081
   r=.17+.021*k
   for pin in range(10):
    t=(pin+.5)*pi/5
    oval((r+.005)*cos(t),.207*sin(t),z+.009,.012,.012,.012,trim if k==1 else edge)
   loft([(z,r,.202,0,0),(z+.026,r+.007,.206,0,0),(z+.096,r*.82,.153,0,0),(z+.125,r*.52,.094,0,0)],plate)
   loft([(z-.007,r,.203,0,0),(z+.014,r+.008,.211,0,0)],trim)
  for s in sides:
   sweep((s*.083,.189,.002),(s*.111,.156,.096),(s*.048,.056,.155),.018,trim,.4)
  gem(0,.202,.019,.053,'75f4e3' if job==5 else trim)
  if job==1:
   for x in [-.074,.074]:tip((x,0,.071),(x*1.84,-.034,.254),.056,bone)
 elif job in [2,6,9]:
  for k in range(3):
   sweep((0,.132,.049-.048*k),(.014,.196,-.052-.044*k),(.01,.113,-.137-.044*k),.076,plate if k!=1 else shade(plate,1.28),.046,.58)
 else:
  loft([(-.125,.151,.152,0,0),(-.039,.162,.167,0,0),(.052,.15,.142,0,0),(.118,.061,.064,0,0),(.126,.021,.024,0,0)],'3d82a6',.008)
  cyl(0,0,-.116,.156,.024,trim,.98,24)

def footwear(plate,trim,heavy):
 loft([(-.353,.087,.102,0,0),(-.275,.09,.102,0,-.009),(-.186,.117,.127,0,-.022),(-.097,.125,.129,0,-.014),(-.038,.112,.12,0,0),(.018,.086,.093,0,.014)],plate if heavy else '563441')
 for s in sides:
  for k in range(3):
   z=-.213+.027*k
   sweep((s*.047,.087,z),(s*.036,.123,z+.014),(-s*.044,.09,z+.026),.006,trim,.84,steps=8,n=10)
 # Heel, welt, instep, toe cap and articulated knee.
 loft([(-.418,.096,.173,0,.069),(-.409,.11,.183,0,.065),(-.371,.112,.182,0,.065),(-.363,.1,.174,0,.065)],'251c33')
 loft([(-.377,.108,.174,0,.065),(-.33,.11,.173,0,.064),(-.292,.101,.142,0,.04),(-.24,.088,.093,0,.003)],plate if heavy else oak)
 if heavy:
  for k in range(3):oval(0,.177-.044*k,-.336+.024*k,.111,.075,.039,plate if k!=1 else trim)
  sweep((0,.123,-.033),(0,.14,-.138),(0,.103,-.279),.026,trim,.14)
  oval(0,.087,-.044,.126,.069,.112,plate)
  gem(0,.152,-.041,.051,trim)
 for z,r in [(-.253,.106),(-.112,.132)]:
  cyl(0,-.011,z,r,.028,trim,1,22)
  box(0,r-.004,z-.004,.048,.024,.044,gold)

def gloves(side):
 # Raised seams joining the leather panels.
 for j in range(3):
  z=.042-j*.042
  sweep((side*.07,.003,z),(side*.106,.032,z),(side*.054,.063,z-.01),.006,dark,.72,steps=8,n=10)
 # In grip space the handle points up. Finger pads curve around its axis.
 oval(side*.051,-.052,0,.066,.059,.096,oak)
 oval(0,-.074,0,.097,.043,.088,dark)
 for k in range(4):
  z=.065-k*.042
  radius=.023-.001*k
  def finger(t):
   return (side*.073*cos(t),.073*sin(t),z-.006*t)
  sweep(finger(-.97),finger(-.32),finger(.45),radius,oak,1.08,bulge=.1)
  sweep(finger(.42),(side*.046,.107,z-.01),finger(2.16),radius,oak,.97)
  sweep(finger(2.13),(-side*.087,.035,z-.018),finger(3.21),radius,dark,.8)
  oval(side*.069,.026,z,.025,.027,.02,'be7342')
  sweep((side*.056,.048,z-.003),(side*.03,.081,z-.011),(side*.013,.088,z-.011),.006,'be7342',.56,.74,steps=6,n=10)
 sweep((0,-.061,.043),(-side*.123,-.051,.105),(-side*.075,.042,.044),.037,oak,.84)
 sweep((-side*.075,.042,.044),(-side*.042,.088,.028),(-side*.012,.076,.019),.031,'aa603d',.79)
 for z in [-.056,0,.056]:oval(side*.044,-.111,z,.021,.014,.017,gold)
 
def membrane(v,a,b,side,tint):
 # Concave scallops, arched span and a reinforced trailing edge.
 start=len(V)
 V.append((v.x,-v.y,v.z))
 for t in range(1,21):
  for u in range(25):
   wave=sin(pi*u/24)
   p=v.lerp(a.lerp(b,u/24).lerp(v,.24*wave),t/20)
   V.append((p.x,-p.y+.113*wave*sin(pi*t/20),p.z))
   if u:
    k=len(V)-1
    face=(start,k-1,k) if t==1 else (k-26,k-1,k,k-25)
    smooth.add(len(F))
    F.append(face if side<0 else face[::-1])
    C.append(tint if t<20 else shade(tint,1.4))

 # Veins are sampled on the moving membrane and share its local transform.
 for r in [.26,.54,.79]:
  def vein(t):
   f=r+.062*sin(t*pi)
   wave=sin(pi*f)
   p=v.lerp(a.lerp(b,f).lerp(v,.24*wave),t)
   return p.x,p.y-.113*wave*sin(pi*t),p.z
  for k in range(14):
   beam(vein(.07+.063*k),vein(.133+.063*k),.011-.00051*k,shade(tint,1.31))
def paw(i,y,c):
 hip=(i*.222,y,.43)
 knee=(i*.387,y+.078,.301)
 heel=(i*.392,y-.059,.149)
 sweep(hip,(i*.367,y+.099,.461),knee,.17,c,.78,bulge=.26)
 sweep(knee,(i*.422,y-.055,.248),heel,.129,c,.66)
 sweep(heel,(i*.401,y,.07),(i*.403,y+.15,.085),.094,c,1.06,bulge=.23)
 for q in [-1,0,1]:
  x=.404*i+.078*q
  tip_y=y+.189-.027*abs(q)
  sweep((x,tip_y-.078,.114),(x+.012*q,tip_y+.016,.193),(x+.018*q,tip_y+.058,.104),.024,shade(c,.74),.062,.61,steps=9,n=14)
  oval(x,tip_y,.089,.057,.091,.065,shade(c,1.14))
  sweep((x,tip_y+.034,.104),(x+.019*q,tip_y+.142,.111),(x+.032*q,tip_y+.174,.013),.045,bone)

def carapace_leg(i,y,c):
 k=(i*(.89-.42*y*y),y*1.52,.766-.31*abs(y))
 ankle=(k[0]*1.18,y*1.86,.18)
 sweep((i*.21,y,.43),(.52*i,y*1.25,.51),k,.095,black,.7)
 oval(*k,.092,.097,.088,shade(c,.75))
 sweep((k[0]*.91,k[1]*.92,k[2]),(k[0]*1.09,k[1],k[2]+.198),(k[0]*1.149,k[1]*1.087,k[2]-.028),.068,shade(c,1.25),.061,.72)
 sweep(k,(k[0]*1.16,y*1.78,.464),ankle,.084,black,.57)
 sweep(ankle,(k[0]*1.21,y*1.91,.068),(k[0]*1.13,y*1.96,.008),.053,shade(c,.62))

def bough(x,y,z,elite):
 colors=['743765','a84e7e','da7098','ffacc3'] if elite else ['224838','387538','76a538','bcd951']
 oval(x,y,z,.316,.292,.203,colors[1],9)
 for m in range(32):
  a=m*2.39996
  h=m/32
  d=.303*(1-h*h)**.5
  p=Vector((x+d*cos(a),y+d*sin(a),z+.29*h-.104))
  axis=Vector((cos(a),sin(a),0))
  cross=Vector((-sin(a),cos(a),0))
  up=Vector((0,0,1))
  tint=colors[min(3,int(h*2.65)+(m%3==0))]
  # Lanceolate leaves with a raised midrib.
  rows=[]
  for t in range(8):
   f=t/7
   centre=p+axis*(.244*f-.077)+up*(.093*sin(pi*f)-.108*f)
   width=.004+.092*sin(pi*f)**.85
   rows.append([(q.x,-q.y,q.z) for q in [centre+width*cross,centre+width*.47*up,centre-width*cross,centre-width*.12*up]])
  rings(rows,tint,False)
