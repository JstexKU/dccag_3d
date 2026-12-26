extends RefCounted

# A cage can be reflected without splitting vertices at a seam. The source
# must use clockwise faces. Normals follow the final fit, including morphs.
static func build_faces(g,triangles,mirror):
 for i in range(0,triangles.size(),3):
  var a=triangles[i]
  var b=triangles[i+(2 if mirror else 1)]
  var c=triangles[i+(1 if mirror else 2)]
  var n=(g.vertices[c]-g.vertices[a]).cross(g.vertices[b]-g.vertices[a]).normalized()
  for j in [a,b,c]:
   g.indices.append(j)
   g.normals[j]+=n
 for i in g.vertices.size():g.normals[i]=g.normals[i].normalized()
