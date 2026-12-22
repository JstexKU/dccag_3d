extends SceneTree
const Figure=preload("res://anatomy/figure.gd")
const Design=Figure.Design
const Export=preload("res://anatomy/export_review.gd")
var game
var scene

func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.test=true
 game.set_process(false)
 call_deferred("run")

func studies():
 var peak=0
 var variants=0
 for i in Design.RACES.size():
  for sex in 2:
   var p=Export.study(i,sex)
   var m=Figure.new(p).model()
   root.add_child(m)
   var face=m.get_node("Spine/Head")
   var unit=face.global_basis.y.length()
   assert(absf(face.global_position.y+unit-p.h)<.001)
   assert(is_equal_approx(p.h/unit,p.heads))
   var tris=0
   for node in m.find_children("*","MeshInstance3D",true,false):
    var mesh=node.mesh
    assert(mesh.get_aabb().has_volume())
    assert(node.global_transform.is_finite())
    var data=mesh.surface_get_arrays(0)
    assert(data[Mesh.ARRAY_VERTEX].size()==data[Mesh.ARRAY_COLOR].size())
    assert(data[Mesh.ARRAY_VERTEX].size()==data[Mesh.ARRAY_NORMAL].size())
    tris+=data[Mesh.ARRAY_INDEX].size()/3
   for side in ["L","R"]:
    var foot=m.get_node("Thigh"+side+"/Knee"+side+"/Foot"+side)
    var sole=foot.global_transform*foot.mesh.get_aabb()
    assert(absf(sole.position.y)<.012)
    var hand=m.get_node("Spine/Sleeve"+side+"/Elbow"+side+"/Wrist"+side)
    assert(hand.mesh.get_aabb().size.y<1.16)
   assert(tris<14000)
   peak=maxi(tris,peak)
   m.free()
  var design=Export.study(i,1)
  var shapes={}
  for k in 16:
   var picks=design.v.duplicate()
   picks[13]=k
   var head=Figure.Portrait.new(Design.new(design.race,1,picks))
   var hair=head.crown()
   var signature=hash(hair.surface_get_arrays(0)[0]) if hair else 0
   assert(not shapes.has(signature),design.race+" "+str(k))
   shapes[signature]=true
   variants+=1
 print("Studies PASS · 14 figures · ",variants," crowns · ",peak," triangles max")
 return true

func workshop():
 game.demo_key(KEY_ENTER)
 assert(game.edit_mode)
 var old=game.looks.duplicate(true)
 var actor=scene.actors[game.slot]
 var initial=actor.Head.mesh
 var ui=game.workshop
 game.demo_key(KEY_Y)
 assert(ui.view and ui.mode==0)
 game.demo_key(KEY_R)
 var h=game.s.party[game.slot]
 assert(ui.picks==Design.sample(Design.RACES.find(h.race),int(h.sex)))
 game.demo_key(KEY_RIGHT)
 for i in 5:game.demo_key(KEY_TAB)
 assert(ui.mode==5 and game.looks==old and actor.Head.mesh==initial)
 game.demo_key(KEY_ESCAPE)
 assert(not ui.view and game.looks==old)
 var click=InputEventMouseButton.new()
 click.pressed=true
 click.button_index=MOUSE_BUTTON_LEFT
 click.position=ui.OPEN.get_center()
 game._input(click)
 assert(ui.view)
 for key in [KEY_RIGHT,KEY_DOWN,KEY_RIGHT,KEY_D,KEY_4,KEY_TAB]:game.demo_key(key)
 assert(ui.mode==1 and is_equal_approx(ui.angle,PI))
 game.demo_key(KEY_ENTER)
 assert(not ui.view and game.looks[game.slot].size()==16)
 assert(actor.anatomy and actor.Head.mesh!=initial)
 assert(game.faces[game.slot].view.get_child(1).mesh==actor.Head.mesh)
 var actual=game.looks.duplicate(true)
 game.apply_saved_looks(JSON.parse_string(JSON.stringify({"looks":actual})))
 assert(actual==game.looks)
 game.looks=old
 scene.update_world(0.)
 assert(not actor.anatomy and actor.Head.mesh==initial)
 print("Workshop PASS · cancel, preview, confirm, portrait, serialization, legacy")
 return true

func fitting():
 var a=scene.actors[0]
 var count=0
 for i in Design.RACES.size():
  for sex in 2:
   var p=Export.study(i,sex)
   for job in scene.COMPANY:
    for form in range(1,5):
     var d=scene.Wardrobe.sample(job,form,form-1,form)
     var picks=p.v.duplicate()
     picks[6]=form%3
     picks[7]=form-1
     picks[8]=(form+sex)%3
     picks[15]=form-1
     scene.dress(a,p.race,sex,job,d.skin,d.kit,0,picks,d.parts)
     assert(a.anatomy and a.Head.get_active_material(0).shader==Figure.Studio)
     assert(a.Hat.get_parent()==a.Head and a.Hat.visible)
     assert(a.tail.visible==(p.is_tail and form!=4))
     var style={"dagger":"knives","mace":"hammer","book":"spell"}.get(d.skin,d.skin)
     scene.place(a,Vector2.ZERO,1.41,0.,.94)
     scene.HeroMotion.combat(a,style,game.IMPACT,game.IMPACT,"",0.,sex==1)
     assert(a.main.global_transform.is_equal_approx(a.wristL.global_transform))
     assert(a.off.global_transform.is_equal_approx(a.wristR.global_transform))
     assert(a.Head.global_transform.is_finite())
     count+=1
   var simple=scene.Wardrobe.sample("warrior",1,1,0)
   var kit=simple.kit.duplicate()
   for j in 4:kit[j]=-1
   scene.dress(a,p.race,sex,"warrior",simple.skin,kit,0,p.v,simple.parts)
   assert(not a.body.visible and not a.main.visible and a.KneeL.mesh.get_surface_count()==2)
   scene.dress(a,p.race,sex,"warrior",simple.skin,simple.kit,0,[1,3,2],simple.parts)
   assert(a.body.visible and not a.anatomy and a.gorget.scale==Vector3.ONE)
   assert(a.KneeL.get_active_material(0).shader!=Figure.Studio)
 print("Custom equipment PASS · ",count," outfits and 14 reversions")
 return true

func run():
 scene=game.district
 if not studies() or not workshop() or not fitting():
  quit(1)
  return
 print("Anatomy PASS")
 quit()
