extends Node3D
const Layout=preload("res://capital_layout.gd")
# Exterior effects share the hall fire shader but never change the street light pool.
var water
var effects=[]
var boats=[]
var signs=[]
var hoist={}
var flags=[]
var sources=PackedVector3Array()
var leaves=MultiMeshInstance3D.new()
var elapsed=0.
const PAVING={"65734b":Vector2.ZERO,"948778":Vector2(1.53,2.57),"756e68":Vector2(2.07,3.8),
 "8c7c70":Vector2(1.96,3.37),"a49682":Vector2(1.07,1.64),"997f65":Vector2(4.,6.)}

func materials(mesh,street):
 for i in mesh.get_surface_count():
  var src=mesh.surface_get_material(i)
  if not src is StandardMaterial3D:continue
  var pigment=src.resource_name.left(6)
  if pigment=="318696":
   water=ShaderMaterial.new()
   water.shader=preload("res://canal.gdshader")
   var posts=PackedFloat32Array()
   for fixture in street.fixtures:
    if fixture.quay:posts.append(fixture.point.x)
   assert(posts.size()==14)
   water.set_shader_parameter("posts",posts)
   mesh.surface_set_material(i,water)
  elif PAVING.has(pigment):
   var mat=ShaderMaterial.new()
   mat.shader=preload("res://paving.gdshader")
   mat.set_shader_parameter("courses",PAVING[pigment])
   mat.set_shader_parameter("dye",src.albedo_color)
   mesh.surface_set_material(i,mat)

func effect(point,size,mode,tint,particles,placed=false):
 var node=MeshInstance3D.new()
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://hearth.gdshader")
 mat.set_shader_parameter("mode",mode)
 mat.set_shader_parameter("tint",Color(tint))
 mat.set_shader_parameter("particles",particles)
 mat.set_shader_parameter("smoke",.13 if mode==0 else 0.)
 mat.set_shader_parameter("wind",.23)
 node.mesh=QuadMesh.new()
 node.mesh.material=mat
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.position=point if placed else Layout.place(point)
 node.scale=Vector3(size,size,1.)
 if mode==10:node.rotation.x=-PI*.5
 elif mode!=1:
  node.rotation.x=-.89
  node.position+=Vector3(0,.202,-.249)*size
 add_child(node)
 effects.append(node)

func setup():
 # The export includes actual attachment positions after the lot transforms.
 for part in get_parent().get_children():
  var key=str(part.name)
  if key.begins_with("Skiff"):boats.append([part,part.position])
  elif key.begins_with("Dock"):hoist[key]=part
  elif key.begins_with("ShopSign"):signs.append(part)
  elif key.begins_with("Streamer"):flags.append(part)
  elif key.begins_with("LeafSource"):sources.append(part.position)
  elif key.begins_with("InnFlue") or key.begins_with("Chimney"):
   effect(part.position,3.8 if key.begins_with("Inn") else 2.71,3,"c8c0af",0,true)
 setup_leaves()
 effect(Vector3(40.71,.89,38.32),1.81,0,"ff732f",9)
 effect(Vector3(40.71,.064,38.63),3.49,10,"ff8f39",0)
 effect(Vector3(41.37,7.15,36.59),3.08,3,"938889",0)
 effect(Vector3(17.18,7.78,23.),1.81,5,"79e8cf",7)
 effect(Vector3(45,1.89,23.79),3.15,1,"48a2ae",6)

func setup_leaves():
 var leaf=ArrayMesh.new()
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=PackedVector3Array([Vector3(0,.093,0),Vector3(-.052,.007,0),Vector3(0,-.074,.016),Vector3(.052,.007,0)])
 data[Mesh.ARRAY_NORMAL]=PackedVector3Array([Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK])
 data[Mesh.ARRAY_INDEX]=PackedInt32Array([0,1,2,2,3,0])
 leaf.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 var mat=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.roughness=1.
 leaf.surface_set_material(0,mat)
 var batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_colors=true
 batch.mesh=leaf
 batch.instance_count=48
 batch.visible_instance_count=0
 leaves.multimesh=batch
 leaves.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(leaves)

func dock(progress):
 if hoist.is_empty():return
 # Lower at either end of the rail, clear the gunwale during transit.
 var u=1.-absf(2.*progress-1.)
 var run=smoothstep(.22,.78,u)
 var height=.37+.99*(smoothstep(0.,.22,u)-smoothstep(.78,1.,u))
 var p=Layout.place(Vector3(67.81,height,lerpf(49.02,50.96,run)))
 hoist.DockLoad.position=p
 p.y=2.78
 hoist.DockPulley.position=p
 hoist.DockCable.position=p
 hoist.DockCable.scale.y=2.78-height-1.01

func breeze(world):
 var t=elapsed
 for item in boats:
  var boat=item[0]
  var home=item[1]
  var phase=home.x*.73+t*1.52
  boat.position=home+Vector3(.048*sin(phase*.47),.034*sin(phase)+.013*sin(t*2.7),.033*cos(phase*.72))
  boat.rotation=Vector3(.052*sin(phase+.83),.022*cos(phase*.41),.025*cos(phase))
 for board in signs:
  var phase=board.position.x*.37
  board.rotation.x=.066*sin(t*2.15+phase)+.033*sin(t*3.47+phase*.57)
 for flag in flags:
  var phase=flag.position.x*.33+flag.position.z*.13
  flag.rotation.x=-.14-.087*sin(t*2.3+phase)-.048*sin(phase+t*4.)
  flag.rotation.z=.063*sin(t*1.8+phase)
 var batch=leaves.multimesh
 var count=0
 for source in sources:
  if Vector2(source.x,source.z).distance_squared_to(world.focus)>minf(24.,world.zoom)**2:continue
  for k in 3:
   var seed=source.x*1.31+source.z*.619+k*2.38
   var age=fposmod(t*(.137+.031*cos(seed))+seed,1.)
   if age>.81:continue
   var u=age/.81
   var phase=seed+t*2.21
   var p=source+Vector3(.56*sin(phase)+1.62*u-.59,(.09-source.y)*u,.66*cos(seed*2.)+.33*sin(phase*1.47))
   var spin=Basis.from_euler(Vector3(phase,.95*sin(phase),seed+t*1.73))
   var size=.95*(1.-smoothstep(.88,1.,u))
   batch.set_instance_transform(count,Transform3D(spin.scaled(Vector3.ONE*size),p))
   batch.set_instance_color(count,Color("d89838") if k else Color("b54526"))
   count+=1
   if count==batch.instance_count:break
  if count==batch.instance_count:break
 batch.visible_instance_count=count

func tick(world,dt,day):
 elapsed+=dt
 leaves.visible=world.scene_id=="town" and not world.overview
 if world.scene_id=="town":dock(world.actors[52].get("unload",0.))
 if leaves.visible:breeze(world)
 if water:
  water.set_shader_parameter("seconds",elapsed)
  water.set_shader_parameter("daylight",day)
  water.set_shader_parameter("lanterns",world.streetlights.district_power[2])
 for node in effects:
  var target=Vector2(node.position.x,node.position.z)
  var distance=target.distance_to(world.focus)
  node.visible=not world.overview and (distance<world.zoom*1.2 if world.scene_id=="town" else target.x==45.)
  if not node.visible:continue
  var mat=node.mesh.material
  mat.set_shader_parameter("clock",elapsed+node.position.x*.43)
  var power=.73 if mat.get_shader_parameter("mode")==1 else 1.
  if mat.get_shader_parameter("mode")==3:power=.64+.29*(1.-day)
  if mat.get_shader_parameter("mode")==10:power=(1.-.43*day)*(.95+.05*sin(elapsed*7.))
  mat.set_shader_parameter("power",power)
