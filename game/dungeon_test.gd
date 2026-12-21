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
 var scene=game.district
 var v=scene.vault
 var grid=[]
 for z in range(-7,8):
  var row=""
  for x in range(-12,13):
   row+="#" if (z==-2 and abs(x)<6) or (abs(x)==5 and z>=0) else "."
  grid.append(row)
 assert(v.exposure("map",grid,5,-2)==7)
 for b in 11:
  game.preview=b
  for arena in [false,true]:
   game.show_arena=arena
   scene.update_world(.01)
   assert(v.flames.size()>0)
   assert(scene.light_count<=12 and scene.light_count>v.first)
  game.camp_preview=true
  scene.update_world(.01)
  assert(scene.hall.mesh==scene.kit["rest_"+str(b)])
  game.camp_preview=false
  scene.build(b,"map",grid,Vector2.ZERO)
  v.pulse(scene,1.)
  assert(v.flames.size()>0)
  for mask in range(1,16):
   for low in [false,true]:
    var mesh=scene.kit[v.block(scene,b,mask,low)]
    assert(mesh.get_surface_count()==2)
    assert(mesh.surface_get_material(1)==v.coping(b))
    if low or b==6:assert(mesh.surface_get_material(0)==v.coping(b))
    for slot in 2:
     var a=mesh.surface_get_arrays(slot)
     for uv in a[Mesh.ARRAY_TEX_UV]:assert(uv.x>=0 and uv.x<=1 and uv.y>=0 and uv.y<=1)
     for n in a[Mesh.ARRAY_NORMAL]:
      if slot==0:assert(abs(n.y)<.001)
      else:assert(n.y>=-.001)
 assert(v.panel(7,1) and not v.panel(7,2))
 scene.used=0
 v.wall(scene,6,Vector3.ZERO,0,false,3,Vector2.ZERO,"map")
 assert(scene.used==0)
 game.preview=-1
 for key in [KEY_1,KEY_2]:
  game.start=true
  game.step("new42")
  game.command("go")
  assert(game.route_wait>0)
  game.demo_key(key)
  assert(game.s.crossing.safe==(key==KEY_2) and game.route_wait==0)
  for i in 22:
   game.step("tick")
   if game.s.crossing.atFire or game.s.crossing.status=="Печать снята":break
  assert(game.s.crossing.atFire==(key==KEY_2))
  assert(game.s.crossing.status==("Тайник открыт" if key==KEY_2 else "Печать снята"))
 print("Vault PASS 11 biomes, 330 wall variants, map/arena/camp, both routes")
 quit()
