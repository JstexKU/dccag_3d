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
 scene.camera.position=target+Vector3(0,.35,4.)
 scene.camera.look_at(target)
 scene.camera.size=2.56
 var folder=OS.get_environment("SHOTS")
 for group in 2:
  for i in 3:
   var a=scene.actors[i]
   var race=["human","elf","dwarf"][i]
   var job=[["ranger","warrior","tank"],["mage","ranger","paladin"]][group][i]
   var kit=scene.Wardrobe.sample(job,[2,3,1][i],1,0)
   kit.kit[1]=-1
   var picks=scene.Anatomy.Design.sample(scene.Anatomy.Design.RACES.find(race),(i+group)%2)
   scene.dress(a,race,(i+group)%2,job,kit.skin,kit.kit,i,picks,kit.parts)
   var bare=kit.kit.duplicate()
   bare[3]=-1
   scene.dress(a,race,(i+group)%2,job,kit.skin,bare,i,picks,kit.parts)
   for side in ["L","R"]:
    assert(not a["shoe"+side].visible)
    assert(a["Knee"+side].get_active_material(1).shader!=scene.ArmorFit.CoveredFoot)
   scene.dress(a,race,(i+group)%2,job,kit.skin,kit.kit,i,picks,kit.parts)
   for side in ["L","R"]:
    var knee=a["Knee"+side]
    assert(a["shoe"+side].visible and knee.material_overlay==null)
    assert(knee.get_active_material(1).shader==scene.ArmorFit.CoveredFoot)
    assert(knee.get_active_material(0).next_pass!=null)
   a.root.visible=true
   scene.travel_gear.stow(a)
  for view in 3:
   for i in 3:
    var a=scene.actors[i]
    a.phase=.32+i*.8
    a.amount=0. if view==0 else 1.
    scene.HeroMotion.walk(a)
    scene.HeroMotion.carry(a,sin(a.phase),0.)
    scene.ArmorFit.shoulders(a)
    a.root.rotation.y=[.35,1.28,2.77][view]
    a.root.position=target+Vector3((i-1)*1.32,-1.,0.)
   await RenderingServer.frame_post_draw
   var file=folder.path_join(str(group)+str(view)+".png")
   assert(root.get_texture().get_image().save_png(file)==OK)
   print(file)
 quit()
