extends "res://halls_review.gd"

func run():
 game.menu=false
 game.process_mode=Node.PROCESS_MODE_DISABLED
 game.step("new42")
 game.command("city")
 var scene=game.district
 for n in [0,3]:
  game.command("walk"+str(n))
  for j in 160:
   if game.s.visit:break
   game.step("tick")
  assert(game.s.visit and game.s.phase==n)
  scene.hour=14. if n==0 else 19.
  scene.update_world(0.)
  var props=scene.rooms.service.props
  var carrier=2 if n==0 else 4
  var old=weakref(props[carrier])
  var gear=game.s.party.duplicate(true)
  for i in 33:
   game.t=i*.31
   scene.update_world(.016)
   for hand in ["L","R"]:
    var grip=Vector3(-.32 if hand=="L" else .32,-.027 if n==0 else -.068,0)
    var wrist=scene.actors[6+carrier]["wrist"+hand].global_position
    assert(wrist.distance_to(props[carrier].to_global(grip))<.035)
   for j in range(-1,carrier):
    var prop=props[j]
    assert(prop.global_basis.get_scale().is_equal_approx(Vector3.ONE))
    assert(prop.global_position.y>1.04)
  for j in range(-1 if n==0 else 0,carrier):
   var period=5.8+j*.66 if n==0 else 7.3+.49*j
   var offset=.24*j if n==0 else .31*j
   game.t=fposmod(.45-offset,1.)*period
   scene.update_world(0.)
   var held=props[j].global_position
   var a=scene.actors[6+j]
   if n==3 and j%2==0:
    # Test the outside arc of the handle, independently of the mug centre.
    var anchor=props[j].to_global(Vector3(.134+.172*.455,0,0))
    assert(anchor.distance_to(a.wristR.global_position)<.001)
   else:assert(held.distance_to(a.wristR.global_position)<.18)
   scene.update_world(0.)
   assert(props[j].global_position.is_equal_approx(held))
   game.t=fposmod(.97-offset,1.)*period
   scene.update_world(0.)
   assert(props[j].global_position.distance_to(held)>.09)
  assert(gear==game.s.party)
  scene.hour=5.
  # The evening troupe keeps the hall occupied until it walks offstage.
  if n==3:scene.update_world(6./scene.daily.PACE)
  scene.update_world(0.)
  assert(not props[carrier].is_visible_in_tree())
  scene.meet(5)
  scene.update_world(2.)
  assert(game.trading)
  game.command("back")
  scene.update_world(0.)
  assert(old.get_ref()==null and props.is_empty())
  print("SERVICE PASS ",NAMES[n])
 quit()
