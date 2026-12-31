extends "res://halls_review.gd"

var scene
var folder
const VIEWS=[Vector3(0,0,1),Vector3(-1,.18,0),Vector3(0,0,-1),Vector3(.74,.32,1),Vector3(1,.17,-.37)]
func frame_at(a,side,name_key,size,angle=0):
 var camera=scene.camera
 var h=a["wrist"+side]
 var target=h.global_position
 var eye=a.root.global_basis.orthonormalized()*VIEWS[angle].normalized()
 camera.size=size
 camera.position=target+eye*1.35
 camera.look_at(target)
 await RenderingServer.frame_post_draw
 assert(root.get_texture().get_image().save_jpg(folder.path_join(name_key+".jpg"),.97)==OK)

func run():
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
 var a=scene.actors[0]
 var worst=0.
 var samples=0
 for n in 14*8:
  var i=n%14
  var form=1+(n/14)%4
  var job="tank" if (i%2==0)==(n<56) else "paladin"
  var race=i/2
  var sex=i%2
  var d=scene.Wardrobe.sample(job,form,1,0)
  scene.dress(a,scene.Anatomy.Design.RACES[race],sex,job,d.skin,d.kit,0,scene.Anatomy.Design.sample(race,sex),d.parts)
  a.root.visible=true
  a.amount=0.
  var rest
  assert(a.shield and a.off.visible and a.keeper.visible)
  var loop=a.keeper.mesh
  assert(loop.get_aabb().size.y>=.226)
  for k in 21:
   a.root.transform=Transform3D.IDENTITY
   scene.HeroMotion.walk(a)
   a.wristL.rotation=a.gripL
   a.wristR.rotation=a.gripR
   scene.HeroMotion.combat(a,"guard",k*.05,game.IMPACT,"",0.,false)
   scene.ArmorFit.shoulders(a)
   assert(a.off.global_transform.is_finite())
   assert(a.off.global_transform.is_equal_approx(a.wristR.global_transform))
   assert(a.keeper.global_transform.is_equal_approx(a.off.global_transform))
   var normal=a.off.global_basis.z.normalized()
   if k==0:rest=normal
   if k==20:assert(normal.distance_to(rest)<.001)
   if k==9:worst=maxf(worst,rad_to_deg(normal.angle_to(Vector3.BACK)))
   samples+=1
   if n in [0,5,8,15,32,49] and k in [0,9] and not folder.is_empty():
    for j in [1,2,3,4]:await frame_at(a,"R","%02d-%02d-%d"%[n,k,j],.4 if j==4 else .85,j)
  scene.travel_gear.stow(a)
  assert(a.off.get_parent()==a.Spine and a.keeper.get_parent()==a.off)
  scene.travel_gear.restore(a)
  assert(a.off.get_parent()==a.wristR and a.keeper.mesh==loop)
  if n%14==13:print("Shield group ",n/14," worst ",worst)
 print("Shield PASS ",samples)
 quit()
