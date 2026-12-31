extends SceneTree

var game
func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.test=true
 game.set_process(false)
 call_deferred("run")

func run():
 game.set_process(false)
 game.menu=false
 game.start=false
 var scene=game.district
 var party=game.s.party
 game.s.town=true
 party[3].injury="wound"
 party[0].race="olongr"
 party[1].race="dwarf"
 party[3].race="dwarf"
 party[4].race="olongr"
 for i in 5:
  party[i].dead=i==2
  party[i].downed=i<3
  party[i].hp=0 if i<3 else 20
  party[i].max=100-i
 scene.update_world(.016)
 assert(scene.scene_id=="town")
 for i in 5:assert(scene.actors[i].anatomy)
 assert(scene.march==[3,4])
 assert(not scene.actors[2].root.visible)
 for i in 2:
  var b=scene.actors[i]
  var a=scene.actors[i+3]
  assert(b.root.visible and not b.shade.visible and not b.main.visible)
  assert(b.Spine.global_position.distance_to(a.SleeveR.global_position)<.75)
  assert(b.Head.global_position.y>b.wristL.global_position.y)
  assert(not a.off.visible)
 var patient=scene.actors[0]
 var host=scene.actors[3]
 var original=scene.evacuation.poses[patient.root]
 var shield=scene.evacuation.visibility[host.off]
 scene.evacuation.restore()
 assert(not patient.root.visible and host.off.visible==shield)
 assert(patient.root.transform.is_equal_approx(original))
 game.s.town=false
 game.s.combat=false
 game.s.grid=[]
 for y in 15:game.s.grid.append(".".repeat(25))
 scene.update_world(.016)
 assert(scene.scene_id=="map" and patient.root.visible)
 assert(is_equal_approx(patient.root.scale.y,patient.size))
 game.rest_until=game.t+3.
 scene.update_world(.016)
 assert(scene.scene_id=="rest" and not scene.actors[2].root.visible)
 for i in 2:
  var b=scene.actors[i]
  assert(b.root.visible and not b.main.visible and not b.shade.visible)
  assert(absf(b.Head.global_position.z-.43)<.02)
  assert(b.Head.global_position.y>b.Spine.global_position.y)
  assert(b.root.global_basis.z.normalized().is_equal_approx(Vector3.UP))
 var head=patient.Head.global_position
 game.t+=.5
 scene.update_world(.016)
 assert(not patient.Head.global_position.is_equal_approx(head))
 party[4].downed=true
 party[4].hp=0
 scene.update_world(.016)
 var extra=scene.actors[4]
 assert(extra.root.visible and extra.Spine.global_position.z>1.5)
 assert(not scene.actors[2].root.visible)
 party[4].downed=false
 party[4].hp=20
 game.rest_until=-1.
 party[4].dead=true
 scene.update_world(.016)
 assert(patient.root.visible and not scene.actors[1].root.visible)
 assert(not scene.actors[4].root.visible)
 party[1].rescueRank=0
 party[0].rescueRank=1
 scene.update_world(.016)
 assert(not patient.root.visible and scene.actors[1].root.visible)
 party[4].dead=false
 party[0].downed=false
 party[0].hp=10
 party[1].dead=true
 scene.update_world(.016)
 assert(scene.march==[0,3,4] and patient.root.visible and patient.shade.visible)
 assert(not scene.actors[1].root.visible and scene.evacuation.poses.is_empty())
 assert(check_conditions(scene,patient,party[0]))
 for player in game.tracks.values():player.stop()
 await create_timer(.35).timeout
 print("Evacuation and condition poses PASS")
 quit()

func check_conditions(scene,a,h):
 h.injury=""
 h.hp=h.max
 h.stress=0
 game.t=.55
 a.amount=0.
 a.off.visible=false
 scene.update_world(0.)
 var spine=a.Spine.transform
 var head=a.Head.transform
 var arm=a.SleeveR.transform
 h.stress=70
 scene.update_world(0.)
 assert(a.Head.rotation.y>head.basis.get_euler().y+.25)
 h.stress=0
 h.hp=h.max*.25
 scene.update_world(0.)
 assert(a.Head.rotation.x>head.basis.get_euler().x+.1)
 h.hp=h.max
 h.injury="wound"
 scene.update_world(0.)
 var hand=a.Spine.to_local(a.wristR.global_position)
 assert(hand.distance_to(Vector3(.055,.185,.225))<.035)
 h.injury=""
 scene.update_world(0.)
 assert(a.Spine.transform.is_equal_approx(spine))
 assert(a.Head.transform.is_equal_approx(head))
 assert(a.SleeveR.transform.is_equal_approx(arm))
 a.amount=1.
 a.phase=PI*1.5
 scene.HeroMotion.walk(a)
 var height=a.root.position.y
 scene.HeroMotion.walk(a,"fracture")
 assert(a.root.position.y<height-.03)
 a.phase=0.
 scene.HeroMotion.walk(a)
 var swing=a.SleeveL.rotation.x
 scene.HeroMotion.walk(a,"burn")
 assert(a.SleeveL.rotation.x<swing-.15)
 return true
