extends "res://draw_review.gd"

# Ground distance of the actual lowest vertex after the foot shader or
# shoe transform, including the actor's vertical displacement.
func clearance(a,side):
 var shin=a["Knee"+side]
 var ankle=a.ankles[side]
 var points
 var tr=a["Thigh"+side].transform*shin.transform
 if ankle.has("shoe"):
  points=ankle.shoe.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
  tr=tr*ankle.shoe.transform
 else:
  var basis=ankle.material.get_shader_parameter("ankle_basis")
  var pivot=Vector3.DOWN*ankle.length
  tr=tr*Transform3D(basis,pivot-basis*pivot)
  points=shin.mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
 var low=INF
 for point in points:low=minf(low,(tr*point).y)
 return low*a.size+a.root.position.y-.035

func run():
 setup()
 var a=scene.actors[0]
 var worst=0.
 var count=0
 var c=scene.camera
 c.size=2.65
 for i in 7:
  var race=scene.Anatomy.Design.RACES[i]
  var error=0.
  for sex in 2:
   var picks=scene.Anatomy.Design.sample(i,sex)
   for boots in [false,true]:
    var kit=scene.Wardrobe.sample("warrior",1,1,0)
    if boots:scene.dress(a,race,sex,"warrior",kit.skin,kit.kit,0,picks,kit.parts)
    else:scene.dress(a,race,sex,"warrior","",[-1,-1,-1,-1],0,picks)
    a.root.visible=true
    a.root.rotation=Vector3.ZERO
    a.root.position=Vector3.ZERO
    var hand=a.wristL.mesh
    scene.travel_gear.stow(a)
    scene.Anatomy.hands(a)
    var finger=a.digits.L.digits
    assert(finger.get_bone_count()==16 and a.digits.R.digits!=finger)
    var pose=finger.get_bone_pose_rotation(2)
    a.amount=1.
    for j in 16:
     a.phase=j*TAU/16.
     scene.HeroMotion.walk(a,"",.12)
     scene.carry(a,sin(a.phase),0.)
     scene.ArmorFit.shoulders(a)
     var side="L" if j<8 else "R"
     var gap=clearance(a,side)
     error=maxf(error,absf(gap))
     assert(a.wristR.global_transform.is_finite())
     if j==4:assert(not pose.is_equal_approx(finger.get_bone_pose_rotation(2)))
     if j in [0,4,7] and folder!="" and boots:
      var target=Vector3(0,1.08,0)
      c.position=target+Vector3(-4,.13,1.2)
      c.look_at(target)
      await RenderingServer.frame_post_draw
      root.get_texture().get_image().save_jpg(folder.path_join("%s-%d-%d.jpg"%[race,sex,j]),.95)
     count+=1
    var still=a.wristL.transform
    var joint=finger.get_bone_pose_rotation(2)
    scene.HeroMotion.walk(a,"",.12)
    scene.carry(a,sin(a.phase),0.)
    assert(a.wristL.transform.is_equal_approx(still) and finger.get_bone_pose_rotation(2).is_equal_approx(joint))
    for injury in ["fracture","burn"]:
     scene.HeroMotion.walk(a,injury)
     assert(a.KneeL.global_transform.is_finite())
    scene.Anatomy.reset_motion(a)
    scene.travel_gear.restore(a)
    if boots:
     assert(a.shoeL.transform.is_equal_approx(a.ankles.L.rest))
     assert(not a.has("digits") and a.wristL.mesh==hand and a.main.get_parent()==a.wristL)
     scene.Anatomy.hands(a)
     assert(not a.has("digits"))
     scene.HeroMotion.combat(a,kit.skin,.31,game.IMPACT,"",0.,false)
     assert(a.wristL.global_transform.is_finite() and a.wristL.mesh==hand)
  print(race," ground error ",error)
  worst=maxf(worst,error)
 print("Footfalls ",count," worst ",worst)
 assert(worst<.003)
 print("GAIT PASS")
 quit()
