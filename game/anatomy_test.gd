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

func shared_studies(race_index):
 for sex in 2:
  var p=Export.study(race_index,sex)
  var sculpt=Figure.new(p)
  var model=sculpt.model()
  Export.articulation(model,sculpt)
  for s in [-1,1]:
   var open=sculpt.hand(s).surface_get_arrays(0)
   var points=open[Mesh.ARRAY_VERTEX]
   var starts=sculpt.finger_starts.duplicate()
   var grip=sculpt.hand(s,true).surface_get_arrays(0)
   var curled=grip[Mesh.ARRAY_VERTEX]
   assert(starts.size()==6 and starts==sculpt.finger_starts and starts[5]==points.size())
   assert(curled.size()==points.size())
   for i in starts[0]:assert(points[i]==curled[i])
   for digit in 5:
    var change=0.
    var outside=0.
    for i in range(starts[digit],starts[digit+1]):
     assert(points[i].is_finite() and curled[i].is_finite())
     change=maxf(change,points[i].distance_to(curled[i]))
     outside=maxf(outside,points[i].x*s)
    assert(change>.112)
    # In a palm-forward A-pose the thumb lies on the outer side.
    if digit==4:assert(outside>p.palm*.703)
   # A zero relative normal would be encoded as a unit vector by ArrayMesh.
   # All vertices outside the moving digit must retain their absolute normals.
   var wrist=model.find_child("WristL" if s<0 else "WristR",true,false).mesh
   assert(wrist.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED)
   var targets=wrist.surface_get_blend_shape_arrays(0)
   assert(targets.size()==5)
   for digit in 5:
    for i in points.size():
     var expected=grip if i>=starts[digit] and i<starts[digit+1] else open
     assert(targets[digit][Mesh.ARRAY_VERTEX][i].is_equal_approx(expected[Mesh.ARRAY_VERTEX][i]))
     assert(targets[digit][Mesh.ARRAY_NORMAL][i].distance_to(expected[Mesh.ARRAY_NORMAL][i])<.0002)
   var foot=sculpt.foot(s).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
   var heel=false
   var ball=false
   for v in foot:
    assert(v.y>=-.2361 and v.is_finite())
    if v.y<-.234:
     if v.z<-.06:heel=true
     if v.z>.376:ball=true
   assert(heel and ball)
  model.free()
  var shapes={}
  for k in 16:
   var picks=p.v.duplicate()
   picks[13]=k
   picks[14]=1
   var style=Figure.Portrait.new(Design.new(p.race,sex,picks))
   var crown=style.crown()
   var code=hash(crown.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]) if crown else 0
   assert(not shapes.has(code) and not style.crown(true))
   shapes[code]=true
  for age in 3:
   var picks=p.v.duplicate()
   picks[9]=age
   picks[14]=[3,2,0][age]
   var portrait=Figure.Portrait.new(Design.new(p.race,sex,picks))
   var head=portrait.head().surface_get_arrays(0)
   var moving=0
   var crease={}
   for uv in head[Mesh.ARRAY_TEX_UV]:
    if uv.x>.5:
     moving+=1
     crease[uv.y]=true
     assert(uv.y>.4 and uv.y<.56)
   assert(moving>0 and crease.size()>4)
   assert((portrait.crown(true)!=null)==(sex==0 and (not p.elf or age!=2)))
  if p.elf:elf_ears(p,sex)
 print(Design.RACES[race_index]," studies PASS · 32 hairstyles · 4 grips · toe and heel contacts · eyelids · beards")
 return true

# Ear length, elevation and sweep are separate from jaw and hair controls.
# Measure the tips in local head units, removing skull breadth from reach.
func elf_ears(p,sex):
 var cuts={}
 var faces={}
 var tips=[]
 for k in 4:
  var picks=p.v.duplicate()
  picks[4]=k
  var style=Figure.Portrait.new(Design.new(p.race,sex,picks))
  var mesh=style.head()
  var hair=style.crown()
  cuts[hash(hair.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])]=true
  var landmarks=PackedVector3Array()
  var left=Vector3.ZERO
  var right=Vector3.ZERO
  for v in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
   assert(v.is_finite())
   if v.z>.154:landmarks.append(v)
   if v.x<left.x:left=v
   if v.x>right.x:right=v
  faces[hash(landmarks)]=true
  assert(left.is_equal_approx(right*Vector3(-1.,1.,1.)))
  assert(right.x>p.head_width+.085 and right.x<p.head_width+.247)
  assert(right.y>.5 and right.y<.71 and right.z<-.16)
  tips.append(right)
 assert(cuts.size()==1 and faces.size()==1)
 for i in 4:
  if i!=1:assert(tips[1].x>tips[i].x)
  if i!=2:assert(tips[2].y>tips[i].y)
  if i!=3:assert(tips[3].z<tips[i].z)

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
   if p.shared_anatomy:
    for hand in [a.wristL,a.wristR]:
     assert(hand.get_active_material(0).shader==Figure.Studio)
     assert(hand.mesh.get_aabb().size.length()<.302)
    var armed=kit.duplicate()
    armed[0]=0
    scene.dress(a,p.race,sex,"warrior",simple.skin,armed,0,p.v,simple.parts)
    assert(a.main.visible and a.wristL.get_active_material(0).shader!=Figure.Studio)
   scene.dress(a,p.race,sex,"warrior",simple.skin,simple.kit,0,[1,3,2],simple.parts)
   assert(a.body.visible and not a.anatomy and a.gorget.scale==Vector3.ONE)
   assert(a.KneeL.get_active_material(0).shader!=Figure.Studio)
 print("Custom equipment PASS · ",count," outfits and 14 reversions")
 return true

func run():
 scene=game.district
 if not studies() or not shared_studies(0) or not shared_studies(1) or not workshop() or not fitting():
  quit(1)
  return
 print("Anatomy PASS")
 quit()
