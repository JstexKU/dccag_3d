extends "res://draw_review.gd"

func run():
 setup()
 var c=scene.camera
 var fit="--fit" in OS.get_cmdline_user_args()
 c.size=2.52
 c.position=Vector3(0,1.08,4)
 c.look_at(Vector3(0,1.08,0))
 var limits="--limits" in OS.get_cmdline_user_args()
 for i in 7:
  var race=scene.Anatomy.Design.RACES[i]
  for mode in (["walk","combat"] if fit else ["base","civil","combat"]):
   for sex in 2:
    var a=scene.actors[sex]
    var picks=scene.Anatomy.Design.sample(i,sex)
    picks[8]=2 if i%2==0 else 0
    if limits:
     var heavy=(i+sex)%2==0
     picks[7]=3 if heavy else 1
     picks[8]=2 if heavy else 1
     picks[16]=6 if heavy else 1
     picks[17]=1 if heavy else 5
     picks[18]=3
     picks[19]=4
     for j in range(20,picks.size()):picks[j]=2 if heavy else 1
    else:
     picks[16]=1+i%(7 if sex else 6)
     picks[17]=[5,1,3,2,4,0,1][i]
     picks[18]=i%4
     picks[19]=i%5
    var job=["tank","mage","warrior","ranger","monk","rogue","paladin"][i]
    var d=scene.Wardrobe.sample(job,1,1,0)
    if mode=="civil":scene.dress(a,race,sex,"civil","",[-1,-1,0,0],1,picks)
    elif mode=="base":scene.dress(a,race,sex,job,"",[-1,-1,-1,-1],1,picks)
    else:scene.dress(a,race,sex,job,d.skin,d.kit,1,picks,d.parts)
    a.root.visible=true
    a.root.position=Vector3((sex-.5)*1.44,0,0)
    a.amount=1. if mode in ["civil","walk"] else 0.
    a.phase=.91
    scene.HeroMotion.walk(a)
    if mode=="combat":scene.HeroMotion.combat(a,a.weapon,.31,game.IMPACT,"",0.,false)
    scene.ArmorFit.shoulders(a)
   if fit:
    for other in 2:scene.actors[other].root.visible=false
    c.size=1.36
    for sex in 2:
     var actor=scene.actors[sex]
     scene.actors[1-sex].root.visible=false
     actor.root.visible=true
     var target=actor.Spine.global_position+Vector3.UP*.27
     for angle in [32,112]:
      c.position=target+Vector3(0,.15,4).rotated(Vector3.UP,deg_to_rad(angle))
      c.look_at(target)
      await RenderingServer.frame_post_draw
      assert(root.get_texture().get_image().save_jpg(folder.path_join("%s-%d-%s-%d.jpg"%[race,sex,mode,angle]),.96)==OK)
    continue
   for angle in ([0,90,180,40] if mode=="base" else [25]):
    for sex in 2:scene.actors[sex].root.rotation_degrees=Vector3(0,angle,0)
    await RenderingServer.frame_post_draw
    assert(root.get_texture().get_image().save_jpg(folder.path_join("%s-%s-%d.jpg"%[race,mode,angle]),.96)==OK)
 print("BODY PASS")
 quit()
