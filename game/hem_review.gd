extends "res://halls_review.gd"

func run():
 game.menu=false
 game.step("new42")
 game.command("city")
 var scene=game.district
 scene.hour=12.
 scene.update_world(.016)
 game.visible=false
 scene.ring.visible=false
 for a in scene.actors:a.root.visible=false
 var target=Vector3(45,5.,28)
 scene.camera.position=target+Vector3(0,.1,4.)
 scene.camera.look_at(target)
 scene.camera.size=2.86
 var folder=OS.get_environment("SHOTS")
 DirAccess.make_dir_recursive_absolute(folder)
 for job in ["cleric","bard","civil","mage","warlock"]:
  for i in 4:
   var a=scene.actors[i]
   var race=["human","elf","dwarf","human"][i]
   if job=="civil":
    scene.dress_resident(a,race,i%2,job,[5,7,17,21][i])
   else:
    var kit=scene.Wardrobe.sample(job,i+1,1,0)
    var picks=scene.Anatomy.Design.sample(scene.Anatomy.Design.RACES.find(race),i%2)
    scene.dress(a,race,i%2,job,kit.skin,kit.kit,i,picks,kit.parts)
    scene.travel_gear.stow(a)
   a.root.visible=true
   assert(a.has("skirt") and a.skirt.visible)
   a.amount=1.
  for view in 3:
   var sheet:Image
   for step in 4:
    for i in 4:
     var a=scene.actors[i]
     a.phase=step*PI*.5+.15
     a.amount=0. if step==3 else 1.
     scene.HeroMotion.walk(a)
     scene.HeroMotion.carry(a,sin(a.phase),0.)
     if job=="civil":scene.ArmorFit.Civilian.drape(a)
     else:scene.ArmorFit.shoulders(a)
     assert(a.skirt.scale.is_equal_approx(a.Spine.scale))
     assert(a.skirt.position.is_equal_approx(a.Spine.position))
     a.root.rotation.y=[.08,PI*.5,PI+.19][view]
     a.root.position+=target+Vector3((i-1.5)*1.24,-1.,0.)-Vector3(a.root.position.x,0,a.root.position.z)
    await RenderingServer.frame_post_draw
    var frame=root.get_texture().get_image()
    frame.convert(Image.FORMAT_RGBA8)
    var size=frame.get_size()
    if step==0:sheet=Image.create_empty(size.x,size.y*4,false,Image.FORMAT_RGBA8)
    sheet.blit_rect(frame,Rect2i(Vector2i.ZERO,size),Vector2i(0,size.y*step))
   assert(sheet.save_png(folder.path_join(job+str(view)+".png"))==OK)
   print(job,view," PASS")
 quit()
