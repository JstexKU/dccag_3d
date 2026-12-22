extends "res://reliquary.gd"

# A stone rotunda for trying gear and inspecting recruits. Geometry is
# shared across all seven desks. Only the light and the enamel change.
var glass
var moon
var dial=Node3D.new()
var ash=[]
var hue=""

func setup(world):
 add_child(yoke)
 yoke.add_child(tongue)
 yoke.visible=false
 stone=finish("363743")
 brass=finish("dbab63",.67,.37)
 bronze=finish("926044",.41,.5)
 iron=finish("232832",.59)
 fire=finish("ffba62",0.,.5,2.4)
 glass=finish("70d3c7",0.,.38,1.3)
 moon=finish("8e3132",.2,.69)
 var wax=finish("ccaf77")
 var tiles=[stone,finish("272e35"),finish("40404b"),finish("333b40")]
 for x in range(-4,6):
  for z in range(-3,4):
   var slab=block(self,Vector3(x,-.239,z),Vector3(.986,.228,.98),world.surface(0,0))
   slab.rotation.y=posmod(x+z,4)*PI*.5
 for i in 3:
  var r=1.67-i*.17
  lathe(self,Vector3(0,-.12+.071*i,0),r,r+.033,.063,tiles[i],24)
  ring(self,Vector3(0,-.09+.071*i,0),r,.013,brass)
 for i in 28:
  var a=TAU*i/28
  var s=block(self,Vector3(sin(a),.062,cos(a))*1.12,Vector3(.045,.018,.106),brass if i%4 else glass)
  s.rotation.y=a
 for r in [.973,1.22]:ring(self,Vector3(0,.068,0),r,.009,bronze)
 for x in [-2.7,-1.34,1.34,2.7]:
  for j in 10:
   var y=j*.39+.063
   lathe(self,Vector3(x,y,-1.57),.236,.25,.378,tiles[posmod(j+int(x),4)],8)
   if j in [0,1,6,7,9]:
    lathe(self,Vector3(x,y,-1.57),.31,.31,.053,brass if j in [1,6] else bronze,8)
  for side in [-1,1]:
   lathe(self,Vector3(x+.159*side,1.6,-1.41),.047,.062,3.55,iron,7)
 for side in [-1,1]:
  var x=1.99*side
  block(self,Vector3(x,2.24,-1.72),Vector3(.74,3.37,.057),moon)
  block(self,Vector3(x,.564,-1.72),Vector3(.525,.525,.058),moon).rotation.z=PI*.25
  for s in [-1,1]:
   block(self,Vector3(x+.317*s,2.24,-1.68),Vector3(.016,3.4,.02),bronze)
   block(self,Vector3(x+.126*s,1.34,-1.643),Vector3(.031,.88,.042),brass).rotation.z=s*.277
  for k in 3:
   var w=.29-.088*k
   block(self,Vector3(x,1.87,-1.68+.021*k),Vector3(w,w,.02),brass if k==0 else (moon if k==1 else glass)).rotation.z=PI*.25
  for j in 11:
   var p=Vector3(side*(1.13+.168*(j%5)),0.,-.06+.42*sin(j*4.3))
   var h=.23+.17*(j%3)+.23*sin(j*4.)+.24*floori(j/5.)
   lathe(self,p+Vector3.UP*(h*.5-.124),.043,.056,h,wax,9)
   var f=lathe(self,p+Vector3.UP*(h-.059),.003,.026,.13,fire,7)
   wicks.append(f)
 add_child(dial)
 dial.position=Vector3(0,1.36,-1.51)
 for i in 3:
  ring(dial,Vector3.ZERO,1.006+i*.088,.013,glass if i==0 else brass).rotation.x=PI*.5
 for i in 48:
  var p=Vector3(sin(i*TAU/48),cos(i*TAU/48),0)
  block(dial,p*1.095,Vector3(.021,.273 if i%4==0 else .094,.023),brass).rotation.z=-i*TAU/48
  if i%4==0:block(dial,p*1.24,Vector3(.074,.074,.04),glass).rotation.z=-i*TAU/48+.785
 for i in 34:
  var c=block(self,Vector3.ZERO,Vector3(.009,.026,.009),glass if i%3==0 else fire)
  c.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  ash.append(c)

func exhibit(world,ui,changed):
 var cam=world.camera
 var t=ui.clock
 var accent=ui.COLORS[ui.tab]
 var col=Color(accent)
 if hue!=accent:
  hue=accent
  glass.albedo_color=col
  glass.emission=col
  moon.albedo_color=col.darkened(.68)
 if changed:
  for l in world.lamps:l.visible=false
  world.light_count=0
  for x in [-1.57,1.57]:world.shine(Vector3(x,.79,.54),Color("ff8638"),3.2)
  world.shine(Vector3(.87,2.4,-1.17),col,4.35)
  world.shine(Vector3(-.69,2.32,2.19),Color("ffedcb"),5.21)
 cam.size=5.06
 var aim=Vector3(2.54,1.01,0)
 cam.position=aim+Vector3(.0,2.87,18.)
 cam.look_at(aim)
 world.sun.light_color=Color("acc6f0")
 world.sun.light_energy=.34
 cam.environment.ambient_light_color=Color("acbcdb")
 cam.environment.ambient_light_energy=.39
 var flash=1.-smoothstep(.0,.68,t-ui.flash)
 for i in 2:world.lamps[i].light_energy=1.55+.28*cos(t*5.2+i)
 world.lamps[2].light_color=col
 world.lamps[2].light_energy=3.3+2.*flash
 world.lamps[3].light_energy=1.77
 dial.rotation.z=.059*t
 for i in wicks.size():
  wicks[i].scale.y=.9+.23*sin(i+t*7.)
  wicks[i].rotation.z=.22*cos(i+t*6.)
 for i in ash.size():
  var u=fposmod(i*.61803+t*(.15+.01*(i%9)),1.)
  ash[i].position=Vector3((-1. if i%2 else 1.)*(.92+.83*sin(i*9.15)+.15*sin(t+i)),u*3.,-.37+.75*cos(i*4.48))
  ash[i].scale=Vector3.ONE*sin(PI*u)*(.75+flash)
 var a=world.actors[0]
 world.place(a,Vector2(278,490),ui.yaw+.078*sin(t*.71),0.,1.05)
 a.Head.rotation.y=.093*sin(t*1.17)
 a.Spine.rotation.x=.021*sin(t*2.35)
 world.carry(a,0.,sin(t*2.1))
