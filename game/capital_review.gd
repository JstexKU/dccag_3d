extends "res://halls_review.gd"

func save_frame(path):
 var result=root.get_texture().get_image().save_png(path)
 if result!=OK:
  push_error("Could not save "+path)
  quit(1)

func run():
 game.menu=false
 game.process_mode=Node.PROCESS_MODE_DISABLED
 game.step("new42")
 game.command("city")
 var scene=game.district
 game.t=4.
 scene.update_world(0.)
 game.visible=false
 var views=[["overview",45,35,83,13],["centre",45,25,38,13],["quay",45,51,16,18],["gardens",26,8,12,9],["night",45,51,18,23]]
 for i in 9:
  var p=scene.DOORS[i]
  views.append([NAMES[i],p.x,p.y-1,12,18 if i in [3,5,7] else 13])
 views.append(["close",16,10,8,13])
 views.append(["dusk",74,24,16,20])
 views.append(["lanterns",45,24,16,23])
 views.append_array([["forum",45,27,19,12],["bazaar",30,9,21,15],["cloister",63,9,18,10],["courtyard",34,22,14,17],["harbour",30,43,22,18],["grove",26,21,13,11]])
 views.append_array([["beds",26.5,10,8,12],["lane",55.5,24,9,13],["curbs",34,14,10,11],["turn",63,14,10,14],["cross",73,14,10,12],["south",27,38,9,13]])
 views.append_array([["north",25,2,17,11],["south-bank",44,58,18,16]])
 views.append_array([["catch",23,50,9,11.],["goods",67,50,10,10.36],["bench",10.5,53,9,12.5],["market-day",16,11,14,12.],["autumn",25,22,12,16.],["outer",-10,39,22,14.],["evening",68,49,18,18.22],["brewery",74,21,17,18.34],["skiffs",23.5,50,18,19.]])
 views.append(["lamps",45,26,17,18.16])
 for phase in [["sunrise",7.25],["midday",12.],["sunset",17.6],["moonlit",23.]]:
  views.append([phase[0],45,26,15,phase[1]])
 views.append(["noon-market",16,10,14,12.])
 views.append_array([["steps",38,49,10,14],["orrery",52.5,49,11,15],["fishstairs",80,49,10,17],["guildstone",75,44,12,12],["freight",34,38,10,13]])
 views.append_array([["west-river",-11,51,23,13],["east-river",100,51,23,13],["west-lane",1,22,15,12],["side-lane",88,23,15,12]])
 var gardens=["jet","pond","basin","spout","towers","tiers"]
 for i in gardens.size():
  var f=scene.Layout.plan.fountains[i]
  views.append([gardens[i],f[0],f[1],6,13])
 views.append_array([["entry",45,-3,15,12],["watch",45,-3,13,19],["tract",45,-8,32,14],["country",-10,-10,23,11],["far-south",102,71,22,12]])
 var folder=OS.get_environment("SHOTS")
 DirAccess.make_dir_recursive_absolute(folder)
 var selection=OS.get_environment("CAPITAL_VIEWS").split(",",false)
 for v in views:
  if not selection.is_empty() and not selection.has(v[0]):continue
  scene.hour=float(v[4])
  scene.overview=v[3]==83
  scene.zoom=v[3]
  scene.focus=scene.Layout.ground(Vector2(v[1],v[2]))
  scene.warm=true
  scene.update_world(0.)
  await RenderingServer.frame_post_draw
  var start=Time.get_ticks_usec()
  var count=3 if v[0] in ["overview","centre","quay","close"] else 1
  for i in count:
   scene.update_world(0.)
   await RenderingServer.frame_post_draw
  print(v[0]," ms ",(Time.get_ticks_usec()-start)/(1000.*count)," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
  save_frame(folder.path_join(v[0]+".png"))
 # Include the normal street HUD as well as a wider crop for tall silhouettes.
 if OS.has_environment("CAPITAL_DETAILS"):
  for n in 9:
   scene.hour=[10.,13.,9.,19.,14.,17.,11.,18.,16.][n]
   scene.focus=scene.Layout.ground(scene.DOORS[n])-Vector2(0,3.54)
   scene.zoom=16
   scene.update_world(0.)
   await RenderingServer.frame_post_draw
   save_frame(folder.path_join("ward-"+NAMES[n]+".png"))
  game.visible=true
  scene.hour=14.
  scene.zoom=16
  scene.warm=false
  scene.update_world(0.)
  game.update_portraits()
  game.queue_redraw()
  await RenderingServer.frame_post_draw
  save_frame(folder.path_join("street.png"))
 quit()
