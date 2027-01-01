extends "res://draw_review.gd"

const Bow=preload("res://bow_grip.gd")
const Design=preload("res://anatomy/design.gd")

func pose(a,u,targets=[]):
 scene.HeroMotion.Grasp.reset(a)
 scene.place(a,Vector2(640,350),1.41,0.,.94)
 scene.HeroMotion.combat(a,"bow",u,game.IMPACT,"",0.,false,targets)

func run():
 setup()
 var a=scene.actors[0]
 var worst=0.
 var tilt=0.
 var wrist=0.
 var n=0
 for race in Design.RACES:
  for sex in 2:
   var picks=Design.sample(Design.RACES.find(race),sex)
   for form in range(1,5):
    var kit=scene.Wardrobe.sample("ranger",form,1,0)
    scene.dress(a,race,sex,"ranger",kit.skin,kit.kit,0,picks,kit.parts)
    pose(a,.27)
    var shaft=a.bow_parts[3]
    assert(shaft.visible and shaft.position.y>0.)
    var error=a.wristR.global_position.distance_to(shaft.global_position)
    var angle=rad_to_deg(shaft.global_basis.z.angle_to(a.root.global_basis.z))
    var bend=rad_to_deg(a.wristL.basis.z.angle_to(Vector3.DOWN))
    var label="%s/%d/%d contact %.5f aim %.3f wrist %.3f"%[race,sex,form,error,angle,bend]
    assert(error<.001 and angle<.1 and bend<30.,label)
    worst=maxf(worst,error)
    tilt=maxf(tilt,angle)
    wrist=maxf(wrist,bend)
    n+=1
 print("Draws ",n," contact ",worst," tilt ",tilt," wrist ",wrist)
 var targets=[a.root.to_global(Vector3(0,1.16,3.8)),a.root.to_global(Vector3(-2,1.3,7.))]
 var arrow=a.bow_parts[3]
 pose(a,Bow.FREE,targets)
 assert(a.bow_parts.size()==4)
 var start=arrow.global_position
 pose(a,Bow.FREE+.00001,targets)
 assert(arrow.global_position.distance_to(start)<.002)
 for u in [.36,.42,game.IMPACT]:
  pose(a,u,targets)
  for i in targets.size():
   var shaft=a.bow_parts[3+i]
   assert(shaft.visible and shaft.mesh==arrow.mesh)
   var tip=shaft.to_global(Vector3.BACK*Bow.Arrow.LENGTH)
   if u==game.IMPACT:assert(tip.distance_to(targets[i])<.001)
   else:assert(shaft.global_basis.z.dot(targets[i]-tip)>0.)
 pose(a,game.IMPACT+.01,targets)
 assert(not arrow.visible and not a.bow_parts[4].visible)
 pose(a,.39,[targets[0]])
 assert(a.bow_parts[3]==arrow and arrow.visible and not a.bow_parts[4].visible)
 pose(a,1.)
 assert(not a.has("bow_rest") and not a.bow_parts[0].visible)
 print("Arrow PASS")
 quit()
