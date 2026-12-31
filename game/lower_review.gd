extends "res://draw_review.gd"

func run():
 setup()
 var c=scene.camera
 var a=scene.actors[0]
 for i in 7:
  var race=scene.Anatomy.Design.RACES[i]
  var sex=int(i in [1,3,4])
  var picks=scene.Anatomy.Design.sample(i,sex)
  picks[7]=3
  picks[8]=2
  picks[16]=4
  picks[28]=2
  var job=["tank","rogue","warrior","ranger","monk","mage","paladin"][i]
  var d=scene.Wardrobe.sample(job,2,2,0)
  scene.dress(a,race,sex,job,d.skin,d.kit,0,picks,d.parts)
  a.root.visible=true
  for pose in ["idle","stride","rear","attack","bend"]:
   a.root.transform=Transform3D.IDENTITY
   a.amount=1. if pose in ["stride","rear"] else 0.
   a.phase=.02 if pose=="stride" else PI
   scene.HeroMotion.walk(a)
   scene.HeroMotion.carry(a,.8,0.)
   if pose in ["attack","bend"]:scene.HeroMotion.combat(a,a.weapon,game.IMPACT,game.IMPACT,"",.52 if pose=="bend" else 0.,false)
   scene.ArmorFit.shoulders(a)
   if a.has("lower_mounts"):
    for mount in a.lower_mounts:
     var plate=a["tasset"+mount.side]
     var rivet=plate.to_global(mount.tip)
     assert(rivet.distance_to(mount.strap.to_global(Vector3.UP))<.0001)
     assert(mount.strap.to_global(Vector3.ZERO).distance_to(a.Spine.to_global(mount.anchor))<.0001)
     assert(plate.position.y>=-mount.limit-.0001)
   for side in ["L","R"]:
    if a.has("poleyn"+side) and a["poleyn"+side].visible:
     assert(a["poleyn"+side].global_position.distance_to(a["Knee"+side].global_position)<.0001)
   var aim=Vector3.UP*.72*a.size
   c.size=1.67*a.size
   c.position=aim+(Vector3(1,.32,-3) if pose=="rear" else Vector3(-2.7,.3,1) if pose=="bend" else Vector3(.9,.24,3))
   c.look_at(aim)
   await RenderingServer.frame_post_draw
   assert(root.get_texture().get_image().save_jpg(folder.path_join(race+"-"+pose+".jpg"),.97)==OK)
  scene.dress(a,race,sex,job,"",[-1,-1,-1,-1],0,picks)
  assert(not a.has("lower_mounts"))
  for key in ["poleynL","poleynR","dropL","dropR","tassetL","tassetR"]:
   assert(not a.has(key) or not a[key].visible)
 print("LOWER PASS")
 quit()
