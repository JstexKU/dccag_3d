extends SceneTree
# Pose and water regression. Optional capture exports mesh buffers once, then transforms.
var game
var scene
var file
var entries=[]
func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.test=true
 game.set_process(false)
 call_deferred("run")

func vector(v):
 file.store_float(v.x)
 file.store_float(v.y)
 file.store_float(v.z)

func matrix(t):
 for v in [t.basis.x,t.basis.y,t.basis.z,t.origin]:vector(v)

func put(mesh,slot,kind,dye,obj):
 var data=mesh.surface_get_arrays(slot)
 file.store_32(kind)
 vector(Vector3(dye.r,dye.g,dye.b))
 file.store_32(data[0].size())
 file.store_buffer(data[0].to_byte_array())
 file.store_buffer(data[1].to_byte_array())
 file.store_32(data[12].size())
 file.store_buffer(data[12].to_byte_array())
 entries.append(obj)

func capture_setup():
 file=FileAccess.open("/tmp/dccag17.motion",FileAccess.WRITE)
 for node in scene.capital.find_children("*","MeshInstance3D",true,false):
  if node.name not in ["Promenades","Homes6","Homes10","Ward0"]:continue
  for i in node.mesh.get_surface_count():
   var mat=node.get_active_material(i)
   if not mat is ShaderMaterial:continue
   put(node.mesh,i,10 if mat.get_shader_parameter("fire").r<.2 else 11,mat.get_shader_parameter("dye"),node)
 for i in 3:
  var actor=scene.actors[i]
  for node in actor.solids:
   if not node.is_visible_in_tree():continue
   for k in node.mesh.get_surface_count():
    var mat=node.get_active_material(k)
    var mode=mat.get_shader_parameter("motion_kind")
    put(node.mesh,k,0 if not mode else mode,mat.get_shader_parameter("dye"),[node,i])
 for pool in [scene.springs.get_child(0),scene.springs.get_child(1)]:
  put(pool.mesh,0,12,Color.WHITE,pool)
 for mm in [scene.springs.jets,scene.springs.rings]:put(mm.mesh,0,13,Color.WHITE,mm)
 file.store_32(99)

func capture_frame():
 file.store_float(scene.hour)
 file.store_float(scene.springs.elapsed)
 vector(-scene.sun.global_basis.z)
 vector(Vector3(scene.sun.light_color.r,scene.sun.light_color.g,scene.sun.light_color.b)*scene.sun.light_energy)
 for entry in entries:
  if entry is MultiMesh:
   file.store_32(entry.instance_count)
   for i in entry.instance_count:
    var tr=scene.springs.poses[entry][i]
    tr.origin+=Vector3(26.5,0,6.33)
    matrix(tr)
    file.store_float(scene.springs.opacity[entry][i])
  elif entry is Array:
   matrix(entry[0].global_transform)
   var m=scene.actors[entry[1]].fabric[0].get_shader_parameter("motion")
   for k in 4:file.store_float(m[k])
  else:matrix(entry.global_transform)

func run():
 scene=game.district
 game.start=false
 game.menu=false
 game.s.town=true
 game.s.visit=false
 scene.update_world(0.)
 assert(scene.scene_id=="town" and scene.springs.visible)
 scene.hour=12.
 scene.update_world(0.)
 assert(not scene.lamps[0].visible)
 var top=scene.sun.light_energy
 var pt=scene.springs.poses[scene.springs.jets][1]
 scene.update_world(360.)
 assert(is_zero_approx(scene.hour) and scene.sun.light_energy<top and scene.lamps[0].visible)
 scene.update_world(.033)
 assert(pt!=scene.springs.poses[scene.springs.jets][1])
 var frozen=scene.springs.poses[scene.springs.jets][1]
 scene.update_world(0.)
 assert(frozen==scene.springs.poses[scene.springs.jets][1])
 print("Day, night, fountain and pause PASS")
 var a=scene.actors[0]
 for weapon in ["blade","thrust","dagger","knives","claw","axe","hammer","mace","spell","song","book","bow","fist","shield"]:
  scene.dress(a,"dragonkin",1,"rogue",weapon,[0,0,0,0],0)
  for n in 16:
   scene.place(a,Vector2(350,430),n*PI/8,sin(n*PI/16))
   assert(a.main.global_transform.is_equal_approx(a.wristL.global_transform))
   assert(a.off.global_transform.is_equal_approx(a.wristR.global_transform))
 print("14 grips x 16 poses PASS")
 for race in scene.RACES:
  for job in scene.COMPANY:
   for variant in range(1,5):
    var set_data=scene.Wardrobe.sample(job,variant,variant-1,variant)
    scene.dress(a,race,0,job,set_data.skin,set_data.kit,0,[1,5,3],set_data.parts)
    for n in 16:
     scene.place(a,Vector2(350,430),n*PI/8,sin(n*PI/16))
     assert(a.main.global_transform.is_equal_approx(a.wristL.global_transform))
     if a.off.visible:assert(a.off.global_transform.is_equal_approx(a.wristR.global_transform))
     assert(a.plateL.get_parent()==a.SleeveL and a.shinL.get_parent()==a.KneeL)
 print("Class arsenal PASS · 7 races x 40 weapons x 16 poses")
 if "--record" in OS.get_cmdline_user_args():
  game.s.party[2].race="dragonkin"
  for i in 3:
   scene.actors[i].placed=false
   scene.actors[i].root.rotation.y=PI/2
  scene.springs.elapsed=0.
  for frame in 144:
   game.t=frame/24.
   var x=24.+game.t*1.28
   game.s.tx=x
   game.s.ty=9.12
   game.trail=[Vector2(x,9.12),Vector2(x-1.6,9.12),Vector2(x-3.2,9.12)]
   scene.hour=fposmod(12.+game.t*2.35,24.)
   scene.update_world(1./24.)
   if frame==0:capture_setup()
   capture_frame()
  file.close()
  print("Recorded 144 frames")
 quit()
