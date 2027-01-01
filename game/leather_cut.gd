extends RefCounted

const Form=preload("res://anatomy/facets.gd")
const Cloth=preload("res://civilian_clothes.gd")
const DARK=Color(.32,0,0)
const WELT=Color(.55,.13,0)
const STUD=Color(.14,.66,0)
const HIDE=Color(.85,.035,0)

static func applies(_a,job):
 return job in ["ranger","rogue"]

# Work in the same sections as the fitted cuirass. Follow curvature even
# on short bodies, where a flat panel would disappear into the chest.
static func point(rows,row,u,lift=.009):
 var n=int(row)
 return Cloth.point(rows[n],u,lift).lerp(Cloth.point(rows[n+1],u,lift),row-n)

static func cord(m,path,r,tone):
 var widths=[]
 widths.resize(path.size())
 widths.fill(r)
 m.sweep(path,widths,tone,.72,6)

static func bib(m,rows,cut,job):
 var ranger=job=="ranger"
 var stud=Vector3.ONE*.007
 if ranger and cut==4:
  # Staggered rows of pointed scales on the basilisk doublet.
  for i in 4:
   for j in range(4+i%2):
    var u=(j-1.5-.5*(i%2))*.247
    var y=2.45+i*.89
    var loop=[point(rows,y+.86,u-.123),point(rows,y+.86,u+.123),point(rows,y+.34,u+.128),point(rows,y,u,.02),point(rows,y+.34,u-.128)]
    m.shield(loop,point(rows,y+.48,u,.025),HIDE if (i+j)%2 else Color(.6,.085,0))
    cord(m,loop.slice(2),.0028,WELT)
 elif ranger and cut==2:
  for i in range(2,6):
   var path=[]
   for j in range(-4,5):path.append(point(rows,i+.29,j*.145))
   cord(m,path,.006,DARK)
   for u in [-.46,-.15,.15,.46]:m.oval(point(rows,i+.61,u,.012),stud,STUD,6)
 elif ranger:
  for side in [-1,1]:
   var path=[]
   for i in range(2,7):path.append(point(rows,i,side*(.14+.025*(i-2))))
   cord(m,path,.008,DARK)
   for i in range(3,6):
    var u=.14+.025*(i-2)
    if cut==1:
     cord(m,[point(rows,i,side*u,.018),point(rows,i+.5,0.,.019),point(rows,i+1,-side*(u+.025),.018)],.004,WELT)
    else:
     m.oval(point(rows,i,side*u,.019),stud,STUD,6)
     if side==1:cord(m,[point(rows,i,-u,.018),point(rows,i,0.,.018),point(rows,i,u,.018)],.009,DARK)
 else:
  # Offset closures leave the centre free for a sash or bandolier.
  var seam=[]
  for i in range(2,7):
   var u=.28 if cut!=4 else .18-.14*(i-2)
   seam.append(point(rows,i,u,.012))
   if i in [3,4,5]:
    cord(m,[point(rows,i,u-.17,.018),point(rows,i,u,.024),point(rows,i,u+.16,.018)],.012,DARK)
    m.oval(point(rows,i,u+.08,.032),stud,STUD,6)
  cord(m,seam,.008,WELT)
  if cut==2:
   for i in range(2,6):
    for j in [-.51,-.26,-.01]:
     for s in [-1,1]:cord(m,[point(rows,i,j-s*.12),point(rows,i+.5,j,.014),point(rows,i+1,j+s*.12)],.003,WELT)
  if cut in [3,4]:
   var band=[]
   for i in range(2,9):band.append(point(rows,i,.59-(i-2)*.225,.029))
   m.sweep(band,[.016,.022,.023,.023,.023,.023,.02],DARK,.31,8)
   for i in [1,4,5]:m.oval(band[i]+Vector3.BACK*.008,stud,STUD,6)

# Build the cap in upper-arm coordinates and keep the existing lift pivot.
static func shoulder(a,side,cut,job,measure,paint):
 var arm=a["Sleeve"+side]
 var b=measure.call(arm,-.122,.11)
 var center=b.get_center()
 var sign_x=-1. if side=="L" else 1.
 var ranger=job=="ranger"
 var layers=2 if ranger or (cut>=3 and side=="R") else 1
 var radius=maxf(b.size.x,b.size.z)*.56
 var m=Form.new()
 var mineral=a.design.race=="olongr"
 for layer in layers:
  var edges=[]
  var seam=[]
  var prev=[]
  for step in 5:
   var ring=[]
   # A lower lame starts under the preceding lip, never at the socket.
   var underlap=mineral and layer>0
   var t=lerpf(.65,1.,step*.25) if underlap else step*.25
   for j in 17:
    var angle=lerpf(-2.14,2.14,j/16.)
    var normal=Vector3(sign_x*cos(angle),0,sin(angle))
    var flare=.16+1.01*sin(t*1.72)+layer*.053
    var y=.81-1.24*t*t-.39*layer+.32*(1.-cos(angle))*t
    if mineral:
     if layer==0:y+=.16*(1.-t)
     else:flare=maxf(flare,1.12+.05*t)
    if ranger and cut==3:y-=.17*(j%2)*t*t
    var pos=Vector3(center.x,0,center.z)+radius*(normal*flare+Vector3.UP*y)
    ring.append(pos)
    if j>0 and step>0:
     m.face(prev[j-1],prev[j],pos,HIDE if layer==0 else DARK,normal+Vector3.UP*(1.-t),ring[j-1])
   if step==0 and not underlap:m.cap(ring,Vector3(center.x,.76*radius,center.z),HIDE,Vector3.UP)
   edges.append(ring[0])
   seam.append(ring[12])
   prev=ring
  if layer==layers-1:
   cord(m,seam,.004,WELT)
   var clasp=seam[3]+Vector3(sign_x*.002,0,.005)
   var size=radius*.19
   var across=Vector3(sign_x*.8,0,-.6)*size
   var up=Vector3.UP*size
   var ridge=clasp+Vector3(sign_x*.005,0,.006)
   if ranger:
    m.shield([clasp+up,clasp+across,clasp-up,clasp-across],ridge,STUD)
   else:
    m.shield([clasp+up+across,clasp+up-across,clasp-up],ridge,WELT)
  cord(m,prev,.005,WELT)
  cord(m,edges,.004,DARK)
  for j in [2,8,14]:m.oval(prev[j]+Vector3.UP*.012,Vector3.ONE*.006,STUD,6)
 var plate=a["plate"+side]
 plate.mesh=m.finish()
 plate.mesh.set_meta("leather_cap",true)
 plate.scale=Vector3.ONE
 plate.position=Vector3.UP*.005
 a["cap_rest"+side]=plate.position
 plate.set_surface_override_material(0,paint)
 if a.has("reliefs"):a.reliefs["plate"+side].hide()
