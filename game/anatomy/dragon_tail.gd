extends RefCounted

const LENGTH=[1.,1.16,.711]

# Use the second pelvis ring from Figure. Keep the cap inside the seat and
# the first bend below the waistband, even for the short tail.
static func build(g,posed=false):
 var path=[]
 var radii=[]
 var tones=[]
 var depth=g.torso_depth()*(.967 if g.p.female else .953)
 var seat=g.p.Shape.trunk(g.p,Vector3(0,.044,-.052-depth),0.,-1.,g.length)
 var point=seat+Vector3.BACK*.20
 var previous=Vector3.ZERO
 var mass=lerpf(.94,1.10,clampf((g.p.mass-.89)/.35,0.,1.))
 var length=LENGTH[g.p.v[15]]
 for i in 33:
  var t=i/32.
  var rest=Vector3(t*t*(1.60-.53*t),-1.22*sin(PI*t*.84)*smoothstep(-.21,.43,t),-3.54*t+.44*t*t)
  var delta=(rest-previous)*lerpf(1.,length,smoothstep(.16,.29,t))
  if posed:delta=delta.rotated(Vector3.UP,.76*smoothstep(.16,.80,t))
  point+=delta
  previous=rest
  path.append(point)
  var radius=.017+.31*pow(1.-t,1.14)
  radius*=lerpf(mass,1.,t)*lerpf(1.,sqrt(length),smoothstep(.16,.35,t))
  radii.append(radius)
  tones.append(g.skin.lerp(g.shade,.055+.11*smoothstep(.6,1.,t)))
 g.sweep(path,radii,tones,.89,16,Vector3.UP)
 g.soften(0,.68)
 # Sweep each spine along the local tangent. Leave the garment exit clear.
 for i in range(4,31,2):
  var tangent=(path[i+1]-path[i-1]).normalized()
  var side=tangent.cross(Vector3.UP).normalized()
  var dorsal=side.cross(tangent)
  var r=radii[i]
  var at=path[i]+dorsal*r*.66
  var half_width=minf(r*.54,path[i+1].distance_to(path[i-1])*.52)
  var plate=[at+side*r*.55,at-tangent*half_width,at-side*r*.55,at+tangent*half_width]
  var ridge=at+dorsal*r*(1.19-.018*i)+tangent*r*1.29
  var rim=[]
  for corner in plate:rim.append(corner.lerp(ridge,.426)+dorsal*r*.132)
  var tone=g.skin.lerp(g.p.hair,.52)
  g.link(plate,rim,at-dorsal*r*.61,tone.darkened(.176))
  g.shield(rim,ridge,tone,dorsal)
 # Store the sway weight in model units before Outfit fits the torso.
 # Zero extends past the cloth, so the first exposed rings stay seated.
 for i in g.vertices.size():
  g.uv[i]=Vector2(-1.,smoothstep(.17,3.0,seat.z-g.vertices[i].z))
 return g.finish()
