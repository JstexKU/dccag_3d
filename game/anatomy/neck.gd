extends RefCounted

# Head units in the workshop. On Walker the head and chest use different
# scales, so fit the upper rings to the head in the chest's local frame.
static func build(g,p,base,chin,r,head_frame,prev=[],old=Vector3.ZERO):
 var count=prev.size() if prev else 24
 var joined=not prev.is_empty()
 var front=.108 if p.race in ["beastman","dragonkin"] else .041
 var top=Vector3(0,chin,front)
 var scale=Vector3.ONE
 if head_frame!=null:
  top=head_frame.origin
  scale=head_frame.basis.get_scale()
 var height=top.y-base
 var first=g.vertices.size()
 # Width flares into the trapezius below, then into the skull behind
 # the ear. The throat and nape have independent sagittal contours.
 for t in [0.,.09,.21,.36,.53,.69,.83,.94,1.]:
  var fit=smoothstep(.0,.55,t)
  var size=Vector3.ONE.lerp(scale,fit)
  var shoulder=pow(1.-t,4.)
  var occiput=smoothstep(.48,.91,t)
  var inset=smoothstep(.81,1.,t)
  var width=r*(.951+(.79 if joined else .41)*shoulder+.125*occiput-.36*inset)
  var y=base+t*(height+.34*scale.y)
  var z=lerpf(-.044,top.z-.084*scale.z,t)
  var center=Vector3(0,y,z)
  var ring=[]
  for j in count:
   var theta=TAU*j/count
   var u=sin(theta)
   var v=cos(theta)
   var lateral=absf(u)
   var back=1.135+.135*shoulder+.173*occiput-.27*inset
   if not joined:back*=lerpf(.79,1.,smoothstep(.0,.47,t))
   var throat=1.01+.117*shoulder+.083*occiput-.18*inset
   var depth=r*v*(back if v<0. else throat)
   var tendon=exp(-pow((lateral-lerpf(.387,.949,t))/.21,2.))
   depth+=.018*tendon*maxf(0.,v)*sin(PI*t)
   var slope=.044*shoulder*(1.-lateral)-.035*v*(1.-t)-.071*v*occiput*scale.y
   ring.append(center+Vector3(width*size.x*u,slope,depth*size.z))
  if prev:g.link(prev,ring,(old+center)*.5,p.skin)
  else:g.cap(ring,center,p.skin,Vector3.DOWN)
  prev=ring
  old=center
 g.cap(prev,old,p.skin,Vector3.UP)
 if not joined:g.soften(first,.83)
