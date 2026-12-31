extends RefCounted

# Orbit centre, half span, lid height and canthal tilt in FUR order.
const EYES=[
 [.462,.232,1.46,.014],
 [.453,.244,1.62,.017],
 [.466,.237,1.33,.021],
 [.474,.245,1.50,.013]
]

# Trace the front of each half from the septum, over the wing and back.
# The shared medial edge closes the two halves without a hidden divider.
const OUTLINE=[
 [0.,.409,.0],[.37,.412,.0],[.73,.405,-.004],[.96,.389,-.017],
 [1.,.367,-.023],[.928,.346,-.021],[.724,.329,-.014],
 [.422,.314,-.019],[0.,.302,-.031],[0.,.333,-.005],[0.,.36,.007],[0.,.389,.005]
]

static func nose(f):
 var g=f.g
 var start=g.vertices.size()
 var kind=f.p.ear
 var width=f.muzzle_width*[.80,.608,.664,.695][kind]
 var tint=Color("633139" if f.cat else "372b32").srgb_to_linear()
 var z=f.front+.055
 var back=[]
 for s in [-1,1]:
  var outer=[]
  var rear=[]
  var lip=[]
  var inset=[]
  var throat=[]
  for j in OUTLINE.size():
   var row=OUTLINE[j]
   var x=row[0]
   var y=row[1]
   if f.cat:x*=lerpf(.72,1.,smoothstep(.31,.372,y))
   if kind==2:y=.36+(y-.36)*.87
   outer.append(Vector3(s*width*x,y,z+row[2]))
   rear.append(Vector3(s*width*x*.86,lerpf(.356,y,.82),z-.089))
   var a=TAU*(j-2.5)/12.
   var u=sin(a)
   var v=cos(a)
   var dx=.556+u*(.282+.042*v)
   var dy=.361+v*(.015 if f.cat else .019)+u*.006
   var point=Vector3(s*width*dx,dy,z+.009-.013*u)
   lip.append(point)
   inset.append(point+Vector3(-s*width*u*.073,-v*.004,-.003))
   throat.append(point+Vector3(-s*width*u*.124,-v*.009,-.026))
  for j in 8:
   g.face(outer[j],outer[j+1],rear[j+1],tint,outer[j]-Vector3(0,.356,z),rear[j])
   back.append(rear[j] if s<0 else rear[8-j])
  for pair in [[outer,lip,tint],[lip,inset,tint.lightened(.018)],[inset,throat,tint.darkened(.66)]]:
   var a=pair[0]
   var b=pair[1]
   for j in 12:
    var out=Vector3.BACK
    if a==inset:out=Vector3(s*width*.556,.361,z+.006)-a[j]
    g.face(a[j-1],a[j],b[j],pair[2],out,b[j-1])
  g.cap(throat,Vector3(s*width*.55,.36,z-.031),tint.darkened(.935),Vector3.BACK)
 g.cap(back,Vector3(0,.357,z-.096),tint,Vector3.FORWARD)
 g.soften(start,.73)
