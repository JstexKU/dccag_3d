extends SceneTree
var game
var scene
var f
func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.test=true
 scene=game.district
 call_deferred("run")
func run():
 scene=game.district
 game.menu=false
 scene.update_world(0.)
 f=FileAccess.open("/tmp/halls24.bin",FileAccess.WRITE)
 game.set_process(false)
 game.command("city")
 for n in 9:
  game.command("walk"+str(n))
  for j in 110:
   if game.s.visit:break
   game.step("tick")
  assert(game.s.visit and game.s.phase==n)
  scene.update_world(.01)
  game.t+=1.46
  scene.update_world(1.46)
  scene.update_world(.01)
  emit_meshes(scene,scene.camera.size)
  game.command("back")
  scene.update_world(.01)
 f.close()
 quit()
func emit_meshes(node,size):
 f.store_float(size)
 for obj in node.find_children("*","MeshInstance3D",true,false):
  if not obj.is_visible_in_tree() or not obj.mesh:continue
  for i in obj.mesh.get_surface_count():
   var mat=obj.get_active_material(i)
   if not mat is ShaderMaterial:continue
   var data=obj.mesh.surface_get_arrays(i)
   var tr=obj.global_transform
   var c=mat.get_shader_parameter("dye")
   if mat.shader==preload("res://pigment.gdshader"):
    var fire=mat.get_shader_parameter("fire")
    c=c.lerp(Color.WHITE,.08 if fire.r>0 else 0.)
    var buf=PackedFloat32Array([c.r,c.g,c.b,-9.,fire.r+fire.g+fire.b,mat.get_shader_parameter("surface_kind")])
    for v in [tr.basis.x,tr.basis.y,tr.basis.z,tr.origin]:
     buf.append_array(PackedFloat32Array([v.x,v.y,v.z]))
    f.store_32(data[0].size())
    f.store_buffer(buf.to_byte_array())
    f.store_buffer(data[0].to_byte_array())
    f.store_buffer(data[1].to_byte_array())
    f.store_32(data[12].size())
    f.store_buffer(data[12].to_byte_array())
    continue
   if mat.shader!=preload("res://enamel.gdshader"):continue
   var buf=PackedFloat32Array([c.r,c.g,c.b,mat.get_shader_parameter("metal"),mat.get_shader_parameter("shine"),mat.get_shader_parameter("finish")])
   for v in [tr.basis.x,tr.basis.y,tr.basis.z,tr.origin]:
    buf.append_array(PackedFloat32Array([v.x,v.y,v.z]))
   f.store_32(data[0].size())
   f.store_buffer(buf.to_byte_array())
   f.store_buffer(data[0].to_byte_array())
   f.store_buffer(data[1].to_byte_array())
   f.store_32(data[12].size())
   f.store_buffer(data[12].to_byte_array())
 f.store_32(0)
