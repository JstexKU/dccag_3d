extends "res://halls_review.gd"
func save(name):
 game.queue_redraw()
 await RenderingServer.frame_post_draw
 var dir=OS.get_environment("SHOTS")
 DirAccess.make_dir_recursive_absolute(dir)
 var path=dir.path_join(name+".png")
 var err=root.get_texture().get_image().save_png(path)
 assert(err==OK)
 print("Saved ",name)

func run():
 var scene=game.district
 assert(not game.persistent)
 scene.update_world(.016)
 if game.s.combat:
  game.t+=.55
  scene.update_world(.016)
  await save("battle")
  quit()
  return
 for h in game.s.party:print(h.race," ",h.sex," ",h["class"]," ",h.skin)
 await save("city")
 for i in 5:
  var a=scene.actors[i]
  assert(a.has("digits") and a.has("ankles"))
 game.visible=false
 scene.ring.visible=false
 for i in range(5,scene.actors.size()):scene.actors[i].root.visible=false
 var target=Vector3(45,1.05,28)
 scene.camera.size=5.45
 scene.camera.position=target+Vector3(0,1.05,3.8)
 scene.camera.look_at(target)
 for i in 5:
  var a=scene.actors[i]
  a.root.position=Vector3(45+(i-2)*1.76,.05,28)
  a.root.rotation.y=.31
 await save("party")
 for i in 5:
  var a=scene.actors[i]
  a.root.rotation.y=1.26
  a.amount=1.
  a.phase=i*.8+.28
  scene.HeroMotion.walk(a)
  scene.carry(a,sin(a.phase),.13)
 await save("stride")
 quit()
