extends SceneTree
func _initialize():
 var game=load("res://main.tscn").instantiate()
 var layouts=JSON.parse_string(FileAccess.get_file_as_string("res://articulation.json"))
 var output={}
 for i in game.SPECIES.size():
  var name_id=game.SPECIES[i]
  var body=preload("res://monster.gd").new()
  var links={}
  var kit={}
  for key in layouts[name_id]:
   kit["mob_"+name_id+("" if key=="core" else "__"+key)]=BoxMesh.new()
   if key!="core":links[key]=[]
  body.build(name_id,layouts[name_id],kit)
  for state in ["idle","walk","chase","attack","hurt","block","fall"]:
   for j in 12:
    var t=j/12.
    var hurt=sin(PI*t) if state in ["hurt","block"] else 0.
    body.animate(3.2*t,t if state=="attack" else 0.,game.STYLES[i],hurt,t*12./11. if state=="fall" else 0.)
    if state=="block" and links.has("armR"):body.joints.armR.rotation.x-=.95*hurt
    if state in ["walk","chase"]:body.travel(t,1.,state=="chase")
    for key in links:
     var m=body.joints[key].transform
     var row=[]
     for col in [m.basis.x,m.basis.y,m.basis.z,m.origin]:
      row.append_array([col.x,col.y,col.z])
     links[key].append(row)
  output[name_id]=links
  body.free()
 game.press.free()
 game.free()
 var file=FileAccess.open(OS.get_environment("DCCAG_POSES"),FileAccess.WRITE)
 file.store_string(JSON.stringify(output))
 file.close()
 quit()
