extends SceneTree
const Design=preload("res://anatomy/design.gd")
const Figure=preload("res://anatomy/figure.gd")

func _initialize():
 var start=Time.get_ticks_usec()
 var total=0
 for i in 7:
  var r=Design.RACES[i]
  for sex in 2:
   var base=Design.sample(i,sex)
   assert(Design.values(r,base.slice(0,16))==base)
   for k in (8 if sex else 7):
    var v=base.duplicate()
    if v.size()>16:
     for j in range(20,v.size()):v[j]=k%3
     v[16]=k
     v[17]=k%6
     v[18]=k%4
     v[19]=k%5
     if k in [1,5]:
      v[7]=1 if k==1 else 3
      v[8]=1 if k==1 else 2
    var p=Design.new(r,sex,JSON.parse_string(JSON.stringify(v)))
    assert(p.v==v)
    var g=Figure.new(p)
    for mesh in [g.torso(),g.arm(1),g.bracer(1),g.leg(1),g.shinbone(1)]:
     var bounds=mesh.get_aabb()
     assert(bounds.is_finite() and bounds.has_volume())
    total+=1
 print("BODY ",total," samples, usec ",Time.get_ticks_usec()-start)
 quit()
