extends SceneTree

const Figure=preload("res://anatomy/figure.gd")
const Tail=preload("res://anatomy/dragon_tail.gd")
const Design=Figure.Design

func _initialize():
 var samples=0
 for sex in 2:
  for mass in 4:
   var picks=Design.sample(Design.RACES.find("dragonkin"),sex)
   picks[7]=mass
   var anchor
   for variant in 3:
    picks[15]=variant
    var g=Figure.new(Design.new("dragonkin",sex,picks))
    var rest=g.tail().surface_get_arrays(0)
    var sweep=Tail.build(g,true).surface_get_arrays(0)
    var points=rest[Mesh.ARRAY_VERTEX]
    var weights=rest[Mesh.ARRAY_TEX_UV]
    var posed=sweep[Mesh.ARRAY_VERTEX]
    assert(points.size()==posed.size())
    var fixed=0
    var moving=0
    var bounds=AABB(points[0],Vector3.ZERO)
    for i in points.size():
     var w=weights[i].y
     assert(points[i].is_finite() and posed[i].is_finite())
     if w==0.:
      fixed+=1
      bounds=bounds.expand(points[i])
      assert(points[i].is_equal_approx(posed[i]))
     if w>.3:moving+=1
    assert(fixed>0 and moving>0)
    assert(bounds.end.y<.16*g.length and bounds.position.y<0.)
    if variant==0:anchor=bounds
    else:assert(bounds.is_equal_approx(anchor))
    samples+=1
 print("Dragonkin tails ",samples," · rest and sweep")
 quit()
