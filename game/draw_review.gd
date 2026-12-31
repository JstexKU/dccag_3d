extends "res://halls_review.gd"

var scene
var folder
const VIEWS=[Vector3(0,0,1),Vector3(-1,.18,.42),Vector3(0,0,-1),Vector3(.74,.32,1),Vector3(1,.17,-.37),Vector3(.1,1,.04)]
func frame_at(a,side,name_key,size,angle=0):
 var camera=scene.camera
 var h=a["wrist"+side]
 var target=a.Spine.global_position+Vector3.UP*.2
 var eye=a.root.global_basis.orthonormalized()*VIEWS[angle].normalized()
 camera.size=size
 camera.position=target+eye*1.35
 camera.look_at(target)
 await RenderingServer.frame_post_draw
 assert(root.get_texture().get_image().save_jpg(folder.path_join(name_key+".jpg"),.97)==OK)

func setup():
 game.menu=false
 game.step("new42")
 game.command("city")
 scene=game.district
 folder=OS.get_environment("SHOTS")
 if not folder.is_empty():DirAccess.make_dir_recursive_absolute(folder)
 game.visible=false
 scene.update_world(.016)
 for node in scene.get_children():
  if node is Node3D:node.visible=node==scene.camera or node==scene.sun
 scene.camera.environment.background_mode=Environment.BG_COLOR
 scene.camera.environment.background_color=Color("343947")
 scene.camera.environment.ambient_light_energy=.81
 scene.sun.rotation_degrees=Vector3(-36,27,0)
 scene.sun.light_energy=1.6
 scene.sun.shadow_enabled=false

func run():
 setup()
 var a=scene.actors[0]
 var kit=scene.travel_gear
 var seen=[]
 for job in ["tank","ranger","rogue","mage","warrior","monk","cleric","bard","warlock"]:
  for form in range(1,5):
   var d=scene.Wardrobe.sample(job,form,1,0)
   if d.skin in seen:continue
   var race=seen.size()%7
   var sex=seen.size()%2
   seen.append(d.skin)
   scene.dress(a,scene.Anatomy.Design.RACES[race],sex,job,d.skin,d.kit,0,scene.Anatomy.Design.sample(race,sex),d.parts)
   a.root.visible=true
   a.amount=0.
   kit.stow(a)
   var mount=a.main.transform
   kit.restore(a,0.)
   for reverse in [false,true]:
    if reverse:kit.put_away(a,0.,kit.departing(a))
    for k in 21:
     a.root.transform=Transform3D.IDENTITY
     scene.HeroMotion.walk(a)
     a.wristL.rotation=a.gripL
     a.wristR.rotation=a.gripR
     if not reverse:scene.HeroMotion.combat(a,"",0.,game.IMPACT,"",0.,false)
     game.t=kit.DRAW_TIME*k/20.
     kit.draw(a,game)
     scene.ArmorFit.shoulders(a)
     var phase=20-k if reverse else k
     for item in [a.main,a.off]:
      if not item.visible:continue
      assert(item.global_transform.is_finite())
      if phase>=7:assert(item.transform.is_equal_approx(Transform3D.IDENTITY))
     if phase==0:assert((a.Spine.global_transform.affine_inverse()*a.main.global_transform).is_equal_approx(mount))
     if d.skin in ["blade","bow","knives","spell"] and k in [0,3,6,10,14,20]:
      var key=("return-" if reverse else "draw-")+d.skin+str(k)
      await frame_at(a,"L",key,1.87,1)
      if reverse and d.skin in ["bow","blade"]:await frame_at(a,"R",key+"-top",1.85,5)
      if d.skin=="blade":await frame_at(a,"R",key+"-shield",1.87,3)
   assert(a.has("stowed") and not a.has("drawing") and not a.has("sheaths"))
   kit.restore(a)
 print("DRAW PASS ",seen)
 quit()
