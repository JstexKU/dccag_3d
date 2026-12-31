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
  var job=["tank","rogue","warrior","ranger","monk","rogue","paladin"][i]
  var d=scene.Wardrobe.sample(job,3,3,0)
  scene.dress(a,race,sex,job,d.skin,d.kit,0,picks,d.parts)
  a.root.visible=true
  a.root.transform=Transform3D.IDENTITY
  for t in [.0,.30,.47,.72,1.]:
   scene.HeroMotion.walk(a)
   scene.HeroMotion.carry(a,.8,0.)
   scene.HeroMotion.combat(a,a.weapon,t,game.IMPACT,"",0.,false)
   scene.ArmorFit.shoulders(a)
   for side in ["L","R"]:
    var cuff=a["cuff"+side]
    var elbow=a["Elbow"+side]
    assert(cuff.get_active_material(0)==elbow.get_active_material(0))
    assert(cuff.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV][0].x<0.)
    assert(a["wrist"+side].global_transform.is_finite())
    if t==.30 or t==.47:
     var pivot=elbow.to_global(scene.HeroMotion.Grasp.pivot(a["wrist"+side]))
     var aim=pivot.lerp(elbow.global_position,.19)
     c.size=.49
     c.position=aim+Vector3(-3 if side=="L" else 3,.74,2)
     c.look_at(aim)
     await RenderingServer.frame_post_draw
     assert(root.get_texture().get_image().save_jpg(folder.path_join("%s-%s-%03d.jpg"%[race,side,roundi(t*100)]),.96)==OK)
   var start=a.SleeveL.global_position
   var end=a.wristL.global_position
   var target=(start+end+a.ElbowL.global_position)/3.
   c.size=maxf(.83,start.distance_to(end)+.56)
   c.position=target+Vector3(-3,.74,2)
   c.look_at(target)
   await RenderingServer.frame_post_draw
   assert(root.get_texture().get_image().save_jpg(folder.path_join("%s-%03d.jpg"%[race,roundi(t*100)]),.96)==OK)
 print("ARMS PASS")
 quit()
