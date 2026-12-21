extends SceneTree
var game
var f
func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.test=true
 game.set_process(false)
 call_deferred("run")

func run():
 game.demo_key(KEY_ENTER)
 assert(game.edit_mode)
 var s=game.district
 var a=s.actors[0]
 game.looks[game.slot]=[1,2,3]
 for code in [KEY_J,KEY_N,KEY_F]:
  game.demo_key(code)
 assert(game.looks[game.slot]==[1,2,3,1,1,1])
 for i in 3:
  var e=InputEventMouseButton.new()
  e.button_index=1
  e.pressed=true
  e.position=game.trait_rect(i).get_center()
  game._input(e)
 assert(game.looks[game.slot]==[1,2,3,2,2,2])
 s.update_world(0.)
 game.update_portraits()
 var portrait=game.faces[game.slot].view.get_child(1)
 assert(portrait.get_active_material(0).get_shader_parameter("features").y==2)
 if OS.has_environment("DCCAG_FACES"):f=FileAccess.open(OS.get_environment("DCCAG_FACES"),FileAccess.WRITE)
 var count=0
 var neighbor=s.actors[1].Head.get_active_material(0)
 for race in s.RACES:
  for sex in 2:
   for style in 4:
    var picks=[2,4,0,style,style,style]
    for hat in [-1,0]:
     var d=s.Wardrobe.sample("paladin",1,1,0)
     d.kit[1]=hat
     s.dress(a,race,sex,"paladin",d.skin,d.kit,0,picks,d.parts)
     var painted=false
     for i in a.Head.mesh.get_surface_count():
      var shader=a.Head.get_active_material(i)
      var choice=shader.get_shader_parameter("features")
      if style==0:
       assert(choice==null or choice==Vector4.ZERO)
      else:
       assert(choice.y==style and absf(choice.z)==style)
       if choice.w>0:painted=true
       if shader.get_shader_parameter("metal")<0:assert(choice.w==0.)
     if style>0:assert(painted,race+str(sex))
     if f and hat<0:emit_head(a.Head)
     count+=1
 assert(s.actors[1].Head.get_active_material(0)==neighbor)
 if f:f.close()
 print("Identity PASS ",count," heads, controls, portrait, isolation")
 quit()

func emit_head(obj):
 f.store_float(1.48)
 for i in obj.mesh.get_surface_count():
  var mat=obj.get_active_material(i)
  var data=obj.mesh.surface_get_arrays(i)
  var tr=Transform3D.IDENTITY
  var c=mat.get_shader_parameter("dye")
  var q=mat.get_shader_parameter("features")
  if q==null:q=Vector4.ZERO
  var buf=PackedFloat32Array([c.r,c.g,c.b,mat.get_shader_parameter("metal"),mat.get_shader_parameter("shine"),mat.get_shader_parameter("finish"),q.x,q.y,q.z,q.w])
  for v in [tr.basis.x,tr.basis.y,tr.basis.z,tr.origin]:
   buf.append_array(PackedFloat32Array([v.x,v.y,v.z]))
  f.store_32(data[0].size())
  f.store_buffer(buf.to_byte_array())
  f.store_buffer(data[0].to_byte_array())
  f.store_buffer(data[1].to_byte_array())
  f.store_32(data[12].size())
  f.store_buffer(data[12].to_byte_array())
 f.store_32(0)
