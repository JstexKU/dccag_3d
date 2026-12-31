extends "res://joinery.gd"

# Local coordinates follow the chest, with +Z towards the audience.
var props=[]
var saved=[]
const MAPLE="c88949"
const EBONY="39262a"

const NECK=Vector3(-.252,.337,.322)
const TILT=-.32

func lute():
 oval(.105,.22,.257,.41,.37,.229,DARK)
 oval(.105,.22,.335,.396,.36,.078,MAPLE)
 oval(-.021,.26,.322,.292,.235,.079,MAPLE)
 hoop(.045,.24,.374,.112,PAPER,true)
 oval(.045,.24,.375,.087,.087,.012,EBONY)
 var slope=Vector3(0,0,TILT)
 box(NECK.x,NECK.y,NECK.z,.53,.071,.061,EBONY,slope)
 box(-.513,.422,.284,.121,.09,.076,PINE,Vector3(0,-.54,-.32))
 for i in 4:
  var x=-.47-.022*i
  beam(Vector3(x,.354+i*.007,.307-i*.012),Vector3(x,.477+i*.007,.307-i*.012),.019,BRASS,1)
 for i in 8:
  box(-.103-.045*i,.289+.015*i,.355,.006,.071,.006,BRASS,slope,1)
 box(.207,.188,.37,.032,.128,.018,EBONY,slope)
 for i in range(-2,3):
  beam(Vector3(.206,.189+i*.011,.383),Vector3(-.48,.415+i*.011,.357),.004,PAPER)
 beam(Vector3(-.16,.47,.02),Vector3(-.055,.265,.279),.029,DARK)

func drum():
 pot(0,.086,.36,.405,.265,"823f30")
 pot(0,.222,.36,.412,.018,PAPER)
 for h in [-.05,.214]:pot(0,h,.36,.434,.032,BRASS,1)
 for i in 16:
  var u=i*TAU/16.
  var v=u+TAU/16.
  var h=.207 if i%2 else -.046
  beam(Vector3(.21*cos(u),h,.36+.21*sin(u)),Vector3(.21*cos(v),.161-h,.36+.21*sin(v)),.012,PAPER)
 for side in [-1,1]:
  beam(Vector3(.135*side,.49,.032),Vector3(.18*side,.167,.25),.037,DARK)

func flute():
 beam(Vector3.ZERO,Vector3(0,0,.554),.045,MAPLE)
 for z in Motion.Grasp.FLUTE_RINGS:
  beam(Vector3(0,0,z),Vector3(0,0,z+.022),.059,BRASS,1)
 for i in 7:oval(0,.021,.129+i*.049,.015,.008,.019,EBONY)
 beam(Vector3(0,0,.553),Vector3(0,0,.56),.036,EBONY)

func equip(a,index):
 var node=Node3D.new()
 node.name=["Lute","Drum","Flute"][index]
 a.Spine.add_child(node)
 match index:
  0:lute()
  1:drum()
  2:flute()
 bake(node)
 props.append(node)
 saved.append([a,a.Pack.visible])
 a.Pack.visible=false

func clear():
 for node in props:node.queue_free()
 for entry in saved:
  var a=entry[0]
  a.Pack.visible=entry[1]
  for side in ["L","R"]:
   a["Elbow"+side].rotation=Vector3.ZERO
   a["wrist"+side].rotation=a["grip"+side]
 props.clear()
 saved.clear()

const Motion=preload("res://hero_motion.gd")

# The shared arm solver targets the wrist. Offset it by the palm centre
# and set the fingers in chest space independently of the elbow bend.
func reach(a,side,contact,direction,axis,kind,pole=Vector3.ZERO):
 Motion.Grasp.contact(a,side,contact,axis,kind,1.,Motion.reach_hand,direction,pole)

func play(a,index,beat,weight):
 var node=props[index]
 var pulse=sin(beat)*weight
 match index:
  0:
   # Turn the soundboard outwards around the body of the lute.
   var pivot=Vector3(.1,.2,.26)
   node.rotation=Vector3(0.,.54,-.048*pulse)
   node.position=pivot-node.basis*pivot
   var along=Vector3(cos(TILT),sin(TILT),0)
   var stop=NECK+along*(-.037+.045*sin(beat*.5))+Vector3.BACK*.008
   reach(a,"L",node.transform*stop,node.basis*Vector3(.32,.68,.67),node.basis*along,"song")
   # String plane at x=.105 plus the depth of the plucking fingers.
   reach(a,"R",node.transform*Vector3(.105,.222+.064*pulse,.379+.040),node.basis*Vector3(-.69,-.61,.14),node.basis.y,"pluck",Vector3(1.,.22,.55))
  1:
   for side in ["L","R"]:
    var sign_x=-1. if side=="L" else 1.
    var lift=.5+.5*sign_x*cos(beat*.5)
    reach(a,side,Vector3(sign_x*.106,.231+.039+.112*lift*weight,.351),Vector3(-sign_x*.28,-.27,.91),-sign_x*Vector3.RIGHT,"drum",Vector3(sign_x,.3,.16))
  2:
   a.Head.rotation=Vector3(.09*weight,0,0)
   node.position=Vector3(.01,.362,.224).lerp(a.Head.position+Vector3(0,.051,.108),weight)
   node.rotation=Vector3(.92-.53*weight,-.47+.042*pulse,0)
   reach(a,"R",node.transform*Vector3(0,0,Motion.Grasp.FLUTE_RIGHT),node.basis*Vector3(-1.,-.12,.15),node.basis.z,"flute")
   reach(a,"L",node.transform*Vector3(0,0,Motion.Grasp.FLUTE_LEFT),node.basis*Vector3(1.,-.12,.18),node.basis.z,"flute")
