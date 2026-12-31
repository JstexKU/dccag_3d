extends SceneTree
const Halls=preload("res://halls.gd")

func measure(n,ranks):
 var hall=Halls.new()
 var room=Node3D.new()
 var saved=ranks.duplicate()
 hall.build(room,n,ranks)
 assert(saved==ranks and hall.batches.is_empty())
 var count=0
 for node in room.find_children("*","MultiMeshInstance3D",true,false):
  count+=node.multimesh.instance_count
 var result=[count,hall.effects.size(),hall.floor_tint]
 room.free()
 return result

func _initialize():
 for n in 9:
  var blank=[0,0,0,0,0,0,0,0,0]
  var first=measure(n,blank)
  var last=first
  for rank in [1,2,3,5,8,36,99]:
   var current=measure(n,[0,0,rank,rank,0,rank,rank,0,0])
   if n in [2,3,5,6]:
    assert(current!=last)
    if rank<=8:assert(current[0]>last[0],str([n,rank,last,current]))
   if rank==99:assert(current[0]==last[0] and current[1]==last[1])
   last=current
  assert(first!=last and first==measure(n,blank))
  print("UPGRADE PASS ",n," instances ",first[0]," -> ",last[0])
 quit()
