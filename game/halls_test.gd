extends "res://halls_review.gd"

func run():
 game.menu=false
 game.process_mode=Node.PROCESS_MODE_DISABLED
 game.step("new42")
 game.command("city")
 var scene=game.district
 var prefs=game.prefs_ui
 var cfg=ConfigFile.new()
 prefs.values[5]=2
 prefs.save_config(cfg)
 prefs.values[5]=0
 prefs.read_config(cfg)
 assert(prefs.values[5]==2)
 for round_id in 2:
  for n in 9:
   game.command("walk"+str(n))
   for j in 160:
    if game.s.visit:break
    game.step("tick")
   assert(game.s.visit and game.s.phase==n)
   assert(game.s.hallRanks.size()==9)
   scene.hour=23.99
   scene.update_world(.6)
   assert(scene.hour<.02)
   var panes=scene.rooms.fire.sprites.filter(func(e):return e[1]=="pane")
   var pools=scene.rooms.fire.sprites.filter(func(e):return e[1]=="spill")
   assert(panes.size()==[0,1,3,0,0,0,1,1,0][n])
   assert(pools.size()==[0,0,0,0,0,1,0,1,2][n])
   for e in panes:assert(not e[5].visible)
   for e in pools:assert(e[5].visible)
   var glass=scene.rooms.art.glazing
   assert((glass!=null)==(not panes.is_empty()))
   if glass:assert(glass.albedo_color.r<.6)
   var midnight=scene.hour
   scene.hour=13.
   scene.update_world(0.)
   for e in panes:
    assert(e[5].visible and e[5].transform.basis.z.is_equal_approx(Vector3.UP))
   if glass:
    assert(glass.albedo_color.r>.95)
    var afternoon=panes[0][5].rotation.y
    scene.hour=11.
    scene.update_world(0.)
    assert(panes[0][5].rotation.y*afternoon<0.)
   scene.hour=midnight
   game.speed=3
   scene.update_world(1.)
   assert(is_equal_approx(scene.hour,.11))
   game.speed=1
   var before=scene.hour
   scene.update_world(0.)
   assert(scene.hour==before)
   for quality in [0,1,2]:
    prefs.values[5]=quality
    scene.update_world(0.)
    assert(scene.rooms.fire.quality==quality)
    var fire=scene.rooms.fire
    assert(scene.light_count==fire.sources.size() and scene.light_count>0)
    assert(scene.light_count<=[2,5,7][quality])
    for i in scene.light_count:
     assert(fire.sources[i][3] not in ["window","candle"])
     assert(scene.lamps[i].light_energy>0. and not scene.lamps[i].shadow_enabled)
    if n==3:assert(fire.sources[0][3]=="hearth")
    if n==5:assert(fire.sources[0][3]=="forge")
    if n==8:assert(fire.sources[0][3]=="portal")
    var energy=scene.lamps[0].light_energy
    scene.update_world(0.)
    assert(energy==scene.lamps[0].light_energy)
    assert(scene.sun.shadow_enabled==(quality!=0))
    assert(scene.actors[5].root.visible)
    for i in scene.march:
     var hero=scene.actors[i]
     assert(not hero.main.visible or hero.main.get_parent()==hero.Spine)
   if n in [1,2,3,5,6]:
    # Only the presentation copy changes. Never send simulated ranks to the core.
    var original=game.s.hallRanks
    for level in [1,2,3,36]:
     game.s.hallRanks=original.duplicate()
     game.s.hallRanks[5 if n==1 else n]=level
     scene.update_world(0.)
     assert(scene.rooms.art.levels==game.s.hallRanks)
    game.s.hallRanks=original
    scene.update_world(0.)
   scene.room_click(scene.camera.unproject_position(scene.actors[5].Spine.global_position))
   scene.update_world(2.)
   assert(game.trading)
   if n==3 and round_id==0:
    game.command("down")
    var hour=scene.hour
    game.step("enter")
    assert(game.s.hallEvent=="hayloft" and scene.hour==fposmod(hour+3.,24.))
    var gold=game.s.gold
    game.step("order:9999")
    assert(not game.s.has("hallEvent") and game.s.gold==gold)
   var old=weakref(scene.rooms.root)
   var mesh=weakref(scene.rooms.root.find_children("*","MultiMeshInstance3D",true,false)[0].multimesh)
   game.command("back")
   scene.update_world(0.)
   assert(old.get_ref()==null and mesh.get_ref()==null)
   assert(scene.rooms.hand_props.is_empty() and not scene.rooms.root)
   assert(scene.capital.visible and not scene.hall.visible)
   print("ROOM PASS ",round_id," ",NAMES[n])
 print("PASS 18 visits, midnight, paused delta, settings, upgrades, host, rest, scene teardown")
 quit()
