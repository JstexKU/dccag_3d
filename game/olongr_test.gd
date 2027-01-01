extends SceneTree
# Exercise the production sculpt and the hood channels without loading a level.
const Figure=preload("res://anatomy/figure.gd")
const Design=Figure.Design

func _initialize():
 var race=Design.RACES.find("olongr")
 var cuts=Design.choices("olongr",13).size()
 for sex in 2:
  for cut in cuts:
   var picks=Design.sample(race,sex)
   picks[13]=cut
   picks[14]=cut%4
   picks[4]=(cut/4)%4
   picks[7]=(cut+sex)%4
   picks[16]=cut%Design.Shape.NAMES[sex].size()
   picks[17]=cut%6
   picks[19]=cut%5
   var design=Design.new("olongr",sex,picks)
   var sculpt=Figure.new(design)
   var body=sculpt.torso()
   var left=sculpt.arm(-1)
   var right=sculpt.arm(1)
   for side in [-1,1]:
    var forearm=sculpt.bracer(side)
    assert(forearm.get_aabb().is_finite() and forearm.get_aabb().has_volume())
    var hand=sculpt.hand(side)
    var rig=preload("res://anatomy/hand_rig.gd").new(design,side)
    var v=hand.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    assert(v.size()==sculpt.finger_starts[-1] and rig.weights.size()==4*v.size())
    var closed=v.duplicate()
    rig.deform(closed,[1.,1.,1.,1.,1.])
    assert(closed[0]==v[0])
    for finger in 5:
     var travel=0.
     for i in range(sculpt.finger_starts[finger],sculpt.finger_starts[finger+1]):
      travel=maxf(travel,closed[i].distance_to(v[i]))
     assert(travel>design.palm*.1)
   var face=Figure.Portrait.new(design)
   var head=face.head()
   var crest=face.crown(true,false,"hood")
   for mesh in [body,left,right,head]:
    assert(mesh.get_aabb().is_finite() and mesh.get_aabb().has_volume())
   assert(absf(left.get_aabb().size.x-right.get_aabb().size.x)<.001)
   assert(body.get_aabb().end.y>design.heads-1.-sculpt.hip)
   if cut==15:
    assert(crest==null and face.passages.is_empty())
    continue
   assert(crest.get_aabb().has_volume())
   assert(face.passages.size()==2*(2*(5+2*(cut%4))+8))
   var tips=crest.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
   for j in range(1,face.passages.size(),2):
    var end=face.passages[j]
    assert(tips.has(Vector3(end.x,end.y,end.z)))
 print("Olongr PASS · ",cuts*2," builds, neck, shoulders, fingers and hood openings")
 quit()
