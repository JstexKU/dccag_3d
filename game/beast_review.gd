extends "res://draw_review.gd"

func run():
 setup()
 var a=scene.actors[0]
 for sex in 2:
  for variant in 5:
   var race="dragonkin" if variant==4 else "beastman"
   var picks=scene.Anatomy.Design.sample(3 if variant==4 else 5,sex)
   if variant<4:picks[4]=variant
   picks[15]=0
   var job=["tank","ranger","monk","mage","tank"][variant]
   var d=scene.Wardrobe.sample(job,1,1,0)
   scene.dress(a,race,sex,job,d.skin,d.kit,0,picks,d.parts)
   a.root.visible=true
   for phase in ["walk","combat","face"]:
    if phase=="face":
     d.kit[1]=-1
     scene.dress(a,race,sex,job,d.skin,d.kit,0,picks,d.parts)
    if phase=="walk":scene.travel_gear.stow(a)
    else:scene.travel_gear.restore(a)
    a.root.transform=Transform3D.IDENTITY
    a.amount=1. if phase=="walk" else 0.
    a.phase=.91
    scene.HeroMotion.walk(a)
    scene.HeroMotion.carry(a,.8,0.)
    if phase=="combat":scene.HeroMotion.combat(a,a.weapon,.31,game.IMPACT,"",0.,false)
    scene.ArmorFit.shoulders(a)
    var c=scene.camera
    var focus=a.Head.global_position+Vector3.UP*.13 if phase=="face" else Vector3.UP*1.03
    c.size=.93 if phase=="face" else 2.48
    c.position=focus+(Vector3(3,.7,-2.) if phase=="walk" else Vector3(1.7,.45,3.))
    c.look_at(focus)
    await RenderingServer.frame_post_draw
    assert(a.wristL.global_transform.is_finite())
    if not folder.is_empty():assert(root.get_texture().get_image().save_jpg(folder.path_join("%s-%d%d.jpg"%[phase,variant,sex]),.96)==OK)
 print("BEAST PASS")
 quit()
