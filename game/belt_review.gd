extends "res://halls_review.gd"

func check_scabbards(scene):
 var count=0
 var blade=preload("res://blade_fit.gd")
 for job in scene.Wardrobe.WEAPONS:
  for i in 4:
   var kind=scene.Wardrobe.WEAPONS[job][i]
   if not kind in blade.TYPES:continue
   var mesh=scene.kit["item_"+job+str(i+1)]
   var shape=preload("res://relief.gd").new()
   blade.sheath(shape,mesh)
   var box=shape.finish().get_aabb()
   assert(box.end.y>mesh.get_aabb().end.y and box.size.z<.15)
   assert(box.size.x>0. and box.position.is_finite())
   count+=1
 print("Scabbards checked ",count)

func run():
 game.menu=false
 game.step("new42")
 game.command("city")
 var scene=game.district
 check_scabbards(scene)
 scene.hour=12.
 scene.update_world(.016)
 game.visible=false
 scene.ring.visible=false
 for a in scene.actors:a.root.visible=false
 var target=Vector3(45,5.,28)
 scene.camera.position=target+Vector3(0,.35,4.)
 scene.camera.look_at(target)
 scene.camera.size=2.28
 var collisions=0
 var checks=0
 var cuff_hits=0
 for group in 2:
  var party=[["monk","monk","monk","monk"],["rogue","warrior","warlock","tank"]][group]
  for i in 4:
   var a=scene.actors[i]
   var race=["human","elf","dwarf","human"][i]
   var sex=i%2
   var job=party[i]
   var kit=scene.Wardrobe.sample(job,[1,2,3,4][i] if not group else [2,1,2,1][i],1,0)
   kit.kit[1]=-1
   scene.dress(a,race,sex,job,kit.skin,kit.kit,i,scene.Anatomy.Design.sample(scene.Anatomy.Design.RACES.find(race),sex),kit.parts)
   a.root.visible=true
   scene.travel_gear.stow(a)
   a.amount=1.
   var closest=INF
   var cuffs=0
   for n in 16:
    a.phase=n*TAU/16.
    scene.HeroMotion.walk(a)
    scene.HeroMotion.carry(a,sin(a.phase),0.)
    scene.ArmorFit.shoulders(a)
    for entry in a.stowed:
     if entry[1]==a.off and a.shield:continue
     var side=entry[0]
     var item=entry[1]
     var box=item.transform*item.get_aabb()
     box=box.merge(item.transform*entry[3].get_aabb())
     var arm=a["Sleeve"+side].transform*a["Elbow"+side].transform
     var hand=a["wrist"+side]
     var bounds=arm*hand.transform*hand.get_aabb()
     checks+=1
     if box.intersects(bounds):collisions+=1
     var delta=(bounds.get_center()-box.get_center()).abs()-(bounds.size+box.size)*.5
     closest=minf(closest,maxf(delta.x,maxf(delta.y,delta.z)))
     var cuff=a["cuff"+side]
     if cuff.visible:
      for v in cuff.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
       if box.has_point(arm*(cuff.transform*v)):
        cuffs+=1
        break
   cuff_hits+=cuffs
   print(job," ",race," gap ",closest," cuff ",cuffs)
  for view in (2 if OS.has_environment("SHOTS") else 0):
   for i in 4:
    var a=scene.actors[i]
    a.phase=[.0,PI,TAU-.46,.36][i]
    scene.HeroMotion.walk(a)
    scene.HeroMotion.carry(a,sin(a.phase),0.)
    scene.ArmorFit.shoulders(a)
    a.root.rotation.y=[1.54,2.77][view]*(-1. if group else 1.)
    a.root.position=target+Vector3((i-1.5)*.98,-.84,0.)
   await RenderingServer.frame_post_draw
   var name=("party" if group else "monk")+("-side" if not view else "-back")
   assert(root.get_texture().get_image().save_png(OS.get_environment("SHOTS").path_join(name+".png"))==OK)
  for i in 4:
   scene.travel_gear.restore(scene.actors[i])
   assert(not scene.actors[i].has("belt_load"))
 print("BELT ",checks," checks, overlaps ",collisions)
 assert(checks==208 and collisions==0 and cuff_hits==0)
 quit()
