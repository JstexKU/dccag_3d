extends RefCounted

# Coordinates are local to Spine. Sample only on a change of equipment.
const N=24
const GAP=.0025
const LEATHER=.0045
const WEB=.0035
var skin:TriangleMesh
var coat:TriangleMesh
var shell:Array
var rows:Array
var unit:float

func _init(a,sections,panels):
 rows=sections
 shell=panels
 # Keep the physical thickness independent of the wearer's torso scale.
 unit=1./(a.size*a.Spine.scale.x)
 var body=a.Spine.mesh
 if not body.has_meta("strap_surface"):
  var surface=TriangleMesh.new()
  surface.create_from_faces(body.get_faces())
  body.set_meta("strap_surface",surface)
 skin=body.get_meta("strap_surface")
 if a.bib.visible and not shell.is_empty():
  coat=TriangleMesh.new()
  coat.create_from_faces(a.bib.transform*a.bib.mesh.get_faces())

func project(base,direction,outer=true):
 var best=0.
 var start=base+direction*.75
 var hit=skin.intersect_segment(start,base)
 if hit.has("position"):best=base.distance_to(hit.position)
 if outer and coat:
  hit=coat.intersect_segment(start,base)
  if hit.has("position"):best=maxf(best,base.distance_to(hit.position))
 return best

# Interpolate the actual rings, including the front ridge. On bare skin
# intersect the torso directly. Never query the last hidden breastplate.
func section(y):
 var ring=[]
 var row=0
 while row<rows.size()-2 and rows[row+1][0]<y:row+=1
 var t=inverse_lerp(rows[row][0],rows[row+1][0],y)
 var center=Vector3(0,y,lerpf(rows[row][3],rows[row+1][3],t))
 for j in N:
  if coat:
   ring.append(shell[row][j].lerp(shell[row+1][j],t))
  else:
   var angle=j*TAU/N
   var normal=Vector3(sin(angle),0,cos(angle))
   var depth=project(center,normal,false)
   if depth<.01:depth=rows[row][2]
   ring.append(center+normal*depth)
 return ring

static func sample(ring,angle):
 var u=fposmod(angle,TAU)*ring.size()/TAU
 var i=floori(u)%ring.size()
 return ring[i].lerp(ring[(i+1)%ring.size()],u-floorf(u))

static func offset(ring,distance):
 var out=[]
 for j in ring.size():
  var tangent=ring[(j+1)%ring.size()]-ring[j-1]
  var normal=tangent.cross(Vector3.UP).normalized()
  out.append(ring[j]+normal*distance)
 return out

static func join(m,lo,hi,color,inside=false):
 for j in hi.size():
  var v=hi[j]-hi[j-1]
  var normal=v.cross(Vector3.UP)
  m.face(lo[j-1],lo[j],hi[j],color,-normal if inside else normal,hi[j-1])

# A hollow shell, not a capped solid. Width is specified solely by heights.
func belt(a,m,heights,tones,cloth_hem=false):
 # Broad femurs pivot higher into the waist on a long step. Seat the
 # sash above that crease in the rest pattern, independent of animation.
 var femur=-a.KneeL.position.y*a.ThighL.scale.y
 var spread=absf(a.ThighL.position.x)/femur
 var rise=.068*smoothstep(.22,.49,spread) if cloth_hem else 0.
 var inner=[]
 var outer=[]
 for i in heights.size():
  var ring=section(heights[i]+rise)
  var lining=offset(ring,GAP*unit)
  var leather=offset(ring,(GAP+LEATHER)*unit)
  if i:
   join(m,outer,leather,tones[i-1])
   join(m,inner,lining,tones[0],true)
  if i==0 or i==heights.size()-1:
   for j in N:
    m.face(lining[j-1],lining[j],leather[j],tones[0],Vector3.DOWN if i==0 else Vector3.UP,leather[j-1])
  if i==0:a.hem_seam=ring
  inner=lining
  outer=leather
 var anchor=offset(section(.084+rise),(GAP+LEATHER)*unit)
 a.belt_ring=anchor
 a.belt_anchor=Vector3((anchor[6].x-anchor[18].x)*.5,.084+rise,(anchor[0].z+anchor[12].z)*.5)
 a.back_anchor=section(.367)[12].z-GAP*unit

# Each station has its own outward normal. Keep both edges of the ribbon
# outside the selected layer while crossing from chest to back.
func straps(a,m,hide,brass,cloth):
 a.shoulder_loops={}
 var width=(.013 if cloth else .016)*unit
 for side in [-1,1]:
  var x=side*minf(absf(a.SleeveL.position.x)*.71,rows[7][1]*.70)
  var stations=[]
  for i in range(1,7):
   var y=lerpf(a.belt_anchor.y,rows[6][0],(i-1)/5.)
   stations.append([Vector3(lerpf(a.belt_anchor.x*side*.53,x,(i-1)/5.),y,rows[i][3]),Vector3.BACK])
  for j in range(1,15):
   var angle=PI*j/14.
   stations.append([stations[5][0],Vector3(0,sin(angle),cos(angle))])
  for i in range(5,0,-1):
   stations.append([Vector3(lerpf(a.belt_anchor.x*side*.54,x,(i-1)/5.),stations[i-1][0].y,rows[i][3]),Vector3.FORWARD])
  var path=[]
  for station in stations:
   var base=station[0]
   var normal=station[1]
   var reach=0.
   for edge in [-1.,0.,1.]:
    reach=maxf(reach,project(base+Vector3.RIGHT*width*edge,normal))
   if reach<.01:reach=base.distance_to(path[-1]) if path else rows[1][2]
   path.append(base+normal*(reach+(GAP+WEB)*unit))
  # Bridge concave gaps at a neckline without cutting across the rim.
  var arc=path.duplicate()
  for i in range(1,path.size()-1):
   var normal=stations[i][1]
   var chord=arc[i-1].lerp(arc[i+1],.5)
   path[i]+=normal*maxf(0.,normal.dot(chord-arc[i]))
  path[0]=sample(a.belt_ring,side*.56)
  path[-1]=sample(a.belt_ring,side*(PI-.57))
  var prev=[]
  for i in path.size():
   var u=Vector3.RIGHT*width
   var v=stations[i][1]*WEB*unit*.5
   var p=path[i]
   var edge=[p-u-v,p-u+v,p+u+v,p+u-v]
   if i:m.link(prev,edge,(p+path[i-1])*.5,hide)
   prev=edge
  a.shoulder_loops[side]=path[18]
  for i in [1,5]:m.oval(path[i]+Vector3.BACK*.003,Vector3(.012,.008,.005)*unit,brass,6)
