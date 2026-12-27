extends SceneTree
var game
var cache={}
func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.test=true
 game.set_process(false)
 call_deferred("run")
func count(a):
 var result=[0,0,0,0]
 for m in a.solids:
  if not m.mesh:continue
  var x=m
  while x!=a.root and x.visible:x=x.get_parent()
  if x!=a.root:continue
  var mesh=m.mesh
  if not cache.has(mesh):
   var n=0
   for i in mesh.get_surface_count():
    assert(mesh.surface_get_primitive_type(i)==Mesh.PRIMITIVE_TRIANGLES)
    n+=maxi(mesh.surface_get_array_index_len(i),mesh.surface_get_array_len(i) if mesh.surface_get_array_index_len(i)<=0 else 0)/3
   cache[mesh]=n
  var k=0
  if m in [a.Hat,a.cape,a.diadem,a.bib,a.badge,a.plateL,a.plateR,a.shinL,a.shinR]:k=1
  if m in [a.main,a.off]:k=2
  result[k]+=cache[mesh]
  result[3]+=cache[mesh]
 return result
func run():
 var s=game.district
 game.menu=false
 game.step("new42")
 game.command("city")
 s.update_world(0.)
 for i in 5:
  var h=game.s.party[i]
  print(h.name," ",h.role," ",count(s.actors[i]))
 var totals=[]
 for i in range(5,53):
  assert(s.actors[i].anatomy and not s.actors[i].body.visible)
 var a=s.actors[0]
 for race in s.RACES:
  for sex in 2:
   for j in s.COMPANY:
    for f in range(1,5):
     var d=s.Wardrobe.sample(j,f,f-1,0)
     s.dress(a,race,sex,j,d.skin,d.kit,0,null,d.parts)
     var n=count(a)[3]
     totals.append(n)
     print("sample ",race," ",sex," ",j," ",f," ",n)
 totals.sort()
 print("Equipped heroes ",totals.size()," min ",totals.front()," mean ",totals.reduce(func(x,y):return x+y)/float(totals.size())," max ",totals.back())
 assert(totals.size()==560)
 if OS.get_environment("DCCAG_DETAIL")!="standard":
  assert(totals.front()>=900000 and totals.back()<=1100000)
 quit()
