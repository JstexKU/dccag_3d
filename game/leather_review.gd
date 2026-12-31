extends "res://halls_review.gd"

# Frame all six bodies at the same torso height for comparisons between exports.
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
 scene.camera.position=target+Vector3(0,.64,4.)
 scene.camera.look_at(target)
 for moving in [false,true]:
  scene.camera.size=4.4 if moving else 3.45
  for job in ["ranger","rogue"]:
   for i in 6:
    var a=scene.actors[i]
    var race=["human","elf","dwarf"][i/2]
    var sex=i%2
    var kit=scene.Wardrobe.sample(job,[1,2,3,4,2,3][i],1,0)
    if not moving:
     kit.kit[0]=-1
     kit.kit[1]=-1
    var picks=scene.Anatomy.Design.sample(scene.Anatomy.Design.RACES.find(race),sex)
    scene.dress(a,race,sex,job,kit.skin,kit.kit,i,picks,kit.parts)
    a.root.visible=true
    a.amount=0.
    if moving and i%2:
     scene.HeroMotion.combat(a,kit.skin,.27,game.IMPACT,"",0.,false)
     if job=="ranger":
      assert(a.wristR.global_position.distance_to(a.wristL.to_global(scene.HeroMotion.STRING_GRIP))<.002)
    else:
     if moving:
      a.phase=.86
      a.amount=1.
      scene.travel_gear.stow(a)
     scene.HeroMotion.walk(a)
    scene.ArmorFit.shoulders(a)
    for side in ["L","R"]:
     var plate=a["plate"+side]
     assert(plate.get_parent()==a["Sleeve"+side] and plate.transform.is_finite())
     assert(plate.mesh.has_meta("leather_cap") and plate.visible)
     assert(not a.has("reliefs") or not a.reliefs["plate"+side].visible)
    a.root.rotation.y=.17 if i%2 else -.09
    a.root.scale=Vector3.ONE*(1.28 if moving else 1.49)/a.Spine.scale.y
    a.root.global_position+=target+Vector3.RIGHT*(i-2.5)*(1.29 if moving else 1.01)-a.Spine.to_global(Vector3(0,.27,0))
   if OS.has_environment("SHOTS"):
    await RenderingServer.frame_post_draw
    var file=job+("-motion" if moving else "")+".png"
    var err=root.get_texture().get_image().save_png(OS.get_environment("SHOTS").path_join(file))
    assert(err==OK)
 print("LEATHER PASS")
 quit()
