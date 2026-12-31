extends "res://halls_review.gd"

# Exercise one full round trip for every walker with the real rig and props.
func run():
 game.menu=false
 game.process_mode=Node.PROCESS_MODE_DISABLED
 game.step("new42")
 game.command("city")
 var scene=game.district
 for n in [0,1,3,5,6,7]:
  game.command("walk"+str(n))
  for step in 160:
   if game.s.visit:break
   game.step("tick")
  assert(game.s.visit and game.s.phase==n)
  scene.hour=19. if n==3 else 13.
  scene.update_world(0.)
  var stops=scene.daily.STOPS[n]
  for k in stops.size():
   var j=2 if n==0 else (4 if n==3 else k)
   var a=scene.actors[6+j]
   var previous=Vector2.ZERO
   var states={}
   var reached=[false,false]
   for tick in 101:
    game.t=tick*.22
    scene.daily.visit(scene,a,n,j,.22)
    var point=Vector2(a.root.position.x,a.root.position.z)
    assert(absf(point.x)>3.5 and absf(point.x)<8. and point.y<4.)
    if tick:assert(point.distance_to(previous)<.52)
    for i in 2:
     if point.distance_to(stops[k][i])<.001:reached[i]=true
    states[a.activity]=true
    previous=point
   assert(reached.all(func(v):return v))
   assert(states.has("Идёт") and states.has(stops[k][3]))
   scene.update_world(0.)
   var paused=a.root.transform
   scene.update_world(0.)
   assert(a.root.transform.is_equal_approx(paused))
  scene.hour=4.
  scene.update_world(0.)
  assert(scene.actors[5].root.visible)
  game.command("back")
  scene.update_world(0.)
  print("ROUTE PASS ",NAMES[n])
 quit()
