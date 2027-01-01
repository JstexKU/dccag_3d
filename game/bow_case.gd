extends RefCounted

const Surface=preload("res://gear_surface.gd")
const Form=preload("res://anatomy/facets.gd")
const Relief=preload("res://relief.gd")
const HIDE=Color.RED
const STRAP=Color(.44,0,0)
const EDGE=Color(.72,.19,0)
const BRASS=Color.GREEN
const N=16
const BANDS=[-.212,.213]

static func paint():
 return Relief.paint(["80432b","e7b662","442722",8])

# In bow coordinates +X faces out, -Z is the string. The rolled mouths
# flare around the changes of section from grip to limb.
static func point(y,angle,extra=0.):
 var t=smoothstep(.15,.385,absf(y))
 var r=.078-.008*t+extra
 return Vector3(cos(angle)*r,y,.028*t+sin(angle)*(r+.012))

static func strip(m,points,r,color):
 var widths=[]
 widths.resize(points.size())
 widths.fill(r)
 m.sweep(points,widths,color,1.,6)

static func shell(open=false):
 var m=Form.new()
 var prev=[]
 var sections=[-.38,-.346,-.22,-.13,0.,.13,.22,.346,.38]
 # The cover folds away between the two harness straps. Leave room for
 # the extended thumb as well as the narrower, closed grip.
 if open:sections=[-.38,-.346,-.22,-.15,.15,.22,.346,.38]
 for y in sections:
  var ring=[]
  for i in N:
   var angle=TAU*i/N
   var pt=point(y,angle,.012 if absf(y)>.34 else 0.)
   pt.y+=.036*sin(angle)*smoothstep(.22,.38,absf(y))
   ring.append(pt)
  if open:
   # Each half stays on its own suspension, with a bound inner lip.
   if absf(y)==.15:
    strip(m,ring.slice(4,13),.006,EDGE)
    if y>0.:prev=[]
   if prev:
    for i in range(4,12):
     var out=Vector3(prev[i].x,0,prev[i].z-.015)
     m.face(prev[i],prev[i+1],ring[i+1],HIDE,out,ring[i])
     m.face(prev[i],prev[i+1],ring[i+1],STRAP,-out,ring[i])
    for i in [4,12]:strip(m,[prev[i],ring[i]],.008,EDGE)
   prev=ring
   continue
  if prev:m.link(prev,ring,Vector3(0,y,.015),HIDE)
  if absf(y)>.37:
   var lip=[]
   for pt in ring:
    var inner=pt.lerp(Vector3(0,pt.y,.028),.18)
    lip.append(inner+Vector3.DOWN*signf(y)*.045)
   m.link(ring,lip,Vector3(0,y,.028),STRAP)
   strip(m,ring+[ring[0]],.009,EDGE)
  prev=ring
 if open:
  for y in BANDS:
   m.oval(point(y,PI,-.009),Vector3(.008,.015,.015),BRASS,8)
  return m.finish()
 # Raised lap seam and spaced saddle stitches.
 var seam=[]
 for i in 25:
  var y=-.34+i*.029
  var p=point(y,-.51,.005)
  seam.append(p)
  if i%2==0:m.oval(p+Vector3(.007,0,.013),Vector3(.003,.01,.004),EDGE,5)
 strip(m,seam,.006,STRAP)
 for y in BANDS:
  var lower=[]
  var upper=[]
  for i in N:
   var angle=TAU*i/N
   lower.append(point(y-.032,angle,.014))
   upper.append(point(y+.032,angle,.014))
  m.link(lower,upper,Vector3(0,y,0),STRAP)
  for loop in [lower,upper]:strip(m,loop+[loop[0]],.004,EDGE)
  var frame=[]
  for corner in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,-1)]:
   frame.append(Vector3(.097,y+.034*corner.x,.012+.042*corner.y))
  strip(m,frame+[frame[0]],.008,BRASS)
  strip(m,[Vector3(.105,y,-.031),Vector3(.105,y,.015)],.005,BRASS)
  for side in [-1,1]:m.oval(point(y,side*.73,.019),Vector3.ONE*.009,BRASS,6)
 return m.finish()

# Cross the existing shoulder harness onto the opposite belt loops.
# Compute once per dressing so strap lengths follow the actual torso.
static func suspension(a,at):
 var m=Form.new()
 var belt=a.belt_anchor
 var inv=at.affine_inverse()
 var unit=at.basis.x.length()
 for s in [-1.,1.]:
  var shoulder=Vector3(s*belt.x*.73,.425,a.back_anchor)
  if a.has("shoulder_loops"):shoulder=a.shoulder_loops[int(s)]
  var waist=Surface.sample(a.belt_ring,PI+s*.80)
  var slope=at.basis.y.z/at.basis.y.y
  var upper=shoulder.lerp(waist,.12)
  upper.z=minf(upper.z,at.origin.z+.082*unit+(upper.y-at.origin.y)*slope)
  var lower=shoulder.lerp(waist,.89)
  lower.z=minf(lower.z,at.origin.z+.068*unit+(lower.y-at.origin.y)*slope)
  var path=[inv*shoulder,inv*upper,inv*lower,inv*waist]
  var w=.017/unit
  m.sweep(path,[w,w,w,w],STRAP,.31,8,Vector3.RIGHT)
  var mid=point(s*.212,PI,.012)
  var anchor=path[1] if s>0 else path[2]
  m.sweep([anchor,mid],[w,w],HIDE,.4,8,Vector3.RIGHT)
  for pos in [path[1],path[2]]:m.oval(pos+Vector3.RIGHT*.01,Vector3.ONE*.011,BRASS,6)
 return m.finish()
