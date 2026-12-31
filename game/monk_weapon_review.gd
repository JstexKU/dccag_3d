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
 var sizes={}
 for pose in ["ready","belt","strike","dwarf"]:
  scene.camera.size=2.98 if pose=="strike" else 2.79
  for i in 4:
   var a=scene.actors[i]
   var race="dwarf" if pose=="dwarf" else ["human","elf","dwarf","human"][i]
   var sex=i%2
   var kit=scene.Wardrobe.sample("monk",i+1,1,0)
   kit.kit[1]=-1
   var picks=scene.Anatomy.Design.sample(scene.Anatomy.Design.RACES.find(race),sex)
   scene.dress(a,race,sex,"monk",kit.skin,kit.kit,i,picks,kit.parts)
   a.root.visible=true
   a.amount=0.
   scene.travel_gear.restore(a)
   if pose=="belt":
    scene.travel_gear.stow(a)
    scene.HeroMotion.walk(a)
   else:
    scene.HeroMotion.combat(a,kit.skin,.39 if pose=="strike" else .05,game.IMPACT,"",0.,false)
   scene.ArmorFit.shoulders(a)
   a.root.rotation.y=1.99 if pose=="belt" else (.94 if pose=="strike" else .22)
   a.root.position=target+Vector3((i-1.5)*1.12-(.22 if pose=="strike" else 0.),-.78 if pose=="dwarf" else -.99,0.)
   for item in [a.main,a.off]:
    assert(item.visible and not a.reliefs["main" if item==a.main else "off"].visible)
    var extent=item.mesh.get_aabb().size*item.global_basis.get_scale()
    if not sizes.has(i):
     sizes[i]=extent
     print(i+1," weapon ",extent," palm ",a.design.palm*a.design.h/a.design.heads)
    assert(extent.is_equal_approx(sizes[i]))
    assert(item.get_parent()==(a.Spine if pose=="belt" else (a.wristL if item==a.main else a.wristR)))
    if pose!="belt":
     var forearm=a.ElbowL if item==a.main else a.ElbowR
     assert(item.global_basis.z.normalized().dot(-forearm.global_basis.y.normalized())>.99)
  if OS.has_environment("SHOTS"):
   await RenderingServer.frame_post_draw
   assert(root.get_texture().get_image().save_png(OS.get_environment("SHOTS").path_join(pose+".png"))==OK)
 print("MONK WEAPON PASS")
 quit()
