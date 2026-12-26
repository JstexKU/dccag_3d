extends RefCounted
const Cage=preload("res://anatomy/human_hand_data.gd")

static func build(g,s,closed,starts):
 starts.assign(Cage.STARTS)
 var p=g.p
 var a=p.palm
 var points=Cage.CLOSED if closed else Cage.OPEN
 var flush=p.skin.lerp(Color("bd654c").srgb_to_linear(),.136)
 var width=.959 if p.female else .988
 var length=1.032 if p.female else .996
 var depth=(.94 if p.female else 1.)*lerpf(1.,p.mass,.322)
 for i in range(0,points.size(),3):
  var x=points[i]*.0001
  var y=points[i+1]*.0001
  var z=points[i+2]*.0001
  var t=-Cage.OPEN[i+1]*.0001
  # The source includes a little forearm. Bury its cap within the wrist.
  var cuff=1.-smoothstep(-.26,.196,t)
  var root=1.-smoothstep(-.29,-.044,t)
  var shape=1.+.139*cuff-.392*root
  var pos=Vector3(s*x*width*shape,y*length-.153*root,z*depth*shape)
  g.vertices.append(pos*a)
  g.uv.append(Vector2.ZERO)
  g.normals.append(Vector3.ZERO)
  var pad=smoothstep(.03,.231,Cage.OPEN[i+2]*.0001)
  g.colours.append(p.skin.lerp(flush,.57*pad+.33*smoothstep(.8,1.67,t)))
 preload("res://anatomy/indexed_surface.gd").build_faces(g,Cage.TRIANGLES,s<0)
 return g.finish()
