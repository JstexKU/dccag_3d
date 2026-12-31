extends SceneTree

const Figure=preload("res://anatomy/figure.gd")
const Tail=preload("res://anatomy/dragon_tail.gd")
const Design=Figure.Design

# Only the fixed root is near the hip. Check its actual edges in the
# neighbouring mesh's coordinates, including the extreme leg positions.
func touches(surface,edges,pose):
 var points=pose*edges
 for i in range(0,points.size(),3):
  for j in 3:
   if surface.intersect_segment(points[i+j],points[i+(j+1)%3]):return true
 return false

func check_seat(g,rest):
 var body=TriangleMesh.new()
 body.create_from_faces(g.torso().get_faces())
 var base=PackedVector3Array()
 var points=rest[Mesh.ARRAY_VERTEX]
 var index=rest[Mesh.ARRAY_INDEX]
 var weights=rest[Mesh.ARRAY_TEX_UV]
 for i in range(0,index.size(),3):
  if weights[index[i]].y==0.:
   for j in 3:base.append(points[index[i+j]])
 assert(touches(body,base,Transform3D.IDENTITY))
 for s in [-1,1]:
  var thigh=TriangleMesh.new()
  thigh.create_from_faces(g.leg(s).get_faces())
  for pitch in [-.58,0.,.59]:
   var pose=Transform3D(Basis.from_euler(Vector3(pitch,0,s*.046)),Vector3.RIGHT*s*g.socket)
   assert(not touches(thigh,base,pose.affine_inverse()))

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
     assert(weights[i].x== -1. and w>=0. and w<=1.)
     assert(minf(points[i].y,posed[i].y)>-g.hip)
     assert(points[i].is_finite() and posed[i].is_finite())
     if w==0.:
      fixed+=1
      bounds=bounds.expand(points[i])
      assert(points[i].is_equal_approx(posed[i]))
     if w>.3:moving+=1
    assert(fixed>0 and moving>0)
    assert(bounds.end.y<.16*g.length and bounds.position.y<0.)
    if variant==0:
     anchor=bounds
     check_seat(g,rest)
    else:assert(bounds.is_equal_approx(anchor))
    samples+=1
   picks[15]=3
   assert(Figure.new(Design.new("dragonkin",sex,picks)).tail()==null)
 print("Dragonkin tails ",samples," · rest and sweep")
 quit()
