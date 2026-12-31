extends RefCounted

# A continuous section from the back of the pinna over the helix, through
# the scapha and antihelix, into the bowl. Distances are in head units.
const OUTLINE=[
 [-.023,-.012],[-.021,-.054],[.004,-.081],[.034,-.091],[.061,-.085],
 [.084,-.062],[.114,-.042],[.166,-.012],[.221,.031],[.281,.095],
 [.326,.162],[.273,.143],[.217,.132],[.155,.13],[.096,.128],
 [.043,.116],[.005,.098],[-.009,.075],[-.016,.039]]

static func ear(f,s):
 var g=f.g
 var start=g.vertices.size()
 var root=Vector3(s*(f.w-.019),.421,.061)
 var axis=Vector3(s*.64,0.,-.768375)
 var n=Vector3(s*.768375,0.,.64)
 var center=root+axis*.054+Vector3.UP*.021
 var scale=.954 if f.female else 1.
 var old=[]
 for layer in [[.52,-.042],[.91,-.028],[1.,.0],[.952,.024],[.844,.031],
  [.746,.009],[.594,.004],[.475,.021],[.325,-.001]]:
  var loop=[]
  for t in OUTLINE:
   var u=t[0]
   var y=t[1]
   var lobe=1.-smoothstep(-.075,-.014,y)
   var fade=1.-smoothstep(.09,.345,u)*.92
   var relief=lerpf(layer[1],layer[1]*.45+.008,lobe)
   if layer[0]==.475 and u<0.:relief+=.009
   var depth=relief*fade+.01*sin(PI*clampf(u/.32,0.,1.))
   var radial=layer[0]
   if radial<=.746 and layer[1]>-.022:
    radial*=1.-(.78-radial)*1.39*smoothstep(.123,.33,u)
   var rim=root+axis*u+Vector3.UP*y
   loop.append(center+(rim-center)*radial*scale+n*depth)
  if not old:g.cap(loop,center-n*.049,f.shade,-n)
  else:
   var tone=f.skin.lerp(f.shade,.43 if layer[0] in [.746,.594,.325] else .06)
   for i in loop.size():
    var a=old[i-1]
    var b=old[i]
    var c=loop[i]
    g.face(a,b,c,tone,(b-a).cross(c-a)*s,loop[i-1])
  old=loop
 g.cap(old,center-n*.013,f.skin.lerp(f.shade,.81),n)
 g.soften(start,.966)

# Retain the selected path, including the truncated right horn. Taper
# inside the skull and graduate the living collar into keratin.
static func horn(g,path,radii,colors,allow_ports=false):
 var root=path[0]
 var inward=(root-path[1]).normalized()
 var curve=[root+inward*.112,root+inward*.047]
 var factor=radii[1]/.129
 var widths=[.052*factor,.128*factor]
 var tones=[g.skin,g.skin]
 for i in range(1,path.size()):
  var steps=[.0,.206,.385,.55,.746,1.] if i==1 else [.183,.31,.53,.69,.832,1.]
  for u in steps:
   var a=path[maxi(i-2,0)]
   var b=path[mini(i+1,path.size()-1)]
   var v=path[i-1].cubic_interpolate(path[i],a,b,u)
   var relief=1.+.119*maxf(0.,1.22-.246*i)*sin(TAU*(u-.21))
   var radius=lerpf(radii[i-1],radii[i],u)*relief
   var tone=colors[i].darkened(.173 if u==.31 and i<4 else 0.)
   if i==1:
    v=root.cubic_interpolate(path[1],root*2.-path[1],b,u)
    radius=lerpf(.151*factor,radii[1],smoothstep(.02,.72,u))+.006*sin(TAU*u)
    tone=g.skin.lerp(colors[1],smoothstep(.04,.44,u))
   curve.append(v)
   widths.append(radius)
   tones.append(tone)
 var start=g.vertices.size()
 # Match the helmet ports to the generated horn sections.
 if allow_ports:
  var last=0
  for i in range(7,curve.size(),6):
   g.opening(curve[last],curve[i],widths[2 if last==0 else last]*1.03,widths[i]*1.03)
   last=i
 g.sweep(curve,widths,tones,.946,16,Vector3.BACK)
 g.soften(start,.56)

# Press the outer hair envelope towards the skull at the horn line.
# The inner cap stays intact. The Jacobian transports smoothed normals.
static func comb(g,first):
 var upright=g.p.ear==2
 var back=g.p.ear==3
 for i in range(first,g.vertices.size()):
  var v=g.vertices[i]
  var n=g.normals[i]
  if v.y<.59:continue
  var x=absf(v.x)
  var sign_x=signf(v.x)
  if upright:
   if v.y<=.876:continue
   var dx=(x-.32)/.233
   var dz=(v.z-.102)/.31
   var a=.82*exp(-dx*dx-dz*dz)
   var h=v.y-.876
   v.y-=a*h
   n.y/=1.-a
   n.x-=n.y*2.*dx*sign_x*a*h/.208
   n.z-=n.y*2.*dz*a*h/.291
  elif x>.301:
   var depth=.43 if back else .235
   var dz=(v.z-(.01 if back else .118))/depth
   var u=(v.y-.59)/.32
   var a=(.72 if back else .59)*exp(-dz*dz)
   var amount=a*smoothstep(0.,1.,u)
   var h=(x-.301)*sign_x
   v.x-=h*amount
   n.x/=1.-amount
   n.y+=n.x*h*a*6.*maxf(0.,u*(1.-u))/.32
   n.z-=n.x*h*2.*dz*amount/depth
  else:continue
  g.vertices[i]=v
  g.normals[i]=n.normalized()
