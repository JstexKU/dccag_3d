extends "res://halls_review.gd"
const Halls=preload("res://halls.gd")

func run():
 game.menu=false
 game.process_mode=Node.PROCESS_MODE_DISABLED
 game.step("new42")
 game.command("city")
 var scene=game.district
 for n in [5,7,6,1]:
  game.command("walk"+str(n))
  for j in 160:
   if game.s.visit:break
   game.step("tick")
  assert(game.s.visit and game.s.phase==n)
  var start=game.t
  for i in 25:
   game.t=i/12.
   scene.update_world(0.)
   var tool=scene.rooms.tool
   assert(tool.global_position.distance_to(scene.actors[5].wristR.global_position)<.001)
   assert(tool.global_basis.get_scale().is_equal_approx(Vector3.ONE))
   match n:
    5:
     var face=tool.to_global(Vector3(0,.48,.2))
     if i==0:assert(face.distance_to(Halls.STRIKE)<.005)
     if i==11:assert(face.y>Halls.STRIKE.y+.75)
     assert(face.y>=Halls.STRIKE.y-.005)
    7:
     var delta=tool.to_global(Vector3.DOWN*.36)-Halls.MORTAR
     assert(delta.length()<.13 and delta.y>0)
    6:
     var delta=tool.to_global(Vector3.DOWN*.36)-Halls.SEAM
     assert(absf(delta.z)<.01 and delta.y>=-.005 and delta.y<.12)
    1:
     var delta=tool.to_global(Vector3.DOWN*.39)-Halls.INK_POINT
     assert(absf(delta.x)<.17 and delta.y>=-.005 and delta.y<.10)
  var ref=weakref(scene.rooms.tool)
  game.command("back")
  scene.rooms.clear()
  assert(ref.get_ref()==null)
  game.t=start+3.
  print("CONTACT PASS ",NAMES[n])
 quit()
