extends RefCounted

# Add one shared vertex for a continuous coloured surface. Shading
# follows the final positions when the triangles are connected.
static func vertex(g,point,tint):
 g.vertices.append(point)
 g.colours.append(tint)
 g.normals.append(Vector3.ZERO)
 g.uv.append(Vector2.ZERO)
 return g.vertices.size()-1

# A cage can be reflected without splitting vertices at a seam. The source
# must use clockwise faces. Normals follow the final fit, including morphs.
static func build_faces(g,triangles,mirror,first=0):
 for i in range(0,triangles.size(),3):
  var a=first+triangles[i]
  var b=first+triangles[i+(2 if mirror else 1)]
  var c=first+triangles[i+(1 if mirror else 2)]
  var n=(g.vertices[c]-g.vertices[a]).cross(g.vertices[b]-g.vertices[a]).normalized()
  for j in [a,b,c]:
   g.indices.append(j)
   g.normals[j]+=n
 for i in range(first,g.vertices.size()):g.normals[i]=g.normals[i].normalized()
