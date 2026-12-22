extends RefCounted
# Small rigid sculpts in the parent joint's local space (+Z faces the viewer).
# Each piece is one surface. RGB selects body, edging or stone, black is the recess.
const BODY=0
const EDGE=1
const GEM=2
const DARK=3
const MASK=[Color.RED,Color.GREEN,Color.BLUE,Color.BLACK]
static var materials={}
var points=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()

func triangle(a:Vector3,b:Vector3,c:Vector3,tone:int):
 var n=(c-a).cross(b-a)
 if n.length_squared()<1e-16:return
 n=n.normalized()
 points.append(a)
 points.append(b)
 points.append(c)
 for i in 3:
  normals.append(n)
  colors.append(MASK[tone])

func quad(a,b,c,d,tone):
 triangle(a,b,c,tone)
 triangle(c,d,a,tone)

# Recessed back, side wall, bevel and shallow ridge on a convex plate.
func panel(outline:Array,z:float,depth:float,face=BODY,edge=EDGE,bevel=.13):
 var center=Vector3.ZERO
 var loop=[]
 for i in range(0,outline.size(),2):
  var v=Vector3(outline[i],outline[i+1],z)
  center+=v
  loop.append(v)
 center/=loop.size()
 var wall=Vector3.BACK*depth*.68
 var inset=Vector3.BACK*depth*.25
 for i in loop.size():
  var a=loop[i-1]
  var b=loop[i]
  var p=a.lerp(center,bevel)+inset
  var q=b.lerp(center,bevel)+inset
  triangle(center-wall,b-wall,a-wall,DARK)
  quad(a-wall,b-wall,b,a,face)
  quad(a,b,q,p,edge)
  triangle(p,q,center+inset*1.35,face)

func jewel(x,y,z,w,h,face=GEM,edge=EDGE):
 panel([x-w,y,x,y+h,x+w,y,x,y-h],z,minf(w,h)*1.5,face,edge,.24)

# Carry the local section along the curve without twisting at the vertical.
func horn(a:Vector3,b:Vector3,c:Vector3,r:float,end:float,tone:int,flat=1.,steps=6,sides=7):
 var previous=[]
 var axis=Vector3.BACK if absf((b-a).normalized().z)<.85 else Vector3.RIGHT
 for k in range(steps+1):
  var t=k/float(steps)
  var u=a.lerp(b,t)
  var v=b.lerp(c,t)
  var p=u.lerp(v,t)
  var dir=(v-u).normalized()
  var across=dir.cross(axis).normalized()
  axis=across.cross(dir).normalized()
  var ring=[]
  for j in sides:
   var angle=j*TAU/sides
   ring.append(p+(across*cos(angle)+axis*sin(angle)*flat)*lerpf(r,end,t))
  for j in sides:
   if k==0:triangle(p,ring[j],ring[j-1],tone)
   else:quad(previous[j-1],previous[j],ring[j],ring[j-1],tone)
   if k==steps:triangle(p,ring[j-1],ring[j],tone)
  previous=ring

func bar(a,b,r,tone=EDGE):
 horn(a,a.lerp(b,.5),b,r,r,tone,1.,1,6)

func finish():
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=points
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_COLOR]=colors
 arrays[Mesh.ARRAY_INDEX]=PackedInt32Array(range(points.size()))
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 return mesh

static func paint(palette):
 var key=[palette[0],palette[1],palette[2],palette[3]]
 if not materials.has(key):
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://enamel.gdshader")
  mat.set_shader_parameter("relief",true)
  mat.set_shader_parameter("dye",Color(palette[0]))
  mat.set_shader_parameter("edging",Color(palette[1]))
  mat.set_shader_parameter("stone",Color(palette[2]))
  mat.set_shader_parameter("finish",float(palette[3]))
  mat.set_shader_parameter("metal",.46 if palette[3]==5 else .08)
  mat.set_shader_parameter("shine",0.)
  materials[key]=mat
 return materials[key]
