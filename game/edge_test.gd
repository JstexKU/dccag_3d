extends SceneTree
var game
var scene
var contacts=0
var peak=0.
var nearby=0.

func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.test=true
 game.set_process(false)
 call_deferred("run")

# Sample an actual edge vertex at the belly of the axe or about 70% of
# the way from guard to tip. Both edges can be curved away from the shaft.
func edge_point(mesh,axe,leading):
 var reach=.784 if axe else lerpf(.172,mesh.get_aabb().end.y,.7)
 var point=Vector3.ZERO
 var best=-INF
 for i in mesh.get_surface_count():
  for p in mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
   if absf(p.y-reach)>.04 or absf(p.z)>.012:continue
   if p.x*leading>best:
    point=p
    best=p.x*leading
 assert(is_finite(best))
 return point

func pose(a,side,u):
 game.t=game.action.at+u*game.action.duration
 a.wristL.rotation=a.gripL
 a.wristR.rotation=a.gripR
 scene.place(a,game.attack_pos(game.hero_pos(0)),1.41,0.,.94)
 scene.HeroMotion.idle(a,game.t,0,.58)
 scene.HeroMotion.combat(a,game.action.a.style,u,game.IMPACT,"",0.,game.action.a.critical)
 var weapon=a.main if side=="L" else a.off
 assert(weapon.visible and weapon.global_transform.is_equal_approx(a["wrist"+side].global_transform))
 return weapon.global_transform

func check_cut(a,side,point,leading):
 var contact=game.IMPACT+(scene.HeroMotion.SECOND_CUT_DELAY if side=="R" else 0.)
 for offset in [-.01,0.,.01]:
  var u=contact+offset
  var before=pose(a,side,u-.005)*point
  var mid=pose(a,side,u)
  var after=pose(a,side,u+.005)*point
  # Ignore sliding along the blade. The transverse velocity must point
  # towards the leading edge even on the mirrored second swing.
  var shaft=mid.basis.y.normalized()
  var travel=(after-before).slide(shaft)
  var edge=(mid.basis.x*leading).slide(shaft)
  var error=rad_to_deg(edge.angle_to(travel))
  assert(travel.length()>.02)
  if offset==0.:
   peak=maxf(peak,error)
   contacts+=1
  nearby=maxf(nearby,error)

func run():
 scene=game.district
 var a=scene.actors[0]
 game.action={"a":{"hero":true},"at":1.31,"duration":.79,"targets":[Vector2(897,390)]}
 for job in scene.COMPANY:
  for form in range(1,5):
   var kit=scene.Wardrobe.sample(job,form,0,0)
   if kit.skin not in ["blade","axe","knives","dagger"]:continue
   game.action.a.style="knives" if kit.skin=="dagger" else kit.skin
   var mesh=scene.kit["item_"+job+str(form)]
   for side in (["L","R"] if kit.skin=="knives" else ["L"]):
    var leading=1. if side=="L" else -1.
    var point=edge_point(mesh,kit.skin=="axe",leading)
    for race in scene.RACES:
     for sex in 2:
      scene.dress(a,race,sex,job,kit.skin,kit.kit,0,null,kit.parts)
      assert((a.main if side=="L" else a.off).mesh==mesh)
      for critical in [false,true]:
       game.action.a.critical=critical
       check_cut(a,side,point,leading)
 print("Edge contacts ",contacts," · peak %.2f° · near contact %.2f°"%[peak,nearby])
 assert(contacts>0 and peak<5. and nearby<10.)
 print("Cutting edges PASS")
 quit()
