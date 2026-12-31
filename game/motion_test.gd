extends SceneTree
var game
var scene
var dump
var keys={}
var poses=0
var angles=0
var review
func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.test=true
 game.set_process(false)
 call_deferred("run")

func sample(a,tag):
 poses+=1
 var before=a.root.rotation
 for k in 8:
  a.root.rotation.y=k*TAU/8.
  for side in ["L","R"]:
   var item=a.main if side=="L" else a.off
   if not item.visible:continue
   if tag=="rest":assert(item.get_parent()==a.Spine and item.has_node("TravelMount"))
   elif a.has("drawing"):assert(item.get_parent()==a["wrist"+side] and item.global_transform.is_finite())
   else:assert(item.global_transform.is_equal_approx(a["wrist"+side].global_transform))
  assert(a.Head.global_transform.is_finite() and a.Hat.get_parent()==a.Head)
  assert(a.tail.get_parent()==a.Spine and a.cape.get_parent()==a.Spine)
  assert(a.bib.get_parent()==a.Spine)
  for side in ["L","R"]:
   assert(a["plate"+side].get_parent()==a["Sleeve"+side])
   assert(a["shin"+side].get_parent()==a["Knee"+side])
  angles+=1
 a.root.rotation=before
 if dump:
  for w in [a.main,a.off]:
   if not w.visible:continue
   for head in [a.Head,a.Hat,a.Ears,a.Horns,a.Beard,a.diadem]:
    if not head.visible or not head.mesh:continue
    var m=head.global_transform.affine_inverse()*w.global_transform
    var values=[]
    for col in [m.basis.x,m.basis.y,m.basis.z,m.origin]:
     values.append_array([col.x,col.y,col.z])
    dump.store_line(JSON.stringify([tag,keys[a.bow_rest if w==a.main and a.has("bow_rest") else w.mesh],keys[head.mesh],values]))
 if review and tag in ["walk0","attack2","block","rest"]:
  var tr=a.root.transform
  a.root.rotation=Vector3.ZERO
  a.root.position=Vector3.ZERO
  a.root.scale=Vector3(a.width,1.,1.)
  review.emit_meshes(a.root,3.54)
  a.root.transform=tr

func run():
 scene=game.district
 game.menu=false
 game.command("go")
 for i in 300:
  if game.s.combat:break
  game.step("tick")
 assert(game.s.combat)
 game.action={}
 for key in scene.kit:keys[scene.kit[key]]=key
 if OS.has_environment("DCCAG_CONTACTS"):
  dump=FileAccess.open(OS.get_environment("DCCAG_CONTACTS"),FileAccess.WRITE)
 var show=OS.has_environment("DCCAG_RENDER")
 if show:
  review=load("res://turntable.gd").new()
  review.f=FileAccess.open(OS.get_environment("DCCAG_RENDER"),FileAccess.WRITE)
 var a=scene.actors[0]
 var h=game.s.party[0]
 for race in scene.RACES:
  for sex in 2:
   for j in scene.COMPANY.size():
    if show and j!=[2,1,5,4,7,3,0][scene.RACES.find(race)]:continue
    var job=scene.COMPANY[j]
    var form=1+(j+2*sex+scene.RACES.find(race))%4
    var d=scene.Wardrobe.sample(job,form,form-1,0)
    h.race=race
    h.sex=sex
    h["class"]=job
    h.skin=d.skin
    h.gear=d.kit.slice(0,4)
    h.forms=d.kit.slice(4)
    h.wardrobe=d.parts
    game.action={}
    scene.update_world(0.)
    var tailed=race in ["beastman","dragonkin","demonkin"] and int(a.design.v[15])!=3
    assert(a.design.race==race and not a.stone.visible and a.tail.visible==tailed,race)
    assert(a.main.visible and a.main.mesh==scene.kit["item_"+job+str(form)])
    for k in 4:
     a.phase=k*PI*.5
     a.amount=1.
     scene.pose(a,a.root.position,.0)
     scene.carry(a,sin(a.phase),sin(game.t*2.3))
     sample(a,"walk"+str(k))
    a.amount=0.
    var style={"mace":"hammer","book":"spell","dagger":"knives"}.get(d.skin,d.skin)
    game.action={"a":{"hero":true,"id":0,"style":style},"lineup":game.s.enemies,"at":0.,"duration":1.,"src":game.hero_pos(0),"targets":[Vector2(897,390)],"before":game.s.party,"wounds":{}}
    var times=[.18,.33,.48,.64,.78]
    for k in times.size():
     game.t=times[k]
     scene.update_world(.01)
     sample(a,"attack"+str(k))
    game.action.a={"hero":false,"id":-5,"victim":0,"outcome":"block","style":"blade"}
    game.action.src=game.foe_pos(0)
    game.action.targets=[game.hero_pos(0)-Vector2(0,48)]
    game.t=.60
    scene.update_world(.01)
    sample(a,"block")
    game.action={}
    game.preview=0
    game.camp_preview=true
    scene.update_world(.01)
    assert(a.has("stowed") and not a.wristL.mesh.has_meta("grasp"))
    sample(a,"rest")
    game.preview=-1
    game.camp_preview=false
 if dump:dump.close()
 if show:
  review.f.close()
  review.free()
 if not show and not dump:
  choreography(a,h)
  bestiary()
 print("Motion PASS · ",poses," poses · ",angles," angles")
 quit()

func bestiary():
 var enemies=game.s.enemies
 game.demo=1
 for i in game.SPECIES.size():
  var kind=game.SPECIES[i]
  var style=game.STYLES[i]
  game.s.enemies=[{"id":1,"type":kind,"aspect":"","style":style,"target":false}]
  game.action={"a":{"hero":false,"id":1,"style":style},"lineup":game.s.enemies,"at":0.,"duration":1.,"src":game.foe_pos(0),"targets":[Vector2(161,330)],"before":game.s.party,"wounds":{}}
  for u in [.18,.47,.75]:
   game.t=u
   game.demo_start=u-.37-u*1.14
   game.book=i
   scene.update_world(0.)
   var mob=scene.beasts[0]
   assert(mob.kind==kind and mob.visible)
   var pose={}
   for key in mob.joints:pose[key]=mob.joints[key].transform
   var lift=mob.position.y-.073
   game.book=-1
   scene.update_world(0.)
   assert(scene.scene_id=="arena" and mob.visible)
   assert(absf(mob.position.y-.07-lift)<.0001,str(kind))
   for key in pose:assert(mob.joints[key].transform.is_equal_approx(pose[key]),str(kind,key))
 game.action={}
 game.s.enemies=enemies
 print("Bestiary PASS · 38 attacks × 3 phases")

func choreography(a,h):
 # The same game time must reproduce the pose and the same blink after a pause.
 game.action={}
 h.race="elf"
 game.t=1.5
 scene.update_world(0.)
 assert(a.blink>.95 and not a.eyes.is_empty())
 for eye in a.eyes:assert(eye.get_shader_parameter("blink")==a.blink)
 var head=a.Head.global_transform
 var wrist=a.wristL.global_transform
 scene.update_world(0.)
 assert(a.Head.global_transform.is_equal_approx(head))
 assert(a.wristL.global_transform.is_equal_approx(wrist))
 game.t=2.2
 scene.update_world(0.)
 assert(a.blink==0. and not a.Head.global_transform.is_equal_approx(head))
 assert(scene.HeroMotion.blink(1.5,1)==0.)

 var draws=0
 for race in scene.RACES:
  for sex in 2:
   for form in range(1,5):
    var kit=scene.Wardrobe.sample("ranger",form,0,0)
    scene.dress(a,race,sex,"ranger",kit.skin,kit.kit,0,null,kit.parts)
    var ready
    for u in [0.,.25,.44,1.]:
     a.wristL.rotation=a.gripL
     a.wristR.rotation=a.gripR
     scene.place(a,game.hero_pos(0),1.41,0.,.94)
     scene.HeroMotion.combat(a,"bow",u,game.IMPACT,"",0.,false)
     var fingers=a.main.to_local(a.wristR.global_position)
     if u==0.:ready=a.main.global_transform
     if u==1.:assert(a.main.global_transform.is_equal_approx(ready))
     if u==.25:
      # Full draw moves the nock toward the archer while tips stay fixed.
      assert(a.has("bow_rest") and fingers.distance_to(scene.HeroMotion.STRING_GRIP+Vector3.FORWARD*.31)<.001,race)
      draws+=1
     if u==.44:assert(fingers.distance_to(scene.HeroMotion.STRING_GRIP)>.10)
 print("Choreography PASS · pause, blink, ",draws," bow grips, release and recovery")
