extends "res://anatomy/facets.gd"
const Wear=preload("res://anatomy/underwear.gd")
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
var dwarf_body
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
 fabric=p.dyes[0]
 trim=p.dyes[1]
 mineral=p.race=="olongr"
 dragon=p.race=="dragonkin"
 beast=p.race=="beastman"
 demon=p.race=="demonkin"
 dwarf=p.race=="dwarf"
 centered_quads=not p.shared_anatomy
 hip=p.heads*(.463 if dwarf else (.511 if p.elf else .493))
 knee=hip*.517
 shoulder=p.heads-(1.254 if dwarf else 1.423)
 if dwarf:shoulder-=.038
 if mineral:shoulder+=.061
 length=shoulder-hip
 breadth=p.width
 var reach=length+(.261 if dwarf else (.439 if beast else .387))
 elbow=reach*.528
 forearm=reach-elbow
 socket=p.pelvis*.512
 if dwarf:
  elbow+=.084
  forearm+=.098
  socket*=1.029
 if mineral:breadth*=1.09
 if demon:breadth*=.957
 if p.shared_anatomy:
  shoulder=p.heads-(1.468 if p.female else 1.419)-(.106 if p.elf else 0.)
  length=shoulder-hip
  elbow=(length+.382)*.513
  forearm=length+(.501 if p.elf else .382)-elbow
  breadth*=.961 if p.female else 1.021
  socket*=1.039 if p.female else 1.
  anatomy=preload("res://anatomy/humanoid_body.gd").new(self)
 elif dwarf:
  dwarf_body=preload("res://anatomy/dwarf_body.gd").new(self)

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

# Continuous fitted shell. Row values are fractions of torso length,
# half-width, depth, centre offset and fullness of the front panel.
func fitted_torso(a,b,chest,depth,collar,dark):
 var rows=[[-.177/length,a*.64,.84,-.066,0.],[.044/length,a*1.012,.967,-.052,0.],
  [.15,(a+b)*.517,.918,-.022,0.],[.16,(a+b)*.516,.915,-.02,0.],
  [.19,(a+b)*.506,.889,-.014,0.],[.2,(a+b)*.502,.877,-.011,0.],
  [.258,lerpf(b,a,.151),.812,.003,0.],
  [.328,b,.764,.011,0.],[.397,lerpf(b,chest,.062),.778,.009,0.],
  [.469,lerpf(b,chest,.273),.839,.004,0.],[.574,chest*.827,.906,0.,.047],
  [.605,chest*.879,.934,0.,.294],[.636,chest*.938,.976,0.,.682],[.697,chest,1.013,0.,.964],
  [.731,chest*1.009,1.023,0.,1.012],[.769,chest*1.009,1.017,0.,.942],
  [.828,chest*.995,1.003,0.,.663],[.91,breadth,.911,.001,.137],
  [1.+.046/length,breadth*.942,.701,-.04,0.],
  [1.+.153/length,breadth*.732,.598,-.033,0.],
  [1.+.208/length,collar*1.116,.551,-.014,0.]]
 var prev=[]
 var old=Vector3.ZERO
 var sides=28 if mineral else 44
 for i in rows.size():
  var row=rows[i]
  var mid=Vector3(0,length*row[0],row[3])
  var ring=[]
  for j in sides:
   var u=sin(TAU*j/sides)
   var v=cos(TAU*j/sides)
   var x=row[1]*signf(u)*pow(absf(u),.88)
   var z=depth*row[2]*signf(v)*pow(absf(v),.88)
   var lift=0.
   if v>0.:
    var ridge=sin(PI*absf(u))
    z+=p.bust*row[4]*v*(.712+.539*ridge)
    lift=-.041*ridge*smoothstep(.57,.646,row[0])*(1.-smoothstep(.75,.899,row[0]))
   ring.append(p.Shape.trunk(p,mid+Vector3(x,lift,z),u,v,length))
  if i==0:cap(ring,mid,dark,Vector3.DOWN)
  elif p.v[19]==4 and i>=6 and i<=10:Wear.corset(self,prev,ring,(old+mid)*.5)
  elif i in [11,17]:Wear.bodice(self,prev,ring,(old+mid)*.5,int(i==17))
  else:
   var tone=fabric if i<=2 or i in [12,13,14,15,16] else skin
   if i in [3,5]:tone=trim
   if i==4:tone=dark
   link(prev,ring,(old+mid)*.5,tone)
  prev=ring
  old=mid
 cap(prev,old,skin,Vector3.UP)

func torso_depth():
 var depth=lerpf(.449,.568,(p.mass-.89)/.35)*(.978 if p.female else 1.)
 if dragon or mineral:depth*=1.12
 return depth

func torso(head_frame=null):
 if dwarf:return dwarf_body.torso(head_frame)
 if anatomy:return anatomy.torso(head_frame)
 if demon:return preload("res://anatomy/humanoid_body.gd").new(self).torso(head_frame)
 var l=length
 var a=p.pelvis
 var b=p.waist
 var chest=breadth*(.937 if p.female else .949)
 var depth=torso_depth()
 var collar=p.skull*(.774 if dragon or mineral else (.571 if p.female else .677))
 # Single fitted garment around pelvis, abdomen, ribs and scapulae.
 var dark=fabric.darkened(.341)
 if p.female:fitted_torso(a,b,chest,depth,collar,dark)
 else:
  loft([[-.177,a*.64,depth*.84,-.066],[.044,a*1.013,depth*.953,-.052],
   [.15*l,(a+b)*.517,depth*.918,-.022],[.16*l,(a+b)*.516,depth*.915,-.02],
   [.19*l,(a+b)*.506,depth*.889,-.014],[.2*l,(a+b)*.502,depth*.877,-.011],
   [.328*l,b,depth*.814,.011],
   [.49*l,lerpf(b,chest,.448),depth*.934],[.627*l,chest*.902,depth,0.],
   [.77*l,chest,depth*1.073,.023],[.91*l,breadth,depth*.911,.001],
   [l+.046,breadth*.942,depth*.701,-.04],[l+.153,breadth*.732,depth*.598,-.033],
   [l+.208,collar*1.116,depth*.551,-.014]],
   [fabric,fabric,fabric,trim,dark,trim,skin,skin,skin,skin,skin,skin,skin,skin],28 if mineral else 36,.799,func(q,u,v,_radius):return p.Shape.trunk(p,q,u,v,l))
 if dragon:preload("res://anatomy/dragon_shoulders.gd").back(self)
 if not mineral:soften(0,.587)
 var lean=.084 if dragon or beast else .0
 var radius=collar*(.853 if dragon or mineral else .907)
 if dragon:preload("res://anatomy/dragon_chest.gd").build(self)
 var neck_indices=indices.size()
 var neck_start=vertices.size()
 preload("res://anatomy/neck.gd").build(self,p,l+.034,p.heads-hip-1.,radius,head_frame)
 if dragon:preload("res://anatomy/dragon_neck.gd").plates(self,neck_indices,l,collar)
 if beast:preload("res://anatomy/beast_coat.gd").torso(self,neck_start)
 if mineral:
  # Interlocking bevels meet along a recessed sternum.
  var course=skin.lerp(p.hair,.177)
  var seam=p.eye.lerp(skin,.477)
  for i in range(2 if p.female else 0,4):
   var y=l*(.891-.165*i)
   var z=depth*[1.071,1.197,1.142,1.019][i]
   var x=chest*[1.018,.932,.862,.713][i]
   if p.female:
    z+=p.bust*[.319,.689,.084,-.28][i]
    x*=[.961,1.071,.91,.862][i]
   for s in [-1,1]:
    var tint=course.lerp(light,.178).darkened(.043*i)
    var contour=[Vector3(.013*s,y+.164,z-.005),Vector3(x*.682*s,y+.218,z-.099),
     Vector3(x*s,y+.071,z*.484),Vector3(x*.873*s,y-.113,z*.737),
     Vector3(.063*s,y-.214,z-.022)]
    panel(contour,Vector3(x*.384*s,y-.021,z+.085+p.bust*(.362 if i==1 else 0.)),tint,Vector3.BACK,.163+p.bust*.54)
   shield([Vector3(0,y+.151,z),Vector3(.084,y,z-.013),Vector3(0,y-.211,z),
    Vector3(-.084,y,z-.013)],Vector3(0,y-.027,z+.051),seam)
  for i in 4:
   var y=l+.236+.104*i
   var z=collar*(1.117+.048*i)+lean*.749-.024
   var width=collar*(.878-.057*i)
   panel([Vector3(-width,y+.066,z-.085),Vector3(0,y+.089,z),
    Vector3(width,y+.066,z-.085),Vector3(width*.814,y-.026,z-.053),
    Vector3(0,y-.076,z+.012),Vector3(-width*.814,y-.026,z-.053)],
    Vector3(0,y+.017,z+.051),light.lerp(skin,.518+.091*i),Vector3.BACK,.112)
 return finish()

func panel(contour,ridge,tint,axis,depth):
 var back=[]
 var lip=[]
 for point in contour:
  back.append(point-axis*depth)
  lip.append(point.lerp(ridge,.102))
 link(back,lip,ridge-axis*(depth+.227),tint.darkened(.332))
 var rim=[]
 for point in lip:rim.append(point.lerp(ridge,.116)+axis*.012)
 link(lip,rim,ridge-axis*.209,tint.lerp(light,.217))
 shield(rim,ridge,tint,axis)

func plate(s,y,r,tint):
 var x=r*s
 var n=Vector3(s,0,.4)
 panel([Vector3(x*.683,y+r*.962,r*.693),Vector3(x*.876,y+r*.856,-r*.635),
  Vector3(x*1.122,y-r*.081,-r*.81),Vector3(x*.839,y-r*1.088,r*.134),
  Vector3(x*.728,y-r*.393,r*.835)],Vector3(x*1.285,y-.05,r*.245),tint,n.normalized(),r*.428)

func arm(s):
 if dwarf:return dwarf_body.upper_arm(s)
 if anatomy:return anatomy.upper_arm(s)
 if demon:return preload("res://anatomy/humanoid_body.gd").new(self).upper_arm(s)
 var u=p.arm
 var b=elbow
 var d=u*(1.225 if mineral else 1.159)
 var belly=u*1.039
 limb([[-b-u*.76,u*.268,u*.294],[-b-u*.519,u*.594,u*.634],[-b,u*.791,u*.804],[-b*.783,u*.878,u*.947,.017],
  [-b*.586,belly,u*1.182,.039,-s*.014],[-b*.408,u*1.066,u*1.123,.006,-s*.021],
  [-b*.297,d*.932,d*.929,-.01,-s*.008],[-.211,d*.968,d*.951,-.012,s*.007],
  [-.124,d*1.042,d*1.068,-.017,s*.014],
  [-.021,d*1.068,d*1.054,-.02,-s*.009],[.094,d*.893,d*.899,-.026,-s*.067],[.177,d*.482,d*.532,-.031,-s*.146]],
  [shade,shade,skin,skin,skin,skin,skin,skin,skin,skin,skin,skin],16 if mineral else 24,.891,p.Shape.limb.bind(p,b,0))
 if not mineral:soften(0,.696)
 if dragon:preload("res://anatomy/dragon_shoulders.gd").arm(self,s,d)
 elif mineral:
  for i in 3:plate(s,.034-i*.168,d*(1.025-.083*i),skin.lerp(light,.469-i*.137))
  if mineral:
   for i in 2:
    var a=Vector3(s*d*.686,-.066,-.112+i*.176)
    sweep([a,a+Vector3(s*.109,.136,.019),a+Vector3(s*(.19+.108*i),.349-.077*i,-.13)],[.134,.099,.009],p.hair,.872,5)
 elif beast:preload("res://anatomy/beast_coat.gd").arm(self,s,d)
 return finish()

func bracer(s):
 if beast:return preload("res://anatomy/beast_coat.gd").forearm(self,s)
 if dwarf:return dwarf_body.forearm(s)
 if anatomy:return anatomy.forearm(s)
 if demon:return preload("res://anatomy/humanoid_body.gd").new(self).forearm(s)
 var u=p.arm
 var f=forearm
 var wrist=p.palm*(.329 if dragon else .389)
 limb([[-f-.042,wrist*.951,wrist*.832],[-f,wrist*.987,wrist*.841],[-f*.937,wrist,wrist*.846],[-f*.713,u*.768,u*.696],
  [-f*.403,u*.963,u*.905,.019,s*.016],[-f*.245,u*1.022,u*1.018,.008,s*.021],[-.079,u*.863,u*.952,-.019],
  [u*.39,u*.681,u*.719,-.012],[u*.719,u*.315,u*.346,-.006]],skin,16 if mineral else 20,.892,p.Shape.limb.bind(p,f,1))
 if not mineral:soften(0,.679)
 if dragon:
  preload("res://anatomy/human_form.gd").socket_end(self,f,false)
  var plates=preload("res://anatomy/dragon_shoulders.gd")
  var hull=plates.surface(self)
  var normal=Vector3(s*.86,0,-.51).normalized()
  for i in 3:
   var taper=1.-.18*i
   plates.scute(self,hull,Vector3(0,-f*(.22+.20*i),0),Vector3(s*.51,0,.86)*u*.71*taper,Vector3.UP*f*.13*taper,normal,skin.lerp(light,.25-.04*i))
 elif mineral:
  for i in 3:plate(s,-f*(.226+.201*i),u*(1.048-.103*i),skin.lerp(light,.354))
 return finish()

# Palm faces +Z. Curl around transverse knuckles, preserving phalanx lengths.
func uses_hand_rig():
 return p.shared_anatomy or dwarf or demon or beast or dragon

var finger_starts=[]
func hand(s,closed=false):
 finger_starts.clear()
 if demon or beast or dragon:
  return preload("res://anatomy/human_hand.gd").build(self,s,closed,finger_starts)
 if uses_hand_rig():
  return preload("res://anatomy/human_hand.gd").build(dwarf_body if dwarf else anatomy,s,closed,finger_starts)
 if anatomy:return anatomy.hand(s,closed,finger_starts)
 s=-s # Thumb and index are lateral in the palm-forward rest pose.
 var a=p.palm
 var length_ratio=1.
 var palm=a*1.004*length_ratio
 var nail=ink_colour()
 var knuckles=[]
 var claw=dragon or beast
 loft([[-palm,a*.446,a*.211],[-palm*.826,a*.52,a*.268],[-palm*.413,a*.48,a*.284],
  [-palm*.237,a*.426,a*.279,a*.009,-s*a*.012],
  [-palm*.105,a*.394,a*.266],[.0,a*.367,a*.245],[a*.12,a*.303,a*.219],[a*.207,a*.247,a*.179]],skin,10,.695)
 for i in 4:
  finger_starts.append(vertices.size())
  var r=a*[.122,.126,.118,.101][i]
  var x=s*(i-1.5)*a*.241
  var base=Vector3(x,-palm*(.902 if i<3 else .833),0.)
  var reach=a*length_ratio*[.956,1.036,.966,.772][i]
  var path=[base]
  var bend=[.965,2.155,3.349] if closed else [.031+.028*i,.109+.07*i,.219+.109*i]
  if closed is Array:
   for j in 3:bend[j]=lerpf([.031+.028*i,.109+.07*i,.219+.109*i][j],bend[j],closed[i])
  for k in 3:
   var dir=Vector3((i-1.3)*s*(.021 if closed else .072),-cos(bend[k]),sin(bend[k]))
   path.append(path[-1]+dir*reach*[.445,.313,.242][k])
  knuckles.append([vertices.size(),path])
  var joint1=path[1]
  var joint2=path[2]
  var contours=[path[0],path[0].lerp(joint1,.72),joint1,joint1.lerp(joint2,.263),joint2,joint2.lerp(path[3],.766),path[3]]
  sweep(contours,[r*1.015,r*.903,r*1.04,r*.939,r*.863,r*.806,r*.547],skin,.968,12,Vector3.RIGHT)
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
 if closed is Array:
  var loose=[thumb[0],Vector3(-s*a*.481,-palm*.54,a*.23),Vector3(-s*a*.684,-palm*.81,a*.34),Vector3(-s*a*.762,-palm*1.127,a*.401)]
  for i in range(1,4):thumb[i]=loose[i].lerp(thumb[i],closed[4])
 knuckles.append([vertices.size(),thumb])
 sweep(thumb,[a*.249,a*.194,a*.149,a*.113],skin,.924,12)
 var end=thumb[-1]
 var dir=(end-thumb[-2]).normalized()
 var nail_axis=Vector3.BACK if closed else Vector3(-s*.89,0,-.456)
 sweep([end-dir*a*.138+nail_axis*a*.103,end+nail_axis*a*.114,end+dir*a*(.148 if claw else .046)],[a*.063,a*.079,.003],nail,.51,5)
 finger_starts.append(vertices.size())

 var mesh=finish()
 if mineral and not closed:mesh.set_meta("knuckles",knuckles)
 return mesh

func ink_colour():
 return shade.darkened(.521) if dragon or demon or beast else light

func leg(s):
 if dragon:return preload("res://anatomy/dragon_legs.gd").thigh(self,s)
 if dwarf:return dwarf_body.thigh(s)
 if anatomy:return anatomy.thigh(s)
 if demon:return preload("res://anatomy/humanoid_body.gd").new(self).thigh(s)
 var u=socket
 var l=hip-knee
 Wear.thigh(self,[[-l-u*.65,u*.233,u*.26],[-l-u*.452,u*.505,u*.534],
  [-l,u*.644,u*.688],[-l*.832,u*.74,u*.857],[-l*.571,u*.921,u*1.032,.029],
  [-l*.434,u*.977,u*1.151,-.002],[-l*.346,u*1.021,u*1.191,-.017],
  [-l*.207,u*1.084,u*1.32,-.052],[-l*.107,u*1.102,u*1.391,-.063],
  [-l*.021,u*1.061,u*1.324,-.062],[.102,u*.926,u*1.153,-.049,-s*.024],
  [.184,u*.684,u*.897,-.038,-s*.064]],s,16 if mineral else 32,preload("res://anatomy/beast_coat.gd").thigh_profile(self,s) if beast else null)
 return finish()

func shinbone(s):
 if dragon:return preload("res://anatomy/dragon_legs.gd").shin(self,s)
 if dwarf:return dwarf_body.shin(s)
 if anatomy:return anatomy.shin(s)
 if demon:return preload("res://anatomy/humanoid_body.gd").new(self).shin(s)
 if beast:return preload("res://anatomy/beast_coat.gd").shin(self,s)
 var u=p.foot*.556
 var l=knee-.236
 limb([[-l-.066,u*.599,u*.6],[-l,u*.696,u*.712],[-l*.816,u*.63,u*.669,-.016],
  [-l*.608,u*.926,u*.913,-.071,s*.012],[-l*.349,u*1.12,u*1.143,-.094,-s*.018],
  [-l*.184,u*.913,u*.991,-.037],[-.024,u*.899,u*.88],[u*.435,u*.791,u*.782],[u*.787,u*.416,u*.426]],skin,16 if mineral else 24,1.,p.Shape.limb.bind(p,l,2))
 if not mineral:soften(0,.719)
 oval(Vector3(0,.014,u*.647),Vector3(.624*u,.652*u,.348*u),skin.lerp(light,.193),8)
 if mineral:
  for i in 3:plate(s,-l*(.252+i*.19),u*(.975-.062*i),skin.lerp(light,.387-.082*i))
 return finish()

func foot(s):
 if dragon:return preload("res://anatomy/dragon_foot.gd").build(self,s)
 if demon or beast:return preload("res://anatomy/human_foot.gd").build(self,s)
 if dwarf:return preload("res://anatomy/human_foot.gd").build(dwarf_body,s)
 if p.shared_anatomy:return preload("res://anatomy/human_foot.gd").build(anatomy,s)
 if anatomy:return anatomy.foot(s)
 var w=p.foot
 var tip=.592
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
  sweep([b+Vector3(0,radius*.79,-.063),b+Vector3.UP*radius*.748,b+Vector3(0,-.002,.097 if beast else .013)],
   [radius*.583,radius*.673,.003],ink_colour(),.521,6,Vector3.UP)
 # Flatten only the plantar surface, keeping every stance on the same plane.
 for i in vertices.size():
  if vertices[i].y<-.236:vertices[i].y=-.236
 return finish()

func tail():
 if dragon:return preload("res://anatomy/dragon_tail.gd").build(self)
 if demon:return preload("res://anatomy/demon_tail.gd").build(self)
 var path=[]
 var radii=[]
 var colours=[]
 var scale=[1.,1.16,.711,0.][p.v[15]]
 var fox=p.ear==2
 var cat=p.feline
 var lynx=p.ear==3
 # Keep the sacral anchor fixed for every tail length. The first
 # tangent exits the pelvis rearwards, before the weight pulls down.
 for i in 33:
  var u=i/32.
  var x:float
  var y:float
  var z:float
  var r:float
  if lynx:
   x=.23*u*u
   y=-.598*pow(u,1.44)
   z=-.946*u+.18*u*u
   r=.109+.073*sin(PI*u)-.062*pow(u,6.)
  elif cat:
   x=.961*u*sin(PI*u*1.19)
   y=-1.597*sin(PI*u*.93)+.226*u*u
   z=-2.438*u+.827*pow(u,6.)
   r=.109-.058*u
  elif fox:
   x=1.24*u*sin(PI*u*.717)
   y=-1.15*sin(PI*u*.98)+.363*u*u
   z=-2.696*u
   r=.118+.267*sin(PI*u)-.11*pow(u,4.)
  else:
   x=.88*u*sin(PI*u*.785)
   y=-1.834*sin(PI*u*.567)*smoothstep(-.421,.357,u)
   z=-2.263*u+.213*u*u
   r=.153+.116*sin(PI*u)-.139*pow(u,3.)
  if cat and i==32:r*=.52
  path.append(Vector3(0,.032,-.307)+Vector3(x,y,z)*scale)
  radii.append(r)
  var tint=skin.lerp(light,smoothstep(.72,.93,u)) if fox else skin.lerp(shade,smoothstep(.633,.932,u))
  if lynx:tint=skin.lerp(p.ink,smoothstep(.647,.781,u))
  colours.append(tint)
 return preload("res://anatomy/beast_coat.gd").tail(self,path,radii,colours)
