extends SceneTree
# Run with both the default meshes and DCCAG_DETAIL=standard.
var game
var scene

func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.test=true
 game.set_process(false)
 call_deferred("run")

func triangles(piece):
 var mesh=piece.mesh
 assert(mesh.get_surface_count()==1 and mesh.get_aabb().has_volume())
 assert(piece.get_active_material(0).get_shader_parameter("relief"))
 assert(piece.global_transform.is_finite())
 return mesh.surface_get_array_index_len(0)/3

func arms():
 # Both glove exports span about .255 units across the knuckles before fitting.
 # Check the imported dimensions, including the street meshes used by citizens.
 for kit in [scene.street_kit,scene.kit]:
  for race in scene.RACES:
   var width=.255*scene.Physique.HAND_SIZE[race]
   for side in ["L","R"]:
    var grip=kit["grip_"+race+side].get_aabb()
    assert(absf(grip.size.x-width)<.003 and grip.has_point(Vector3.ZERO))
   var cuff=kit["cuff_"+race].get_aabb()
   assert(cuff.size.x<(.26 if race=="olongr" else .21))
  var brace=kit.vambrace.get_aabb()
  assert(brace.size.x<.20 and absf(brace.size.y-.359)<.003)
  assert(kit.sleeve_warrior.get_aabb().size.x<.41)
  assert(kit.item_mage3.get_aabb().size.y>2.)
 print("Arms PASS ",scene.RACES.size()," races, both hands and original staff length")

func equipment():
 var actor=scene.actors[0]
 var count=0
 var peak=0
 var molds={}
 for race in scene.RACES:
  for sex in 2:
   for job in scene.COMPANY:
    for form in range(1,5):
     var d=scene.Wardrobe.sample(job,form,form-1,form)
     d.parts[1].trim=form
     scene.dress(actor,race,sex,job,d.skin,d.kit,0,[1,3,2],d.parts)
     assert(actor.Head.get_active_material(0).get_shader_parameter("lineage")==scene.RACES.find(race)+1)
     var extra=0
     for slot in actor.reliefs:
      var n=actor.reliefs[slot]
      assert(n.get_parent()==actor[slot] and actor.solids.count(n)==1)
      if slot=="Hat":
       var helm=job in ["tank","paladin","warrior"] and scene.millinery[job][form-1]!="crown"
       assert(n.visible==helm)
       if helm:assert(n.get_active_material(0).get_shader_parameter("stone")==Color(scene.Wardrobe.INLAYS[form][2]))
      else:assert(n.visible==actor[slot].visible)
      if not n.visible:continue
      extra+=triangles(n)
     assert(extra>0 and extra<6000)
     peak=maxi(peak,extra)
     var plate=actor.reliefs.plateL
     assert(plate.mesh==actor.reliefs.plateR.mesh)
     assert(plate.mesh==molds.get_or_add(race,plate.mesh))
     count+=1
   var empty=scene.Wardrobe.sample("warrior",1,0,0)
   for i in 4:empty.kit[i]=-1
   scene.dress(actor,race,sex,"warrior",empty.skin,empty.kit,0,[1,3,2],empty.parts)
   for n in actor.reliefs.values():assert(not n.visible)
 assert(count==560 and molds.size()==7)
 print("Equipment ",count," sets, up to ",peak," added triangles")

func monsters():
 var flash=StandardMaterial3D.new()
 var peak=0
 for i in game.SPECIES.size():
  var h={"type":game.SPECIES[i],"style":game.STYLES[i],"aspect":""}
  for j in 2:scene.creature(j,h,Vector3.ZERO,0.,1.)
  var body=scene.beasts[0]
  var copy=scene.beasts[1]
  assert(not body.reliefs.is_empty() and body.reliefs.size()==copy.reliefs.size())
  body.coat(flash)
  var extra=0
  for j in body.reliefs.size():
   var n=body.reliefs[j]
   assert(n.mesh==copy.reliefs[j].mesh)
   assert(body.joints.values().has(n.get_parent()))
   assert(n.material_overlay==flash and copy.reliefs[j].material_overlay==null)
   extra+=triangles(n)
  assert(extra>0 and extra<6000)
  peak=maxi(peak,extra)
  body.coat(null)
  for phase in [0.,.18,.47,.75,1.]:
   body.animate(phase,phase,h.style,0.,0.)
   body.travel(phase,1.,true)
   for n in body.reliefs:
    assert(n.material_overlay==null and n.global_transform.is_finite())
    assert(n.global_transform.is_equal_approx(n.get_parent().global_transform))
 print("Monsters ",game.SPECIES.size()," species, up to ",peak," added triangles")

func run():
 scene=game.district
 arms()
 equipment()
 monsters()
 print("Sculpture PASS")
 quit()
