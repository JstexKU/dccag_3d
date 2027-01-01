extends RefCounted

const Cage=preload("res://anatomy/human_hand_data.gd")

# Clockwise boundaries on the palm of the Studio 1.4.1 cage. Raise
# the existing triangles together with their interior vertices. Two
# annuli join each inset to the original boundary without a second skin.
const BEDS=[
 [[79,80,169,72,75,123,177,189,178,154,153,150,167,102],[73,74,170,172,182],.047],
 [[171,113,186,168,181,69,125,156,169,80,79,103],[76,77,78,81,192,195],.061],
 [[125,69,68,71,106,121,120,109,185,124,75,72,169,156],[70,104,108,163,184,198],.074],
 # Small planes at the roots stop before the bending finger segments.
 [[283,382,222,866,121,131,415],[179],.029],
 [[418,415,131,106,71,220,455],[143],.037],
 [[221,581,546,455,220,68,181],[146],.033],
 [[652,581,221,168,186,105,666],[136],.028]]
# Place the fracture lines between the metacarpals. Offsets are in
# palm units, before reflection. The three rims share their boundary.
const BREAKS={
 102:Vector2(.035,.035),167:Vector2(.03,.021),150:Vector2(.01,-.007),
 154:Vector2(.0,.023),178:Vector2(.0,.013),177:Vector2(.023,-.01),
 79:Vector2(-.006,.032),80:Vector2(.008,-.009),169:Vector2(.029,-.049),
 72:Vector2(.01,-.023),75:Vector2(.0,.01),123:Vector2(.007,-.021),
 103:Vector2(-.018,.0),171:Vector2(-.031,.0),186:Vector2(.012,.049),
 168:Vector2(.0,-.013),181:Vector2(.0,-.022),69:Vector2(-.038,-.012),
 125:Vector2(-.04,-.014),156:Vector2(.0,-.016),68:Vector2(-.016,.031),
 71:Vector2(.0,-.013),106:Vector2(.024,-.014),121:Vector2(.014,.028),
 283:Vector2(-.004,-.047),418:Vector2(.0,-.055),546:Vector2(-.006,-.034),
 652:Vector2(-.006,-.024),179:Vector2(.0,-.018),143:Vector2(.0,-.032),
 146:Vector2(.0,-.036),136:Vector2(.0,-.019),
 120:Vector2(.016,.039),109:Vector2(.045,.018),185:Vector2(.026,.013)}
static var extra=vertex_count()
static var layout=topology()

static func vertex_count():
 var n=0
 for bed in BEDS:n+=2*bed[0].size()
 return n

# Prefix the bind cage with rigid palm vertices. All original digit
# indices (and the five contiguous finger ranges) shift by one offset.
static func topology():
 var triangles=PackedInt32Array(Cage.TRIANGLES)
 for j in triangles.size():triangles[j]+=extra
 var cursor=0
 for bed in BEDS:
  var ring=bed[0]
  var n=ring.size()
  var move={}
  for k in n:
   move[extra+ring[k]]=cursor+n+k
  for k in bed[1]:move[extra+k]=extra+k
  var cap_count=0
  for j in range(0,Cage.TRIANGLES.size(),3):
   if move.has(triangles[j]) and move.has(triangles[j+1]) and move.has(triangles[j+2]):
    for k in 3:triangles[j+k]=move[triangles[j+k]]
    cap_count+=1
  assert(cap_count==n+2*bed[1].size()-2)
  for layer in 2:
   for j in n:
    var k=(j+1)%n
    var a=extra+ring[j] if layer==0 else cursor-n+j
    var b=extra+ring[k] if layer==0 else cursor-n+k
    triangles.append_array(PackedInt32Array([a,b,cursor+k,a,cursor+k,cursor+j]))
   cursor+=n
 return triangles

static func relief(g,scale,starts):
 for i in BREAKS:
  var offset=BREAKS[i]
  g.vertices[i]+=Vector3(offset.x,offset.y,.0)*scale
 var points=PackedVector3Array()
 var colors=PackedColorArray()
 var dark=g.shade.darkened(.062)
 var stone=g.skin.lerp(g.p.hair,.023)
 for bed in BEDS:
  var center=Vector3.ZERO
  var ring=bed[0]
  for i in bed[1]:center+=g.vertices[i]
  center/=bed[1].size()
  var up=Vector3.FORWARD*scale.z*bed[2]*(.87 if g.p.female else 1.)
  for layer in 2:
   for i in ring:
    var v=g.vertices[i]
    var t=.08 if layer==0 else .268
    points.append(v.lerp(center,t)+up*(.244 if layer==0 else .961))
    colors.append(stone.lerp(g.shade,.27) if layer==0 else stone.lerp(g.light,.245))
    if layer==0 and (bed[1].size()>1 or g.colours[i]!=dark):
     g.colours[i]=dark if bed[1].size()>1 else g.skin.lerp(g.shade,.718)
  for i in bed[1]:
   g.vertices[i]=g.vertices[i].lerp(center,.268)+up*1.198
   g.colours[i]=stone
 assert(points.size()==extra)
 g.vertices=points+g.vertices
 g.colours=colors+g.colours
 g.normals.resize(g.vertices.size())
 g.uv.resize(g.vertices.size())
 for i in starts.size():starts[i]+=extra

# Roll the cuff and pick out the knuckle planes in the bind pose.
static func facet(g,scale,v,digit,tone):
 var t=-v.y
 var cuff=1.-smoothstep(-.04,.222,t)
 var relief=0.
 if digit>=0 and digit<4:
  var joint=[1.10,1.10,1.09,1.01][digit]
  var mid=[1.41,1.45,1.4,1.25][digit]
  var end=[1.66,1.76,1.66,1.46][digit]
  var back=1.-smoothstep(-.116,-.032,v.z)
  var root=absf(t-joint+.07)
  var boss=1.-smoothstep(.064,.168,root)
  var hinge=absf(t-mid)
  var distal=absf(t-end)
  var cut=minf(absf(t-joint-.093),minf(hinge,distal))
  var rim=1.-smoothstep(.014,.059,cut)
  var edge=1.-smoothstep(.04,.137,hinge)
  relief=back*(.044*boss+.029*edge)
  tone=tone.lerp(g.p.shade.darkened(.22),back*rim*.64).lerp(g.p.light,back*(boss*.234+edge*.131))
 elif digit==4:
  var side=smoothstep(.57,.823,v.x)
  var dorsum=1.-smoothstep(.19,.328,v.z)
  relief=.039*dorsum*side
  tone=tone.lerp(g.p.shade,dorsum*side*(1.-smoothstep(.006,.057,absf(t-.787))))
 var vertex=g.vertices[-1]
 vertex.z+=scale.z*(v.z*.159*cuff-relief)
 g.vertices[-1]=vertex
 return tone

# A broad break at the bevel, a smaller one on the face. The palm
# surface and the digits keep their original averaged normals.
static func planes(g):
 var cursor=0
 for bed in BEDS:
  var count=bed[0].size()
  var normal=Vector3.ZERO
  for i in bed[1]:normal+=g.normals[extra+i]
  normal=normal.normalized()
  for k in range(cursor+count,cursor+count*2):
   g.normals[k]=g.normals[k].lerp(normal,.51).normalized()
  cursor+=count*2
