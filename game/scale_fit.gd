extends RefCounted

# Fit a garment section to the points *between* its rings. A bounding
# box misses the diagonal ridges on the outside of a dragonkin limb.
# Rows use Facets.loft's [y, rx, rz, z, x] convention, ascending in y.
static func enclose(node,rows,facets,side,limit=INF):
 var points=node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var chord=cos(PI/facets)
 var outward=0. if side=="" else (-1. if side=="L" else 1.)
 for v in points:
  if v.y<rows[0][0] or v.y>rows[-1][0]:continue
  var i=1
  while rows[i][0]<v.y:i+=1
  var lo=rows[i-1]
  var hi=rows[i]
  var t=inverse_lerp(lo[0],hi[0],v.y)
  var x=v.x-lerpf(lo[4],hi[4],t)
  var z=v.z-lerpf(lo[3],hi[3],t)
  var w=lerpf(lo[1],hi[1],t)
  var d=lerpf(lo[2],hi[2],t)
  var factor=Vector2(x/w,z/d).length()/chord
  if factor<=1.:continue
  # Only the two neighbouring sections move. Bias the extra cloth to
  # the scaled side, keeping the inside of a greave clear of the other leg.
  var dw=w*(factor-1.)+.001
  var dd=d*(factor-1.)+.001
  for r in [lo,hi]:
   if outward*x>0.:
    r[1]+=dw*.75
    r[4]+=outward*dw*.25
   else:r[1]+=dw
   r[1]=minf(r[1],limit+outward*r[4])
   r[2]+=dd
