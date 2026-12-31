extends "res://halls_review.gd"

func run():
 game.process_mode=Node.PROCESS_MODE_DISABLED
 game.menu=false
 game.step("new42")
 game.command("city")
 var scene=game.district
 for n in 9:
  game.command("walk"+str(n))
  for j in 160:
   if game.s.visit:break
   game.step("tick")
  if not game.s.visit or game.s.phase!=n:
   printerr("Missing hall ",n)
   quit(2)
   return
  scene.hour=18.5
  game.t=3.
  scene.update_world(0.)
  game.t=4.
  scene.update_world(0.)
  game.update_portraits()
  var start=0
  for i in 10:
   if i==3:start=Time.get_ticks_usec()
   game.t+=1./60
   scene.update_world(1./60)
   game.queue_redraw()
   await RenderingServer.frame_post_draw
  print("RESULT ",NAMES[n]," ",(Time.get_ticks_usec()-start)/7000.," ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," ",Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
  game.command("back")
 quit()
