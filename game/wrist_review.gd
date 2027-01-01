extends "res://halls_review.gd"
var scene
var folder

func run():
 game.menu=false
 game.step("new42")
 game.command("city")
 scene=game.district
 scene.update_world(.016)
 game.visible=false
 folder=OS.get_environment("SHOTS")
 DirAccess.make_dir_recursive_absolute(folder)
 for node in scene.get_children():
  if node is Node3D:node.visible=node==scene.camera or node==scene.sun
 scene.camera.environment.background_mode=Environment.BG_COLOR
 scene.camera.environment.background_color=Color("343947")
 scene.camera.environment.ambient_light_energy=.81
 scene.sun.rotation_degrees=Vector3(-36,27,0)
 scene.sun.light_energy=1.6
 scene.sun.shadow_enabled=false
 var a=scene.actors[0]
 for i in [0,4,8,10,12,6,2,1,3,5,7,9,11,13]:
  var race=scene.Anatomy.Design.RACES[i/2]
  var job=["tank","ranger","warrior","mage","rogue","monk","cleric"][i/2]
  for armed in [false,true]:
   var d=scene.Wardrobe.sample(job,2,1,0)
   if not armed:d.kit[0]=-1
   scene.dress(a,race,i%2,job,d.skin,d.kit,0,scene.Anatomy.Design.sample(i/2,i%2),d.parts)
   a.root.visible=true
   a.root.position=Vector3.ZERO
   a.root.rotation=Vector3.ZERO
   a.amount=0.
   var glove=a.wristL.material_override
   var sleeve=a.ElbowL.material_overlay
   var upper=a.SleeveL.material_overlay
   var fitted=a.SleeveL.material_override
   var arm=a.ElbowL.get_active_material(0)
   var hem=arm.get_shader_parameter("sleeve_hem")
   var plate=a.plateL.visible
   var cuff=a.cuffL.visible
   for mode in ([3,4,5,6,7,8] if armed else [0,1,2]):
    scene.HeroMotion.walk(a)
    a.wristL.rotation=a.gripL
    a.wristR.rotation=a.gripR
    if armed:scene.HeroMotion.combat(a,a.weapon,.48 if mode==8 else .25,game.IMPACT,"",0.,false)
    else:
     a.SleeveL.rotation=Vector3(-.6,0,-.55)
     a.ElbowL.rotation=Vector3(-.56,0,0)
     if mode==1:
      scene.HeroMotion.Grasp.pose(a,"L","shaft")
      a.wristL.rotation=Vector3(PI*.5,0,0)
      scene.HeroMotion.Grasp.seat(a.wristL)
     if mode==2:a.wristL.rotation.x+=.59
    a.wristL.material_override=glove if mode in [4,7,8] else null
    a.cuffL.visible=cuff and mode in [5,7,8]
    a.plateL.visible=plate and mode>=7
    a.SleeveL.material_overlay=upper if mode>=6 else null
    a.ElbowL.material_overlay=null if mode<6 else sleeve
    if fitted:
     a.SleeveL.material_override=fitted if mode>=6 else null
     arm.set_shader_parameter("sleeve_hem",hem if mode>=6 else 1.)
    scene.ArmorFit.shoulders(a)
    var joint=a.ElbowL.to_global(scene.HeroMotion.Grasp.pivot(a.wristL))
    var target=joint.lerp(a.ElbowL.global_position,.18)
    if mode==4 and not glove:continue
    var camera=scene.camera
    camera.size=.62
    camera.position=target+Vector3(-1.5,.1,.56)
    camera.look_at(target)
    await RenderingServer.frame_post_draw
    assert(root.get_texture().get_image().save_jpg(folder.path_join("%02d-%d.jpg"%[i,mode]),.97)==OK)
    if mode in [0,1,2,3,7,8]:
     camera.size=.46
     camera.position=joint+Vector3(-.84,.77,-1.34)
     camera.look_at(joint)
     await RenderingServer.frame_post_draw
     assert(root.get_texture().get_image().save_jpg(folder.path_join("%02d-%d-back.jpg"%[i,mode]),.97)==OK)
   a.wristL.material_override=glove
   a.SleeveL.material_overlay=upper
   if fitted:
    a.SleeveL.material_override=fitted
    arm.set_shader_parameter("sleeve_hem",hem)
   a.plateL.visible=plate
   a.cuffL.visible=cuff
  print("WRIST ",race," ",i%2)
 print("WRIST PASS")
 quit()
