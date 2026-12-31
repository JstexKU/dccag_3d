extends RefCounted
# Frontal meridians follow the nasal ridge, tear ducts, pupils, cheek and
# temple. The lower loops climb towards the ear to form the jaw in profile.
var g
var p
var skin
var shade
var flush
var w
var female
var nose
var tip
var wing
var orbit
var cheek
var jaw
var contours=[]

func _init(mesh,design):
 g=mesh
 g.centered_quads=true
 p=design
 female=p.female
 w=p.head_width if p.shared_anatomy else p.skull
 skin=p.skin
 shade=p.shade
 flush=skin.lerp(Color("be5646").srgb_to_linear(),.19)
 nose=p.v[11]
 tip=(.465 if female else .484)+[.0,-.013,.002,.013][nose]
 wing=[1.,.836,1.257,1.03][nose]
 orbit=.468 if female else .473
 cheek=(p.mass-1.)*.069+(.012 if p.v[3]==3 else .0)
 jaw=p.mandible if p.shared_anatomy else p.jaw

func build():
 skull()
 for s in [-1,1]:
  nostril(s)
  lips(s)
  if p.race=="demonkin":preload("res://anatomy/demon_features.gd").ear(self,s)
  else:ear(s)
  eye(s)
  details(s)

# Override the landmark transform for wider jaws or angular orbital rims.
func landmark(point,_meridian):
 if p.race=="human":return preload("res://anatomy/human_form.gd").face(point,female)
 return point

# Bisect each meridian interval while retaining all existing landmarks.
# Keep the new points on the same rings used by surface() for lids and lips.
func refine_ring(loop):
 var refined=[]
 for i in loop.size():
  var a=loop[i]
  var b=loop[(i+1)%loop.size()]
  var q=a.cubic_interpolate(b,loop[i-1],loop[(i+2)%loop.size()],.5)
  refined.append(a)
  refined.append(a.lerp(b,.5).lerp(q,.76))
 return refined

func skull():
 var first=g.vertices.size()
 # Y, half breadth, depth at the front seven meridians, temple, rear pole,
 # height at jaw angle. Each cross-section closes behind the ear.
 var bridge=(tip-.373)*.67+[.0,-.008,-.006,.032][nose]
 var ala=[.0,-.006,.014,.003][nose]+(.021 if p.race=="dwarf" else 0.)
 var septum=[.0,.008,-.003,-.009][nose]
 var chin=.374 if female else .395
 var brow=.394 if female else .409
 var rows=[
  [0.,jaw*(.351 if female else .41),chin-.045,.326,.319,.313,.301,.288,.272,.24,.14,.006],
  [.032,jaw*(.541 if female else .725),chin,chin-.004,chin-.011,chin-.024,chin-.041,chin-.067,.266,.167,.04,.027],
  [.078,jaw*(.821 if female else .958),chin-.008,chin-.011,chin-.021,chin-.032,.322,.281,.217,.092,-.069,.062],
  [.116,jaw, .359,.358,.352,.34,.312,.279,.214,.072,-.194,.094],
  [.165,lerpf(jaw,w,.274),.382,.381,.373,.353,.324,.273,.205,.048,-.307,.09],
  [.211,lerpf(jaw,w,.446),.383,.387,.373,.35,.321,.274,.197,.028,-.394,.074],
  [.252,lerpf(jaw,w,.634),.384,.392,.368,.348,.316,.275,.205,.023,-.449,.062],
  [.269,w*.896,.426,.417+ala*.51,.398+ala,.362,.322,.281,.217,.018,-.463,.057],
  [.295,w*.917,tip-.006,tip-.023,.418+ala,.366,.331,.291,.229,.011,-.475,.047],
  [.319,w*.952,tip,tip-.023,.408+ala*.53,.367,.339,.302,.239,.006,-.49,.037],
  [.352,w*.973,.379+bridge,.383+bridge*.57,.375,.363,.346,.314,.249,.003,-.499,.024],
  [.399,w*.995,.375+bridge*.652,.397,.36,.354,.339,.313,.248,-.01,-.514,.014],
  [orbit-.03,w*.991,.391,.364,.344,.326,.312,.291,.229,-.024,-.521,.003],
  [orbit,w*.983,.378,.359,.326,.306,.289,.269,.216,-.034,-.53,.0],
  [orbit+.043,w*.977,.383,.369,.35,.33,.31,.277,.216,-.042,-.536,0.],
  [.548,w*.986,brow,brow-.004,brow-.008,brow-.024,brow-.05,.305,.224,-.052,-.536,0.],
  [.592,w*.985,brow-.003,brow-.003,brow-.01,brow-.027,brow-.062,.294,.214,-.058,-.534,0.],
  [.684,w*.999,.389,.39,.383,.363,.33,.292,.219,-.069,-.524,0.],
  [.761,w*.983,.365,.365,.359,.341,.31,.269,.191,-.077,-.499,0.],
  [.844,w*.884,.301,.3,.294,.277,.248,.201,.145,-.079,-.445,0.],
  [.921,w*.689,.202,.202,.195,.179,.154,.124,.084,-.079,-.367,0.],
  [.973,w*.424,.091,.09,.087,.078,.064,.043,.018,-.072,-.247,0.],
  [1.,w*.155,-.016,-.016,-.017,-.021,-.025,-.03,-.039,-.068,-.125,0.]]
 var prev=[]
 var sections=[]
 for i in rows.size():
  var row=rows[i]
  # Shape the gonial angle and taper smoothly into the zygomatic arch.
  if i>=4 and i<=11:
   var blend=smoothstep(.122,.405,row[0])
   row[1]=lerpf(jaw,w,blend)
  var loop=[]
  for k in range(-12,12):
   var j=absi(k)
   var x=[0.,.122,.257,.41,.58,.735,.875,.966,1.,.951,.763,.427,0.][j]*row[1]
   if i>=6 and i<=14 and j<=2:x*=lerpf(1.,wing,.61 if j==2 else .81)*(.827 if j==1 else .982)
   var z=row[2+mini(j,6)]
   if j>=7:z=lerpf(row[9],row[10],[0.,0.,0.,0.,0.,0.,0.,-.222,0.,.336,.684,.922,1.][j])
   if i in [3,4,5,6,7,8] and j in [4,5,6]:z+=cheek*.76
   if i in [9,10,11] and j in [4,5,6]:z+=cheek*.48
   var y=row[0]+row[11]*smoothstep(2.,9.,j)
   if j<2 and i in [7,8,9]:y+=septum*(1.-j*.56)
   if j>=4 and j<=7:y+=.018*sin((j-3)*.73)*smoothstep(.19,.328,y)*(1.-smoothstep(.353,.484,y))
   if i in [3,4,5] and j<4:z+=.005
   if i in [12,13,14] and j in [4,5,6,7]:z+=[.007,.014,.006][i-12]
   if i in [4,5,6,7,8,9,10,11,12] and j in [3,4,5,6,7]:
    var arch=sin((j-3)*PI*.25)
    # A shallow hollow leads into the jaw.
    var rise=smoothstep(.24,.41,y)*(1.-smoothstep(.41,.472,y))
    z+=arch*(rise*.002-.005*(1.-rise))
    x*=1.+rise*arch*.008
    y+=arch*rise*.004
   if j>=4 and j<=8 and i>=4 and i<=12:
    # Sample the cheek at its local height rather than at the nose tip.
    var weight=smoothstep(.137,.248,y)*(1.-smoothstep(.372,.467,y))
    var radius=lerpf(jaw,w,smoothstep(.127,.427,y))
    x=lerpf(x,radius*[.58,.735,.875,.966,1.][j-4],weight*.836)
    if j<7:
     var cheek_z=lerpf([.317,.27,.198][j-4],[.345,.313,.244][j-4],smoothstep(.164,.39,y))
     z=lerpf(z,cheek_z+cheek*.567,weight*.871)
   if p.race=="human" and j>=3 and j<=8:
    var plane=preload("res://anatomy/human_form.gd").cheek_plane(Vector3(x,y,z),j,self)
    x=plane.x
    z=plane.z
   if p.race=="dwarf":
    var fitted=preload("res://anatomy/dwarf_skull.gd").fit(Vector3(x,y,z),i,j,self,row[10])
    x=fitted.x
    y=fitted.y
    z=fitted.z
   if p.race=="human" and j>=9:
    var rear=preload("res://anatomy/human_form.gd").occiput(i,j,Vector3(x,y,z),w,row[10])
    x=rear.x
    y=rear.y
    z=rear.z
   loop.append(landmark(Vector3(signi(k)*x,y,z),j))
  if p.race=="demonkin":preload("res://anatomy/demon_skull.gd").shape(loop,i,self,row[10])
  loop=refine_ring(loop)
  sections.append(loop)
 if p.race=="human":sections=preload("res://anatomy/human_form.gd").subdivide(sections)
 if p.race=="dwarf":sections=preload("res://anatomy/dwarf_skull.gd").refine(sections,self)
 for index in sections.size():
  var section=sections[index]
  if p.race=="human":preload("res://anatomy/human_form.gd").nose_ring(section,self)
  contours.append(section.slice(24,39))
  if prev.is_empty():g.cap(section,Vector3(0,.003,.271),shade,Vector3.DOWN)
  else:
   var mid=(section[24]+section[0])*.5
   if p.race not in ["human","dwarf"]:mid.z=(rows[index][2]+rows[index][10])*.5
   for k in section.size():
    # Vertex colours are blended from the cheek and eye masks below.
    var a=prev[k-1]
    var b=prev[k]
    var out=(a+b+section[k]+section[k-1])*.25-mid
    out.y=0.
    g.face(a,b,section[k],skin,out,section[k-1])
  prev=section
 g.cap(prev,Vector3(0,1.,-.071),skin,Vector3.UP)
 g.soften(first,.961 if p.race in ["human","dwarf","demonkin"] else .813)
 for i in range(first,g.vertices.size()):
  var v=g.vertices[i]
  var t=smoothstep(.15,.295,absf(v.x))*smoothstep(.15,.32,v.z)
  var cheek_heat=exp(-pow((v.y-.381)/.061,2.))*t
  var c=skin.lerp(flush,cheek_heat*(1.498 if p.v[5]==2 else .897))
  var eye_bed=exp(-pow((v.y-orbit-.018)/.06,2.)-pow((absf(v.x)/w-.453)/.357,2.))
  c=c.lerp(shade,.528*eye_bed*smoothstep(.17,.315,v.z))
  c=c.lerp(flush,.978*exp(-pow((v.y-.301)/.046,2.))*smoothstep(.379,.459,v.z))
  if p.race=="olongr":c=skin.lerp(shade,.442*eye_bed)

  if not female:
   var stubble=(1.-smoothstep(.064,.186+t*.129,v.y))*smoothstep(.017,.244,v.z)
   c=c.lerp(c.darkened(.317).lerp(p.hair,.139),stubble*(.201 if p.beard==1 else .432))
  if p.race=="demonkin" and v.z>.35 and absf(v.y-.269)<.012:
   var depth=preload("res://anatomy/human_form.gd").nostril_depth(absf(v.x)/(w*preload("res://anatomy/demon_skull.gd").WIDTH[nose]),v.y)
   c=c.lerp(p.ink,.94*smoothstep(.15,.83,depth))
  g.colours[i]=c

# Project surface details onto the same triangles that build the face.
# The two mirrored halves have opposite diagonals in positive X space.
func surface(x,y,offset=.003,full_row=false):
 var pos=Vector3(absf(x),y,0.)
 for i in range(1,contours.size()):
  var row=contours[i]
  var low=contours[i-1]
  # The refined human chin can dip below the midline between meridians.
  if not full_row and (y>row[0].y+.101 or (y<low[0].y and p.race!="human")):continue
  for k in range(1,row.size()):
   var a=low[k-1]
   var b=low[k]
   var c=row[k]
   var d=row[k-1]
   if pos.x<minf(a.x,d.x) or pos.x>maxf(b.x,c.x):continue
   if p.race=="human" and (y<minf(a.y,b.y) or y>maxf(c.y,d.y)):continue
   if x<0.:
    var tmp=a
    a=b
    b=tmp
    tmp=c
    c=d
    d=tmp
   for v in [b,d]:
    var weights=Geometry3D.get_triangle_barycentric_coords(pos,Vector3(a.x,a.y,0),Vector3(v.x,v.y,0),Vector3(c.x,c.y,0))
    if weights.x>=-.0001 and weights.y>=-.0001 and weights.z>=-.0001:
     return Vector3(x,y,weights.dot(Vector3(a.z,v.z,c.z))+offset)
 return Vector3(x,y,.21)

func nostril(s):
 if p.race=="demonkin":return
 # The sides of the nose belong to the skull. Only the crescent under the
 # alar fold needs separate geometry, following the selected bridge width.
 var a=[]
 var b=[]
 for i in 6:
  var x=s*wing*w*[.078,.101,.132,.163,.188,.207][i]
  var y=[.274,.278,.28,.279,.274,.267][i]
  a.append(surface(x,y))
  b.append(surface(x,y-[.001,.009,.014,.013,.008,.001][i]))
 g.ribbon(a,b,shade.lerp(p.ink,.667))
 # A narrow roll of skin turns the outer nostril into the nasal wing.
 var turn=[]
 for i in a.size():
  var v=a[i]
  var arc=sin(PI*(i+.22)/5.44)
  turn.append(surface(v.x+s*.004*arc,v.y+.012*arc,.005+.003*arc))
 g.ribbon(a,turn,skin.lerp(flush,.37))

func ear(s):
 if p.race=="dwarf":
  preload("res://anatomy/facial_features.gd").ear(self,s)
  return
 var stout=p.race=="dwarf"
 var center=Vector3(s*w*.988,.414 if stout else .431,-.039)
 var width=1.27 if stout else 1.03
 var height=.89 if stout else 1.064
 var axis=Vector3(.51*s,.114,-.845)
 var n=Vector3(s*.852,0.,.529)
 var edge=[[-.069,.072],[-.053,.114],[.004,.145],[.062,.137],[.092,.097],[.087,.038],[.067,-.026],[.036,-.104],[-.006,-.133],[-.05,-.109],[-.059,-.046]]
 var first=g.vertices.size()
 var old=[]
 for t in [[.83,-.044],[1.,.006],[.914,.037],[.743,.044],[.589,.017]]:
  var ring=[]
  for a in edge:
   var y=a[1]*height
   var roll=a[0]*width+y*(.23 if stout else .128)
   var lobe=1.-smoothstep(-.125,-.054,y)
   ring.append(center+(axis*roll+Vector3.UP*y)*t[0]+n*(t[1]+.014*lobe))
  ring=refine_ring(ring)
  if old.is_empty():g.cap(ring,center-n*.068,shade,-n)
  else:g.link(old,ring,center-n*.071,skin.lerp(flush,.728))
  old=ring
 g.cap(old,center+n*.006,shade,n)
 g.soften(first,.61)
 g.sweep([center+n*.039+axis*.029,center+n*.047+axis*.013+Vector3.UP*.054,
  center+n*.038-axis*.027+Vector3.UP*.081],[.008,.013,.003],skin.lerp(flush,.53),.61,7,n)
 g.oval(center-axis*.047+n*.034-Vector3.UP*.016,Vector3(.013,.025,.019),skin,7)
 g.sweep([center+n*.029-axis*.034-Vector3.UP*.064,center+n*.041+axis*.024-Vector3.UP*.018,
  center+n*.036+axis*.035+Vector3.UP*.043,center+n*.03-axis*.016+Vector3.UP*.074],[.01,.017,.011,.003],skin,.74,6,n)

func lips(s):
 if p.race=="demonkin":
  preload("res://anatomy/facial_features.gd").lips(self,s)
  return
 if p.race=="dwarf":
  preload("res://anatomy/facial_features.gd").lips(self,s)
  return
 var span=w*(.325 if female else .36)
 if not p.elf:span=w*(.392 if female else .397)
 if p.race=="dwarf":span=w*.384
 var height=.17 if female else .171
 var scale=1.082 if female else .824
 var rose=skin*Color(.892,.314,.423)
 var lip=skin.lerp(rose,.924 if female else .549)
 if p.race=="olongr":lip=skin.lerp(shade,.61)
 if p.race=="demonkin":lip=skin.lerp(p.ink,.558 if female else .355)
 var seam=p.ink.lerp(lip,.183)
 var tones=[lip.darkened(.116),lip.darkened(.298),seam,lip,lip.lerp(skin,.296),lip.darkened(.17)]
 var prev=[]
 for i in 7:
  var line=[]
  for k in 6:
   var y=[[.024,.03,.029,.019,.009,.006],[.012,.015,.013,.008,.005,.006],
    [.001,.004,.005,.003,.003,.006],[-.008,-.006,-.004,-.003,-.002,.006],
    [-.016,-.016,-.014,-.011,-.005,.006],[-.027,-.027,-.024,-.016,-.007,.006],
    [-.041,-.04,-.035,-.024,-.011,.006]][i][k]
   var x=[0.,.237,.414,.61,.831,1.][k]
   var depth=[.0,.011,.014,.008,.016,.015,.0][i]*(1.-x*x)
   if p.race=="human":
    y+=.005*x*x-.003*sin(PI*x)
    depth*=1.24 if female else 1.09
   line.append(surface(s*x*span,height+scale*y,.0015+depth))
  if prev:
   g.ribbon(prev.slice(0,5),line.slice(0,5),tones[i-1])
   g.face(prev[4],prev[5],line[4],tones[i-1],Vector3.BACK)
  prev=line

# Wrap the almond aperture around the orbit. Sample the same curved shell for
# the white of the eye and the iris so a narrow face cannot bury the pupil.
func cornea(x,y,t):
 return surface(x,y,.005+.016*(1.-t*t)).z

# Local preview direction, matching the gaze convention of human faces.
var demon_gaze=Vector2.ZERO

func eye(s):
 if p.race=="demonkin":
  var features=preload("res://anatomy/facial_features.gd")
  features.eye(self,s,features.demon_tilt(self),demon_gaze.limit_length())
  return
 if p.race=="dwarf":
  var tilt=(.007 if female else .002)+[0.,.006,-.004,-.007][p.v[12]]
  preload("res://anatomy/facial_features.gd").eye(self,s,tilt,Vector2.ZERO)
  return
 var shape=p.v[12]
 var a=w*(.428 if female else .421)
 var b=w*(.245 if female else .232)
 var h=(.0265 if female else .023)*[1.,.959,.832,1.144][shape]
 var tilt=(.016 if female else .014)+[0.,.007,-.005,-.009][shape]
 var feline=p.race=="beastman"
 var reptile=p.race=="dragonkin"
 var gem=p.race=="olongr"
 var slit=reptile or p.race=="demonkin" or (feline and p.feline)
 if not p.elf:
  # Offset, half length and lid height relative to the orbital rim.
  var arch={
   "human":[.425,.232,1.046,.011 if female else .008],"dwarf":[.411,.217,1.154,.003],
   "demonkin":[.432,.233,1.073,.022],"olongr":[.408,.231,1.246,.013],
   "beastman":preload("res://anatomy/beast_features.gd").EYES[p.ear] if feline else [],"dragonkin":[.505,.207,1.246,.029]}[p.race]
  a=w*arch[0]
  b=w*arch[1]
  h*=arch[2]
  tilt=arch[3]+[0.,.007,-.005,-.009][shape]
 var dark=Color("28131f").srgb_to_linear()
 var white=Color("f1e4dc").srgb_to_linear().lerp(skin,.124)
 if slit or gem:white=p.eye.darkened(.735) if not gem else p.eye
 elif feline:white=white.lerp(p.eye,.38).darkened(.224)
 var upper=[]
 var lower=[]
 var mid=[]
 var lash=[]
 var rim=[]
 var crease=[]
 var cheek_line=[]
 var contour=[]
 var first=g.vertices.size()
 for i in 23:
  var t=(i-11.)/11.
  var x=s*(a+b*t)
  var bell=1.-t*t
  var y=orbit+t*tilt
  var z=cornea(x,y,t)
  var u=h*bell*(1.-t*.23)
  var d=h*bell*(.693+t*.267)
  mid.append(Vector3(x,y,z+.003*bell))
  upper.append(Vector3(x,y+u,z))
  lower.append(Vector3(x,y-d,z))
  var weight=(.002+.01*bell+.009*smoothstep(-.5,1.,t))*(1.015 if female else .738)
  lash.append(Vector3(x,y+u+weight,z+.003+.007*smoothstep(.3,1.,t)))
  var margin=.003*(1.+t*.72)
  if feline:margin+=.004*bell
  rim.append(Vector3(x,y-d-margin,z+.001))
  # Fade the crease into the canthi instead of ending in a straight wall.
  crease.append(surface(x,y+u+weight+.007+.017*bell,.009+.003*bell) if gem else surface(x,y+u+weight+.004+.019*bell,.002+.006*bell))
  contour.append(surface(x,y+u+weight+.013+.022*bell,.007+.002*bell) if gem else surface(x,y+u+weight+.006+.026*bell,.001+.004*bell))
  cheek_line.append(surface(x,y-d-.009-.018*bell,.0004))
 g.ribbon(lower,mid,white)
 g.ribbon(mid,upper,white.darkened(.248))
 var rad=(.036 if female else .033)*[1.,.963,.919,1.023][shape]
 if reptile:rad*=1.178
 if feline:rad*=[1.29,1.33,1.22,1.35][p.ear]
 if gem:rad*=1.287
 var ink=p.ink.darkened(.641)
 for j in 3:
  var radius=rad*[1.,.847,.453][j]
  var rx=radius
  if j==2 and slit:
   rx=rad*(.245 if feline and p.ear==3 else .182)
   radius=rad*.782
  if feline and p.ear==2 and j==2:
   rx=rad*.285
   radius=rad*.68
  var top=[]
  var bot=[]
  var edge=g.vertices.size()
  for k in 21:
   var u=(k-10.)/10.
   var t=u*rx/b
   var x=s*(a+b*t)
   var y=orbit+t*tilt
   var z=cornea(x,y,t)+.005+.0014*j
   var dy=radius*sqrt(maxf(.0,1.002-u*u))
   if slit and j==2:dy=radius*(1.-absf(u)*.826)
   var arc=h*(1.-t*t)
   top.append(Vector3(x,y+minf(dy+.005,arc*(1.-t*.23)+.001),z))
   bot.append(Vector3(x,y+maxf(-dy+.005,-arc*(.693+t*.267)+.001),z))
  g.ribbon(bot,top,(Color.WHITE if j==2 else p.eye.lerp(Color.WHITE,.35)) if gem else ink)
  if j==1:
   for i in range(edge,g.vertices.size()):
    var v=g.vertices[i]
    var t=(s*v.x-a)/b
    var u=clampf((orbit+t*tilt-v.y)/h*.68+.629,0.,1.)
    g.colours[i]=p.eye.darkened(.928).lerp(p.eye.darkened(.219),u)
    if slit or feline:g.colours[i]=p.eye.lerp(Color.WHITE,.08).darkened(.64*(1.-u))
    if gem:g.colours[i]=p.eye.lerp(Color.WHITE,.717*u)
 var spark=Vector3(s*a-.009,orbit+.009,0)
 var st=(s*spark.x-a)/b
 spark.z=cornea(spark.x,orbit+st*tilt,st)+.011
 var r=.005 if female else .004
 g.shield([spark+Vector3.UP*r,spark+Vector3.RIGHT*r,spark-Vector3.UP*r,spark-Vector3.RIGHT*r],spark+Vector3.BACK*.001,Color.WHITE)
 var line=g.vertices.size()
 g.ribbon(upper,lash,dark)
 g.ribbon(rim,lower,skin.lerp(dark,.442))
 var lids=g.vertices.size()
 g.ribbon(lash,crease,skin.lerp(shade,.395))
 g.ribbon(crease,contour,skin.lerp(dark,.349))
 g.ribbon(cheek_line,rim,skin.lerp(shade,.132))
 g.soften(lids,.844)
 var end=surface(s*(a+b+w*(.132 if female else .078)),orbit+tilt+(.027 if female else .021),.018)
 g.face(upper[-1],lash[-1],end,dark,Vector3.BACK)
 if female and not (reptile or gem or feline or p.race=="dwarf"):
  var flick=surface(s*(a+b+w*.094),orbit+tilt+.03,.021)
  g.face(lash[-5],lash[-1],flick,dark,Vector3.BACK)
 g.face(upper[-1],end,rim[-1],dark,Vector3.BACK)
 for i in range(first,g.vertices.size()):
  var v=g.vertices[i]
  var lead=i>=line and v in lash
  if i>=lids and not lead and v not in rim and v not in upper:continue
  var t=(s*v.x-a)/b
  var at=orbit+t*tilt-.007*(1.-t*t)
  # UV.x = 2 marks the eyelid margin. It travels over the projecting
  # cornea at closure, while iris and catchlight stay behind the lash.
  var offset=.002 if i<line else (.007 if lead else (-.002 if v in upper else .0))
  g.uv[i]=Vector2(1. if i<line else 2.,at+offset)
 brow(s,tilt,dark)


func brow(s,tilt,dark):
 var lower=[]
 var upper=[]
 var ridge=[]
 var dwarven=p.race=="dwarf"
 var demon=p.race=="demonkin"
 var hue=p.hair.darkened(.64).lerp(dark,.56)
 var thickness=(.024 if female else .036)*(1.26 if dwarven else 1.)
 for i in 9:
  var t=i/8.
  var x=s*w*(.143+.682*t)
  var arch=sin(PI*t*.844)
  var y=orbit+(.056 if not female else .068)+(.025 if not female else .036)*arch
  y+=tilt*(t-.335)-.028*smoothstep(.72,1.,t)+.004*s*arch
  if p.race=="human":
   y+=(.012 if female else .018)*(t-.49)-.008*arch
  if demon:y+=.039*t
  var width=thickness*[.34,.953,1.,.945,.851,.714,.541,.338,.026][i]
  if dwarven:ridge.append(surface(x,y,.031))
  upper.append(surface(x,y+width*.52,.022))
  lower.append(surface(x,y-width*.48,.024))
 if dwarven:
  g.ribbon(lower,ridge,hue)
  g.ribbon(ridge,upper,hue)
 else:g.ribbon(lower,upper,hue)
 g.ribbon(lower,lower.map(func(v):return v-Vector3.BACK*.027),hue.darkened(.18),Vector3.DOWN)

func details(s):
 var mark=p.v[5]
 if p.elf and mark>0:
  var tint=p.eye.lerp(shade,.32)
  for i in 3:
   var x=w*s*(.453+i*.126)
   var y=.361+.017*i+.014*sin(3.75*i)
   var h=[0.,.012+.004*i,.052-.009*i,.082-.013*i][mark]
   var r=[0.,.008,.016,.009][mark]
   var dx=[0.,.0,.019,.036][mark]*s
   var point=surface(x,y)
   g.shield([point,surface(x+r,y-h*.39),surface(x+dx,y-h),surface(x-r,y-h*.39)],
    surface(x,y-h*.42,.006),tint)
 if mark==1 and not p.elf:
  for i in 14:
   var x=s*w*(.231+fmod(i*.182+(s+1)*.067,.471))
   var y=.36+.045*sin(i*7.71+s*.67)
   var r=.003+.003*absf(sin(i*2.85))
   g.shield([surface(x,y+r),surface(x+r,y),surface(x,y-r),surface(x-r,y)],surface(x,y),shade.lerp(skin,.297))
 if mark==3 and not p.elf:
  for j in 2:
   g.sweep([surface(s*w*(.556+.123*j),.392),surface(s*w*(.623+.106*j),.347),
    surface(s*w*(.682+.096*j),.279+j*.017)],[.006,.014,.002],shade.lerp(p.ink,.525),.524,5)
 if p.age>0:
  var tone=shade.lerp(skin,.661-.102*p.age)
  g.sweep([surface(s*w*.242,.297),surface(s*w*.334,.249),surface(s*w*.405,.204),surface(s*w*.415,.161)],[.001,.002*p.age,.003,.001],tone,.6,5)
  g.sweep([surface(s*w*.354,.419),surface(s*w*.55,.411),surface(s*w*.762,.44)],[.002,.005*p.age,.002],tone,.66,5)
  if p.age==2:
   for i in 2:
    g.sweep([surface(0,.632+.031*i),surface(s*w*.31,.637+.031*i),
     surface(s*w*.61,.625+.031*i)],[.002,.004,.001],tone,.564,5)
