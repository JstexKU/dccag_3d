extends "res://halls_review.gd"

var scene
var folder
const VIEWS=[Vector3(0,0,1),Vector3(-1,.18,0),Vector3(0,0,-1),Vector3(.74,.32,1)]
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
 DirAccess.make_dir_recursive_absolute(folder)
 game.visible=false
 for n in [5,1,7,6,0,3,8,4,2]:
  game.command("walk"+str(n))
  for j in 160:
   if game.s.visit:break
   game.step("tick")
  assert(game.s.visit and game.s.phase==n)
  scene.hour=19. if n==3 else 14.
  game.t=2.61 if n==0 else (3.285 if n==3 else 0.)
  scene.update_world(.016)
  if n==3:
   for j in 40:scene.update_world(.1)
  var ids={5:[5],1:[5],7:[5],6:[5],0:[5,6,8],3:[5,6,7,10,11,12,13],8:[5,6],4:[5,6],2:[5]}
  for i in ids[n]:
   var a=scene.actors[i]
   if not a.root.visible:continue
   var side="L" if (n==8 and i==6) or i==11 else "R"
   await frame_at(a,side,"city%d-%02d"%[n,i],.92 if i>=10 else .68,3)
  game.command("back")
 game.step("new42")
 game.command("city")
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
 var index=0
 for sample in [["tank",1],["warrior",3],["cleric",2],["mage",4],["ranger",2],["monk",3],["rogue",1],["warlock",2],["bard",2],["bard",3],["warlock",3],["monk",1],["tank",3],["ranger",4]]:
  var race=index%7
  var sex=index%2
  var d=scene.Wardrobe.sample(sample[0],sample[1],1,0)
  scene.dress(a,scene.Anatomy.Design.RACES[race],sex,sample[0],d.skin,d.kit,0,scene.Anatomy.Design.sample(race,sex),d.parts)
  a.root.visible=true
  a.root.position=Vector3.ZERO
  a.root.rotation=Vector3.ZERO
  a.amount=0.
  var start=Time.get_ticks_usec()
  var elapsed=0
  var max_bend=0.
  var assist_error=0.
  for k in 21:
   start=Time.get_ticks_usec()
   scene.HeroMotion.walk(a)
   a.wristL.rotation=a.gripL
   a.wristR.rotation=a.gripR
   scene.HeroMotion.combat(a,a.weapon,k*.05,game.IMPACT,"",0.,false)
   scene.ArmorFit.shoulders(a)
   elapsed+=Time.get_ticks_usec()-start
   max_bend=maxf(max_bend,rad_to_deg(a.wristL.basis.z.angle_to(Vector3.DOWN)))
   assert(a.main.global_transform.is_finite())
   assert(a.wristR.global_transform.is_finite())
   if a.weapon in ["axe","hammer"] and not a.off.visible:
    assist_error=maxf(assist_error,a.main.to_local(a.wristR.global_position).distance_to(Vector3.UP*.34))
   if k==5 and a.weapon in ["axe","hammer","bow","song"]:
    print("CONTACT ",index," ",a.main.to_local(a.wristR.global_position)," drawn ",a.has("bow_rest"))
   if k in [0,5,9,13,20]:
    await frame_at(a,"L","%02d-%02d"%[index,k],.54,1)
   if k==5:
    for j in [0,2,3]:await frame_at(a,"L","hand%02d-%d"%[index,j],.365,j)
    if a.off.visible or a.weapon in ["bow","song","hammer","spell","axe"]:
     await frame_at(a,"R","right%02d"%index,.65,3)
  print("GRIP ",index," ",a.weapon," bend ",snappedf(max_bend,.1)," usec ",elapsed," support ",assist_error)
  index+=1
 print("GRIP PASS")
 quit()
