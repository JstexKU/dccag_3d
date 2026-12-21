extends RefCounted

var plan=JSON.parse_string(FileAccess.get_file_as_string("res://props.json"))
var animated=[]
var cups=[]
var focus_light
var last_order=-10.
func clear():
 for node in animated:node.free()
 animated.clear()
 for cup in cups:cup.free()
 cups.clear()
 focus_light=null

func enter(world,n):
 clear()
 for entry in plan[str(n)]:
  var node=world.attach(world.hall,"prop_"+entry[0])
  node.set_meta("motion",entry[4])
  node.set_meta("at",Vector3(entry[1],entry[2],entry[3]))
  node.set_meta("size",entry[5])
  animated.append(node)
 if n==3:
  for i in range(6,11):cups.append(world.attach(world.actors[i].wristL,"prop_mug"))
 if n in [3,5,8]:
  focus_light=OmniLight3D.new()
  world.hall.add_child(focus_light)
  animated.append(focus_light)
  focus_light.position=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3(0,1.34,-2.61),Vector3.ZERO,Vector3(-5.56,1.56,-2.32),Vector3.ZERO,Vector3.ZERO,Vector3(0,2.4,-3.15)][n]
  focus_light.light_color=Color("4eecff" if n==8 else "ff671b")
  focus_light.omni_range=6.
 last_order=-10.

func frame(n,t):
 var pulse=exp(-3.*maxf(0.,t-last_order))
 if focus_light:focus_light.light_energy=3.1+.44*sin(9.*t)+.38*cos(t*16.3)+pulse
 for i in animated.size():
  var node=animated[i]
  if node==focus_light:continue
  var p=node.get_meta("at")
  var a=i*2.39996
  var r=Vector3.ZERO
  var size=Vector3.ONE*node.get_meta("size")
  var u=fposmod(t*1.1+a,1.)
  match node.get_meta("motion"):
   "wind":
    r.z=.13*sin(t*2.7+p.x*.72)
    r.x=.21*sin(t*2.22+p.x*.64)
   "balance":r.z=(.075+pulse*.26)*sin(t*3.)
   "clock":r.z=-t*(.15 if n==1 else .27)
   "globe":r=Vector3(.34,t*.78,.24)
   "prayer":
    p.y+=u*2.4
    p.x+=.23*cos(a+t*1.6)
    size*=sin(PI*u)
   "hover":
    r.y=t*1.47
    p.y+=.163*sin(t*2.3)+pulse*.29
   "flame":
    size.y*=1.+.21*sin(t*8.+a)+.137*sin(t*13.7-a)
    r.z=.19*sin(t*6.7+a)+.09*sin(t*14.1)
    r.x=.12*cos(t*5.2+a)
   "ember":
    p+=Vector3(.84*sin(a)+u*.28*sin(t*3.+a),1.69*u,.09*cos(a))
    size*=sin(u*PI)*.86
   "route":p.z+=.14*sin(a+t*1.7)
   "compass":r.y=.91*sin(t*.71)+.24*cos(t*2.3)
   "strike","hit":
    var v=fposmod(t*.82+(.5 if p.x>0 else 0.),1.)
    if node.get_meta("motion")=="strike":
     r.z=.92*smoothstep(.04,.77,v)*(1.-smoothstep(.77,1.,v))
    else:
     var f=minf(1.,v*3.1)
     p+=Vector3(cos(a)*f,2.36*f*(1.-f),sin(a)*f)
     size*=1.-f
   "stir":r.y=t*1.64+a
   "orbit0","orbit1":
    r=Vector3(.69*sin(a+t),t+.83*a,t*1.91)
   "bubble":
    p+=Vector3(.591*cos(a+t*.8),u*1.69,.591*sin(a+t*.8))
    size*=sin(u*PI)
   "vortex":
    r.z=t*(.61+size.x)+a
    p.z+=size.x*.092
    size*=1.+.037*sin(4*t+a)
  node.position=p
  node.rotation=r
  node.scale=size.max(Vector3.ONE*.001)
