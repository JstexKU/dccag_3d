extends Node3D
# Shared glass, light cones and bloom for each district. The closest fixtures
# also receive physical lights, within the Compatibility renderer light budget.
const COLORS=["ffad53","ffce80","ff913e"]
const CENTER=Vector3(0,2.27,0)
var fixtures=[]
var groups=[]
var power=0.
var flame_time=0.

func glow(texture,halo,color):
 var material=ShaderMaterial.new()
 material.shader=preload("res://lamplight.gdshader")
 material.set_shader_parameter("tint",color)
 material.set_shader_parameter("halo",halo)
 texture.material=material
 return material

func setup(world):
 var library=world.model("Lanterns")
 var parts={}
 for mesh in library.find_children("*","MeshInstance3D",true,false):parts[mesh.name]=mesh.mesh
 library.free()
 for i in 3:
  var color=Color(COLORS[i])
  var frame=parts["Standard"+str(i)]
  world.paint(frame,.12)
  var pane=parts["Pane"+str(i)]
  var glass=StandardMaterial3D.new()
  glass.albedo_color=Color("608194")
  glass.roughness=.23
  glass.emission_enabled=true
  glass.emission=color.lerp(Color.WHITE,.28)
  glass.emission_energy_multiplier=0.
  pane.surface_set_material(0,glass)
  var pool=PlaneMesh.new()
  pool.size=Vector2(7.4,7.4)
  var haze=QuadMesh.new()
  haze.size=Vector2(3.2,3.2)
  groups.append({"meshes":[frame,pane,pool,haze],"glass":glass,"pool":glow(pool,false,color),"haze":glow(haze,true,color)})
 var layout=JSON.parse_string(FileAccess.get_file_as_string("res://streetlights.json"))
 for entry in layout:
  var base=Node3D.new()
  add_child(base)
  base.position=Vector3(entry[0],0,entry[1])
  var design=int(entry[2])
  var group=groups[design]
  for k in 4:
   var mesh=MeshInstance3D.new()
   base.add_child(mesh)
   mesh.mesh=group.meshes[k]
   if k>0:mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   if k==2:mesh.position.y=.044
   if k==3:
    mesh.position=CENTER
    mesh.extra_cull_margin=1.6
  fixtures.append({"node":base,"style":design,"point":base.position+CENTER})

func update_lights(world,dt,high):
 visible=world.scene_id in ["town","gate"]
 if not visible:return
 flame_time+=dt
 power=1.-smoothstep(-.13,.052,high)
 for group in groups:
  group.glass.emission_energy_multiplier=power*2.15
  group.pool.set_shader_parameter("power",power)
  group.haze.set_shader_parameter("power",power)
 var town=world.scene_id=="town"
 var focus=world.focus if town else Vector2(45,25)
 var nearby=[]
 for fixture in fixtures:
  var p=fixture.point
  var dist=focus.distance_to(Vector2(p.x,p.z))
  fixture.node.visible=town or dist<6.
  if not fixture.node.visible:continue
  fixture.node.get_child(2).visible=power>0.
  fixture.node.get_child(3).visible=power>0.
  if power>0. and dist<18. and not (town and world.overview):
   fixture.distance=dist
   nearby.append(fixture)
 nearby.sort_custom(func(a,b):return a.distance<b.distance)
 for i in world.lamps.size():
  var lamp=world.lamps[i]
  lamp.visible=i<mini(6,nearby.size())
  if not lamp.visible:continue
  var fixture=nearby[i]
  lamp.position=fixture.point
  lamp.light_color=Color(COLORS[fixture.style])
  lamp.omni_range=5.45
  var edge=minf(16.,nearby[6].distance if nearby.size()>6 else 16.)
  var fade=1.-smoothstep(edge-2.6,edge,fixture.distance)
  lamp.light_energy=power*fade*(4.4+.12*sin(flame_time*5.3+fixture.point.x*7.))
