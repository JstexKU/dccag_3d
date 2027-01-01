extends RefCounted

# Mineral relief in angular coordinates. Preserve the armature, upper
# neck ring and the two edges of the fitted undergarment.
var g
var hull:TriangleMesh
var width
var depth
var span
var arm=false
var side

func _init(figure):
 g=figure
 hull=g.surface_hull()

# Shape the volume below the mineral beds first. The same transform is
# applied to the two independent section sets of the torso.
static func trunk(point,x,z,_radius,figure):
 var level=point.y/figure.length
 if level<=.2 or level>=1.072:return point
 var across=absf(x)
 var woman=figure.p.female
 if woman and level>=.56 and level<=.912:return point
 var chest=exp(-pow((level-.81)/.161,2.))
 var rib=exp(-pow((level-.557)/.192,2.))
 var scapula=exp(-pow((level-.843)/.193,2.))
 var blade=exp(-pow((across-.473)/.255,2.))
 var upper=smoothstep(.72,.99,level)
 var belt=smoothstep(.204,.382,level)
 var neck=1.-smoothstep(.955,1.072,level)
 var falloff=belt*neck
 var arch=sin(across*PI)
 if not woman:
  # Narrow the axilla and lose the straight taper beneath the ribs.
  point.x-=x*.036*exp(-pow((level-.638)/.078,2.))
  point.z+=z*(.048*chest+.031*rib)*falloff
 var plane=0.
 if z>0.:
  plane=chest*(.129*arch-.014)+.023*rib*blade
  point.y+=.046*(across-.12)*chest*falloff
 else:
  plane=scapula*(.146*blade+.064*arch-.028)
  plane+=.046*exp(-pow((across-.266)/.193,2.))*rib-.031*exp(-pow(across/.143,2.))
  point.y+=.05*upper*arch*falloff
 point.x+=x*falloff*(.023*rib+.034*scapula)*(1.-upper*.57)
 point.z+=z*plane*falloff
 return point

static func deltoid(point,x,z,_radius,s,d):
 var y=point.y
 var outer=maxf(0.,x*s)
 var shape=smoothstep(-.754,-.19,y)*(1.-smoothstep(.117,.243,y))
 var front=exp(-pow((y+.301)/.16,2.))
 point.x+=s*d*(.122*outer*shape-.058*(1.-outer)*front)
 point.y+=d*(.155+.046*outer)*smoothstep(-.127,.211,y)
 point.z+=d*z*(shape*(.092+.101*outer)-.076*front)
 return point

func origin(y:float)->Vector3:
 if arm:return Vector3(-side*.108*smoothstep(-.09,.21,y),y,-.021)
 return Vector3(0.,y,0.)

# Coordinates are angle from the sternum (or front of the arm) and
# height relative to the torso length or the deltoid radius.
func sample(u:float,v:float,h:float)->Vector3:
 var start=origin(v*span)
 # Avoid casting exactly along the shared back edge of two triangles.
 # Sample both faces around the sagittal plane, then take their midpoint.
 if is_equal_approx(u,180.):
  return (sample(179.99,v,h)+sample(180.01,v,h))*.5
 var a=deg_to_rad(u)
 var ray=Vector3(sin(a)*side*width,0.,cos(a)*depth).normalized()
 var hit=hull.intersect_segment(start+ray*3.,start)
 assert(not hit.is_empty(),"Missing olongr shell %s"%[Vector3(u,v,h)])
 return hit.position+ray*h

# The chord between two projected points can still enter the skin at
# a ridge. Locate the buried interval from both ends and lift the edge
# in the local radial frame. The root ring is deliberately left inside.
func clear_edge(left:Array,i:int,right:Array,j:int):
 var a:Vector3=left[i]
 var b:Vector3=right[j]
 # Mesh.get_faces() welds near-coincident positions. Include a small
 # margin on the inside of the bevel before the conversion to ArrayMesh.
 var first=(a-origin(a.y)).normalized()
 var last=(b-origin(b.y)).normalized()
 a-=first*.0008
 b-=last*.0008
 for attempt in 4:
  var hit=hull.intersect_segment(a,b)
  if hit.is_empty():return
  var reverse=hull.intersect_segment(b,a)
  var mid:Vector3=hit.position.lerp(reverse.position,.5) if reverse else (a+b)*.5
  var center=origin(mid.y)
  var axis=(mid-center).normalized()
  var skin=hull.intersect_segment(center+axis*3.,center)
  assert(not skin.is_empty())
  var raise_by=.002+1.66*maxf(0.,(skin.position-mid).dot(axis))
  var dl=raise_by*first
  var dr=raise_by*last
  left[i]+=dl
  right[j]+=dr
  a+=dl
  b+=dr

func expose(loops,peak):
 var top=[peak]
 for k in range(1,loops.size()):
  var ring=loops[k]
  for i in ring.size():
   clear_edge(ring,i-1,ring,i)
   if k==loops.size()-1:
    clear_edge(ring,i,top,0)
   else:
    # Facets may choose either diagonal for a warped quad.
    var inner=loops[k+1]
    clear_edge(ring,i-1,inner,i)
    clear_edge(ring,i,inner,i-1)
    clear_edge(ring,i,inner,i)
 return top[0]

func bed(path,at,level,tone):
 var edge=[]
 for i in path.size():
  var a=Vector2(path[i-1][0],path[i-1][1])
  var b=Vector2(path[i][0],path[i][1])
  var count=ceili(absf(b.x-a.x)/(25. if arm else 17.))
  count=maxi(count,ceili(absf(b.y-a.y)*span/.274))
  for j in count:edge.append(a.lerp(b,float(j)/count))
 var peak=Vector2(at[0],at[1])
 var loops=[]
 var mid=sample(peak.x,peak.y,level)
 var axis=(mid-origin(mid.y)).normalized()
 var under=mid-axis*(level+.152)
 var layers=[[.0,-.018],[.071,.013],[.245,.764*level]]
 if arm or level>.04:layers.append([.575,level])
 for values in layers:
  var ring=[]
  for uv in edge:
   var p=uv.lerp(peak,values[0])
   ring.append(sample(p.x,p.y,values[1]))
  loops.append(ring)
 mid=expose(loops,mid)
 var palette=[tone.lerp(g.shade,.55),tone.lerp(g.light,.166),tone]
 for i in range(1,loops.size()):g.link(loops[i-1],loops[i],under,palette[i-1])
 g.cap(loops[-1],mid,tone,axis)

func body(thickness):
 width=g.breadth
 depth=thickness
 span=g.length
 var main=g.skin.lerp(g.p.hair,.045)
 var woman=g.p.female
 var pale=main.lerp(g.light,.12)
 var dark=main.lerp(g.shade,.263)
 var spark=g.p.eye.lerp(g.skin,.61)
 for s in [-1,1]:
  side=s
  # The clavicle and the trapezius fan out from the base of the neck.
  var collar=.891 if woman else .872
  bed([[3.1,.964],[9,collar],[34,.912 if woman else .937],[61,.946 if woman else .97],
   [64,1.015],[35,1.061],[15,1.067],[4,1.018]],
   [27,.986],.046 if woman else .05,pale)
  # Upper trapezius is shorter and shallower towards the outer shoulder.
  bed([[115,.969],[126,1.017],[149,1.061],[173,1.045],[179,.996],[163,.928],[142,.953]],
   [152,1.004],.06,main)
  if woman:
   bed([[122,.956],[143,.946],[164,.92],[172,.876],[161,.841],[132,.874],[112,.923]],
    [144,.903],.054,pale)
  else:
   bed([[.8,.89],[11,.863],[32,.925],[61,.962],[68,.854],[56,.759],[37,.702],[12,.677],[1.3,.734]],
    [28,.793],.092,main)
   bed([[1.4,.707],[12,.68],[36,.694],[55,.741],[43,.621],[23,.544],[2,.589]],
    [21,.617],.054,main.lerp(dark,.73))
   bed([[111,.951],[142,.942],[163,.917],[170,.837],[160,.778],[155,.76],
    [144,.67],[128,.728],[116,.774],[114,.833]],
    [140,.84],.079,pale)
   bed([[120,.688],[138,.648],[149,.657],[167,.763],[169,.653],[158,.537],[131,.558]],
    [151,.604],.046,main)
   bed([[68,.849],[87,.892],[109,.929],[112,.75],[128,.554],[98,.524],[69,.573],[46,.608],[59,.751]],
    [85,.697],.046,dark)
   bed([[165,.92],[172,.944],[174,.899],[173,.836],[167,.791],[167,.846]],
    [170.4,.874],.037,dark)
  # The obliques follow a continuous lateral ridge down to the belt.
  bed([[1.4,.557],[12,.527],[25,.542],[41,.574],[51,.534],[29,.42],[16,.376 if woman else .403],[1.2,.441]],
   [17,.483],.043 if woman else .049,main)
  if woman:
   bed([[1.5,.424],[16,.362],[31,.399],[35,.334],[21,.284],[3,.237]],
    [14,.313],.028,main.lerp(dark,.31))
  else:
   bed([[1.1,.423],[14,.391],[31,.41],[29,.334],[13,.245],[.9,.267]],
    [13,.334],.032,main.lerp(dark,.56))
  bed([[28,.292],[33,.406],[55,.536],[74,.528],[64,.407],[51,.341]],
   [47,.423],.038,main.lerp(dark,.61))
  bed([[54,.333],[77,.535],[99,.503],[119,.528],[103,.363],[87,.273]],
   [91,.411],.04,main)
  bed([[106,.339],[123,.534],[155,.522],[168,.461],[164,.378],[151,.302]],
   [139,.436],.038,main)
  bed([[152,.286],[168,.374],[171,.497],[178.5,.562],[178.8,.258],[173,.23]],
   [174,.36],.032,dark)
 side=1
 if not woman:
  bed([[172,.586],[172,.716],[180,.786],[188,.716],[188,.586],[180,.531]],
   [180,.65],.033,dark)
 bed([[-3.4,.986],[0.,1.04],[3.4,.986],[0.,.918]],[0.,.976],.043,spark)
 bed([[174,.964],[180,1.001],[186,.964],[186,.883],[180,.8 if not woman else .849],[174,.883]],
  [180,.933],.034,dark)

func shoulder(s,d):
 arm=true
 side=s
 width=d
 depth=d
 span=d
 var main=g.skin.lerp(g.p.hair,.057)
 var upper=main.lerp(g.light,.182)
 bed([[6,.11],[37,.418],[87,.458],[101,.161],[79,-.289],[28,-.511],[-2,-.28]],
  [43,.017],d*.203,upper)
 bed([[96,.426],[143,.355],[181,.054],[163,-.43],[113,-.622],[84,-.323],[106,.126]],
  [135,-.06],d*.192,main)
 bed([[24,-.56],[77,-.32],[109,-.66],[83,-1.23],[59,-1.441],[31,-1.096]],
  [61,-.893],d*.127,main)
 bed([[85,-1.251],[115,-.65],[162,-.489],[177,-.731],[156,-1.175],[118,-1.374]],
  [127,-1.013],d*.135,main.lerp(g.shade,.13))
 var crest=preload("res://anatomy/olongr_crest.gd")
 for c in [[.189,-.023,-.11,.762,1.079,-.622,.333],[.457,-.062,.129,1.161,.562,.278,.264]]:
  var root=Vector3(s*c[0],c[1],c[2])*d
  var tip=Vector3(s*c[3],c[4],c[5])*d
  crest.prism(g,root,tip,d*c[6],g.p.hair.lerp(g.skin,.29),.35,false,hull)

# Roll the long axis of the last sections into the palm frame. The
# elbow and wrist remain at the unmodified centres of the two joints.
static func forearm(g,s):
 var f=g.forearm
 var u=g.p.arm
 var a=g.p.palm
 var skin=g.skin
 var woman=g.p.female
 var flex=g.shade.lerp(skin,.84)
 var profile=func(v,x,z,_radius):
  var t=-v.y/f
  var extensor=smoothstep(.04,.31,t)*(1.-smoothstep(.41,.89,t))
  var ridge=maxf(.0,s*x*.69-z*.73)
  v+=Vector3(s*.7,0.,-.73)*u*extensor*ridge*(.103 if woman else .153)
  var flexor=smoothstep(.05,.4,t)*(1.-smoothstep(.47,.72,t))
  v.z+=u*flexor*maxf(0.,z)*.086
  var roll=smoothstep(.49,1.04,t)
  return v.rotated(Vector3.UP,-s*1.022*roll)
 var rows=[[-f-a*.142,a*.198,a*.136],[-f-a*.064,a*.302,a*.199],
  [-f,a*.349,a*.251],[-f*.952,a*.356,a*.264],
  [-f*.879,a*.38,a*.302,.003],[-f*.801,lerpf(a*.38,u*.72,.57),lerpf(a*.302,u*.614,.62),.003],
  [-f*.718,u*.713,u*.637,.0,s*.009],[-f*.625,u*.82,u*.75,.003,s*.012],
  [-f*.517,u*.924,u*.821,.006,s*.015],[-f*.376,u*1.009,u*.918,.012,s*.023],
  [-f*.263,u*1.045,u*.976,.008,s*.026],[-f*.167,u*.979,u*.963,-.01,s*.013],
  [-f*.075,u*.849,u*.879,-.023,s*.005],[-.012,u*.788,u*.819,-.029],
  [u*.344,u*.673,u*.699,-.024],[u*.661,u*.342,u*.371,-.015]]
 g.loft(rows,[flex,flex,skin,skin,skin,skin,skin,skin,skin,skin,skin,skin,skin,flex,flex,flex],16,.892,profile)
 # Preserve the hewn planes above the joint, but share the radial
 # normals of the hand where the two rotating meshes overlap.
 for i in g.vertices.size():
  var v=g.vertices[i]
  var w=1.-smoothstep(.018,.19,absf(v.y+f))
  if w>0.:
   var radial=Vector3(v.x,0.,v.z).normalized()
   var n=g.normals[i]
   w*=smoothstep(.43,.91,n.dot(radial))
   g.normals[i]=n.lerp(radial,w).normalized()
 var beds=new(g)
 beds.ulna(s,u,f,woman)
 return g.finish()

func ulna(s,u,f,woman):
 side=s
 width=u
 depth=u
 span=f
 var main=g.skin.lerp(g.p.hair,.043)
 var pale=main.lerp(g.light,.137)
 var dark=main.lerp(g.shade,.19)
 var depth_scale=u*(.84 if woman else 1.)
 # A narrow elbow point behind the hinge, then two offset courses on
 # the outside of the forearm. Keep the inside of the elbow clear.
 bed([[144,-.142],[164,-.045],[196,-.052],[216,-.148],[196,-.263],[171,-.222]],
  [179,-.149],depth_scale*.166,main)
 bed([[37,-.237],[67,-.147],[113,-.108],[139,-.161],[145,-.299],[113,-.441],[61,-.374]],
  [93,-.271],depth_scale*.208,pale)
 bed([[149,-.198],[171,-.246],[200,-.289],[207,-.382],[163,-.539],[128,-.413],[149,-.31]],
  [170,-.363],depth_scale*.147,main)
 bed([[38,-.417],[62,-.397],[112,-.468],[120,-.594],[69,-.694],[30,-.547]],
  [73,-.528],depth_scale*.158,main)
 bed([[137,-.47],[166,-.564],[155,-.694],[119,-.803],[114,-.71],[125,-.598]],
  [140,-.632],depth_scale*.124,dark)
