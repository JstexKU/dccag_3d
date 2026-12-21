"""Draconic skull, scutes and tail. All measurements in local rig units."""
def jaw_sections(stations,color):
 rows=[]
 def rounded(a):return math.copysign(abs(a)**.64,a)
 for y,width,bot,top in stations:
  rows.append([(width*rounded(cos(t*pi/24)),-y,(bot+top)*.5+(top-bot)*.5*rounded(sin(t*pi/24))) for t in range(48)])
 rings(rows,color)

def drake_face(female,skin,covered=False):
 copper=shade(skin,1.22)
 umber=shade(skin,.62)
 throat='f4c583' if female else 'e9b46b'
 horn='ffe2a6'
 length=.97 if female else 1.04
 width=.93 if female else 1.02
 drake_inlays(length,width,skin)
 oval(0,-.013,.191,.28,.261,.239,skin)
 def loft(stations,tint):jaw_sections([(y*length,x*width,a,b) for y,x,a,b in stations],tint)
 # Separate chin and upper jaw with a visible mouth line around the rostrum.
 loft([(-.106,.108,.023,.119),(.031,.236,-.038,.109),(.15,.202,-.046,.082),(.38,.141,-.035,.051),(.492,.119,-.012,.05),(.535,.078,.016,.044)],throat)
 loft([(.052,.227,.072,.126),(.18,.201,.052,.098),(.407,.149,.032,.069),(.506,.126,.037,.08),(.543,.087,.043,.071)],'381831')
 loft([(-.028,.208,.1,.31),(.133,.222,.09,.268),(.215,.195,.073,.225),(.322,.166,.06,.182),(.422,.158,.056,.166),(.49,.152,.058,.176),(.536,.124,.062,.157),(.557,.088,.074,.143)],skin)
 for side in sides:
  for k in range(5):
   y=(.266+.054*k)*length
   x=side*width*(.176-.009*k)
   sweep((x*.92,y-.027,.119),(x*1.11,y,.102),(x*.95,y+.019,.069),.02,copper if k%2 else umber,.16,.63,steps=9,n=12)
  # Flush nostril apertures, no mammalian nose pad.
  oval(side*.097*width,.51*length,.147,.044,.042,.026,copper)
  oval(side*.10*width,.525*length,.154,.023,.03,.017,'361929')
  for k in range(3):
   y=[.255,.346,.434][k]*length
   x=side*width*[.185,.161,.151][k]
   tip((x,y,.089),(x*.95,y-.014,.002 if k==0 else .024),.023 if k==0 else .017,horn)
  gaze(side,.166,.25,.082,curved_face(-.013,.191,.28,.261,.239),'68f2c9' if female else 'ffaf20','fang',female)
  sweep((side*.082,.22,.295),(side*.184,.188,.386),(side*.292,-.038,.316),.04,copper,.21,.76,.32)
  # Recessed tympanum surrounded by four overlapping cheek plates.
  oval(side*.273,-.041,.175,.012,.055,.057,umber)
  oval(side*.282,-.043,.18,.007,.032,.035,'462332')
  for k in range(4):
   y=.148-k*.067
   x=side*(.222+.045*sin(.4+k*.83))
   sweep((x,y,.156),(x+side*.012,y-.037,.094),(x-side*.039,y-.105,.044),.046,copper if k%2==0 else skin,.03,.57,.27)
  # Back-swept horns grow from the temples, clear of the eyes.
  x=.388 if female else .419
  ring_horn((side*.194,-.068,.292),(side*.371,-.246,.356),(side*x,-.5,.57 if female else .482),.094,"c68b51","ffe2a7")
  scales(side,skin)
  sweep((side*.194,-.068,.292),(side*.259,-.129,.319),(side*.299,-.206,.356),.101,umber,.68,.94,.045)
  for k in range(3):
   sweep((side*.215,-.112,.236-.076*k),(side*.294,-.212,.249-.088*k),(side*(.343-.022*k),-.33,.26-.113*k),.058,copper,.024,.72)
 # Dorsal ridge and nape scales.
 for k in range(6 if not covered else 0):
  a=k*.368+.045
  y=-.015-.23*sin(a)
  z=.189+.225*cos(a)
  sweep((0,y,z),(0,y-.093,z+.092),(0,y-.194,z+.162-.025*k),.061,shade("c68b51",.7 if k%2 else 1.15),.021,.67)
 for k in range(3):
  y=.244+.079*k
  oval(0,y*length,[.212,.178,.166][k],.067-.009*k,.056,.012,copper)
 for k in range(3):
  oval(0,.125-.015*k,-.011-.034*k,.136-.013*k,.083,.037,throat)

def drake_tail(skin):
 def center(t):
  return (.365*sin(4.83*t)*t,.128+1.151*t,-.076-.374*sin(2.61*t))
 def ring(t):
  x,y,z=center(t)
  r=.144*(1-t)**.81+.002
  return [(x+r*cos(a*pi/20),y,z+r*.93*sin(a*pi/20)) for a in range(40)]
 tail_skin(ring,40,90,lambda j:skin if (j//6)%3 else shade(skin,.86))
 for k in range(15):
  if k<2 or k>13:continue
  for s in sides:
   for j in range(3):
    a=s*(.47+.68*j)
    def plate(t,offset):
     x,y,z=center(t)
     r=.144*(1-t)**.81+offset
     return (x+r*sin(a),-y,z+r*.93*cos(a))
    t=k/15
    sweep(plate(t,-.012),plate(t+.023,.015),plate(t+.067,.006),.026*(1-t)**.66,shade(skin,1.26 if j==1 else 1.07),.016,.71,.12,7,12)
  t=(k+.22)/15
  x,y,z=center(t)
  r=.144*(1-t)**.81
  tip((x,-y,z+r*.64),(x,-y-.092,z+r*1.52),r*.39,'ffce7a')
  for i in sides:
   oval(x+i*r*.87,-y,z-.009,r*.18,.049,r*.41,shade(skin,1.21))
