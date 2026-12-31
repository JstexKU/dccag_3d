extends RefCounted
# Build batches in room coordinates. One draw per geometry/material pair.
const OAK="704e3d"
const PINE="98765a"
const DARK="49332d"
const IRON="414354"
const STEEL="9ca9b4"
const BRASS="bd9258"
const PAPER="e3cf9f"
const RED="953f46"
const HERB="658059"
const INK="303347"
var rng=RandomNumberGenerator.new()
var batches={}
var effects=[]
var glazing
var accent
var rock
var floor_tint
var timber
var venue=-1
var level=0
var levels=[]
var offset=Vector3.ZERO

func piece(kind,p,size,c,finish=0,rot=Vector3.ZERO):
 var key=kind+10*finish
 if not batches.has(key):batches[key]=[]
 var basis=rot if rot is Basis else Basis.from_euler(rot)
 batches[key].append([Transform3D(basis.scaled_local(size),p+offset),Color(c) if c is String else c])

func bake(parent):
 var paints={}
 for key in batches:
  var finish=int(key/10)
  var mesh
  match key%10:
   0:mesh=BoxMesh.new()
   1,3:
    mesh=CylinderMesh.new()
    mesh.radial_segments=10
    mesh.rings=0
    mesh.height=1.
    if key%10==3:mesh.top_radius=.04
   2:
    mesh=SphereMesh.new()
    mesh.radial_segments=9
    mesh.rings=4
   4:
    mesh=TorusMesh.new()
    mesh.rings=24
    mesh.ring_segments=5
    mesh.outer_radius=.5
    mesh.inner_radius=.41
  if not paints.has(finish):
   var mat=StandardMaterial3D.new()
   mat.vertex_color_use_as_albedo=true
   mat.vertex_color_is_srgb=true
   mat.roughness=.91
   if finish==1:
    mat.metallic=.48
    mat.roughness=.34
   if finish in [2,4]:mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   if finish==4:glazing=mat
   if finish==3:
    mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.albedo_color=Color(1,1,1,.28)
    mat.roughness=.16
   paints[finish]=mat
  if key==0:
   var surface=ShaderMaterial.new()
   surface.shader=preload("res://millwork.gdshader")
   mesh.material=surface
  else:mesh.material=paints[finish]
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_colors=true
  mm.mesh=mesh
  mm.instance_count=batches[key].size()
  for i in mm.instance_count:
   var entry=batches[key][i]
   mm.set_instance_transform(i,entry[0])
   mm.set_instance_color(i,entry[1])
  var node=MultiMeshInstance3D.new()
  node.multimesh=mm
  if finish>=2:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  parent.add_child(node)
 batches.clear()

func shade(c,amount=.1):
 var f=rng.randf_range(-amount,amount)
 return Color(c).lightened(f) if f>0 else Color(c).darkened(-f)

func box(x,y,z,w,h,d,c,rot=Vector3.ZERO,m=0):
 piece(0,Vector3(x,y,z),Vector3(w,h,d),c,m,rot)

func pot(x,y,z,w,h,c,m=0):
 piece(1,Vector3(x,y,z),Vector3(w,h,w),c,m)

func oval(x,y,z,w,h,d,c,m=0):
 piece(2,Vector3(x,y,z),Vector3(w,h,d),c,m)

func beam(a,b,r,c,m=0):
 var up=(b-a).normalized()
 var side=up.cross(Vector3.FORWARD if absf(up.z)<.95 else Vector3.RIGHT).normalized()
 piece(1,(a+b)*.5,Vector3(r,a.distance_to(b),r),c,m,Basis(side,up,side.cross(up)))

func hoop(x,y,z,w,c,vertical=false,m=1):
 piece(4,Vector3(x,y,z),Vector3.ONE*w,c,m,Vector3(PI*.5 if vertical else 0.,0,0))

func fx(kind,x,y,z,s=1.,color="ffffff"):
 effects.append([kind,Vector3(x,y,z)+offset,s,color])

func deck(n):
 var stone=n in [0,1,2,5,8]
 var depth=.65 if stone else .48
 var rows=roundi(9.6/depth)
 for j in rows:
  var z=-4.8+(j+.5)*depth
  var edge=maxf(0.,absf(z)-3.4)
  var left=-8.55+edge*[1.,.6,.7,.2,.3,.85,.25,.6,1.][n]
  var right=8.55-edge*(.85 if n in [0,2,7,8] else .34)
  box((left+right)*.5,-.35,z,right-left,.5,depth,DARK if not stone else INK)
  box((left+right)*.5,-.46,z,right-left+.065,.055,depth,BRASS if level>=2 else OAK)
  var x=left
  while x<right-.001:
   var w=minf(right-x,rng.randf_range(.66,1.36) if stone else rng.randf_range(1.7,4.1))
   if right-x-w<.42:w=right-x
   box(x+w*.5,-.067,z,w-.022,.134,depth-.019,shade(floor_tint,.095))
   if not stone:
    for k in 2:
     box(x+w*rng.randf_range(.3,.7),.002,z+rng.randf_range(-.19,.19),w*rng.randf_range(.15,.55),.004,.012,shade(floor_tint,.17))
   elif rng.randf()<.11:
    box(x+.17,.002,z,.29,.005,.018,Color(floor_tint).darkened(.25),Vector3(0,.63,0))
   x+=w

func wall(x,w,h,stone=true,z=-4.48):
 box(x,h*.5,z,w,h,.32,Color(rock).darkened(.28))
 var rows=ceili(h/.48)
 for j in rows:
  var a=x-w*.5
  while a<x+w*.5-.01:
   var length=minf(x+w*.5-a,rng.randf_range(.73,1.53) if stone else 3.2)
   if x+w*.5-a-length<.33:length=x+w*.5-a
   box(a+length*.5,(j+.5)*h/rows,z+.12,length-.025,h/rows-.03,rng.randf_range(.19,.28),shade(rock))
   a+=length
 box(x,h,z,w+.14,.19,.63,timber if not stone else rock)

func post(x,z,h,stone=false):
 var c=rock if stone else timber
 box(x,h*.5,z,.33,h,.33,c)
 for y in [.2,h-.23]:
  box(x,y,z,.58,.41,.58,rock if stone else DARK)
  box(x,y+.21,z,.65,.085,.65,BRASS if level>=2 else PINE)
 if not stone:
  for side in [-1,1]:
   beam(Vector3(x,h-1,z),Vector3(x+side*.82,h-.09,z),.17,c)

func arch(x,z,r,y,c,glass=false):
 for side in [-1,1]:
  box(x+side*r,y*.5,z,.26,y,.35,c)
  box(x+side*r,y,z,.42,.18,.48,c)
 for i in 13:
  var angle=(i+.5)*PI/13.
  box(x+r*cos(angle),y+r*sin(angle),z,.244*r,.29 if i!=6 else .45,.4,shade(c),Vector3(0,0,angle-PI*.5))
 if glass:
  var panes={1:["416183","79919a","b0a889"],2:["408c99","72b8c2","c79561"],6:["937859","ccb589","859075"],7:["554b86","6866a1","528891"]}[venue]
  for i in range(-5,6):
   var dx=i*r*.17
   var h=y+sqrt(r*r-dx*dx)-.93
   box(x+dx,.83+h*.5,z-.065,.16*r,h,.055,panes[abs(i)%3],Vector3.ZERO,4)
  box(x,.8,z,r*2.,.13,.53,c)
  var lead=timber if venue==6 else INK
  if venue==2:
   hoop(x,y,z+.04,r*1.41,PAPER,true)
   for i in 8:
    var a=i*PI/4.
    hoop(x+r*.425*cos(a),y+r*.425*sin(a),z+.08,r*.46,BRASS,true)
   oval(x,y,z+.12,r*.45,r*.45,.09,"ffdf99",2)
  elif venue==1:
   box(x,y,z,r*1.94,.1,.14,lead)
   for i in range(1,6):
    beam(Vector3(x,y,z),Vector3(x+r*cos(i*PI/6),y+r*sin(i*PI/6),z),.092,lead)
   for i in range(-2,3):box(x+i*r*.32,(y+.8)*.5,z,.07,y-.8,.1,lead)
  elif venue==6:
   for i in range(-2,3):
    for side in [-1,1]:
     beam(Vector3(x+i*.49,.88,z),Vector3(x+i*.49+side*.4,y,z),.07,lead)
     beam(Vector3(x+i*.49+side*.4,y,z),Vector3(x+i*.49,2.77-.1*abs(i),z),.07,lead)
  else:
   for side in [-1,1]:hoop(x+side*.36,y,z+.04,1.66,BRASS,true)
   box(x,y,z+.12,.73,.73,.08,"81cebf",Vector3(0,0,PI/4),2)
  fx("window",x,y,z+.32,r*2.,panes[1])
  fx("pane",x,.056,.38,r*2.15,panes[1])

func rug(x,z,w,d,c):
 box(x,.018,z,w,.03,d,c)
 for side in [-1,1]:
  for delta in [.09,.19]:
   box(x+side*(w*.5-delta),.035,z,.036,.008,d-.14,PAPER)
   box(x,.035,z+side*(d*.5-delta),w-.12,.008,.036,PAPER)
  for i in 13:box(x+w*(i-6)/14.,.02,z+side*d*.5,.041,.016,.25,PINE)
 box(x,.038,z,.56,.01,.56,BRASS,Vector3(0,.785,0))
 box(x,.045,z,.41,.01,.41,c,Vector3(0,.785,0))

func desk(x,z,w,d,h=1.):
 for side in [-1,1]:
  for sign_z in [-1,1]:
   box(x+side*(w*.5-.19),h*.5,z+sign_z*(d*.5-.14),.19,h,.19,timber)
  box(x,h-.23,z+side*(d*.5-.12),w-.25,.25,.14,OAK)
 if h>=.9 and w>3. and venue in [1,3,4,6,7,8]:
  var bays=4 if venue==3 else 3
  var width=(w-.45)/bays
  var front=z+d*.5
  for i in bays:
   var a=x+(i-(bays-1)*.5)*width
   box(a,.45,front-.09,width-.035,.77,.13,timber)
   box(a,.46,front,width-.17,.53,.06,OAK if venue!=8 else IRON)
   if venue in [1,6,7]:
    box(a,.46,front+.04,width-.17,.035,.03,DARK)
    for y in [.34,.59]:oval(a,y,front+.1,.13,.09,.13,BRASS,1)
   else:
    box(a,.46,front+.04,.29,.29,.04,accent,Vector3(0,0,PI/4))
    oval(a,.46,front+.08,.12,.12,.07,BRASS,1)
  box(x,.082,front,w-.2,.14,.18,DARK)
 var count=ceili(d/.34)
 for i in count:
  box(x,h-.075,z+d*((i+.5)/count-.5),w,.15,d/count-.012,shade(PINE if level<2 else OAK,.045))
 box(x,h-.052,z+d*.5,w,.034,.025,BRASS if level>=2 else PINE)

func crate(x,y,z,s=.86):
 box(x,y+s*.5,z,s,s,s,OAK)
 for i in 4:box(x,y+(i+.5)*s/4,z+s*.5,s,.21*s,.05,shade(PINE))
 for sign_x in [-1,1]:box(x+sign_x*s*.45,y+s*.5,z+s*.55,.08,s,.08,DARK)
 box(x,y+s*.51,z+s*.57,s*1.25,.085,.075,PINE,Vector3(0,0,.76))

func barrel(x,z,s=1.,y=0.):
 pot(x,y+.56*s,z,.89*s,1.12*s,OAK)
 pot(x,y+.55*s,z,.97*s,.66*s,shade(OAK))
 for h in [.11,.31,.86,1.08]:pot(x,y+h*s,z,(.95 if h<.2 or h>1. else 1.01)*s,.065*s,IRON,1)
 pot(x,y+1.12*s,z,.78*s,.035,PINE)

func bottle(x,y,z,c,s=1.):
 var h=s*rng.randf_range(.36,.6)
 oval(x,y+h*.4,z,s*.34,h*.92,s*.34,"aad9e4",3)
 oval(x,y+h*.32,z,s*.305,h*.67,s*.305,c)
 pot(x,y+h*.9,z,.14*s,h*.46,"98bcbb",3)
 pot(x,y+h*1.13,z,.128*s,.09,OAK)

func page(x,y,z,angle=0.):
 box(x,y+.02,z,.62,.03,.69,PAPER,Vector3(0,angle,0))
 for j in 4:
  var dz=(j-2)*.106
  box(x+dz*sin(angle),y+.041,z+dz*cos(angle),rng.randf_range(.21,.46),.01,.018,OAK,Vector3(0,angle,0))
 pot(x+.17,y+.05,z+.19,.109,.032,RED)

func shelf(x,w,books=false):
 box(x,1.57,-4,w,3.14,.2,DARK)
 for side in [-1,1]:box(x+side*w*.5,1.63,-3.75,.15,3.26,.73,timber)
 for j in 5:
  var y=.36+j*.69
  box(x,y,-3.73,w+.23,.12,.76,timber)
  if j==4:break
  var a=x-w*.5+.26
  while a<x+w*.5-.19:
   var c=[RED,HERB,PINE,accent,INK][rng.randi()%5]
   if books or rng.randf()<.3:
    var height=rng.randf_range(.36,.55)
    box(a,y+.06+height*.5,-3.66,.15,height,.44,c)
    box(a,y+.17,-3.43,.14,.026,.015,BRASS)
    a+=.169
   else:
    if rng.randf()<.76:bottle(a,y+.065,-3.65,c,.84)
    a+=.42

func bundle(x,y,z):
 for j in 8:
  beam(Vector3(x,y,z),Vector3(x+rng.randf_range(-.25,.25),y-rng.randf_range(.43,.88),z+rng.randf_range(-.19,.19)),.108,shade(HERB,.25))
 pot(x,y-.15,z,.22,.07,PINE)

func banner(x,y,z,w,h,c):
 beam(Vector3(x-w*.63,y,z),Vector3(x+w*.63,y,z),.085,BRASS,1)
 for i in range(-5,6):
  var length=h*(1.-abs(i)*.041)
  box(x+i*w/11.,y-length*.5,z+.04*sin(i*1.7),w/11.+.01,length,.08,shade(c,.045))
 box(x,y-h*.42,z+.106,w*.45,w*.45,.042,PAPER,Vector3(0,0,.785))
 box(x,y-h*.42,z+.135,w*.29,w*.29,.042,c,Vector3(0,0,.785))
