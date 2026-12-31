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
 scene.camera.position=target+Vector3(0,.45,4.)
 scene.camera.look_at(target)
 for job in ["mage","warlock","monk","poses","monk_motion"]:
  var moving=job in ["poses","monk_motion"]
  scene.camera.size=3.9 if moving else 2.42
  for i in (6 if moving else 4):
   var a=scene.actors[i]
   var race=["human","elf","dwarf"][i/2] if moving else ["human","elf","dwarf","human"][i]
   var sex=i%2 if moving else [0,1,1,0][i]
   var role=["mage","warlock","monk"][i/2] if moving else job
   if job=="monk_motion":role="monk"
   var kit=scene.Wardrobe.sample(role,[4,2,1,3,3,4][i] if moving else i+1,1,0)
   if not moving:
    kit.kit[0]=-1
    kit.kit[1]=-1
   var picks=scene.Anatomy.Design.sample(scene.Anatomy.Design.RACES.find(race),sex)
   scene.dress(a,race,sex,role,kit.skin,kit.kit,i,picks,kit.parts)
   a.root.visible=true
   a.amount=0.
   if moving and i%2:
    scene.HeroMotion.combat(a,"guard" if a.shield else kit.skin,.33,game.IMPACT,"",0.,false)
   else:
    if moving:
     a.phase=.86
     a.amount=1.
     scene.travel_gear.stow(a)
    scene.HeroMotion.walk(a)
   scene.ArmorFit.shoulders(a)
   assert(a.root.scale.is_equal_approx(Vector3.ONE*a.size))
   if role=="monk":
    assert(not a.has("skirt") or not a.skirt.visible)
    for side in ["L","R"]:
     assert(a["tasset"+side].get_parent()==a["Thigh"+side] and a["tasset"+side].visible)
     assert(a["plate"+side].transform==Transform3D.IDENTITY)
   else:
    assert(a.skirt.visible and a.skirt.mesh.get_meta("robe")==role+str(kit.kit[6]))
    assert(a.skirt.get_parent()==a.ThighL.get_parent() and a.skirt.transform.is_finite())
    assert(a.skirt.position.y+a.skirt.mesh.get_aabb().position.y*a.skirt.scale.y>0.)
   if moving and i%2:assert(a.main.get_parent()==a.wristL)
   for side in ["L","R"]:
    assert(a["plate"+side].visible and a["plate"+side].mesh.has_meta("armband" if role=="monk" else "robe_cap"))
   a.root.rotation.y=.23 if i%2 else -.13
   a.root.position=target+Vector3((i-2.5)*1.12 if moving else (i-1.5)*1.05,-1.,0.)
  if OS.has_environment("SHOTS"):
   await RenderingServer.frame_post_draw
   var err=root.get_texture().get_image().save_png(OS.get_environment("SHOTS").path_join(job+".png"))
   assert(err==OK)
 print("ROBE PASS")
 quit()
