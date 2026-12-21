extends SceneTree
var game
func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.test=true
 game.set_process(false)
 call_deferred("run")

func run():
 game.menu=false
 var scene=game.district
 var grid=[]
 for z in range(-7,8):
  var row=""
  for x in range(-12,13):
   row+="#" if z==-2 or (z==-1 and x in [-2,3]) or (z==1 and x in [-2,-3,3]) else ("$" if x==-1 and z==0 else ".")
  grid.append(row)
 for b in [6,8,3,5]:
  scene.build(b,"map",grid,Vector2.ZERO)
  scene.vault.pulse(scene,1.)
  var file=FileAccess.open("/tmp/vault%d.bin"%b,FileAccess.WRITE)
  for obj in scene.pool:
   if not obj.visible or abs(obj.position.x)>9 or obj.position.z>6:continue
   for i in obj.mesh.get_surface_count():
    var a=obj.mesh.surface_get_arrays(i)
    var mat=obj.get_active_material(i)
    var tr=obj.transform
    var c=Color.WHITE
    var glow=0.
    var tex=""
    if mat is StandardMaterial3D:
     c=mat.albedo_color
     if mat.emission_enabled:glow=mat.emission_energy_multiplier
     if mat.albedo_texture:
      tex="/tmp/vtex"+str(mat.get_instance_id())+".png"
      if not FileAccess.file_exists(tex):mat.albedo_texture.get_image().save_png(tex)
    else:c=mat.get_shader_parameter("dye")
    file.store_line(JSON.stringify([a[0].size(),a[12].size() if a[12]!=null else 0,c.r,c.g,c.b,glow,tex]))
    var vertices=tr*a[0]
    file.store_buffer(vertices.to_byte_array())
    if tex:file.store_buffer(a[4].to_byte_array())
    if a[12]!=null:file.store_buffer(a[12].to_byte_array())
  file.close()
  var lamps=[]
  for i in scene.light_count:
   var p=scene.lamps[i].position
   var c=scene.lamps[i].light_color
   lamps.append([p.x,-p.z,p.y,c.r,c.g,c.b])
  FileAccess.open("/tmp/vault%d.json"%b,FileAccess.WRITE).store_string(JSON.stringify(lamps))
 quit()
