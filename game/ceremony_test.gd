extends "res://halls_review.gd"

func run():
 game.menu=false
 game.process_mode=Node.PROCESS_MODE_DISABLED
 game.step("new42")
 game.command("city")
 var scene=game.district
 var rooms=scene.rooms
 for n in [2,4,8]:
  game.command("walk"+str(n))
  for j in 160:
   if game.s.visit:break
   game.step("tick")
  assert(game.s.visit and game.s.phase==n)
  scene.hour=14.
  for i in 16:
   game.t=5.+i*.25
   scene.update_world(.01)
   var props=rooms.service.props
   var host=scene.actors[5]
   if n==2 or n==4:
    var span=.218+.17*.455 if n==2 else .334
    for side in [-1,1]:
     var target=props[-1].global_position+Vector3(side*span,.044 if n==2 else 0.,0.)
     var wrist=host.wristL if side<0 else host.wristR
     assert(target.distance_to(wrist.global_position)<.03)
   if n==4:
    var tip=props[0].to_global(Vector3.DOWN*.676)
    assert(absf(tip.y-1.08)<.035 and tip.x>=-4.81 and tip.x<=-4.54,str(tip))
   if n==8:
    for j in 2:
     var wrist=scene.actors[6+j].wristL if j==0 else scene.actors[6+j].wristR
     var local=props[j].to_local(wrist.global_position)
     assert(Vector2(local.x,local.z).length()<.032)
    assert(props[-1].global_position.y>=1.339)
  var old=weakref(rooms.service.props[-1])
  scene.meet(5)
  scene.update_world(2.)
  assert(game.trading)
  if n==2:
   game.step("order:9999")
   assert(rooms.rite_at<0.)
   # Feed presentation-only snapshots to the observer, without modifying campaign data.
   for kind in ["heal","cleanse","stabilize"]:
    var view=game.s.duplicate(true)
    if kind=="heal":view.party[0].hp+=1
    else:view.hallEvent=kind
    rooms.observe(scene,game.s,view,"enter")
    game.t+=.42
    scene.update_world(0.)
    assert(rooms.service.props[-1].global_position.y>1.60)
    var effect=rooms.fire.sprites.filter(func(e):return e[1]=="ritual")[0]
    assert(effect[5].visible and effect[0].get_shader_parameter("mode")==6+["heal","cleanse","stabilize"].find(kind))
    game.t+=1.2
    scene.update_world(0.)
    assert(not effect[5].visible)
   game.command("back")
  else:
   if n==8:assert(rooms.gate_ready(game))
   game.command("enter")
   if n==4 and game.s.visit:game.command("enter")
   assert(rooms.farewell==("contract" if n==4 else "departure"))
   game.t+=.18
   scene.update_world(.18)
   assert(scene.hall.visible)
   if n==4:assert(rooms.service.props[-1].global_position.z> -1.96)
  game.t+=.35
  scene.update_world(.35)
  assert(old.get_ref()==null and rooms.service.props.is_empty())
  print("CEREMONY PASS ",NAMES[n])
 quit()
