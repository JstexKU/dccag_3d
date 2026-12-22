extends RefCounted

const Relief=preload("res://relief.gd")
const CINDERS=["ffa450","62f1ee","ff552b","93dfff","b1dc72","d5ff65","ffd980","ff8435","ff4475","a695ff","e96aff"]
var fragments
var start=-10.
var center=Vector2.ZERO
var embers=false
var orbs=[]

func begin():
 orbs.clear()

func enamel(scene,key,m,palette):
 var mesh=m.finish()
 mesh.surface_set_material(0,Relief.paint(palette))
 scene.kit[key]=mesh

func fire(scene,key,color):
 if scene.kit.has(key):return
 var m=Relief.new()
 m.jewel(0,0,0,.148,.326,2,2)
 var mesh=m.finish()
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.albedo_color=color
 mat.emission_enabled=true
 mat.emission=color
 mat.emission_energy_multiplier=1.6
 mesh.surface_set_material(0,mat)
 scene.kit[key]=mesh

func fracture(scene,p,mask,low,b):
 scene.tile(scene.vault.block(scene,b,mask,low),p)
 var key="cracked"
 if not scene.kit.has(key):
  var m=Relief.new()
  # A split in the stone forks onto its upper face so the near cutaway
  # remains readable from above, even with no visible front face.
  var path=[Vector3(.32,0,1.02),Vector3(-.06,.61,1.02),Vector3(.16,.94,1.02),Vector3(-.25,1.48,1.02),Vector3(.11,1.71,1.02),Vector3(-.12,2.29,1.02),Vector3(-.09,2.48,.93),Vector3(.25,2.48,.52),Vector3(-.14,2.48,.26),Vector3(.07,2.48,-.41),Vector3(-.32,2.48,-.89)]
  for i in range(1,path.size()):
   m.bar(path[i-1],path[i],.054,3)
   m.bar(path[i-1]+Vector3(.012,.036,.034),path[i]+Vector3(.012,.036,.034),.027,2)
  for j in [-1,1]:
   m.horn(path[3+j],Vector3(.58*j,1.15+j*.78,1.04),Vector3(.89*j,1.24+j*.84,1.04),.043,.005,2)
   m.horn(path[8],Vector3(.62*j,2.48,.12),Vector3(.84*j,2.48,-.35*j),.045,.008,2)
  enamel(scene,key,m,["4d4541","e68939","ffdb72",5])
 var dir=Vector3.BACK
 for i in [2,1,3,0]:
  if mask & (1<<i):
   var d=scene.vault.DIRECTIONS[i]
   dir=Vector3(d.x,0,d.y)
   break
 scene.tile(key,p,Vector3(1,.247 if low else 1.,1)).rotation.y=atan2(dir.x,dir.z)
 scene.shine(p+Vector3.UP*(1.15 if low else 2.92)+dir*.52,Color("ffab42"),3.15)

func brazier(scene,p,state):
 if not scene.kit.has("font"):
  var m=Relief.new()
  for data in [[.01,.17,.75,.66,0],[.17,.23,.68,.67,1],[.22,.42,.49,.35,0],[.42,.51,.37,.45,1],[.51,.79,.4,.7,0],[.79,.86,.72,.69,1]]:
   m.horn(Vector3.UP*data[0],Vector3.UP*(data[0]+data[1])*.5,Vector3.UP*data[1],data[2],data[3],data[4],1.,1,8)
  m.bar(Vector3.UP*.862,Vector3.UP*.9,.59,3)
  for i in 8:
   var d=Vector3.FORWARD.rotated(Vector3.UP,i*TAU/8.)
   m.horn(d*.52+Vector3.UP*.51,d*.82+Vector3.UP*.76,d*.63+Vector3.UP*1.14,.095,.006,1)
  enamel(scene,"font",m,["393249","c58b48","aa6efa",5])
 scene.tile("font",p)
 if state=="v":return
 var color=Color("bd84ff" if state=="V" else "62ffcb")
 inlay(scene,"font"+state,p,color,6,.64)
 fire(scene,"soul"+state,color)
 for i in 7:
  var spark=scene.tile("soul"+state,p)
  var a=TAU*i/6.
  spark.scale=Vector3.ONE*(.36 if i!=0 else 1.18)
  orbs.append([spark,p,a,i==0])
 scene.shine(p+Vector3.UP*1.58,color,4.2)

func impact(g,a,choice):
 if fragments==null:
  fragments=MultiMeshInstance3D.new()
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_colors=true
  mm.instance_count=40
  var mesh=BoxMesh.new()
  var mat=StandardMaterial3D.new()
  mat.vertex_color_use_as_albedo=true
  mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  mesh.material=mat
  mm.mesh=mesh
  fragments.multimesh=mm
  fragments.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  g.district.field.add_child(fragments)
 start=g.t
 center=Vector2(g.s.x+a.dx,g.s.y+a.dy)
 embers=a.kind=="votive" or choice==1

func pulse(scene,mode,t,origin):
 for orb in orbs:
  var angle=t+orb[2]
  var radius=0. if orb[3] else .48
  orb[0].position=orb[1]+Vector3(cos(angle)*radius,(1.72 if orb[3] else 1.15)+.15*sin(t*3.+orb[2]),sin(angle)*radius)
  orb[0].rotation=Vector3(.48,t*1.8,.32)
 if fragments==null:return
 var u=t-start
 fragments.visible=mode=="map" and u>=0 and u<.96
 if not fragments.visible:return
 var d=(center-origin)*2
 var mm=fragments.multimesh
 for i in mm.instance_count:
  var spark=embers or i%3==0
  var vel=Vector3(cos(i*2.39)*(1+i%6),1.2+i%8*.62,sin(i*2.39)*(1+i%5))
  if embers:vel*=.52
  var p=Vector3(d.x,1.+sin(i)*.63,d.y)+vel*u
  p.y+=u*u*(.3 if embers else -10.8)
  var size=(.065 if spark else .24)*(1.-u)
  var spin=Basis(Vector3(1,2,-1).normalized(),i+u*8.).scaled(Vector3(size*.73,size,size*1.3))
  mm.set_instance_transform(i,Transform3D(spin,p))
  var glow=Color("7cffee" if embers else "ffb954")
  mm.set_instance_color(i,glow if spark else Color("71534a").lightened(.08*(i%4)))

func hoop(m,x,y,z,r,w,tone,tilt=0.):
 var prev=Vector3(x+r,y,z)
 for k in range(1,33):
  var a=TAU*k/32.
  var q=Vector3(x+r*cos(a),y+r*sin(a)*cos(tilt),z+r*sin(a)*sin(tilt))
  m.bar(prev,q,w,tone)
  prev=q

# Each of the eleven lords has a different silhouette cast in the same
# weathered alloy. All ornaments stay behind the marked combat lanes.
func monument(b):
 var m=Relief.new()
 for i in 3:
  var y=i*.14
  m.bar(Vector3.UP*y,Vector3.UP*(y+.14),.87-i*.1,1 if i==1 else 0)
 for s in [-1,1]:
  match b:
   0: # Caged saints
    m.horn(Vector3(.56*s,.32,0),Vector3(.81*s,2.1,0),Vector3(0,2.92,0),.165,.07,0)
    m.horn(Vector3(.38*s,.42,.23),Vector3(.53*s,1.87,.23),Vector3(0,2.49,.23),.063,.034,1)
    for i in 3:m.jewel(s*(.55+i*.18),1.46-i*.23,.02,.163,.83-i*.1,0)
   1: # Tide forks
    m.horn(Vector3(0,.35,0),Vector3(1.33*s,1.42,.07),Vector3(.73*s,2.78,0),.28,.018,1)
    m.horn(Vector3(0,.33,0),Vector3(.65*s,1.71,0),Vector3(.06*s,2.54,.21),.19,.01,2)
    for i in 3:m.jewel(s*(.86+.093*i),.6+i*.24,.18,.09,.16)
   2: # Cloven pyre
    for i in 4:
     var x=(.12+i*.23)*s
     var h=3.24-i*.5
     m.panel([x-.25,.25,x+.24,.25,x+.22,h*.58,x*.63,h,x-.26,h*.71],.08*i,.44,0,2,.079)
   3: # Hanging prisms
    for i in 3:m.jewel(s*(i*.34+.215),1.74-i*.27,.2*i,.26,1.02-i*.17,2 if i==1 else 0)
    m.bar(Vector3(.72*s,.34,.31),Vector3(.12*s,1.73,.02),.085)
   4: # Crooked yew
    m.horn(Vector3(s*.23,.23,0),Vector3(-.18*s,1.28,0),Vector3(.4*s,2.86,0),.31,.04,0)
    for i in 5:
     var h=.74+i*.36
     m.horn(Vector3(0,h,0),Vector3(1.31*s,h-.35,.15),Vector3((1.-i*.11)*s,h+.73,.32),.153,.014,1)
     m.jewel(s*(.83-i*.07),h+.22,.31,.1,.25)
   5: # Lantern caps
    for i in 3:
     var p=Vector3((.15+i*.39)*s,2.43-i*.66,.16*i)
     m.horn(Vector3.UP*.33,p*.53+Vector3(.37*s,0,0),p,.17,.055,0)
     m.horn(p-Vector3.UP*.11,p,p+Vector3.UP*.17,.44,.28,2)
     m.horn(p,p+Vector3.UP*.12,p+Vector3.UP*.34,.57,.07,0)
   6: # Brass lectern
    for i in 5:
     m.bar(Vector3(.22*s,.32,0),Vector3(s*(.4+i*.15),2.85-i*.27,0),.11,1)
    for i in 4:
     m.panel([0,.81,.82*s,1.09+i*.06,.82*s,2.01+i*.1,0,1.88],.22+i*.056,.09,2 if i==3 else 0,1)
   7: # Ironbound basalt
    for i in 3:
     var x=s*(.22+i*.31)
     m.bar(Vector3(x,.23,0),Vector3(x,2.8-i*.66,0),.26,0)
     m.jewel(x,2.85-i*.66,.17,.22,.52)
    for y in [.6,1.03]:m.bar(Vector3(-.92,y,.24),Vector3(.92,y,.24),.087)
   8: # Stained glass
    m.horn(Vector3(.88*s,.28,0),Vector3(.99*s,2.32,0),Vector3(0,3.04,0),.14,.067,1)
    for i in 4:
     var a=PI*i/4.
     m.jewel(.51*s*cos(a),1.61+.56*s*sin(a),.2,.19,.33)
   9: # Orrery
    hoop(m,0,1.72,.05,.97,.041,1,s*.87)
    for i in 4:m.jewel(s*cos(i*.8)*.94,1.72+s*sin(i*.8)*.96,0,.093,.13)
   10: # Empty throne
    for i in 4:
     var x=s*(.14+i*.23)
     m.horn(Vector3(x,.29,-.13),Vector3(x*.92,1.82,.31),Vector3(x*1.53,3.3-i*.41,-.09),.19,.012,0)
     m.horn(Vector3(0,.62,.23),Vector3(x*.5,.92,.4),Vector3(1.23*x,1.73-i*.13,.5),.09,.006,1)
 if b in [0,8,9]:hoop(m,0,1.66,.1,.91 if b!=0 else .44,.063,1)
 m.jewel(0,1.59,.48,.21,.45)
 return m

func inlay(scene,key,p,c,b,size):
 if not scene.kit.has(key+"floor"):
  var plane=PlaneMesh.new()
  plane.size=Vector2(12.,9.)
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://inlay.gdshader")
  mat.render_priority=-6
  mat.set_shader_parameter("tint",c)
  mat.set_shader_parameter("points",float(5+b%7))
  mat.set_shader_parameter("phase",float(b))
  plane.material=mat
  scene.kit[key+"floor"]=plane
 scene.tile(key+"floor",p+Vector3.UP*.096,Vector3.ONE*size).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func throne(scene,b):
 var key="dominion"+str(b)
 if not scene.kit.has(key):
  enamel(scene,key,monument(b),["3c3342","c6975b",CINDERS[b],5])
 inlay(scene,key,Vector3.ZERO,Color(CINDERS[b]),b,1.)
 for s in [-1,1]:
  var p=Vector3(-6.85,0,-1.23) if s<0 else Vector3(7.84,0,-2.05)
  scene.tile(key,p).rotation.y=-.44*s
  scene.shine(p+Vector3(0,2.,1.24),Color(CINDERS[b]),4.76)
