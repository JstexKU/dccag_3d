extends "res://halls_review.gd"

# Render presentation copies only. Never send simulated ranks to the core.
func run():
 game.menu=false
 game.process_mode=Node.PROCESS_MODE_DISABLED
 game.step("new42")
 game.command("city")
 var scene=game.district
 for n in [2,3,5,6,1,0,4,7,8]:
  game.command("walk"+str(n))
  for j in 160:
   if game.s.visit:break
   game.step("tick")
  assert(game.s.visit and game.s.phase==n)
  var original=game.s.hallRanks
  scene.hour=15.
  game.t=3.
  scene.update_world(0.)
  game.t=4.
  var direct=n in [2,3,5,6]
  for rank in ([0,3,12] if direct else [0,12]):
   game.s.hallRanks=[0,0,rank,rank,0,rank,rank,0,0]
   scene.update_world(0.)
   assert(scene.rooms.art.levels==game.s.hallRanks)
   if direct and rank==12:
    game.update_portraits()
    await shot("party",n)
   game.visible=false
   for actor in scene.actors:actor.root.visible=false
   scene.ring.visible=false
   scene.camera.size=13.8
   await shot(str(rank),n)
   game.visible=true
  game.s.hallRanks=original
  game.command("back")
  scene.rooms.clear()
 quit()
