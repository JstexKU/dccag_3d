extends "res://anatomy/facets.gd"
const Design=preload("res://anatomy/design.gd")
const Portrait=preload("res://anatomy/portrait.gd")
const Studio=preload("res://anatomy/studio.gdshader")
var p
var skin
var light
var shade
var fabric
var trim
var mineral
var dragon
var beast
var demon
var dwarf
var hip
var knee
var shoulder
var elbow
var forearm
var length
var breadth
var socket
var anatomy

func _init(design):
 p=design
 skin=p.skin
 light=p.light
 shade=p.shade
 fabric=p.cloth
 trim=p.seam
 mineral=p.race=="olongr"
 dragon=p.race=="dragonkin"
 beast=p.race=="beastman"
 demon=p.race=="demonkin"
 dwarf=p.race=="dwarf"
 hip=p.heads*(.463 if dwarf else (.511 if p.elf else .493))
 knee=hip*.517
 shoulder=p.heads-(1.254 if dwarf else 1.423)
 length=shoulder-hip
 breadth=p.width
 elbow=(length+.202)*.514
 forearm=(length+.202)-elbow
 socket=p.pelvis*.512
 if p.shared_anatomy:
  shoulder=p.heads-(1.468 if p.female else 1.419)-(.106 if p.elf else 0.)
  length=shoulder-hip
  elbow=(length+.382)*.513
  forearm=length+(.501 if p.elf else .382)-elbow
  breadth*=.961 if p.female else 1.021
  socket*=1.039 if p.female else 1.
  anatomy=preload("res://anatomy/humanoid_body.gd").new(self)

static func joint(parent,label,at,mesh):
 var node=MeshInstance3D.new()
 node.name=label
 node.mesh=mesh
 node.position=at
 parent.add_child(node)
 return node

static func illuminate(actor):
 var material=ShaderMaterial.new()
 material.shader=Studio
 for node in actor.find_children("*","MeshInstance3D",true,false):node.material_override=material

func model(closed=false,covered=false):
 var actor=Node3D.new()
 actor.name=p.race+str(int(p.female))
 actor.scale=Vector3.ONE*p.h/p.heads
 var chest=joint(actor,"Spine",Vector3.UP*hip,torso())
 var f=Portrait.new(p)
 var face=joint(chest,"Head",Vector3(0,p.heads-1.-hip,.108 if dragon or beast else .041),f.head())
 var hair=f.crown(covered)
 if hair:joint(face,"Crown",Vector3.ZERO,hair)
 if p.is_tail:joint(chest,"Tail",Vector3.ZERO,tail())
 for s in [-1,1]:
  var side="L" if s<0 else "R"
  var upper=joint(chest,"Sleeve"+side,Vector3(s*breadth,length,0.),arm(s))
  upper.rotation.z=s*.536
  var lower=joint(upper,"Elbow"+side,Vector3.DOWN*elbow,bracer(s))
  lower.rotation.x=-.072
  var wrist=joint(lower,"Wrist"+side,Vector3.DOWN*forearm,hand(s,closed))
  wrist.rotation.y=-s*.97
  var thigh=joint(actor,"Thigh"+side,Vector3(s*socket,hip,0),leg(s))
  thigh.rotation.z=s*.046
  var shin=joint(thigh,"Knee"+side,Vector3.DOWN*(hip-knee),shinbone(s))
  var base=joint(shin,"Foot"+side,Vector3.DOWN*(knee-.236),foot(s))
  base.rotation.y=s*.113
 return actor

func torso():
 if anatomy:return anatomy.torso()
 var l=length
 var a=p.pelvis
 var b=p.waist
 var chest=breadth*(.937 if p.female else .949)
 var depth=lerpf(.449,.568,(p.mass-.89)/.35)*(.978 if p.female else 1.)
 if dwarf:depth*=1.108
 if dragon or mineral:depth*=1.12
 var collar=p.skull*(.774 if dragon or mineral or dwarf else (.571 if p.female else .677))
 var front=.058 if p.female and not dragon and not mineral else 0.
 # Single fitted garment around pelvis, abdomen, ribs and scapulae.
 var dark=fabric.darkened(.341)
 loft([[-.177,a*.889,depth*.779,-.066],[.044,a*1.013,depth*.953,-.052],
  [.181*l,(a+b)*.508,depth*.897,-.015],[.328*l,b,depth*.814,.011],
  [.49*l,lerpf(b,chest,.448),depth*.934],[.627*l,chest*.902,depth,front*.62],
  [.77*l,chest,depth*1.073,.023+front],[.91*l,breadth,depth*.911,.001],
  [l+.046,breadth*.942,depth*.701,-.04],[l+.153,breadth*.732,depth*.598,-.033],
  [l+.208,collar*1.116,depth*.551,-.014]],
  [dark,dark,dark,fabric,fabric,fabric,fabric,fabric,fabric,fabric,fabric],16,.799)
 loft([[l+.048,collar*1.479,depth*.61,-.027],[l+.216,collar,collar,-.023],
  [p.heads-hip-.906,collar*.971,collar*1.052,.008],[p.heads-hip-.739,collar*1.074,collar*1.05,.012]],skin,12)
 loft([[l+.153,collar*1.563,depth*.649,-.032],[l+.203,collar*1.263,depth*.561,-.016],[l+.231,collar*1.153,depth*.53,-.01]],[dark,dark,trim],14)
 loft([[.159*l,(a+b)*.52,depth*.937,-.015],[.17*l,(a+b)*.518,depth*.927,-.015],
  [.214*l,(a+b)*.511,depth*.903],[.224*l,(a+b)*.506,depth*.887]],[trim,trim,dark,trim],16,.79)
 for s in [-1,1]:
  # Seams follow the clavicles and the insertions of the shoulder blades.
  sweep([Vector3(s*.078,l-.067,depth*.877),Vector3(s*.355,l+.036,depth*.694),Vector3(s*breadth*.839,l+.084,depth*.452)],
   [.008,.025,.008],fabric.lightened(.086),.68,5)
  lock(Vector3(s*.216,l+.071,-depth*.668),Vector3(s*.573,l-.148,-depth*1.105),Vector3(s*chest*.521,l*.563,-depth*.981),.124,fabric.lightened(.028),.321)
  if not (mineral or dragon):
   lock(Vector3(s*collar*.754,l+.209,.176),Vector3(s*collar*.836,l+.376,.172),Vector3(s*collar,p.heads-hip-.864,.039),.044,skin)
  if not (dragon or mineral):
   var rib=Vector3(s*chest*.484,l*.775,depth*1.065+front)
   var shape=[Vector3(s*.024,l*.9,depth*.941),Vector3(s*chest*.664,l*.943,depth*.744),
    Vector3(s*chest*.974,l*.823,depth*.463),Vector3(s*chest*.792,l*.68,depth*.751),
    Vector3(s*chest*.424,l*.631,depth*.969+front),Vector3(.048*s,l*.667,depth*1.038+front)]
   shield(shape,rib+Vector3.BACK*(.072 if p.female else .042),fabric.lightened(.021))
   sweep([Vector3(s*.494*a,l*.213,depth*.783),Vector3(s*b*.799,l*.422,depth*.701),
    Vector3(s*.715*chest,l*.643,depth*.777),Vector3(s*chest*.951,l*.89,depth*.482)],
    [.011,.014,.016,.018],fabric.lightened(.078),.53,5)
  if demon:
   for i in 3:lock(Vector3(s*.13,l-.18*i,-depth*.71),Vector3(s*.122,l+.07-.18*i,-depth),Vector3(s*.07,l+.157-.18*i,-depth*1.09),.069,shade)
 if mineral or dragon:
  # Each tier has a recessed underside. Edges converge at the sternum.
  for i in 4:
   var y=l*(.887-.158*i)
   var z=depth*[1.16,1.192,1.106,1.03][i]
   var x=chest*[1.03,.928,.731,.697][i]
   for s in [-1,1]:
    var tint=skin.lerp(light,.25 if mineral else .463).darkened(.042*i)
    shield([Vector3(.013*s,y+.161,z-.022),Vector3(x*.682*s,y+.186,z-.076),
     Vector3(x*s,y+.061,z*.576),Vector3(x*.778*s,y-.106,z*.886),
     Vector3(.033*s,y-.194,z-.025)],Vector3(x*.354*s,y-.012,z+.052),tint)
  for i in 3:
   var y=l+.236+.108*i
   lock(Vector3(0,y+.106,.193),Vector3(0,y+.051,.39),Vector3(0,y-.103,.261),.238,light if dragon else skin,.512)
 return finish()

func plate(s,y,r,tint):
 var x=r*s
 var n=Vector3(s,0,.4)
 shield([Vector3(x*.683,y+r*.962,r*.693),Vector3(x*.876,y+r*.856,-r*.635),
  Vector3(x*1.122,y-r*.081,-r*.81),Vector3(x*.839,y-r*1.088,r*.134),
  Vector3(x*.728,y-r*.393,r*.835)],Vector3(x*1.285,y-.05,r*.245),tint,n)

func arm(s):
 if anatomy:return anatomy.upper_arm(s)
 var u=p.arm
 var b=elbow
 var d=u*1.194
 loft([[-b-.119,u*.554,u*.601],[-b,u*.791,u*.804],[-b*.78,u*.893,u*.911],
  [-b*.548,u*1.043,u*1.213,.042],[-b*.31,u*1.066,u*1.065],[-.217,d,d*1.045],
  [-.046,d*1.125,d*1.121],[.121,d*.934,d*.974,0,-s*.039],[.219,d*.506,d*.661,0,-s*.086]],
  [shade,skin,skin,skin,skin,skin,skin,skin,skin],12,.891)
 if mineral or dragon:
  for i in 3:plate(s,.034-i*.168,d*(1.025-.083*i),skin.lerp(light,.469-i*.137))
  if mineral:
   for i in 2:
    var a=Vector3(s*d*.686,-.066,-.112+i*.176)
    sweep([a,a+Vector3(s*.109,.136,.019),a+Vector3(s*(.19+.108*i),.349-.077*i,-.13)],[.134,.099,.009],p.hair,.872,5)
 elif demon:plate(s,-.045,d,shade.lerp(skin,.612))
 elif beast:lock(Vector3(s*d*.75,.058,.068),Vector3(s*d*1.41,-.139,.027),Vector3(s*d*1.478,-.29,-.109),.107,p.hair)
 return finish()

func bracer(s):
 if anatomy:return anatomy.forearm(s)
 var u=p.arm
 var f=forearm
 var wrist=p.palm*.389
 loft([[-f-.042,wrist*.951,wrist*.832],[-f*.937,wrist,wrist*.846],[-f*.713,u*.768,u*.696],
  [-f*.403,u*.978,u*.917],[-f*.245,u*1.022,u*1.038,-.014],[-.079,u*.863,u*.952,-.019],
  [.083,u*.684,u*.726,-.02],[.13,u*.337,u*.396]],skin,10,.892)
 if dragon or mineral:
  for i in 3:plate(s,-f*(.226+.201*i),u*(1.048-.103*i),skin.lerp(light,.354))
 if beast or demon:
  for i in 3:lock(Vector3(u*s*.463,-.103*i,-u*.742),Vector3(u*s,-.193-.138*i,-u*1.144),
   Vector3(s*u*1.06,-.278-.226*i,-u*(1.974-.237*i)),u*.416,p.hair if beast else shade)
 return finish()

# Palm faces +Z. Curl around transverse knuckles, preserving phalanx lengths.
var finger_starts=[]
func hand(s,closed=false):
 finger_starts.clear()
 if anatomy:return anatomy.hand(s,closed,finger_starts)
 s=-s # Thumb and index are lateral in the palm-forward rest pose.
 var a=p.palm
 var length_ratio=.794 if dwarf else 1.
 var palm=a*1.004*length_ratio
 var nail=ink_colour()
 var claw=dragon or beast or demon
 loft([[-palm,a*.446,a*.211],[-palm*.826,a*.52,a*.268],[-palm*.413,a*.48,a*.284],
  [-palm*.105,a*.38,a*.268],[.048,a*.339,a*.303]],skin,10,.695)
 for i in 4:
  finger_starts.append(vertices.size())
  var r=a*[.122,.126,.118,.101][i]
  var x=s*(i-1.5)*a*.241
  var base=Vector3(x,-palm*(.902 if i<3 else .833),0.)
  var reach=a*length_ratio*[.956,1.036,.966,.772][i]
  var path=[base]
  var bend=[.965,2.155,3.349] if closed else [.031+.028*i,.109+.07*i,.219+.109*i]
  for k in 3:
   var dir=Vector3((i-1.3)*s*(.021 if closed else .072),-cos(bend[k]),sin(bend[k]))
   path.append(path[-1]+dir*reach*[.445,.313,.242][k])
  var joint1=path[1]
  var joint2=path[2]
  var contours=[path[0],path[0].lerp(joint1,.72),joint1,joint1.lerp(joint2,.263),joint2,joint2.lerp(path[3],.766),path[3]]
  sweep(contours,[r*1.015,r*.903,r*1.04,r*.939,r*.863,r*.806,r*.547],skin,.968,7,Vector3.RIGHT)
  lock(base+Vector3(0.,-.024,-r*.666),Vector3(x*.85,-palm*.699,-a*.318),Vector3(x*.47,-palm*.101,-a*.221),r*.526,skin.lerp(light,.261),.363)
  var tip=path[-1]
  var tangent=(tip-path[-2]).normalized()
  var dorsal=Vector3(0,-sin(bend[-1]),-cos(bend[-1]))
  var root=tip-tangent*r*.903+dorsal*r*.667
  sweep([root,tip+dorsal*r*.613,tip+tangent*r*(1.414 if claw else .37)],
   [r*.501,r*.59,.003],nail,.416,6,dorsal)
  oval(base-Vector3.BACK*r*.647,Vector3(r,r*1.186,r*.719),shade.lerp(light,.436),6)
  if mineral:oval(path[1],Vector3.ONE*r*1.052,light,6)
 finger_starts.append(vertices.size())
 # Thenar mound flows into the thumb. Oppose the thumb across the palm in grip.
 oval(Vector3(-s*a*.237,-palm*.428,a*.206),Vector3(a*.226,palm*.348,a*.181),skin,8)
 var thumb=[Vector3(-s*a*.196,-palm*.382,a*.088),Vector3(-s*a*.481,-palm*.54,a*(.34 if closed else .23)),
  Vector3(-s*a*(.472 if closed else .684),-palm*.81,a*(.68 if closed else .34)),Vector3(s*a*(.051 if closed else -.762),-palm*(.998 if closed else 1.127),a*(.79 if closed else .401))]
 sweep(thumb,[a*.249,a*.194,a*.149,a*.113],skin,.924,12)
 var end=thumb[-1]
 var dir=(end-thumb[-2]).normalized()
 var nail_axis=Vector3.BACK if closed else Vector3(-s*.89,0,-.456)
 sweep([end-dir*a*.138+nail_axis*a*.103,end+nail_axis*a*.114,end+dir*a*(.148 if claw else .046)],[a*.063,a*.079,.003],nail,.51,5)
 finger_starts.append(vertices.size())
 if beast:
  oval(Vector3(0,-palm*.58,a*.243),Vector3(.31,.28,.09)*a,shade,8)
 return finish()

func ink_colour():
 return shade.darkened(.521) if dragon or demon or beast else light

func leg(s):
 if anatomy:return anatomy.thigh(s)
 var u=socket
 var l=hip-knee
 loft([[-l-.072,u*.509,u*.579],[-l,u*.644,u*.688],[-l*.832,u*.74,u*.857],
  [-l*.571,u*.921,u*1.032,.029],[-l*.311,u*1.009,u*1.126],
  [-l*.154,u*1.042,u*1.257,-.044],[.093,u*.96,u*1.163,-.086]],
  [shade,skin,skin,skin,skin,skin,skin],12)
 loft([[-l*.553,u*.937,u*1.092,.014],[-l*.534,u*.944,u*1.098,.013],
  [-l*.28,u*1.056,u*1.217,-.024],[-l*.114,u*1.074,u*1.314,-.047],[.092,u*.984,u*1.233,-.06]],
  [trim,trim,fabric.darkened(.28),fabric.darkened(.28),fabric.darkened(.28)],12,.894)
 return finish()

func shinbone(s):
 if anatomy:return anatomy.shin(s)
 var u=p.foot*.556
 var l=knee-.236
 loft([[-l-.066,u*.599,u*.6],[-l,u*.696,u*.712],[-l*.816,u*.63,u*.669,-.016],
  [-l*.608,u*.931,u*.893,-.067],[-l*.349,u*1.12,u*1.17,-.063],
  [-l*.184,u*.913,u*.991,-.037],[-.024,u*.899,u*.88],[.109,u*.709,u*.728]],skin,12)
 oval(Vector3(0,-.041,u*.716),Vector3(.624*u,.722*u,.343*u),skin.lerp(light,.193),8)
 if mineral or dragon:
  for i in 3:plate(s,-l*(.252+i*.19),u*(.975-.062*i),skin.lerp(light,.387-.082*i))
 elif beast:
  lock(Vector3(0,-l*.683,-u*.512),Vector3(0,-l*.83,-u*1.409),Vector3(0,-l,-u*1.227),u*.699,p.hair)
 return finish()

func foot(s):
 if anatomy:return anatomy.foot(s)
 var w=p.foot
 var length_ratio=.932 if dwarf else 1.
 var tip=.592*length_ratio
 # Plantigrade heel, raised arch, metatarsal fan.
 sweep([Vector3(0,-.115,-.203),Vector3(0,-.111,-.106),Vector3(0,-.067,.074),
  Vector3(-s*.013,-.099,.266),Vector3(0,-.123,tip-.122),Vector3(0,-.159,tip-.016)],
  [w*.278,w*.409,w*.397,w*.441,w*.51,w*.404],skin,.593,10,Vector3.UP)
 loft([[-.197,w*.371,.167,-.037],[-.092,w*.418,.241,.001],[.048,w*.364,.203,.016],[.136,w*.301,.117,-.027]],skin,10)
 for i in 5:
  var radius=w*(.123-.013*i)
  var a=Vector3(s*w*[-.372,-.139,.077,.263,.421][i],-.164,tip-.147)
  var b=a+Vector3(.008*s,-.008,.268-.028*i)
  sweep([a,a.lerp(b,.472)+Vector3.UP*.016,b-Vector3.BACK*.044,b],[radius*1.141,radius*1.212,radius,radius*.658],skin,.986,7,Vector3.UP)
  sweep([b+Vector3(0,radius*.79,-.063),b+Vector3.UP*radius*.748,b+Vector3(0,-.002,.097 if dragon or beast else .013)],
   [radius*.583,radius*.673,.003],ink_colour(),.521,6,Vector3.UP)
 # Flatten only the plantar surface, keeping every stance on the same plane.
 for i in vertices.size():
  if vertices[i].y<-.236:vertices[i].y=-.236
 return finish()

func tail():
 var path=[]
 var radii=[]
 var colours=[]
 var scale=[1.,1.16,.711,0.][p.v[15]]
 var fox=beast and p.ear==2
 var cat=beast and p.feline
 var radius=.197 if dragon else (.093 if demon else .151)
 var length_factor=3.012 if demon or cat else (3.326 if dragon else 2.579)
 for i in 17:
  var u=i/16.
  var x=sin(u*2.26)*u*(1.69 if demon else 1.381)
  var y=.032-1.69*sin(u*(2.851 if demon or cat else 2.033))
  var z=-.307-length_factor*(u-.257*u*u)
  path.append(Vector3(x,y,z)*Vector3(scale,scale,scale))
  var r=radius*(1.-u*.811)
  if fox:r=.148+.231*sin(PI*u)-.114*u
  elif cat:r=.096-.052*u
  elif dragon:r*=1.486
  elif beast:r+=.088*sin(PI*u)
  radii.append(r)
  colours.append(light if fox and i>12 else (shade if beast and i>13 else skin))
 sweep(path,radii,colours,1.,9,Vector3.UP)
 if dragon or (beast and not cat):
  for i in range(1,15,2):
   var a=path[i]
   var b=path[i+1]
   var r=radii[i]
   lock(a,a+Vector3.UP*r*1.646,b+Vector3(0,r*1.469,-r*.793),r*.698,p.hair if dragon else shade,.83,Vector3.UP)
 if demon:
  var tip=path[-1]
  var dir=(tip-path[-2]).normalized()
  sweep([tip,tip+dir*.145,tip+dir*.434],[.031,.179,.002],shade,.416,6)
 return finish()
