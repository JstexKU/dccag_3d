extends RefCounted

const Form=preload("res://anatomy/facets.gd")
const Cloth=preload("res://civilian_clothes.gd")
const Leather=preload("res://leather_cut.gd")
# Local colour masks in Relief.paint: tempered metal, edging and polished steel.
const STEEL=Color.RED
const RIM=Color(.19,.62,0.)
const BRIGHT=Color(.49,0.,.31)
const RECESS=Color(.17,0.,0.)
const BLUE=Color(.45,0.,0.)
const JOBS=["tank","warrior","paladin"]
const CLOTH={"tank":"334158","warrior":"743b31","paladin":"284469"}

static func applies(_a,job):
 return job in JOBS

# Sample the actual 24-sided shell after shaping the neck and breastbone.
# Coordinates are fractional meridians and section indices, not metres.
var rings=[]
func point(x,y,lift=.006):
 var row=clampi(floori(y),0,8)
 var col=posmod(floori(x),24)
 var next=(col+1)%24
 var t=x-floorf(x)
 var lo=rings[row][col].lerp(rings[row][next],t)
 var hi=rings[row+1][col].lerp(rings[row+1][next],t)
 return lo.lerp(hi,clampf(y-row,0.,1.))+Vector3(sin(x*TAU/24.),0,cos(x*TAU/24.))*lift

func band(m,y,fall,width,color):
 var top=[]
 var foot=[]
 for j in range(-5,6):
  var row=y+fall*absf(j)/5.
  top.append(point(j,row+.15,.007))
  foot.append(point(j,row-width,.017))
 m.ribbon(top,foot,color)
 Leather.cord(m,foot,.004,BRIGHT)

func mail(m):
 # Overlapping arcs remain legible as a dark weave at gameplay scale.
 for row in 11:
  var y=2.49+.46*row
  for k in range(-6,7):
   var x=.53*k+.265*(row%2)
   var path=[point(x-.23,y+.31),point(x,y,.009),point(x+.23,y+.31)]
   var inner=[point(x-.23,y+.42),point(x,y+.12,.009),point(x+.23,y+.42)]
   m.ribbon(path,inner,BRIGHT if (row+k)%3 else STEEL)

func scales(m):
 for row in 5:
  for j in range(-3,4):
   var u=j+.5*(row%2)
   var y=2.12+row*1.04
   var loop=[point(u-.48,y+1.12),point(u+.48,y+1.12),point(u+.49,y+.51,.014),point(u,y,.023),point(u-.49,y+.51,.014)]
   m.shield(loop,point(u,y+.48,.028),STEEL if (row+j)%2 else BLUE)
   m.ribbon(loop.slice(2),[point(u+.49,y+.61,.014),point(u,y+.11,.024),point(u-.49,y+.61,.014)],BRIGHT)

func rivets(m,y,count):
 for j in range(-count,count+1):
  m.oval(point(j*.96,y,.014),Vector3.ONE*.006,RIM,5)

func insignia(m,cut):
 var center=point(0,5.55,.026)
 var size=clampf(rings[5][6].x*.31,.039,.065)
 if cut==3:
  for j in 12:
   var rad=TAU*j/12.
   var v=Vector3(cos(rad),sin(rad),0)
   var w=Vector3(-v.y,v.x,0)
   m.shield([center+(v*.49-w*.18)*size,center+v*size*(1.63 if j%2==0 else 1.14),center+(v*.49+w*.18)*size],center+v*size*.8+Vector3.BACK*.008,RIM)
  m.oval(center,Vector3(size*.56,size*.56,.017),RIM,10)
 else:
  if cut==4:
   for s in [-1,1]:
    for j in 3:
     var path=[point(s*.26,5.6-.41*j,.032),point(s*1.41,6.17-.52*j,.027),point(s*(2.9-.38*j),7.65-.74*j,.023)]
     m.sweep(path,[.01,.016,.002],BRIGHT if j%2 else RIM,.6,6)
  var tip=center+Vector3.DOWN*size*(1.68 if cut==2 else 1.23)
  m.shield([center+Vector3.UP*size,center+Vector3.RIGHT*size*.68,tip,center+Vector3.LEFT*size*.68],center+Vector3.BACK*.021,RIM)
  m.oval(center+Vector3.BACK*.02,Vector3(.013,.021,.009),BRIGHT,6)

func breast(m,job,cut,panels):
 rings=panels
 if job=="tank":
  if cut==1:
   for i in [3.,4.4,5.8,7.2]:rivets(m,i,3)
   Leather.cord(m,[point(0,2.),point(0,4.),point(0,6.),point(0,8.)],.009,RECESS)
  else:
   for i in (3 if cut==4 else 2):band(m,2.95+i*.83,.69,.52,BLUE if i%2 else STEEL)
   if cut==2:
    band(m,5.15,.84,.64,STEEL)
    rivets(m,5.34,2)
   else:
    for s in [-1,1]:
     var path=[point(0,4.42,.029),point(s*1.65,5.49,.024),point(s*3.,7.64,.018)]
     Leather.cord(m,path,.011 if cut==4 else .007,RIM if cut==4 else BRIGHT)
     if cut==4:
      m.shield([point(0,4.62,.026),point(s*2.7,6.8,.019),point(s*2.38,7.5,.02),point(0,7.2,.02)],point(s*.72,6.18,.042),STEEL)
    Leather.cord(m,[point(0,4.45,.032),point(0,6.,.047),point(0,7.5,.027)],.009,BRIGHT)
 elif job=="warrior":
  if cut==1:mail(m)
  elif cut==3:scales(m)
  elif cut==2:
   for i in 3:band(m,3.+i*1.32,1.27,.68,BLUE if i==1 else STEEL)
  else:
   for s in [-1,1]:
    for j in 3:
     var path=[point(s*(.29+j*.68),2.43,.014),point(s*(.43+j*.72),4.4,.022),point(s*(.28+j*1.05),7.54,.013)]
     m.sweep(path,[.003,.009,.002],BRIGHT,.63,6)
   band(m,3.04,.55,.49,BLUE)
 else:
  if cut==1:mail(m)
  if cut>=2:
   for i in 2:band(m,2.96+i*.79,.58,.52,STEEL)
   for s in [-1,1]:
    var path=[]
    for j in range(2,9):path.append(point(s*(1.17+.24*absf(j-4)),j,.021))
    Leather.cord(m,path,.005,RIM)
  insignia(m,cut)

func straps(m,job,cut,hide,brass):
 if job=="warrior" and cut<=3:
  var path=[]
  for j in range(2,9):path.append(point((5-j)*.82,j,.043))
  m.sweep(path,[.016,.021,.023,.023,.023,.022,.02],hide,.37,8)
  for j in [1,4,5]:m.oval(path[j]+Vector3.BACK*.008,Vector3.ONE*.008,brass,6)
 if job=="tank":
  for s in [-1,1]:
   for i in [3.,6.]:
    var path=[point(s*2.09,i,.027),point(s*2.75,i,.033),point(s*3.48,i,.018)]
    m.sweep(path,[.012,.014,.014],hide,.48,6)
    m.oval(path[0],Vector3.ONE*.008,brass,6)

# Separate lames pivot with the upper arm. Each new joint samples its own sleeve.
static func shoulder(a,side,job,cut,measure,paint):
 var arm=a["Sleeve"+side]
 var b=measure.call(arm,-.122,.11)
 var s=-1. if side=="L" else 1.
 var tank=job=="tank"
 var holy=job=="paladin"
 var layers=([1,2,2,3] if tank else ([1,2,2,3] if holy else [1,2,1,2]))[cut-1]
 var size=1.14 if tank else (1.08 if holy else 1.04)
 if job=="warrior" and side=="R":
  layers=1
  size=.95
 var r=maxf(b.size.x,b.size.z)*.56*size
 var m=Form.new()
 var mineral=a.design.race=="olongr"
 for layer in layers:
  var prev=[]
  var seam=[]
  var crest=[]
  for step in 5:
   # A lower lame starts under the preceding lip, never at the socket.
   var underlap=mineral and layer>0
   var t=lerpf(.65,1.,step*.25) if underlap else step*.25
   var ring=[]
   for j in 17:
    var angle=lerpf(-2.15,2.15,j/16.)
    var n=Vector3(s*cos(angle),0,sin(angle))
    var flare=.09+1.11*pow(sin(t*1.62),.56 if tank else .83)+layer*.047
    var y=.89-1.21*t*t-.39*layer+.21*(1.-cos(angle))*t
    if tank and cut>=3:
     y+=.19*(1.-t)
     if cut==4:flare+=.13*t
    if job=="warrior" and side=="L":
     y-=.43*t*t*(1. if cut in [2,3] else .55)
     if cut==3:y-=.25*t*t*(j%2)
     flare+=.13*t
    if holy:y+=.36*maxf(0.,cos(angle))*(1.-t)-.17*t*t*absf(sin(angle*2.))
    var pos=Vector3(b.get_center().x,0,b.get_center().z)+r*(n*flare+Vector3.UP*y)
    ring.append(pos)
    if j>0 and step>0:
     var tone=BLUE if layer%2 else STEEL
     if step==4 and tank and cut==4:tone=BRIGHT
     m.face(prev[j-1],prev[j],pos,tone,n+Vector3.UP*(1.-t),ring[j-1])
   if step==0 and not underlap:m.cap(ring,Vector3(b.get_center().x,.8*r,b.get_center().z),STEEL,Vector3.UP)
   seam.append(ring[12])
   crest.append(ring[8])
   prev=ring
  Leather.cord(m,prev,.006 if tank else .004,RIM if holy or cut==4 else BRIGHT)
  for j in [2,8,14]:m.oval(prev[j]+Vector3.UP*.012,Vector3.ONE*.006,RIM,5)
  if layer==0 and tank and cut>=3:
   # Turned lip along the neck side, with a folded steel edge.
   var rail=[]
   var top=[]
   for j in range(-4,5):
    var u=j/4.
    var base=Vector3(b.get_center().x+.29*s*r,r*(.96-.47*u*u),b.get_center().z+.87*u*r)
    rail.append(base)
    top.append(base+r*Vector3(.09*s,(.36 if cut==3 else .57)*(1.-.49*absf(u)),0))
   m.ribbon(rail,top,BLUE,Vector3.RIGHT*s)
   m.ribbon(rail,top,STEEL,Vector3.LEFT*s)
   Leather.cord(m,top,.005,BRIGHT)
  if layer==0 and holy and cut>=2:
   for j in range(2 if cut<4 else 3):
    var base=seam[3]+Vector3(0,.14*j*r,.004)
    var tip=crest[2]+r*Vector3((.21+.11*j)*s,.3+.27*j,.36)
    m.sweep([base,base.lerp(tip,.51)+Vector3.RIGHT*s*.009,tip],[.007,.014,.001],RIM if j==0 else BRIGHT,.55,6)
  if layer==layers-1 and cut>=2:
   var c=seam[3]+Vector3(s*.004,0,.006)
   var up=Vector3.UP*r*.34
   var across=Vector3(s*.83,0,-.55)*r*.24
   var ridge=c+Vector3(s*.012,0,.014)
   m.shield([c+up,c+across,c-up,c-across],ridge,RIM if holy else BRIGHT)
 var plate=a["plate"+side]
 plate.mesh=m.finish()
 plate.mesh.set_meta("fitted_plate",true)
 plate.scale=Vector3.ONE
 plate.position=Vector3.UP*.005
 a["cap_rest"+side]=plate.position
 plate.set_surface_override_material(0,paint)
 if a.has("reliefs"):a.reliefs["plate"+side].hide()

# A split tabard follows the thighs independently; the centre remains open
# during strides and lunges. Reuse the existing tasset nodes and cleanup.
static func skirt(a,side,job,cut,measure,paint):
 var leg=a["Thigh"+side]
 var m=Form.new()
 var s=-1. if side=="L" else 1.
 var tank=job=="tank"
 var holy=job=="paladin"
 var length=-a["Knee"+side].position.y
 var drop=length*((.63 if holy else (.46 if tank else .37))+.047*(cut-1))
 var prev=[]
 for h in [0.,.26,.32,.56,.63,.89,.95,1.]:
  var y=-drop*h-length*.07*(1.-h)
  var b=measure.call(leg,y-.055,y+.055)
  var ring=[]
  for j in range(-5,6):
   var u=j/5.
   var angle=u*(1.17 if tank else .99)+s*(-.24 if holy else .23)
   var pointiness=.038 if holy or cut==4 else .012
   var ripple=.008 if h in [.26,.56] and not holy else 0.
   var front=cos(angle)*(b.size.z*.57+.036+ripple)-.024*(1.-smoothstep(.0,.37,h))
   if holy:front+=.009*cos(u*PI*2.)*h
   ring.append(Vector3(b.get_center().x+sin(angle)*(b.size.x*.57+.024),y-pointiness*h*h*(1.-absf(u)),b.get_center().z+front))
  if h==0.:suspend(a,side,ring[5],m,Color("c19655").srgb_to_linear() if holy else RIM)
  if prev:
   for j in range(1,ring.size()):
    var tone=STEEL
    if holy:
     tone=Color(.15,.16,.28).srgb_to_linear() if cut in [1,3] else Color("d2c49e").srgb_to_linear()
     if j in [1,10] or h in [.95,1.]:tone=Color("ad8848").srgb_to_linear()
     if j in [5,6] or (h==.32 and j in [3,4,7,8]):tone=Color("8b3c2b").srgb_to_linear()
    elif h in [.32,.63]:tone=BLUE
    elif h==1. or (tank and j in [1,10]):tone=RIM if cut==4 else BRIGHT
    m.face(prev[j-1],prev[j],ring[j],tone,Vector3.BACK,ring[j-1])
  prev=ring
 var panel=Cloth.attach(a,"tasset"+side,leg,m.finish())
 if not holy:panel.set_surface_override_material(0,paint)

# Join the neck opening to the measured shoulder line, leaving clearance
# under the jaw. All rings share the same meridians as the breastplate.
func collar(m,a,job,cut):
 var holy=job=="paladin"
 var tank=job=="tank"
 var neck=a.Head.scale.x*(.46 if tank else .41)
 var height=minf(a.Head.position.y-.019,.501+(.009 if tank else .003)*cut)
 var prev=[]
 for h in [0.,.17,.23,.49,.79,.91,1.]:
  var ring=[]
  for j in 24:
   var angle=j*TAU/24.
   var x=sin(angle)
   var z=cos(angle)
   var front=maxf(z,0.)
   var v=pow(front,5.)
   var fall=(1.68 if holy else (1.05 if tank else .42))+.12*cut
   var edge=point(j,8.48-fall*v,.013)
   edge.x+=x*.013
   var throat=Vector3(x*neck,height,z*neck*.87+a.Head.position.z)
   var pos=throat.lerp(edge,h)
   pos.y+=.019*sin(PI*h)
   pos.z+=front*(.016*sin(PI*h)+.012*v*h)
   if holy:pos.y-=.016*h*absf(sin(angle*3.))
   ring.append(pos)
  if not prev:
   var inside=[]
   for p in ring:inside.append(Vector3(p.x*.78,p.y-.016,p.z*.78))
   m.link(inside,ring,Vector3(0,height-.02,0),RECESS)
  if prev:
   for j in 24:
    var out=ring[j]*Vector3(1,0,1)+Vector3.UP*.15
    var tone=STEEL if tank else BLUE
    if h==.17:tone=BRIGHT if tank else RIM
    if h==.23:tone=RECESS
    if h==.91:tone=BRIGHT
    if h==1.:tone=RIM if holy or cut==4 else BLUE
    if holy and j in [0,1] and h==.79:tone=RIM
    m.face(prev[j-1],prev[j],ring[j],tone,out,ring[j-1])
  prev=ring
 for j in [2,22]:
  m.oval(prev[j]+Vector3(0,.009,.006),Vector3.ONE*.008,RIM,6)

# The strap lives in spine space. Its rivet is part of the thigh mesh.
static func suspend(a,side,tip,panel,color):
 var s=-1. if side=="L" else 1.
 var anchor=preload("res://gear_surface.gd").sample(a.belt_ring,s*.49)
 var m=Form.new()
 var leather=Color("4b2b24").srgb_to_linear()
 m.sweep([Vector3.ZERO,Vector3(0,.52,.009),Vector3.UP],[.015,.017,.015],leather,.36,6)
 var strip=Cloth.attach(a,"drop"+side,a.Spine,m.finish())
 var end=tip+Vector3.BACK*.005
 panel.oval(end+Vector3.BACK*.004,Vector3(.009,.009,.006),color,6)
 if not a.has("lower_mounts"):a.lower_mounts=[]
 a.lower_mounts.append({"side":side,"strap":strip,"anchor":anchor+Vector3.BACK*.005,
  "tip":end,"limit":-a["Knee"+side].position.y*.25,"edge":a.hem_seam[0].y-.019})

static func adjust_straps(a):
 var inv=a.Spine.transform.affine_inverse()
 for mount in a.lower_mounts:
  var leg=a["Thigh"+mount.side]
  var panel=a["tasset"+mount.side]
  var frame:Transform3D=inv*leg.transform
  var top:Vector3=frame*mount.tip
  # Slide along the thigh only as the leading edge reaches the belt.
  # Keep a quarter of the femur as the maximum travel for deep lunges.
  var excess=maxf(0.,top.y-mount.edge)
  var drop=minf(mount.limit,excess/maxf(.32,frame.basis.y.y))
  panel.position=Vector3(0,-drop,.09*drop)
  var line:Vector3=frame*(mount.tip+panel.position)-mount.anchor
  var right=line.cross(Vector3.BACK).normalized()
  if right.length_squared()<.001:right=Vector3.RIGHT
  var normal=right.cross(line).normalized()
  mount.strap.transform=Transform3D(Basis(right,line,normal),mount.anchor)
