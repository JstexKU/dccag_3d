extends SceneTree
var game
func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.test=true
 game.set_process(false)
 call_deferred("run")

func run():
 game.menu=false
 game.command("city")
 var scene=game.district
 assert(game.trail.size()==5)
 scene.hour=0.
 scene.update_world(0.)
 assert(scene.city_paints.size()>0 and scene.cut_centres.size()==5)
 assert(scene.city_paints[0].get_shader_parameter("walkers")==scene.cut_centres)
 for i in range(5,scene.actors.size()):
  var a=scene.actors[i]
  var last=scene.daily.sample(a,i,0.)
  var activities={}
  for k in range(1,1441):
   var p=scene.daily.sample(a,i,k/60.)
   assert(last.distance_to(p)<1.64,str([i,k,last,p]))
   for door in scene.DOORS:
    assert(absf(p.x-door.x)>3.6 or absf(p.z-door.y+2)>2.24,str([i,p,door]))
   if p.z>48 and p.z<53:
    var bridge=false
    for x in [4,16,30,45,59,74,84]:
     if absf(p.x-x-.5)<.92:bridge=true
    var jetty=i>=51 and absf(p.x-(23.5 if i==51 else 67.))<.02 and p.z<=49.35
    assert(bridge or jetty,str([i,p]))
   activities[a.activity]=true
   last=p
  if i<41:assert(activities.size()==4)
  if i==scene.daily.TRAVELLER:
   assert(activities.has("В пути") and activities.has("Дома"))
  elif i>=scene.daily.WATCH:
   assert(activities.size()==1 and activities.has("Караул"))
  elif i>=45:assert(activities.has("Отдых" if i<51 else ("Рыбалка" if i==51 else "Разгрузка")))
 for minute in 1440:
  game.t+=.5
  scene.update_world(.5)
  if minute in [719,1379]:
   var total=0
   for i in range(5,scene.actors.size()):
    if scene.actors[i].root.visible:total+=1
   assert(total==(51 if minute==719 else 14),str(total))
 assert(minf(scene.hour,24.-scene.hour)<.01)
 scene.overview=true
 scene.update_world(0.)
 assert(scene.cut_centres.is_empty())
 scene.overview=false
 print("Day PASS · 51 residents, 1440 minutes, bridges, facades, roof uniforms")
 for n in 9:
  game.command("walk"+str(n))
  for j in 160:
   if game.s.visit:break
   game.step("tick")
  assert(game.s.visit and game.s.phase==n)
  for h in [4.,12.,18.5,23.,4.]:
   scene.hour=h
   scene.update_world(0.)
   if n==3:
    for frame in 44:scene.update_world(.1)
   assert(scene.cut_centres.is_empty() and scene.actors[5].root.visible)
   var expected=2
   if n==0:expected=3 if h==12. else (2 if h==18.5 else 1)
   if n in [1,5,6] and h in [4.,23.]:expected=1
   if n==3:expected=2 if h==4. else (4 if h==12. else 8)
   if n==4:expected=10 if h>=6. and h<21. else 4
   for i in range(6,scene.actors.size()):assert(scene.actors[i].root.visible==(i<6+expected))
   if n==3:
    assert((game.now in game.SETLIST) if expected==8 else game.now=="inn")
    if expected==8:assert(scene.daily.trio.props.size()==3)
   if n==4 and expected==10:
    game.t=.1
    scene.update_world(0.)
    var z=scene.actors[7].root.position.z
    game.t=.71
    scene.update_world(0.)
    assert(scene.actors[7].root.position.z>z+.5)
  game.demo_key(KEY_E)
  scene.update_world(2.)
  assert(game.trading)
  game.demo_key(KEY_ESCAPE)
  game.command("back")
  scene.update_world(0.)
  assert(game.trail.size()==5 and not game.s.visit)
 print("Interiors PASS · 9 hosts, 45 shifts, music, sparring, exits")
 quit()
