extends SceneTree

var game
func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 call_deferred("run")

func run():
 game.set_process(false)
 assert(not game.persistent and not game.menu and not game.start)
 assert(game.s.town and game.s.manual and not game.s.visit)
 game.district.update_world(0.)
 var city=game.district
 var fx=city.exterior
 assert(fx.boats.size()==3 and fx.signs.size()==5 and fx.flags.size()>=5)
 assert(fx.sources.size()>10 and fx.effects.size()>10)
 var water=city.capital.find_child("Watercourse",true,false)
 assert(water!=null and water.mesh.surface_get_material(0)==fx.water)
 var bounds=water.get_aabb()
 assert(bounds.position.x < -40 and bounds.end.x>130)
 var springs=city.springs
 var layers=[springs.jets,springs.spout,springs.bubbler,springs.rings]
 var initial=[]
 for layer in layers:initial.append(springs.poses[layer][1])
 var boat=fx.boats[0][0]
 var signpost=fx.signs[0]
 var home=boat.transform
 var angle=signpost.rotation.x
 city.update_world(.25)
 assert(not boat.transform.is_equal_approx(home) and signpost.rotation.x!=angle)
 for i in layers.size():
  assert(initial[i]!=springs.poses[layers[i]][1])
  initial[i]=springs.poses[layers[i]][1]
 var at_pause=boat.transform
 city.update_world(0.)
 assert(boat.transform.is_equal_approx(at_pause))
 for i in layers.size():assert(initial[i]==springs.poses[layers[i]][1])
 print("River PASS · off-screen reach, fountain streams, ripples and pause")
 var morning=city.hour
 city.hour=10.36
 city.update_world(0.)
 assert(city.actors[52].activity=="Разгрузка")
 assert(fx.hoist.DockLoad.position.y>1.)
 city.hour=11.
 city.update_world(0.)
 assert(city.actors[51].activity=="Рыбалка")
 assert(city.actors[51].root.position.y>.32)
 city.hour=12.5
 city.update_world(0.)
 assert(city.actors[45].activity=="Отдых")
 city.hour=morning
 print("Waterfront PASS · boats, pause, signs, cargo, fisherman and seats")
 game.demo_key(KEY_F)
 assert(game.district.overview)
 city.update_world(0.)
 var lights=city.streetlights
 assert(lights.map_lamps.visible and lights.map_lamps.get_child_count()==6)
 var copies=0
 for batch in lights.map_lamps.get_children():copies+=batch.multimesh.instance_count
 assert(copies==lights.fixtures.size()*2)
 for post in lights.fixtures:assert(not post.node.get_child(0).visible)
 assert(not city.map_casters.is_empty())
 var example=city.map_casters[0]
 assert(example.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
 game.demo_key(KEY_F)
 city.update_world(0.)
 assert(not lights.map_lamps.visible and city.map_casters.is_empty())
 assert(example.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
 for post in lights.fixtures:assert(post.node.get_child(0).visible and post.node.get_child(1).visible)
 print("Map PASS · lamp batches, close fixtures and restored shadows")
 game.demo_key(KEY_J)
 for j in 100:
  if game.s.goal<0:break
  game.step("tick")
  game.town_offset=Vector2.ZERO
 assert(game.s.tx==45 and game.s.ty==54 and game.s.goal<0)
 assert(game.ambience=="river")
 assert(game.previous_clip.has("stone"))
 print("City walk PASS · isolated manual start, overview and quay")
 for n in 9:
  game.demo_key(KEY_1+n)
  for j in 160:
   if game.s.visit:break
   game.step("tick")
   game.town_offset=Vector2.ZERO
  assert(game.s.visit and game.s.phase==n,str(n))
  game.district.update_world(0.)
  game.command("back")
  game.district.update_world(0.)
  assert(game.s.town and not game.s.visit)
  if n==1:await north_watch(city)
 print("City walk PASS · nine entrances and exits")
 quit()

func north_watch(city):
 # Leave the magistrate and approach the north guard along real streets.
 for goal in [Vector2(38,12),Vector2(38,2),Vector2(45,2)]:
  for j in 18:
   var delta=goal-game.street(game.s)
   if delta==Vector2.ZERO:break
   game.town_offset=Vector2.ZERO
   if delta.y!=0:game.command("up" if delta.y<0 else "down")
   else:game.command("left" if delta.x<0 else "right")
  assert(game.street(game.s)==goal,str([goal,game.street(game.s)]))
 game.town_offset=Vector2.ZERO
 city.warm=false
 for hour in [23.,12.]:
  city.hour=hour
  city.update_world(0.)
  for i in range(city.daily.WATCH,city.daily.TRAVELLER):
   var a=city.actors[i]
   assert(a.root.visible and a.main.visible and a.activity=="Караул")
  assert(city.actors[city.daily.TRAVELLER].root.visible==(hour==12.))
 var watch=city.actors[city.daily.WATCH+1]
 var click=InputEventMouseButton.new()
 click.button_index=MOUSE_BUTTON_LEFT
 click.pressed=true
 click.position=city.camera.unproject_position(watch.root.position+Vector3.UP*.85)
 game._input(click)
 assert(game.greeter==city.daily.WATCH+1 and game.chat.contains("подземелье"))
 assert(game.previous_clip.has("rustle"))
 game.demo_key(KEY_UP)
 assert(game.street(game.s)==Vector2(45,2) and game.s.town and not game.s.visit)
 assert(game.greeter==city.daily.WATCH and game.chat.contains("незаконченные дела в подземелье"))
 if OS.has_environment("NORTH_SHOT"):
  city.update_world(0.)
  game.queue_redraw()
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(OS.get_environment("NORTH_SHOT"))
 print("Watch PASS · guard reply, day and night, party stays in town")
