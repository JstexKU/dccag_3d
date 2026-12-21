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
 f=FileAccess.open("/tmp/dccag23.bin",FileAccess.WRITE)
 for i in 7:
  var a=scene.actors[mini(i,4)]
  if i==5:scene.dress(a,"dragonkin",1,"mage","spell",[0,0,0,0],4)
  if i==6:scene.dress(a,"dwarf",0,"warrior","axe",[0,0,0,0],4)
  a.root.position=Vector3.ZERO
  a.root.rotation=Vector3.ZERO
  a.root.scale=Vector3(a.width,1.,1.)
  emit_meshes(a.root,2.94)
 for i in 38:
  scene.creature(0,{"type":game.SPECIES[i],"aspect":"","style":game.STYLES[i]},Vector3.ZERO,0.,1.)
  var body=scene.beasts[0]
  if OS.get_environment("DCCAG_STUDY")=="strike":
   body.animate(.38,.47,game.STYLES[i],0.,0.)
  elif OS.get_environment("DCCAG_STUDY")=="wind":
   body.animate(.8,.19,game.STYLES[i],0.,0.)
  elif OS.get_environment("DCCAG_STUDY")=="run":
   body.animate(.84,0.,game.STYLES[i],0.,0.)
   body.travel(.14,1.,true)
  emit_meshes(body,4.68 if i==32 else (3.85 if i in [6,9,18,30,31,36] else (3.72 if i in [21,27] else 3.25 if i in [0,5,8,17,33] else 2.94)))
 for k in 6:
  var a=scene.actors[2]
  var role=["civil","civil","civil","warrior","mage","rogue"][k]
  scene.dress(a,"beastman" if k==0 else "dragonkin",int(k==2 or k==4),role,["","","","axe","spell","knives"][k],[0,-1 if k<3 else 0,0,0],2)
  a.root.position=Vector3.ZERO
  a.root.rotation=Vector3.ZERO
  a.root.scale=Vector3.ONE
  emit_meshes(a.root,2.95)
 for group in 4:
  for i in 7:
   var a=scene.actors[2]
   var j=[0,5,8,2,7,3,5][i]
   var role=scene.COMPANY[j] if group<3 else "mage"
   scene.dress(a,scene.RACES[i],group%2,role,scene.LOADOUT[j] if group<3 else "spell",[0,-1 if group<2 else 0,0,0],2)
   a.root.position=Vector3.ZERO
   a.root.rotation=Vector3.ZERO
   a.root.scale=Vector3(a.width,1.,1.)
   for side in ["L","R"]:
    a["Sleeve"+side].rotation.x=-.19
    a["Elbow"+side].rotation.x=-.36
    a["wrist"+side].rotation.x=1.21
   emit_meshes(a.root,3.09)
 # Repeat the same dwarf sculpt to compare tonal ramps in identical lighting.
 for n in 10:
  var a=scene.actors[2]
  var race=["dwarf","dwarf","dwarf","dwarf","dwarf","beastman","beastman","elf","dragonkin","olongr"][n]
  var picks=[[2,3,0],[4,6,3],[0,1,2],[3,0,1],[1,5,7],[0,1,1],[4,3,2],[3,7,5],[3,0,3],[4,3,6]][n]
  scene.dress(a,race,int(n in [3,4,6,7]),"warrior","axe",[0,-1,0,0],2,picks)
  a.root.scale=Vector3(a.width,1.,1.)
  emit_meshes(a.root,3.09)
 for job in scene.COMPANY:
  for n in range(1,5):
   var a=scene.actors[2]
   var option=scene.Wardrobe.sample(job,n,n-1,[0,1,3,4][n-1],n)
   scene.dress(a,"human",1,job,option.skin,option.kit,2,[1,5,1],option.parts)
   a.root.scale=Vector3.ONE
   scene.Wardrobe.pose(a.root,a.weapon)
   emit_meshes(a.root,3.28)
 # Separate local-space weapon studies in class and variant order.
 var display=Node3D.new()
 root.add_child(display)
 var piece=MeshInstance3D.new()
 display.add_child(piece)
 for job in scene.COMPANY:
  for n in range(1,5):
   var a=scene.actors[2]
   var option=scene.Wardrobe.sample(job,n,n-1,[0,1,3,4][n-1],n)
   scene.dress(a,"human",1,job,option.skin,option.kit,2,[1,5,1],option.parts)
   piece.mesh=a.main.mesh
   for slot in piece.mesh.get_surface_count():
    piece.set_surface_override_material(slot,a.main.get_active_material(slot))
   var bounds=piece.mesh.get_aabb()
   piece.rotation.y=1.48 if job in ["ranger","monk"] else 0.
   piece.position=Vector3(0,1.04,0)-piece.basis*bounds.get_center()
   emit_meshes(display,bounds.size[bounds.size.max_axis_index()]*1.23)
 # Keep the silhouette and camera fixed while switching materials.
 for job in ["warrior","ranger","mage","monk"]:
  for m in 4:
   var a=scene.actors[2]
   var option=scene.Wardrobe.sample(job,4,m,0,1)
   scene.dress(a,"human",1,job,option.skin,option.kit,2,[1,5,1],option.parts)
   scene.Wardrobe.pose(a.root,a.weapon)
   emit_meshes(a.root,2.95)
 for j in 17:
  for m in 4:
   var a=scene.actors[2]
   var job=scene.COMPANY[j] if j<10 else ["mage","bard","cleric","ranger","monk","warrior","tank"][j-10]
   var race=scene.RACES[[2,1,0,0,3,6,0,4,5,0][j] if j<10 else j-10]
   var form=m+1 if j<10 else [1,3,2,1,4,4,3][j-10]
   var d=scene.Wardrobe.sample(job,form,m,0)
   if j>=10:d.parts[1].trim=m+1
   scene.dress(a,race,j%2,job,d.skin,d.kit,2,[1,5,1],d.parts)
   a.root.scale=Vector3.ONE
   scene.Wardrobe.pose(a.root,a.weapon)
   a.Head.rotation=Vector3.ZERO
   a.Hat.rotation=Vector3.ZERO
   emit_meshes(a.root,3.)
 display.queue_free()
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
   var buf=PackedFloat32Array([c.r,c.g,c.b,mat.get_shader_parameter("metal"),mat.get_shader_parameter("shine"),mat.get_shader_parameter("finish")])
   if OS.has_environment("DCCAG_HOODS"):
    var q=mat.get_shader_parameter("features") if mat.get_shader_parameter("under_hood") else Vector4.ZERO
    buf.append_array(PackedFloat32Array([q.x,q.y,q.z,q.w]))
   for v in [tr.basis.x,tr.basis.y,tr.basis.z,tr.origin]:
    buf.append_array(PackedFloat32Array([v.x,v.y,v.z]))
   f.store_32(data[0].size())
   f.store_buffer(buf.to_byte_array())
   f.store_buffer(data[0].to_byte_array())
   f.store_buffer(data[1].to_byte_array())
   f.store_32(data[12].size())
   f.store_buffer(data[12].to_byte_array())
 f.store_32(0)
