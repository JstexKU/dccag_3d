extends SceneTree
var game
func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.test=true
 game.set_process(false)
 call_deferred("run")

func snapshot(a):
 var result=[]
 for node in [a.main,a.off,a.bib,a.Hat,a.cape,a.plateR,a.shinL]:
  if not node.visible:continue
  for slot in node.mesh.get_surface_count():
   var mat=node.get_active_material(slot)
   assert(mat is ShaderMaterial)
   var finish=mat.get_shader_parameter("finish")
   var pulse=mat.get_shader_parameter("enchanted")
   var dye=mat.get_shader_parameter("dye")
   var power=mat.get_shader_parameter("shine")
   assert(finish!=11. and is_finite(power) and dye.is_equal_approx(dye.clamp()))
   if pulse:assert(power>0 and power<=1.05)
   result.append([finish,pulse,dye,power])
 return result

func run():
 var scene=game.district
 var a=scene.actors[0]
 var b=scene.actors[1]
 var mats={}
 var count=0
 var spells=0
 for job in scene.COMPANY:
  for form in range(1,5):
   for m in 4:
    var d=scene.Wardrobe.sample(job,form,m,0,form)
    var race=scene.RACES[count%7]
    for part in d.parts:mats[part.material]=true
    scene.dress(a,race,m%2,job,d.skin,d.kit,0,[1,5,3],d.parts)
    var plain=snapshot(a)
    scene.dress(b,race,m%2,job,d.skin,d.kit,0,[1,5,3],d.parts)
    assert(snapshot(b)==plain)
    var e=scene.Wardrobe.sample(job,form,m,1+count%5,form)
    for part in e.parts:part.upgrade=6
    scene.dress(a,race,m%2,job,e.skin,e.kit,0,[1,5,3],e.parts)
    var lit=snapshot(a)
    assert(plain.size()==lit.size())
    for slot in lit.size():
     assert(plain[slot][0]==lit[slot][0])
     if lit[slot][1]:spells+=1
    assert(snapshot(b)==plain)
    scene.dress(a,race,m%2,job,d.skin,d.kit,0,[1,5,3],d.parts)
    assert(snapshot(a)==plain)
    count+=1
 assert(count==160 and mats.size()==16 and spells>0)
 print("Material isolation PASS ",count," sets, ",mats.size()," materials, ",spells," enchanted slots")
 quit()
