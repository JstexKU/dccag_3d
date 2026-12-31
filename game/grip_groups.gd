extends "res://halls_review.gd"

func capture(label):
 await RenderingServer.frame_post_draw
 var path=OS.get_environment("SHOTS")
 DirAccess.make_dir_recursive_absolute(path)
 assert(root.get_texture().get_image().save_jpg(path.path_join("group-"+label+".jpg"),.97)==OK)

func run():
 game.menu=false
 game.visible=false
 var scene=game.district
 game.step("new42")
 game.command("city")
 for n in [0,3]:
  game.command("walk"+str(n))
  for j in 160:
   if game.s.visit:break
   game.step("tick")
  assert(game.s.visit and game.s.phase==n)
  scene.hour=19. if n==3 else 14.
  game.t=3.285
  for j in 40:scene.update_world(.1)
  await capture("tavern" if n==3 else "market")
  game.command("back")
 game.step("new42")
 game.command("go")
 for tick in 300:
  if game.s.combat:break
  game.step("tick")
 assert(game.s.combat)
 game.action={}
 scene.update_world(0.)
 game.action={"a":{"hero":true,"id":0,"style":scene.actors[0].weapon},"lineup":game.s.enemies,"at":0.,"duration":1.,"src":game.hero_pos(0),"targets":[game.foe_pos(0)],"before":game.s.party,"wounds":{}}
 for frame in [18,33,48,64,78]:
  game.t=frame*.01
  scene.update_world(.01)
  await capture("attack-"+str(frame))
 game.action={}
 print("GROUP PASS")
 quit()
