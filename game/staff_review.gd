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
 scene.camera.size=3.46
 var sizes={}
 for group in ["staff","shield"]:
  for pose in ["front","side","back"]:
   for i in 4:
    var a=scene.actors[i]
    var job=("warlock" if i==0 and pose=="back" else "mage") if group=="staff" else ("tank" if i%2==0 else "paladin")
    var race=["human","elf","dwarf","human"][(i+int(pose=="back"))%4]
    var sex=i%2
    var kit=scene.Wardrobe.sample(job,i+1,1,0)
    kit.kit[1]=-1
    scene.dress(a,race,sex,job,kit.skin,kit.kit,i,scene.Anatomy.Design.sample(scene.Anatomy.Design.RACES.find(race),sex),kit.parts)
    a.root.visible=true
    scene.travel_gear.restore(a)
    a.phase=.42
    a.amount=0.
    if pose=="front":
     scene.HeroMotion.combat(a,"guard" if a.shield else kit.skin,.28,game.IMPACT,"",0.,false)
    else:
     scene.travel_gear.stow(a)
     scene.HeroMotion.walk(a)
     scene.HeroMotion.carry(a,0.,0.)
    scene.ArmorFit.shoulders(a)
    var item=a.off if group=="shield" else a.main
    var dim=item.mesh.get_aabb().size*item.global_basis.get_scale()
    if sizes.has(item.mesh):assert(sizes[item.mesh].is_equal_approx(dim))
    else:sizes[item.mesh]=dim
    a.root.rotation.y={"front":.28,"side":1.55,"back":2.91}[pose]
    a.root.position=target+Vector3((i-1.5)*1.34,-1.03,0.)
   await RenderingServer.frame_post_draw
   var path=OS.get_environment("SHOTS").path_join(group+"-"+pose+".png")
   assert(root.get_texture().get_image().save_png(path)==OK)
 print("STAFF AND SHIELD PASS")
 quit()
