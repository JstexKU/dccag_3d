extends "res://anatomy/humanoid_face.gd"

# The same meridians drive the facial planes, inset gems, lips and Blink.
# Keep the mineral silhouette in the skull even with a smooth crown.
var shell

static func breadth(design):
 return design.skull*(.849 if design.female else .917)

func _init(mesh,design):
 super(mesh,design)
 w=breadth(p)
 jaw=clampf(p.jaw*(.914 if female else 1.016),w*(.639 if female else .725),w*(.811 if female else .936))
 tip+=.002 if female else .004
 wing=lerpf(1.,wing,.73)*(.941 if female else 1.022)
 flush=skin.lerp(p.light,.11)

func landmark(v,j):
 var y=v.y
 var side=signf(v.x)
 var x=absf(v.x)/w
 var arch=exp(-pow((y-.388)/.078,2.))
 var chin=1.-smoothstep(.066,.161,y)
 var orbit_height=exp(-pow((y-orbit)/.054,2.))
 var brow_height=exp(-pow((y-.565)/.062,2.))
 var temple=exp(-pow((y-.59)/.177,2.))
 if j<=7:
  var wing_plane=smoothstep(.22,.62,x)
  var socket=exp(-pow((x-.416)/.27,2.))
  # Inclined supraorbital plane. Preserve a clear opening around the gem.
  v.z+=brow_height*(.033 if female else .049)*(1.-.72*wing_plane)
  v.z-=orbit_height*socket*(.012 if female else .018)
  v.z+=arch*wing_plane*(.007 if female else .019)
  v.z+=chin*(.014 if female else .022)*(1.-.41*wing_plane)
  if y<.15:
   # Define the underside of the chin before the angle of the jaw.
   v.y+=.023*smoothstep(.15,.83,x)*(1.-smoothstep(.043,.142,y))
   v.z+=.014*exp(-pow((y-.103)/.044,2.))*(1.-.4*wing_plane)
  v.z+=.041*exp(-pow((y-.193)/.074,2.))*(1.-wing_plane*.889)
  if j in [2,3]:v.z-=.016*exp(-pow((y-.314)/.081,2.))
  if j<=2:
   v.z+=[.035,.021,.005][j]*exp(-pow((y-.379)/.091,2.))
   v.z+=.013*exp(-pow((y-.266)/.032,2.))
  if j in [3,4,5]:
   v.z-=.009*exp(-pow((y-.246)/.088,2.))*(.54 if j==3 else 1.)
  if j==5:v.z+=.006*arch
  if j==6:v.z+=.005*arch-.008*temple
  if j==7:v.z+=.024*arch
  v.z-=(.024 if female else .046)*smoothstep(.611,.86,y)*(1.-smoothstep(.87,1.,y))
 # Shape the gonial edge and the zygomatic arch before the temporal recess.
 if j>=4 and j<=8:
  var cheek_rise=arch*(.007 if female else .012)
  v.x+=side*w*smoothstep(.39,.89,x)*(cheek_rise-.042*temple)
  if j>=6:
   v.y+=.038*exp(-pow((y-.14)/.095,2.))*smoothstep(.51,.91,x)
 return v

# At the back of the jaw the standard round cage climbs steeply. Carry
# the occipital slope farther down before it turns under the nape.
const REAR=[
 [.006,.14],[.032,.04],[.073,-.074],[.109,-.223],[.145,-.311],
 [.177,-.365],[.213,-.399],[.236,-.417],[.262,-.43],[.295,-.446],
 [.337,-.466],[.391,-.483],[.433,-.494],[.468,-.501],[.512,-.507],
 [.548,-.511],[.592,-.511],[.684,-.506],[.761,-.485]]
var level=0

func refine_ring(loop):
 var row=level
 level+=1
 if row<REAR.size():
  var t=smoothstep(.22,.476,REAR[row][0])*(1.-smoothstep(.694,.846,REAR[row][0]))
  var lower=1.-smoothstep(.17,.335,REAR[row][0])
  for k in loop.size():
   var j=absi(k-12)
   if j<8:continue
   var v=loop[k]
   var factor=[0.,.20,.68,.921,1.][j-8]
   v.y=lerpf(v.y,REAR[row][0],factor)
   v.z=lerpf(v.z,REAR[row][1]+w*[.0,.38,.26,.079,.0][j-8],factor)
   v.x*=1.+t*[-.008,.005,.046,.112,0.][j-8]-lower*[0.,.06,.104,.18,0.][j-8]
   loop[k]=v
 # Break up the old spherical vault with paired parietal planes and a
 # shallow central notch where the occiput meets the upper neck.
 for k in loop.size():
  var j=absi(k-12)
  var v=loop[k]
  var dome=smoothstep(.55,.78,v.y)*(1.-smoothstep(.825,.99,v.y))
  if j>=6:
   v.x*=1.+[.016,.031,.048,.077,.112,.155,0.][j-6]*dome
   v.y+=.014*dome*float(j>=9)
  if j>=9:
   v.z+=dome*[.0,-.013,-.009,.013][j-9]
   v.z+=exp(-pow((v.y-.314)/.103,2.))*[.0,-.01,-.018,.007][j-9]
  loop[k]=v
 var refined=super.refine_ring(loop)
 for k in range(1,refined.size(),2):
  var plane=smoothstep(7.,11.,absf(k-24)*.5)
  refined[k]=refined[k].lerp(loop[k/2].lerp(loop[(k/2+1)%24],.5),.85*plane)
 return refined

func skull():
 var start=g.indices.size()
 var first=g.vertices.size()
 super.skull()
 shell=g.surface_hull(start)
 # The cleaved planes at the temple and occiput catch a broad light.
 # Leave the lower eyelid and philtrum on the shared smooth surface.
 for i in range(first,g.vertices.size()):
  var v=g.vertices[i]
  var t=absf(v.x)/w
  var socket=exp(-pow((v.y-orbit)/.075,2.)-pow((t-.423)/.294,2.))*smoothstep(.12,.28,v.z)
  var jaw_plane=exp(-pow((v.y-.18)/.127,2.))*smoothstep(.36,.88,t)
  var rock=skin.lerp(shade,.27*jaw_plane).darkened(.42*socket)
  if v.z>.265 and v.y<.59:
   var bridge=exp(-pow((v.y-.36)/.106,2.))
   var facet=exp(-pow((t-.183)/.089,2.))
   var tip_light=exp(-pow((v.y-.33)/.052,2.)-pow(t/.127,2.))
   rock=rock.darkened(.22*bridge*facet).lerp(p.light,.26*tip_light)
  if v.z<-.21:
   var cleft=exp(-pow((v.y-.33)/.146,2.))
   rock=rock.lerp(shade,cleft*(.31+.27*exp(-pow(t/.137,2.))))
  g.colours[i]=rock

# Project polar coordinates onto the actual triangulated skull. The side
# surface and the back of the head lie outside the frontal sampling grid.
func radial(s,angle):
 var a=deg_to_rad(angle)
 return Vector3(s*sin(a),0,cos(a))

func point(s,uv,offset):
 var axis=radial(s,uv.x)
 var center=Vector3(0,uv.y,-.054+.102*(1.-smoothstep(.102,.244,uv.y)))
 var hit=shell.intersect_segment(center+axis,center)
 assert(not hit.is_empty(),"Missing olongr surface %s"%uv)
 return hit.position+axis*offset

func ear(s):
 # Recessed acoustic aperture. The root follows the temple instead of
 # continuing beyond the skull as a stack of horizontal spikes.
 var outline=[Vector2(76,.483),Vector2(81,.543),Vector2(94,.599),Vector2(104,.567),
  Vector2(102,.481),Vector2(96,.386),Vector2(88,.321),Vector2(81,.345),Vector2(79,.405)]
 var focus=Vector2(86,.434)
 var axis=radial(s,88.)
 var center=point(s,focus,.0)
 var old=[]
 for layer in [[1.,-.021],[.952,.014],[.752,.048],[.514,.031],[.372,.012]]:
  var ring=[]
  for uv in outline:
   var edge=smoothstep(.342,.591,uv.y)
   var depth=layer[1]*(.77+.53*edge)
   ring.append(point(s,focus.lerp(uv,layer[0]),depth))
  if old:
   var tint=skin.lerp(p.light,.22)
   if layer[0]>.82:tint=skin.lerp(shade,.22)
   if layer[0]<.6:tint=skin.lerp(shade,.60)
   g.link(old,ring,center-axis*.105,tint)
  old=ring
 g.cap(old,center+axis*.005,shade.darkened(.63),axis)

# Reduce the ink on the upper lid without moving the aperture or Blink keys.
func eye(s):
 var first=g.vertices.size()
 super.eye(s)
 var line=Color("28131f").srgb_to_linear()
 for i in range(first,g.vertices.size()):
  var v=g.vertices[i]
  var c=g.colours[i]
  if v.y>orbit-.035 and v.y<orbit+.077 and c.is_equal_approx(line):
   g.colours[i]=c.lerp(shade,.27 if female else .49)

# An undercut over the orbital rim with a broad return into the forehead.
# Its outer tip disappears into the same tangent as the temporal plane.
func brow(s,tilt,_dark):
 var old=[]
 var rise=.014 if female else -.002
 var depth=.023 if female else .036
 for data in [[.063,.509,.074,.0],[.154,.512,.101,.72],[.298,.516,.105,1.],[.415,.523,.104,1.],
  [.565,.539,.092,.91],[.735,.556,.08,.56],[.859,.568,.04,.0]]:
  var x=s*w*data[0]
  var y=data[1]+rise+(tilt-.013)*(data[0]-.38)*2.
  var h=data[2]
  var b=depth*data[3]
  var row=[]
  for edge in [[-.05,-.007],[.103,b*.746],[.226,b],[.424,b*.958],[.64,b*.62],[.864,b*.23],[1.,-.008]]:
   row.append(surface(x,y+h*edge[0],edge[1],true))
  if old:
   var tones=[shade.darkened(.24),skin.lerp(p.light,.139),skin,skin,skin.lerp(p.light,.044),skin]
   for i in 6:g.face(old[i],row[i],row[i+1],tones[i],Vector3.BACK,old[i+1])
  old=row

# Columns run across a single stone bed. Each one follows the curvature
# at its lower edge, bevel, ridge and upper edge. The end columns sink
# into the base mesh; there is no separate spike or back-facing cap.
func bed(s,columns,tone,depth):
 var old=[]
 var knots=[columns[0]]
 for i in range(1,columns.size()):
  var a=columns[i-1]
  var b=columns[i]
  var count=ceili((b[0]-a[0])/9.)
  for j in range(1,count+1):
   var knot=[]
   for k in a.size():knot.append(lerpf(a[k],b[k],float(j)/count))
   knots.append(knot)
 for col in knots:
  var row=[]
  for layer in [[.0,-.008],[.084,.008],[.201,.014],[.58,depth],[.88,.013],[1.,-.009]]:
   var pos=Vector2(col[0]+(layer[0]-.5)*col[4],lerpf(col[1],col[2],layer[0]))
   row.append(point(s,pos,lerpf(-.011,layer[1],col[3])))
  if old:
   var tones=[tone.lerp(shade,.61),tone.lerp(p.light,.21),tone.lerp(shade,.12),tone,tone]
   var axis=radial(s,col[0])
   for i in 5:g.face(old[i],row[i],row[i+1],tones[i],axis,old[i+1])
  old=row

# A mineral seam is a tapering cut, with one lip catching the light.
# Its bends are measured on the shell to avoid straight floating chords.
func seam(s,path,width,hue):
 var old=[]
 var scale=Vector2(.007,1.)
 for i in range(1,path.size()):
  var a=Vector2(path[i-1][0],path[i-1][1])
  var b=Vector2(path[i][0],path[i][1])
  var delta=(b-a)*scale
  var side=delta.orthogonal().normalized()/scale
  var steps=ceili(delta.length()/.04)
  for j in range(0 if i==1 else 1,steps+1):
   var mix=float(j)/steps
   var uv=a.lerp(b,mix)
   var edge=width*lerpf(path[i-1][2],path[i][2],mix)
   var row=[point(s,uv-side*edge,.003),point(s,uv,.004),point(s,uv+side*edge,.0045)]
   if old:
    var axis=radial(s,uv.x)
    g.face(old[0],row[0],row[1],hue,axis,old[1])
    g.face(old[1],row[1],row[2],skin.lerp(p.light,.41),axis,old[2])
   old=row

func details(s):
 var light=p.light
 var grain=skin.lerp(p.hair,.053)
 var crack=shade.darkened(.26)
 bed(s,[[21,.354,.382,0.,0.],[30,.312,.407,1.,4.],[42,.271,.425,1.,4.],
  [58,.282,.449,1.,-1.],[71,.354,.486,.92,-5.],[77,.406,.493,.0,-3.]],
  skin.lerp(light,.066),.019 if female else .023)
 bed(s,[[47,.527,.623,0.,2.],[64,.527,.714,1.,6.],[83,.581,.742,1.,9.],
  [105,.616,.705,1.,4.],[123,.592,.695,.64,-7.],[141,.551,.663,.0,-8.]],grain,.028)
 bed(s,[[101,.333,.477,0.,-4.],[112,.324,.594,.91,-7.],[124,.39,.584,1.,-5.],
  [144,.427,.527,.83,5.],[164,.401,.469,0.,3.]],skin.lerp(shade,.17),.025)
 seam(s,[[36,.271,.15],[45,.237,.82],[59,.245,.96],[68,.17,.62],[81,.213,.09]],.007,crack)
 seam(s,[[52,.612,.11],[41,.753,1.],[49,.786,.72],[45,.858,.11]],.007,crack)
 seam(s,[[89,.792,.14],[106,.727,.86],[128,.722,1.],[139,.615,.54],[157,.56,.14]],.008,crack)
 seam(s,[[176,.752,.09],[158,.634,.78],[149,.531,.48],[153,.448,.11]],.007,crack)
 bed(s,[[103,.293,.363,0.,.0],[121,.249,.355,.92,-5.],[138,.261,.414,1.,4.],
  [155,.23,.386,1.,5.],[167,.214,.397,.79,3.],[179,.231,.331,.0,1.]],
  skin.lerp(shade,.132),.023)
 seam(s,[[110,.318,.1],[124,.39,.93],[144,.427,1.],[159,.401,.68],[179,.433,.12]],.009,crack)
 # A sliver of the crown colour remains when the removable crest is hidden.
 bed(s,[[1.,.616,.755,0.,0.],[11,.624,.814,.92,6.],[23,.651,.835,1.,7.],
  [36,.694,.781,.89,2.],[49,.667,.765,0.,-5.]],skin.lerp(light,.044),.019)
 var vein=p.hair.lerp(p.eye,.531)
 seam(s,[[.22,.794,.1],[4.1,.726,.78],[2.4,.686,.98],[5.1,.64,.77],[.2,.589,.2]],.011,vein)
 if p.v[5]!=0:
  var origin=28.+p.v[5]*3.
  seam(s,[[origin,.72,.14],[origin+6.,.656,1.],[origin+2.,.607,.13]],.009,vein)
