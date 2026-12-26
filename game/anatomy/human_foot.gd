extends RefCounted

# The same indexed cage and ankle pivot on both sides. Fit the heel and
# metatarsal widths independently, keeping the plantar contacts at y=-.236.
const Cage=preload("res://anatomy/human_foot_data.gd")

static func build(g,s):
 var p=g.p
 var length=1.008 if p.female else 1.024
 var width=p.foot/.4176
 var heel=.88 if p.female else .84
 var soft=clampf((p.mass-.89)/.35,0.,1.)
 var sole=p.skin.lerp(Color("cf7b69").srgb_to_linear(),.11)
 for i in range(0,Cage.POINTS.size(),3):
  var x=Cage.POINTS[i]*.00001
  var h=Cage.POINTS[i+1]*.00001
  var t=Cage.POINTS[i+2]*.00001
  var front=smoothstep(.22,.69,t)
  var ankle=smoothstep(.248,.447,h)
  var lateral=lerpf(heel,1.,front)+.036*soft
  # The first metatarsal follows the medial arch. Align the toe fan
  # under the shin without straightening the asymmetric heel.
  var medial=1.-smoothstep(-.123,.059,x)
  var arch=exp(-pow((t-.404)/.159,2.))*medial
  var lift=arch*(.043-.019*soft)*(1.-smoothstep(.056,.263,h))
  var pad=lerpf(.01555,.0058,smoothstep(.19,.62,t))
  var y=(h-pad)*(.925 if p.female else .973)+lift
  y+=.012*front*smoothstep(.06,.206,h)*(1.-smoothstep(.58,.8,t))
  var z=t*length-.252+.042*ankle
  var dx=(x-.033*front+.012*ankle)*width*lateral
  # Hide the cut plane inside the ankle throughout plantar flexion.
  # The blend starts above the calcaneus and leaves the instep intact.
  y-=.085*ankle
  dx*=1.-.39*ankle
  z=lerpf(z,-.018,.53*ankle)
  var v=Vector3(s*dx,maxf(.0,y)-.236,z)
  g.vertices.append(v)
  g.normals.append(Vector3.ZERO)
  g.colours.append(sole.lerp(p.skin,smoothstep(.023,.096,h)))
  g.uv.append(Vector2.ZERO)
 preload("res://anatomy/indexed_surface.gd").build_faces(g,Cage.TRIANGLES,s<0)
 for i in g.vertices.size():
  var v=g.vertices[i]
  var n=g.normals[i].normalized()
  var radial=Vector3(v.x,.0,v.z+.024).normalized()
  var blend=smoothstep(-.123,.013,v.y)*smoothstep(.2,.8,n.dot(radial))
  g.normals[i]=n.lerp(radial,.84*blend).normalized()
 # Project each nail to the dorsal surface of its own distal phalanx.
 for nail in 5:
  var prev=[]
  for j in 4:
   var row=[]
   for k in 5:
    var i=((nail*4+j)*5+k)*5
    var a=g.vertices[Cage.NAILS[i]]
    var b=g.vertices[Cage.NAILS[i+1]]
    var c=g.vertices[Cage.NAILS[i+2]]
    var point=a+(b-a)*Cage.NAILS[i+3]*.00001+(c-a)*Cage.NAILS[i+4]*.00001
    point.y+=.003-.000325*(k-2)*(k-2)
    row.append(point)
   if j:g.ribbon(prev,row,p.skin.lerp(p.light,.42 if j<3 else .65),Vector3.UP)
   prev=row
 return g.finish()
