extends "res://halls_review.gd"

# A single box around a diagonal bow includes empty space on both sides.
# Cull by local bounds, then check edges against the actual limb surface.
static func overlaps(gear,limb):
 var local=limb.global_transform.affine_inverse()*gear.global_transform
 var box=limb.get_aabb()
 if not box.intersects(local*gear.get_aabb()):return false
 var surface=TriangleMesh.new()
 surface.create_from_faces(limb.mesh.get_faces())
 var points=local*gear.mesh.get_faces()
 for i in range(0,points.size(),3):
  var tri=AABB(points[i],Vector3.ZERO).expand(points[i+1]).expand(points[i+2])
  if not box.intersects(tri):continue
  for k in 3:
   if surface.intersect_segment(points[i+k],points[i+(k+1)%3]).has("position"):return true
 return false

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
 scene.camera.size=3.12
 for job in scene.Wardrobe.WEAPONS:
  for i in 4:
   var a=scene.actors[i]
   var race=["human","elf","dwarf","human"][i]
   var sex=i%2
   var kit=scene.Wardrobe.sample(job,i+1,1,0)
   var picks=scene.Anatomy.Design.sample(scene.Anatomy.Design.RACES.find(race),sex)
   scene.dress(a,race,sex,job,kit.skin,kit.kit,i,picks,kit.parts)
   a.root.visible=true
   a.amount=0.
   a.root.position=target+Vector3((i-1.5)*1.24,-1.,0.)
  for travel in [false,true]:
   for i in 4:
    var a=scene.actors[i]
    if travel:
     scene.travel_gear.stow(a)
     a.amount=1.
     var checks=0
     var collisions=0
     var cuffs=0
     for n in 8:
      a.phase=n*TAU/8.
      scene.HeroMotion.walk(a)
      scene.HeroMotion.carry(a,sin(a.phase),0.)
      scene.ArmorFit.shoulders(a)
      for entry in a.stowed:
       for side in ["L","R"]:
        var hand=a["wrist"+side]
        var cuff=a["cuff"+side]
        checks+=1
        for gear in [entry[1],entry[3]]:
         if overlaps(gear,hand):collisions+=1
         if cuff.visible and overlaps(gear,cuff):cuffs+=1
     print(job,i+1," checks ",checks," hand ",collisions," cuff ",cuffs)
     a.phase=i*.92
     scene.HeroMotion.walk(a)
     scene.HeroMotion.carry(a,sin(a.phase),0.)
    else:
     scene.HeroMotion.combat(a,"guard" if a.shield else a.weapon,.14,game.IMPACT,"",0.,false)
    scene.ArmorFit.shoulders(a)
    a.root.rotation.y=2.49 if travel else .32
    a.root.position=target+Vector3((i-1.5)*1.24,-1.,0.)
    assert(a.main.global_transform.is_finite() and a.shinL.visible and a.cuffL.visible)
   if "--check-fit" in OS.get_cmdline_user_args():continue
   await RenderingServer.frame_post_draw
   var path=OS.get_environment("SHOTS").path_join(job+("-back" if travel else "")+".png")
   assert(root.get_texture().get_image().save_png(path)==OK)
  print(job," PASS")
 quit()
