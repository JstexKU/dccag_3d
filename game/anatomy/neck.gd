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
   # Human nape flares under the occiput. Keep the throat and the
   # buried final cap clear of the moving jaw.
   var breadth=width
   if p.race=="beastman":
    var rear=1.-smoothstep(-.85,.54,v)
    var flare=smoothstep(.16,.66,t)*(1.-inset)
    var bulk=[.209,.083,.061,.18][p.ear]*(.84 if p.female else 1.)
    breadth+=r*flare*(.59*bulk+.046*rear)
    depth-=r*rear*(flare*(.031+.24*bulk)-.39*smoothstep(.22,.82,t))
   if p.race=="human":
    var flare=smoothstep(.35,.82,t)*(1.-inset)
    var rear=1.-smoothstep(-.89,.28,v)
    var muscle=.115+.044*exp(-pow((lateral-.49)/.29,2.))
    depth-=r*rear*(flare*muscle-.245*smoothstep(.71,.95,t))
    breadth+=r*flare*.112*(1.-smoothstep(-.42,.65,v))
   if p.race=="dragonkin":
    var rear=smoothstep(.04,.91,-v)
    var attachment=smoothstep(.18,.69,t)*(1.-inset)
    depth-=r*rear*(.28*attachment+.16*shoulder)
    breadth+=r*attachment*(.12+.09*rear)
   if p.race=="dwarf":
    # Spread the paired neck muscles behind the ears, then tuck the
    # last two rings under the occiput even on the muscular frame.
    var rear=1.-smoothstep(-.86,.19,v)
    var flare=smoothstep(.35,.76,t)*(1.-inset)
    depth+=r*rear*(.405*smoothstep(.53,.94,t)-.073*flare)
    breadth+=r*rear*.156*flare
   var slope=.044*shoulder*(1.-lateral)-.035*v*(1.-t)-.071*v*occiput*scale.y
   ring.append(center+Vector3(breadth*size.x*u,slope,depth*size.z))
  if prev:g.link(prev,ring,(old+center)*.5,p.skin)
  else:g.cap(ring,center,p.skin,Vector3.DOWN)
  prev=ring
  old=center
 g.cap(prev,old,p.skin,Vector3.UP)
 if not joined:g.soften(first,.83)
 if p.race=="beastman":
  for i in range(first,g.vertices.size()):
   var v=(g.vertices[i]-top)/scale
   if v.y>-.21:preload("res://anatomy/beast_skull.gd").nape(g,i,v)
