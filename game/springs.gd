extends Node3D
const Layout=preload("res://capital_layout.gd")
# Each garden shares the same simulation buffer. No individual droplet nodes.
const COUNT=8
const STREAM=18
const SPRAY=8
var jets=MultiMesh.new()
var rings=MultiMesh.new()
var glitter=StandardMaterial3D.new()
var surfaces=[]
var spout=MultiMesh.new()
var bubbler=MultiMesh.new()
var elapsed=0.0
var poses={}
var opacity={}
func sample(mm,i,tr,color):
 poses[mm][i]=tr
 opacity[mm][i]=color.a
 mm.set_instance_transform(i,tr)
 mm.set_instance_color(i,color)

func batch(mesh,number):
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_colors=true
 mm.mesh=mesh
 mm.instance_count=number
 mm.custom_aabb=AABB(Vector3(-1.6,0,-1.6),Vector3(3.2,2.4,3.2))
 poses[mm]=[]
 opacity[mm]=[]
 poses[mm].resize(number)
 opacity[mm].resize(number)
 return mm

func _ready():
 glitter.vertex_color_use_as_albedo=true
 glitter.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 glitter.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 var drop=SphereMesh.new()
 drop.radial_segments=8
 drop.rings=4
 drop.material=glitter
 spout=batch(drop,29)
 bubbler=batch(drop,36)
 jets=batch(drop,COUNT*(STREAM+SPRAY)+24)
 var wave=TorusMesh.new()
 wave.inner_radius=.93
 wave.outer_radius=1.07
 wave.rings=24
 wave.ring_segments=5
 wave.material=glitter
 rings=batch(wave,COUNT*2)
 var pool=CylinderMesh.new()
 pool.height=.014
 pool.top_radius=1.39
 pool.bottom_radius=1.39
 for kind in 5:
  var surface=ShaderMaterial.new()
  surface.shader=preload("res://pool.gdshader")
  surface.set_shader_parameter("source",kind)
  surfaces.append(surface)
 for f in Layout.plan.fountains:
  var x=float(f[0])
  var z=float(f[1])
  var anchor=Layout.place(Vector3(x,0,z))
  var tangent=Layout.ground(Vector2(x+2,z))-Layout.ground(Vector2(x-2,z))
  var frame=Basis(Vector3.UP,-tangent.angle())*Basis.from_scale(Vector3(f[2],f[4],f[3]))
  var basin=MeshInstance3D.new()
  basin.mesh=pool
  var kind={"lilies":1,"wall":2,"bowl":3}.get(f[5],0)
  basin.material_override=surfaces[kind]
  basin.transform=Transform3D(frame,anchor+frame.y*.395)
  basin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(basin)
  var layers=[]
  if kind==0:
   var dish=basin.duplicate()
   dish.material_override=surfaces[4]
   dish.transform=Transform3D(frame*Basis.from_scale(Vector3(.409,1.,.409)),anchor+frame.y*1.242)
   add_child(dish)
   layers=[jets,rings]
  elif kind==2:layers=[spout]
  elif kind==3:layers=[bubbler]
  for mm in layers:
   var layer=MultiMeshInstance3D.new()
   layer.multimesh=mm
   layer.transform=Transform3D(frame,anchor)
   layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   add_child(layer)
 run(0.,1.)

func place(i,p,v,width,length,alpha,buffer=jets):
 var up=v.normalized()
 var across=up.cross(Vector3.RIGHT if absf(up.z)>.94 else Vector3.FORWARD).normalized()
 var basis=Basis(across*width,up*length,across.cross(up)*width)
 sample(buffer,i,Transform3D(basis,p),Color(.35+.56*alpha,.84+.15*alpha,1.,alpha))

# The small outlets have their own launch points and ballistic paths. All
# stream segments, including the wall spout, use the same droplet mesh.
func little_jets(t):
 for j in 17:
  var u=(j+.5)/17.
  var pos=Vector3(.009*sin(t*9.-u*12.),1.31-.91*u*u,-1.4+.76*u)
  var velocity=Vector3(0.,-1.82*u,.76)
  place(j,pos,velocity,.109-.04*u+.012*sin(22.*u-t*9.),velocity.length()*1.46/17.,.78,spout)
 for j in 12:
  var u=fposmod(t*2.7+j*.618,1.)
  var a=j*2.4
  var p=Vector3(.23*cos(a)*u,.409+.73*u*(1.-u),-.64+.23*sin(a)*u)
  place(17+j,p,Vector3.UP,.052-.027*u,.048,.9-.62*u,spout)
 for j in 36:
  var u=fposmod(t*1.52+j*.618,1.)
  var a=(j%6)*PI/3.+.09*sin(t*4.+j)
  var radial=Vector3(cos(a),0,sin(a))
  var p=radial*(.52*u)+Vector3.UP*(.614+1.79*u-2.*u*u)
  place(j,p,radial*.52+Vector3.UP*(1.79-4.*u),.093-.052*u,.105,.85-.34*u,bubbler)

func run(dt,daylight):
 elapsed+=dt
 var t=elapsed
 little_jets(t)
 for surface in surfaces:
  surface.set_shader_parameter("seconds",t)
  surface.set_shader_parameter("light_level",daylight)
 glitter.albedo_color=Color(.61,.79,1.).lerp(Color.WHITE,daylight)
 var index=0
 for n in COUNT:
  var dir=Vector3(cos(n*PI/4),0,sin(n*PI/4))
  var tangent=dir.cross(Vector3.UP)
  for k in STREAM:
   var u=(k+.5)/STREAM
   var ripple=sin(43*u-17*t+n)
   var pt=dir*(.49+.677*u)+Vector3.UP*(1.254+1.02*u-1.865*u*u)
   pt+=tangent*ripple*.017*u
   var velocity=dir*.677+Vector3.UP*(1.02-3.73*u)
   place(index,pt,velocity,.075-.025*u+.009*ripple,velocity.length()*1.48/STREAM,.69+.16*ripple)
   index+=1
  for k in SPRAY:
   var u=fposmod(t*(2.5+.11*k)+k*.619+n*.31,1.)
   var p=dir*1.167+(dir*cos(2.4*k)+tangent*sin(2.4*k))*.203*u
   p.y=.412+(.32+.067*k)*u*(1.-u)
   place(index,p,Vector3.UP,.036-.02*u,.027,.88-.62*u)
   index+=1
  for k in 2:
   var u=fposmod(t*1.42+.5*k+n*.27,1.)
   var r=.036+.174*u
   sample(rings,2*n+k,Transform3D(Basis.from_scale(Vector3(r,.054,r)),dir*1.167+Vector3.UP*.416),Color(.73,1.,1.,.86*(1.-u)))
 for k in 24:
  var u=fposmod(t*1.6+.618*k,1.)
  var a=k*2.4
  var p=Vector3(.32*u*cos(a),1.34+2.42*u*(1.-u),.32*u*sin(a))
  place(index,p,Vector3.UP,.064-.039*u,.057,.69)
  index+=1
