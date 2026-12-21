extends SceneTree
var game
func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.test=true
 game.set_process(false)
 call_deferred("run")

func run():
 var scene=game.district
 var a=scene.actors[0]
 var names={}
 var count=0
 var finishes={}
 for race in scene.RACES:
  for sex in 2:
   for job in scene.COMPANY:
    for form in range(1,5):
     var d=scene.Wardrobe.sample(job,form,form-1,0)
     d.parts[1].trim=count%5
     scene.dress(a,race,sex,job,d.skin,d.kit,0,[1,5,3],d.parts)
     var expected="mill_"+scene.millinery[job][form-1]+("_full" if race in ["human","dwarf"] else "_open")
     if race=="elf" and scene.millinery[job][form-1] not in ["circlet","tiara","crown","wrap","ribbon","mask"]:expected=expected.trim_suffix("_open")+"_elf"
     if scene.millinery[job][form-1] in ["hood","cowl","leaves"]:expected="mill_"+scene.millinery[job][form-1]+"_"+race
     assert(a.Hat.visible and a.Hat.mesh==scene.kit[expected])
     assert(a.Hat.get_parent()==a.Head and a.diadem.get_parent()==a.Hat)
     assert(a.diadem.visible!=a.soft_hood and a.diadem.mesh==scene.kit["diadem_"+str(form)])
     for i in a.Hat.mesh.get_surface_count():
      var shader=a.Hat.get_active_material(i)
      finishes[int(shader.get_shader_parameter("finish"))]=true
     names[expected]=true
     count+=1
     d.kit[1]=-1
     scene.dress(a,race,sex,job,d.skin,d.kit,0,[1,5,3],d.parts)
     assert(not a.Hat.visible and not a.diadem.visible)
 assert(names.size()==72 and count==560)
 for finish in [5,7,8,17,18,19]:assert(finishes.has(finish))
 print("Headgear PASS ",count," outfits, ",names.size()," meshes, finishes ",finishes.keys())
 quit()
