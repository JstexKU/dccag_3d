extends RefCounted

# Both libraries use +Y along the blade and +Z through its flat.
const THROAT=.238
const TYPES=["blade","thrust","knives","dagger"]
static func section(kind):
 return Vector3(.76,1.,.52) if kind in ["knives","dagger"] else Vector3(.82,1.,.59)

# Sample once per mesh. Ignore the swept crossguard near the throat.
# Neighbouring slices overlap to cover the bevels on low-detail blades.
static func sheath(m,mesh):
 var tip=mesh.get_aabb().end.y
 var start=THROAT
 var step=(tip-start)/10.
 var sections=[]
 for i in 11:sections.append(Vector3(INF,-INF,0.))
 for surface in mesh.get_surface_count():
  for p in mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
   if p.y<start or (p.y<.42 and absf(p.x)>.113):continue
   var t=(p.y-start)/step
   for i in range(maxi(0,ceili(t-1.05)),mini(11,floori(t+1.05)+1)):
    var b=sections[i]
    sections[i]=Vector3(minf(b.x,p.x),maxf(b.y,p.x),maxf(b.z,absf(p.z)))
 var prev=[]
 for i in 11:
  var b=sections[i]
  if b.x==INF:
   b=sections[i-1]
   if b.x==INF:continue
  var y=start+step*i
  var half=maxf(.019,(b.y-b.x)*.5+.009)
  var depth=maxf(.017,b.z+.009)
  var x=(b.x+b.y)*.5
  if i==10:y+=.018
  var band=i in [0,2,9]
  if i==0:prev=ring(x,y,half,depth)
  var row=ring(x,y,half,depth)
  if i>0:link(m,prev,row,0)
  prev=row
  if band:
   var rim=ring(x,y,half+.005,depth+.005)
   var end=ring(x,y+.019,half+.005,depth+.005)
   link(m,prev,rim,1)
   link(m,rim,end,1)
   prev=ring(x,y+.019,half,depth)
   link(m,end,prev,1)
 var cap=Vector3.ZERO
 for v in prev:cap+=v
 cap=cap/prev.size()+Vector3.UP*.009
 for j in prev.size():m.triangle(prev[j],prev[j-1],cap,1)

static func ring(x,y,w,d):
 var points=[]
 for p in [Vector2(-.83,1),Vector2(.83,1),Vector2(1,.53),Vector2(1,-.53),
  Vector2(.83,-1),Vector2(-.83,-1),Vector2(-1,-.53),Vector2(-1,.53)]:
  points.append(Vector3(x+w*p.x,y,d*p.y))
 return points

static func link(m,a,b,tone):
 for j in a.size():m.quad(a[j-1],b[j-1],b[j],a[j],tone)

# Roll a suspended scabbard toward the shoulder only if the fully drawn
# wrist would be outside the reachable sphere. Solve once per transition.
const FREE=.04
static func extraction(a,side,item,hand,carrier):
 var mount=item.transform
 var slide=maxf(0.,item.mesh.get_aabb().end.y-THROAT+FREE)
 var arm=a["Sleeve"+side]
 var elbow=a["Elbow"+side]
 var pivot=mount*(Vector3.UP*THROAT)
 var shoulder=arm.position-pivot
 var goal=-mount.basis.y*(THROAT+slide)
 goal-=mount.basis.orthonormalized()*hand.get_meta("offset",Vector3.ZERO)*arm.scale.y
 var reach=(elbow.position.length()+a["wrist"+side].position.length())*arm.scale.y-.008
 var turn=Quaternion.IDENTITY
 if goal.distance_to(shoulder)>reach and goal.length()*shoulder.length()>.0001:
  var cosine=(goal.length_squared()+shoulder.length_squared()-reach*reach)/(2.*goal.length()*shoulder.length())
  var angle=goal.angle_to(shoulder)
  var axis=goal.cross(shoulder)
  if axis.length_squared()>.000001:
   turn=Quaternion(axis.normalized(),clampf(angle-acos(clampf(cosine,-1.,1.)),0.,.32))
 return {"slide":slide,"turn":turn,"pivot":pivot,"carrier":carrier}

static func swing(mount,fit,weight):
 var turn=Basis(Quaternion.IDENTITY.slerp(fit.turn,weight))
 var pose=Transform3D(turn*mount.basis,fit.pivot+turn*(mount.origin-fit.pivot))
 fit.carrier.transform=pose
 return pose
