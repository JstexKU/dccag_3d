extends SceneTree
var game
const NAMES=["01-market","02-magistrate","03-temple","04-tavern","05-guild","06-smithy","07-tannery","08-alchemist","09-gates"]
func _initialize():
 game=load("res://main.tscn").instantiate()
 game.ready.connect(review_ready,CONNECT_ONE_SHOT)
 root.add_child(game)

# main._ready initializes test and persistent from the command line.
func review_ready():
 game.test=true
 game.persistent=false
 game.set_process(false)
 call_deferred("run")
func shot(folder,n):
 game.queue_redraw()
 await RenderingServer.frame_post_draw
 var img=root.get_texture().get_image()
 var target=OS.get_environment("SHOTS").path_join(folder)
 DirAccess.make_dir_recursive_absolute(target)
 var filename=target.path_join(NAMES[n]+".png")
 if img.save_png(filename)!=OK:quit(1)
 print(folder," ",NAMES[n]," ",img.get_size())
func run():
 game.menu=false
 game.process_mode=Node.PROCESS_MODE_DISABLED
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
  game.t=3.
  scene.update_world(0.)
  game.t=4.
  for pair in [["morning",8.],["day",13.],["evening",18.5],["night",23.]]:
   scene.hour=pair[1]
   if n==3:
    for frame in 44:scene.update_world(.1)
    scene.hour=pair[1]
   scene.update_world(0.)
   game.update_portraits()
   await shot(pair[0],n)
   if pair[0]=="evening":
    game.visible=false
    for a in scene.actors:a.root.visible=false
    scene.ring.visible=false
    scene.camera.size=13.8
    await shot("rooms",n)
    game.visible=true
  game.command("back")
  scene.rooms.clear()
 quit()
