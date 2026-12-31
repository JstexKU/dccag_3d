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
 game.command("city")
 var scene=game.district
 var street=scene.streetlights
 assert(street.fixtures.size()==108)
 var finishes={}
 for mat in scene.city_paints:
  assert(mat.get_shader_parameter("exterior"))
  finishes[mat.get_shader_parameter("surface_kind")]=true
 for kind in [1,2,5,7,8]:assert(finishes.has(kind))
 # Dawn has a paler sun than dusk at equal elevation. Neither setting
 # should depend on which time of day the player visited previously.
 scene.hour=7.
 scene.update_world(0.)
 var dawn=scene.sun.light_color
 var altitude=scene.sun.rotation.x
 scene.hour=17.
 scene.update_world(0.)
 assert(is_equal_approx(altitude,scene.sun.rotation.x))
 assert(dawn.b>scene.sun.light_color.b)
 var occupied={}
 var windows=0
 for mat in scene.lit_windows:
  if mat.get_shader_parameter("surface_kind")==7:windows+=1
 assert(windows>0)
 for post in street.fixtures:
  assert(not occupied.has(post.point))
  occupied[post.point]=true
  assert(post.node.position+street.CENTER==post.point)
 for h in [0.,5.,6.,7.,12.,17.,18.,19.,23.]:
  scene.hour=h
  scene.update_world(0.)
  var on=h<6. or h>=19.
  var off=h>=7. and h<=17.
  if on:assert(is_equal_approx(street.power,1.))
  elif off:assert(is_zero_approx(street.power))
  else:assert(street.power>0. and street.power<1.)
  if h==18.:
   assert(street.district_power[2]>street.district_power[0] and street.district_power[0]>street.district_power[1])
  for idx in street.groups.size():
   var group=street.groups[idx]
   assert(is_equal_approx(group.glass.emission_energy_multiplier,street.district_power[idx]*2.15))
   if on or off:assert(is_equal_approx(street.district_power[idx],street.power))
  for post in street.fixtures:
   assert(post.node.get_child(2).visible==not off)
   assert(post.node.get_child(3).visible==not off)
  for lamp in scene.lamps:
   if lamp.visible:assert(not off and occupied.has(lamp.position))
  for mat in scene.lit_windows:assert(is_equal_approx(mat.get_shader_parameter("night"),street.power))
  print(h,"h  power ",street.power)
 scene.hour=8.
 for h in [12.,18.1,23.,5.9]:
  game.demo_key(KEY_N)
  scene.update_world(0.)
  assert(is_equal_approx(scene.hour,h))
 scene.hour=23.
 for post in street.fixtures:
  scene.focus=Vector2(post.point.x,post.point.z)
  street.update_lights(scene,.01,-1.)
  assert(scene.lamps[0].position==post.point and scene.lamps[0].light_energy>0.)
 scene.overview=true
 scene.update_world(0.)
 assert(not scene.map_casters.is_empty() and street.map_lamps.visible)
 game.command("walk3")
 for i in 120:
  if game.s.visit:break
  game.step("tick")
 scene.update_world(0.)
 assert(scene.scene_id=="hall3" and not street.visible)
 assert(scene.map_casters.is_empty())
 scene.overview=false
 game.command("back")
 scene.update_world(0.)
 assert(street.visible and street.power==1.)
 print("NIGHT PASS 108 lamps, windows, N, interiors")
 quit()
