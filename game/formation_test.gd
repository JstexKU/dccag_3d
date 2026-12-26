extends SceneTree

const Formation=preload("res://formation.gd")

func _initialize():
 var trail=[Vector2(4,2),Vector2(3,2),Vector2(2,2),Vector2(2,1),Vector2(2,0)]
 for mask in 32:
  var party=[]
  var expected=[]
  for i in 5:
   var lost=bool(mask&(1<<i))
   party.append({"hp":0 if lost else 20,"dead":lost and i%2==1,"downed":lost and i%2==0})
   if not lost:expected.append(i)
  var march=Formation.order(party)
  assert(march==expected)
  for i in 5:
   for scene in ["map","town","hall3","hall5","rest","chapel","exhibit"]:
    assert(Formation.visible_in(party[i],scene)==march.has(i))
   assert(Formation.visible_in(party[i],"arena")==not party[i].dead)
  for rank in march.size():
   assert(Formation.dungeon(trail[0],trail,Vector2.ZERO,rank)==trail[rank])
   assert(Formation.street(trail[0],trail,Vector2.ZERO,rank)==trail[rank])
   assert(Formation.next_slot(party,march[rank]+1,1)==march[(rank+1)%march.size()])
   assert(Formation.next_slot(party,march[rank]-1,-1)==march[rank-1])
   if rank>0:assert(Formation.companion(rank).x!=0)
  if march.is_empty():assert(Formation.next_slot(party,0,1)==-1)
  party[2]={"hp":12,"dead":false,"downed":false}
  assert(Formation.order(party).has(2))
 assert(not Formation.walking({"hp":20,"dead":true}))
 assert(not Formation.walking({"hp":20,"downed":true}))
 print("Formation PASS: 32 party combinations")
 quit()
