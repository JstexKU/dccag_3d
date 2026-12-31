extends RefCounted

static func plates(g,first,length,collar):
 var faces=PackedVector3Array()
 for i in range(first,g.indices.size()):
  faces.append(g.vertices[g.indices[i]])
 var skin=TriangleMesh.new()
 skin.create_from_faces(faces)
 for row in 4:
  var y=length+.224+.097*row
  var width=collar*(.752-.046*row)
  var contour=[]
  for uv in [Vector2(-1,.042),Vector2(0,.066),Vector2(1,.042),Vector2(.82,-.024),Vector2(0,-.061),Vector2(-.82,-.024)]:
   var p=Vector3(uv.x*width,y+uv.y,0)
   var hit=skin.intersect_segment(p+Vector3.BACK*2,p+Vector3.FORWARD)
   if hit.is_empty():break
   contour.append(hit.position+Vector3.BACK*.015)
  if contour.size()==6:
   var ridge=contour[1].lerp(contour[4],.54)+Vector3.BACK*.034
   g.panel(contour,ridge,g.light.lerp(g.skin,.56+.085*row),Vector3.BACK,.065)
