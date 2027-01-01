extends RefCounted

# A continuous mineral collar. In order: height fraction, lateral, ventral
# and dorsal radii, then relief on the throat. The last ring is inside Head.
const BANDS=[
 [.085,1.235,1.103,1.048,.0],
 [.126,1.165,1.024,1.022,-.011],
 [.158,1.112,1.046,1.01,.024],
 [.258,1.008,.995,1.001,.031],
 [.292,.993,.988,.995,-.006],
 [.334,.987,.975,.996,.016],
 [.448,1.,.945,1.01,.017],
 [.486,1.005,.939,1.02,-.008],
 [.586,1.038,.947,.925,0.],
 [.717,1.034,.945,.862,0.],
 [.853,.89,.837,.731,0.],
 [1.,.63,.65,.468,0.]]

static func build(g,rim,head_frame):
 var p=g.p
 var top=Vector3(0,p.heads-g.hip-1.,.041)
 var scale=Vector3.ONE
 if head_frame!=null:
  top=head_frame.origin
  scale=head_frame.basis.get_scale()
 var neck=p.skull*(.504 if p.female else .59)*lerpf(1.,p.mass,.21)
 var h0=rim[0].y
 var h=top.y-h0+.36*scale.y
 var prev=rim
 var old=Vector3(0,h0,-.014)
 var start=g.vertices.size()
 for band in BANDS:
  var ring=[]
  var t=band[0]
  # Walker has a shorter visible neck and a wider chest space. Finish
  # changing frames below the chin so the throat clears a turning jaw.
  var fit=smoothstep(.0,.38,t)
  var size=Vector3.ONE.lerp(scale,fit)
  var center=Vector3(0,h0+h*t,lerpf(-.014,top.z-.109*scale.z,smoothstep(.0,.53,t)))
  for j in rim.size():
   var a=TAU*j/rim.size()
   var x=sin(a)
   var z=cos(a)
   var side=absf(x)
   var throat=smoothstep(.53,1.,z)
   var back=smoothstep(.0,.95,-z)
   # Two oblique side planes run from the clavicle behind the socket.
   var plane=exp(-pow((side-lerpf(.45,.986,t))/.144,2.))*maxf(z,0.)
   var high=smoothstep(.53,.87,t)
   var trapezius=exp(-pow((side-lerpf(.27,.829,t))/.23,2.))*back
   var across=neck*band[1]*(1.+.147*plane+.08*back)
   var bed=smoothstep(.0,.211,t)*(1.-smoothstep(.56,.82,t))
   across+=.013*bed*(side-.27)
   var dorsal=band[3]*(1.11 if p.female else 1.)
   var depth=neck*(band[2] if z>0. else dorsal)
   var y=(.061*side-.025*throat+.027*back)*sin(PI*t)
   var relief=throat*band[4]+.026*plane*(1.-high)
   relief+=bed*(.009*back-.041*trapezius)-band[4]*back*.08
   y+=.024*bed*back*(1.-side*2.)
   ring.append(center+Vector3(across*x,y,depth*z+relief)*size)
  var mid=(old+center)*.5
  for j in ring.size():
   var normal=(prev[j-1]+prev[j]+ring[j-1]+ring[j])*.25-mid
   var front=normal.normalized().z
   var width=smoothstep(.51,.91,front)+.12*smoothstep(.47,.912,-front)
   var tint=p.skin.lerp(p.shade,.075+.209*(1.-absf(front)))
   if band[4]<0.:tint=tint.lerp(p.shade,.61*width)
   elif band[4]>0.:tint=tint.lerp(p.light,.26*width)
   g.face(prev[j-1],prev[j],ring[j],tint,normal,ring[j-1])
  prev=ring
  old=center
 g.cap(prev,old,p.skin,Vector3.UP)
 g.soften(start,.547)
