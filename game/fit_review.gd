extends "res://halls_review.gd"

const Jobs=["mage","cleric","bard","warlock","ranger","mage","warlock","cleric","tank","ranger","warrior","bard","mage","cleric","rogue","paladin","monk","bard","warlock","warrior"]
const Forms=[4,2,3,4,2,3,1,1,3,4,3,3,2,3,2,4,3,2,3,1]
const Models=[0,1,2,3,4,5,6,7,8,9,10,11,12,13,1,4,0,3,5,12]

func check_pattern(a,bare):
 if not a.has("belt_ring"):return # Also capture the pre-fit build.
 assert(a.belt_ring.size()==24 and a.hem_seam.size()==24)
 assert(a.bib.visible!=bare)
 for p in a.belt_ring:
  assert(p.is_finite() and is_equal_approx(p.y,a.belt_anchor.y))
 assert(a.belt_ring[0].z>a.belt_ring[12].z and a.belt_ring[6].x>0.)
 if a.has("skirt") and a.skirt.visible:
  var fabric=a.skirt.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
  var seam=a.hem_seam
  for i in 8:
   var p=seam[i*3]
   var found=false
   for v in fabric:
    if p.distance_squared_to(v)<.000001:
     found=true
     break
   assert(found,"Detached waist seam")

func run():
 game.menu=false
 game.step("new42")
 game.command("city")
 var scene=game.district
 scene.hour=12.
 scene.update_world(.016)
 game.visible=false
 for node in scene.get_children():
  if node is Node3D:node.visible=node==scene.camera or node==scene.sun
 scene.camera.environment.background_mode=Environment.BG_COLOR
 scene.camera.environment.background_color=Color("343947")
 scene.camera.environment.ambient_light_energy=.81
 scene.sun.rotation_degrees=Vector3(-36,27,0)
 scene.sun.light_energy=1.6
 scene.sun.shadow_enabled=false
 var folder=OS.get_environment("SHOTS")
 DirAccess.make_dir_recursive_absolute(folder)
 # --complete captures full headgear and all bare-chest poses.
 var complete="--complete" in OS.get_cmdline_user_args()
 var micros=0
 var count=0
 for group in 5:
  for bare in [false,true]:
   for i in 4:
    var j=group*4+i
    var a=scene.actors[i]
    var job=Jobs[j]
    var race_id=Models[j]/2
    var sex=Models[j]%2
    var d=scene.Wardrobe.sample(job,Forms[j],1,0)
    var picks=scene.Anatomy.Design.sample(race_id,sex)
    picks[7]=[0,1,3,2][i]
    if bare or not complete:d.kit[1]=-1
    if bare:d.kit[2]=-1
    var start=Time.get_ticks_usec()
    scene.dress(a,scene.Anatomy.Design.RACES[race_id],sex,job,d.skin,d.kit,i,picks,d.parts)
    scene.travel_gear.stow(a)
    micros+=Time.get_ticks_usec()-start
    check_pattern(a,bare)
    count+=1
    a.root.visible=true
    a.shade.visible=false
    print("FIT ",j," ",bare," ",a.belt_anchor," ",a.back_anchor," ",a.Spine.scale," ",a.ThighL.position," ",a.ThighL.scale)
   var last=7 if bare and not complete else 12
   for view in last:
    var close=view in [4,5,6]
    scene.camera.size=2.92
    scene.camera.position=Vector3(0,1.08,5.)
    scene.camera.look_at(Vector3(0,1.04,0))
    for i in 4:
     var a=scene.actors[i]
     if view==9:scene.travel_gear.restore(a)
     a.amount=1. if view in [7,8,11] else 0.
     a.phase=3.24 if view==8 else .18
     scene.HeroMotion.walk(a,"fracture" if view==11 else "")
     if view in [9,10]:
      scene.HeroMotion.combat(a,a.weapon,.08 if view==9 else game.IMPACT,game.IMPACT,"",0.,false)
     else:
      scene.HeroMotion.carry(a,sin(a.phase),0.)
      if view<7:scene.HeroMotion.idle(a,.67,i,1.)
     scene.ArmorFit.shoulders(a)
     a.root.rotation.y=[0.,PI,PI*.5,.71,0.,PI,.38,PI*.5,.14,.56,1.08,-.85][view]
     a.root.position=Vector3((i-1.5)*1.28,a.root.position.y,0)
     if close:
      a.root.scale*=1. if view>4 else 1.65
      var focus=a.Spine.global_transform*Vector3(0,.37 if view==6 else .08,0)
      a.root.position.y+=1.04-focus.y
     if a.has("skirt") and a.skirt.visible:assert(a.skirt.scale.is_equal_approx(a.Spine.scale))
    await RenderingServer.frame_post_draw
    var path=folder.path_join("%d-%d-%02d.jpg"%[group,1 if bare else (2 if complete else 0),view])
    assert(root.get_texture().get_image().save_jpg(path,.97)==OK)
    if view==6:
     for i in 4:scene.actors[i].root.scale/=1.65
   print("GROUP ",group," ",bare," PASS")
 print("DRESS+STOW ",micros," usec ",count," actors")
 game.queue_free()
 await process_frame
 await process_frame
 quit()
