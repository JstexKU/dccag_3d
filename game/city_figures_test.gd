extends SceneTree
var game
func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.test=true
 game.persistent=false
 game.set_process(false)
 call_deferred("run")

func capture(label):
 game.update_portraits()
 if not OS.has_environment("DCCAG_CITY_SHOTS"):return
 game.queue_redraw()
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("DCCAG_CITY_SHOTS").path_join(label+".png"))

func run():
 game.menu=false
 game.step("new42")
 game.command("city")
 var scene=game.district
 scene.hour=12.
 scene.update_world(.016)
 var heights=[]
 var jackets={}
 var hems={}
 var hats={}
 for i in scene.actors.size():
  var a=scene.actors[i]
  assert(a.anatomy and not a.body.visible)
  assert(is_equal_approx(a.root.scale.y,a.design.h*scene.Anatomy.WORLD_SCALE/1.8))
  if i<5:heights.append(a.root.scale.y)
  elif i in [41,42,43,44,53,54]:assert(a.main.visible and a.bib.visible)
  else:
   assert(a.Spine.material_overlay and a.shoeL.visible)
   assert(a.garment.visible and a.garment.get_parent()==a.Spine)
   if i in range(45,51):assert(not a.get("skirt"))
   if a.get("bonnet"):
    assert(a.bonnet.get_parent()==a.Head and a.bonnet.visible)
    hats[i]=a.bonnet.mesh
   if a.get("puffL"):assert(a.puffL.get_parent()==a.SleeveL and a.puffR.get_parent()==a.SleeveR)
   if a.has("skirt") and a.skirt.visible:
    assert(a.skirt.mesh.has_meta("articulated_hem"))
    assert(a.skirt.scale.is_equal_approx(a.Spine.scale))
    hems[i]=a.skirt.mesh
   jackets[i]=a.garment.mesh
   continue
  assert(not a.has("garment") or not a.garment.visible)
 var walker=scene.actors[7]
 assert(walker.skirt.visible and walker.skirt.get_parent()==walker.ThighL.get_parent())
 assert(not hats.is_empty())
 await capture("street")
 for n in [3,4,8]:
  game.command("walk"+str(n))
  for j in 160:
   if game.s.visit:break
   game.step("tick")
  assert(game.s.visit and game.s.phase==n)
  scene.hour=18.5
  scene.update_world(0.)
  game.t+=1.
  scene.update_world(.016)
  if n==3:
   for frame in 40:scene.update_world(.1)
  for i in range(5,6+scene.indoor_count):
   var a=scene.actors[i]
   if n==8:
    # Guards reuse the sleeve nodes, but must replace any town fabric.
    for sleeve in ["puffL","puffR"]:
     assert(a[sleeve].visible and a[sleeve].mesh.get_meta("armor_sleeve","")=="tank")
    for key in ["garment","bonnet","skirt"]:
     assert(not a.get(key) or not a[key].visible)
   assert(a.root.visible and a.anatomy)
   assert(is_equal_approx(a.root.scale.y,a.size))
  await capture("shop"+str(n))
  assert(game.faces[5].view.get_child(1).mesh==scene.actors[5].Head.mesh)
  game.command("back")
  scene.update_world(.016)
  assert(walker.skirt.visible)
  for i in hats:assert(scene.actors[i].bonnet.visible and scene.actors[i].bonnet.mesh==hats[i])
  for i in hems:
   var a=scene.actors[i]
   assert(a.skirt.visible and a.skirt.mesh==hems[i])
   assert(a.skirt.transform.is_equal_approx(Transform3D(Basis.from_scale(a.Spine.scale),a.Spine.position)))
  for i in jackets:assert(scene.actors[i].garment.mesh==jackets[i] and scene.actors[i].garment.visible)
 game.start=true
 game.step("new42")
 game.command("go")
 scene.update_world(.016)
 for i in 5:assert(is_equal_approx(scene.actors[i].root.scale.y,heights[i]))
 await capture("map")
 game.queue_free()
 await process_frame
 await process_frame
 print("City figures PASS")
 quit()
