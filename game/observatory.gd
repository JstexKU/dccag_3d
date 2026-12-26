extends "res://reliquary.gd"

# A shuttered chapel with a mechanical rose window and a floating reliquary.
var rose=Node3D.new()
var orbit=Node3D.new()
var exhibits=[]
var glass
var rim
var motes=[]
var tint=Color("69edd7")

func setup(world):
 stone=finish("363848")
 brass=finish("cea056",.56,.4)
 bronze=finish("69391f",.48,.58)
 iron=finish("202332",.48)
 fire=finish("ffb649",.1,.4,3.8)
 spirit=finish("edffc4",.2,.43,1.3)
 glass=finish("288482",.21,.38,.42)
 rim=finish("74ffdd",.21,.31,1.7)
 var wax=finish("b09476")
 for x in range(-4,5):
  for z in range(-3,6):
   var tile=block(self,Vector3(x,-.155,z),Vector3(.992,.3,.992),world.surface(0,0))
   tile.rotation.y=posmod(z-x,4)*PI*.5
 for side in [-1,1]:
  for j in 3:
   var p=Vector3(side*(2.18+.86*j),0.,-2.2+j*1.6)
   lathe(self,p+Vector3.UP*2.7,.34,.45,5.4,stone,10)
   for y in [.18,.47,1.12,3.93,4.21]:
    lathe(self,p+Vector3.UP*y,.46,.49,.12,bronze if y!=.47 else brass,10)
   for dx in [-.22,.22]:
    lathe(self,p+Vector3(dx,2.52,.31),.095,.114,4.2,iron,8)
   for i in 7:
    var h=.23+.47*(1+sin(i*4.77+j))*.5
    var foot=p+Vector3((i%3-1)*.25,0,.68+floori(i/3.)*.23)
    lathe(self,foot+Vector3.UP*h*.5,.063,.071,h,wax,9)
    wicks.append(lathe(self,foot+Vector3.UP*(h+.085),0.,.042,.17,fire,7))
 add_child(rose)
 rose.position=Vector3(0,2.37,-4.12)
 disk(rose,Vector3.ZERO,2.17,.08,iron)
 for size in [1.01,1.54,1.81,2.1]:
  ring(rose,Vector3(0,0,.12),size,.028,bronze if size!=1.81 else brass).rotation.x=PI*.5
 for i in 24:
  var n=Node3D.new()
  rose.add_child(n)
  n.rotation.z=TAU*i/24.
  var shard=lathe(n,Vector3(0,1.34,.08),.004,.19,1.38,glass if i%2 else bronze,4)
  shard.rotation.y=PI/4.
  lathe(n,Vector3(0,1.32,.154),.008,.037,1.39,brass,5)
  block(n,Vector3(0,1.82,.16),Vector3(.153,.153,.06),rim if i%3==0 else iron).rotation.z=PI*.25
  if i%2==0:
   ring(n,Vector3(0,1.57,.14),.211,.022,brass).rotation.x=PI*.5
   block(n,Vector3(0,1.45,.2),Vector3(.12,.12,.12),glass).rotation.z=PI*.25
 # Dais, fluted stand and suspended armillary.
 for j in 4:
  var r=1.41-.19*j
  lathe(self,Vector3(0,.084+j*.164,0),r-.05,r,.166,stone,10)
  lathe(self,Vector3(0,.156+j*.164,0),r-.03,r,.032,bronze,10)
 lathe(self,Vector3(0,.98,0),.38,.54,.67,iron,8)
 for i in 8:
  var a=i*TAU/8
  var p=Vector3(sin(a),0,cos(a))
  lathe(self,p*.422+Vector3.UP*.94,.037,.072,.75,brass,6)
  lathe(self,p*.55+Vector3.UP*1.54,.0,.072,.42,brass,6)
 for i in 3:lathe(self,Vector3(0,1.24+.085*i,0),.62,.49,.1,brass if i==0 else (glass if i==1 else iron),10)
 ring(self,Vector3(0,1.49,0),.44,.023,rim)
 add_child(orbit)
 orbit.position=Vector3(0,2.2,-3.18)
 orbit.scale=Vector3.ONE*.83
 for i in 2:
  var circle=ring(orbit,Vector3.ZERO,1.14+.09*i,.023 if i else .012,brass if i else rim)
  circle.rotation.x=PI*.5+(.21 if i else -.24)
 for i in 12:
  var p=Vector3(sin(i*PI/6),cos(i*PI/6),0.)
  var star=block(orbit,p*1.235,Vector3(.121,.121,.121),brass if i%3 else rim)
  star.rotation.z=PI*.25
 for i in 11:
  var node=Node3D.new()
  add_child(node)
  exhibits.append(node)
  sculpt(node,i)
 for j in 40:
  var mote=block(self,Vector3.ZERO,Vector3(.025,.051,.021),rim if j%3 else fire)
  mote.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  motes.append(mote)

func disk(parent,p,r,h,mat):
 var n=lathe(parent,p,r,r,h,mat,32)
 n.rotation.x=PI*.5
 return n

func sculpt(item,i):
 if i==0:
  for y in [-.28,-.19,.02]:
   ring(item,Vector3(0,y,0),.54,.05,brass)
  lathe(item,Vector3(0,-.106,0),.558,.54,.32,bronze,12)
  for j in 12:
   var tip=Node3D.new()
   item.add_child(tip)
   tip.rotation.y=j*PI/6
   lathe(tip,Vector3(0,.14,.56),0.,.154,.79 if j%2==0 else .44,brass,4).rotation.x=.29
   block(tip,Vector3(0,-.085,.572),Vector3(.14,.14,.048),rim).rotation.z=PI*.25
 elif i in [1,8]:
  if i==1:disk(item,Vector3.ZERO,.49,.09,bronze)
  for r in [.42,.55]:ring(item,Vector3.ZERO,r,.04,brass).rotation.x=PI*.5
  for j in 12:
   var apex=lathe(item,Vector3(sin(j*PI/6),cos(j*PI/6),0.)*(.62 if i==8 else .29),0.,.092,.37,rim if j%3==0 else brass,4)
   apex.rotation.z=-j*PI/6
 elif i==6:
  for s in [-1,1]:
   lathe(item,Vector3(0,.44*s,0),.092,.092,1.05,brass,9).rotation.z=PI*.5
  block(item,Vector3.ZERO,Vector3(.78,.89,.05),iron)
  for j in 5:block(item,Vector3(-.06,.27-.13*j,.042),Vector3(.49-.07*(j%3),.038,.017),rim)
 elif i in [2,10]:
  ring(item,Vector3(0,.34,0),.26,.061,brass).rotation.x=PI*.5
  block(item,Vector3(0,-.27,0),Vector3(.1,.77,.1),brass)
  for j in 2:block(item,Vector3(.12,-.55+j*.21,0),Vector3(.24,.1,.1),brass)
  block(item,Vector3(0,.34,0),Vector3(.21,.21,.21),rim).rotation.z=PI/4
  if i==2:
   block(item,Vector3(0,.01,0),Vector3(.78,.1,.1),bronze)
   item.rotation.z=.79
 elif i==9:
  for s in [-1,1]:
   lathe(item,Vector3(0,.51*s,0),.42,.42,.09,brass,10)
   lathe(item,Vector3(0,.22*s,0),.31,.02,.46,glass,8).rotation.z=PI if s==-1 else 0
   lathe(item,Vector3(s*.36,0,0),.031,.031,1.,brass,6)
 elif i==5:
  lathe(item,Vector3(0,-.14,0),.14,.216,.83,brass,9)
  lathe(item,Vector3(0,.32,0),.17,.62,.44,glass,9)
  ring(item,Vector3(0,.091,0),.55,.034,rim)
  disk(item,Vector3(0,.23,.49),.14,.13,rim)
 else:
  var mat=brass if i==7 else glass
  lathe(item,Vector3(0,.16,0),.05,.46,.69,mat,5)
  lathe(item,Vector3(0,-.48,0),.46,.01,.59,mat,5)
  ring(item,Vector3(0,-.18,0),.45,.039,rim)
  if i==4:
   for s in [-1,1]:lathe(item,Vector3(.34*s,.14,0),0.,.18,.86,brass,5).rotation.z=-s*.69

func present(world,t):
 var g=world.game
 var o=g.s.tale
 var cam=world.camera
 cam.size=6.28
 var focus=Vector3(2.78,2.01,0.)
 cam.position=focus+Vector3(.17,4.1,17)
 cam.look_at(focus)
 world.sun.light_color=Color("aaaac5")
 world.sun.light_energy=.45
 cam.environment.ambient_light_energy=.29
 if o.get("personal",false):tint=Color("d9a95c")
 else:tint=Color("c49aff") if o.rare!="" else Color(g.signs.data.regions[int(o.prize)].Tint).lerp(Color("43e9db"),.5)
 glass.albedo_color=tint*.46
 glass.emission=tint*.43
 rim.emission=tint
 world.lamps[2].light_color=tint
 world.lamps[2].light_energy=1.68+.26*sin(t*2.1)
 orbit.rotation.z=.13*t
 rose.rotation.z=-.022*t
 for i in wicks.size():wicks[i].scale.y=.94+.2*sin(t*7.+i)
 for i in exhibits.size():
  var item=exhibits[i]
  item.visible=i==int(o.prize)
  if not item.visible:continue
  item.position=Vector3(0.,2.74+.09*sin(t*2.),.06)
  item.rotation.y=.56*sin(t*.79)+(.39*t if i==0 else 0.)
  item.rotation.x=.22+.083*sin(t)
 for j in motes.size():
  var f=fposmod(t*.17+j*.618,1.)
  motes[j].position=Vector3(sin(j*7.+t*.6)*(.64+.67*sin(j*2.41)),1.54+2.55*f,cos(t*.53+j)*.78)
  motes[j].scale=Vector3.ONE*sin(PI*f)
 for i in 5:
  var a=world.actors[i]
  a.root.visible=i==o.speaker or i==o.partner
  if not a.root.visible:continue
  var side=-1 if i==o.speaker else 1
  world.place(a,Vector2(319+side*156,523),-side*.78,0.,1.05)
  world.HeroMotion.idle(a,t,i,.84)
  a.Head.rotation.x-=.21
  a.Head.rotation.y-=.14*side
