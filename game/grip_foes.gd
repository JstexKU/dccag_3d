extends "res://grip_review.gd"

func run():
 game.menu=false
 game.step("new42")
 game.command("city")
 scene=game.district
 folder=OS.get_environment("SHOTS")
 game.visible=false
 scene.update_world(.016)
 for node in scene.get_children():
  if node is Node3D:node.visible=node==scene.camera or node==scene.sun
 scene.camera.environment.background_mode=Environment.BG_COLOR
 scene.camera.environment.background_color=Color("343947")
 scene.camera.environment.ambient_light_energy=.81
 scene.sun.rotation_degrees=Vector3(-36,27,0)
 scene.sun.light_energy=1.6
 scene.sun.shadow_enabled=false
 var mob=scene.Monster.new()
 scene.add_child(mob)
 for id in [1,2,7,12,13,20,22,24,25,26,28,31,34,36,37]:
  var kind=game.SPECIES[id]
  mob.build(kind,scene.layout[kind],scene.kit)
  mob.animate(0.,.47,game.STYLES[id],0.,0.)
  for side in (["L","R"] if id in [1,2,12,26,31,36,37] else ["L"]):
   var hand=mob.joints["hand"+side]
   var center=hand.to_global(Vector3(0,-.179,.329))
   scene.camera.size=1.28
   scene.camera.position=center+Vector3(-.84 if side=="L" else .84,.19,1.3)
   scene.camera.look_at(center)
   await RenderingServer.frame_post_draw
   assert(root.get_texture().get_image().save_jpg(folder.path_join("mob-%s-%s.jpg"%[kind,side]),.97)==OK)
 print("FOE PASS")
 quit()
