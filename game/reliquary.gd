extends Node3D
# A freestanding chapel, built once on first use. All measurements in metres.
var hanging=[]
var yoke
var tongue
var wicks=[]
var stone
var brass
var bronze
var iron
var fire
var spirit

func finish(hex,metal=0.,rough=.78,energy=0.):
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color(hex)
 mat.metallic=metal
 mat.roughness=rough
 if energy:
  mat.emission_enabled=true
  mat.emission=Color(hex)
  mat.emission_energy_multiplier=energy
 return mat

func piece(parent,mesh,mat,p):
 var node=MeshInstance3D.new()
 node.mesh=mesh
 node.material_override=mat
 parent.add_child(node)
 node.position=p
 return node

func block(parent,pos,size,mat):
 var mesh=BoxMesh.new()
 mesh.size=size
 return piece(parent,mesh,mat,pos)

func lathe(parent,p,top,base,h,mat,n=24):
 var mesh=CylinderMesh.new()
 mesh.top_radius=top
 mesh.bottom_radius=base
 mesh.height=h
 mesh.radial_segments=n
 mesh.rings=0
 return piece(parent,mesh,mat,p)

func ring(parent,p,r,width,mat):
 var torus=TorusMesh.new()
 torus.inner_radius=r-width
 torus.outer_radius=r+width
 torus.rings=36
 torus.ring_segments=6
 return piece(parent,torus,mat,p)

func setup(world):
 yoke=Node3D.new()
 tongue=Node3D.new()
 stone=finish("363938")
 bronze=finish("93603b",.58,.44)
 brass=finish("deb878",.65,.33)
 iron=finish("282829",.5)
 fire=finish("ffb747",0.,.5,4.)
 spirit=finish("85dec4",0.,.5,2.)
 var wax=finish("d9b685")
 var shades=[stone,finish("272c2e"),finish("3d4243"),finish("343438")]
 for x in range(-5,6):
  for z in range(-3,6):
   var slab=block(self,Vector3(x,-.155,z),Vector3(.992,.3,.992),world.surface(0,0))
   slab.rotation.y=posmod(x+z,4)*PI*.5
 for k in 3:
  lathe(self,Vector3(0,.098+k*.192,-.12),2.08-.21*k,2.1-.21*k,.19,shades[k],12)
  lathe(self,Vector3(0,.176+k*.192,-.12),2.091-.21*k,2.09-.21*k,.024,bronze,12)
 for x in [-4.3,-2.14,2.14,4.3]:
  for i in 8:
   var y=i*.56+.28
   lathe(self,Vector3(x,y,-1.3),.415,.422,.551,shades[posmod(i+int(x),4)],8)
   if i in [0,1,6,7]:
    lathe(self,Vector3(x,y-.07,-1.3),.5,.51,.092,bronze if i in [1,6] else stone,8)
  for j in [-1,1]:
   lathe(self,Vector3(x+j*.24,2.24,-.99),.106,.13,4.45,stone,8)
 for i in range(-10,11):
  var a=i*PI/21.
  var d=Vector3(sin(a),cos(a),0)
  var center=Vector3(0,4.43,-1.3)
  block(self,center+2.14*d,Vector3(.316,.76,.78),shades[posmod(i,4)]).rotation.z=-a
  block(self,center+1.79*d+Vector3(0,0,.39),Vector3(.26,.061,.14),brass).rotation.z=-a
  block(self,center+2.16*d+Vector3(0,0,.4),Vector3(.113,.113,.11),bronze).rotation.z=-a+PI*.25
 for r in [1.32,1.42,1.58]:
  ring(self,Vector3(0,3.54,-1.45),r,.019,spirit if r==1.42 else brass).rotation.x=PI*.5
 for i in 40:
  var dir=Vector3(sin(i*TAU/40),cos(i*TAU/40),0.)
  block(self,Vector3(0,3.54,-1.42)+dir*1.52,Vector3(.033,.32 if i%5==0 else .089,.04),brass).rotation.z=-i*TAU/40
 for x in [-1.57,0.,1.57]:
  for j in (20 if x else 12):
   var chain=ring(self,Vector3(x,7.02-j*.19,-.25 if x else 0.),.098,.023,bronze if j%4 else brass)
   chain.rotation=Vector3(PI*.5,.92 if j%2 else .16,0.)
   chain.scale.z=1.38
   if not x:hanging.append(chain)
 add_child(yoke)
 yoke.position=Vector3(0,4.97,0)
 ring(yoke,Vector3(0,-.19,0),.193,.065,brass).rotation.x=PI*.5
 lathe(yoke,Vector3(0,-.432,0),.33,.55,.18,brass)
 var profile=[.50,.68,.746,.77,.785,.82,.88,1.04,1.21,1.22,1.14]
 for i in profile.size()-1:
  lathe(yoke,Vector3(0,-.515-(i+.5)*.212,0),profile[i],profile[i+1],.212,bronze if i not in [1,6,8] else brass,48)
 for i in [1,2,5,6,8,9]:
  ring(yoke,Vector3(0,-.515-i*.212,0),profile[i],.031,brass if i!=9 else fire)
 for i in 20:
  var a=i*TAU/20
  var p=Vector3(sin(a)*.806,-1.337,cos(a)*.806)
  var relief=block(yoke,p,Vector3(.088,.37 if i%2 else .54,.067),brass if i%2 else iron)
  relief.rotation.y=a
  var seal=block(yoke,p*Vector3(1.05,1,1.05),Vector3(.133,.133,.05),fire if i%2==0 else bronze)
  seal.rotation=Vector3(0,a,PI/4)
 yoke.add_child(tongue)
 lathe(tongue,Vector3(0,-1.95,0),.051,.077,1.96,iron)
 lathe(tongue,Vector3(0,-2.97,0),.143,.21,.23,brass)
 lathe(tongue,Vector3(0,-3.18,0),.21,0.,.2,bronze)
 for side in [-1,1]:
  for i in 17:
   var p=Vector3(side*(2.18+.26*(i%5)),0.,-.41+floori(i/5.)*.32+.19*sin(i*2.7))
   var h=.23+.47*(1+sin(i*4.77))*.5
   lathe(self,p+Vector3.UP*h*.5,.059,.067,h,wax,9)
   var f=lathe(self,p+Vector3.UP*(h+.074),.002,.043,.15,fire,7)
   f.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   wicks.append(f)

func frame(world,t,won):
 var cam=world.camera
 cam.size=8.05
 var aim=Vector3(3.43,2.73,0.)
 cam.position=aim+Vector3(.24,4.7,17)
 cam.look_at(aim)
 world.sun.light_color=Color("accdda")
 world.sun.light_energy=.45
 cam.environment.ambient_light_energy=.25
 yoke.rotation.z=sin(t*2.76)*(.11 if won else .054)
 tongue.rotation.z=-sin(t*2.76-.7)*.09
 for i in wicks.size():
  wicks[i].scale.y=.91+.23*sin(i+t*8.)
  wicks[i].rotation.z=.22*cos(i+t*6.)
 world.lamps[0].light_energy=3.1+.36*sin(t*7.)
 world.lamps[1].light_energy=3.4+.27*cos(t*5.)
 world.lamps[2].light_energy=4.2+sin(t*1.7)
 world.lamps[2].light_color=Color("88fdc9") if won else Color("ff7026")
 show_site(world,t)
 for rank in world.march.size():
  var i=world.march[rank]
  var a=world.actors[i]
  var offset=rank-(world.march.size()-1)*.5
  var p=Vector3(offset*1.24,.05,3.4-.31*offset*offset)
  world.place(a,cam.unproject_position(p),PI+offset*.34,0.,.94)
  a.Head.rotation.y=.12*sin(t+i)
  a.Spine.rotation.x=.063+.02*cos(t+i)

# Shared nave and steps, three distinct points of interest.
var shrines={}
var shard
var lids={}
var halos={}
const ACCENTS={"altar":"ff3c51","trap":"cbff51","cache":"5dffcf"}

func setup_site(kind):
 var shrine=Node3D.new()
 add_child(shrine)
 shrines[kind]=shrine
 var aura=finish(ACCENTS[kind],.12,.33,2.1)
 var oak=finish("66352a" if kind=="trap" else "176060",.1,.56)
 var red=finish("9d1328",.24,.32,.54)
 var bone=finish("dbbf95",0.,.78)
 var halo=Node3D.new()
 shrine.add_child(halo)
 halos[kind]=halo
 halo.position=Vector3(0,3.54,-1.23)
 for r in [.81,.91]:
  ring(halo,Vector3.ZERO,r,.023,brass if r==.81 else aura).rotation.x=PI*.5
 for i in 16:
  var dir=Vector3(sin(i*TAU/16),cos(i*TAU/16),0.)
  var tip=lathe(halo,dir*1.11,0.,.108,.63 if i%2==0 else .34,brass,4)
  tip.rotation.z=-i*TAU/16
  block(halo,dir*.87,Vector3(.128,.128,.09),iron).rotation.z=PI*.25-i*TAU/16
 for x in [-1,1]:
  var pos=Vector3(x*1.46,0,.19)
  for y in 4:
   lathe(shrine,pos+Vector3.UP*(.79+y*.39),.179,.21,.38,stone,6)
   lathe(shrine,pos+Vector3.UP*(.96+y*.39),.205,.206,.068,bronze,6)
  lathe(shrine,pos+Vector3.UP*2.33,.27,.15,.23,brass,8)
  lathe(shrine,pos+Vector3.UP*2.79,0.,.155,.73,aura,6)
  for j in [-1,1]:
   lathe(shrine,pos+Vector3(.21*j,2.54,0),0.,.061,.61,bronze,6)
 for i in 3:
  block(shrine,Vector3(0,.691+i*.19,0),Vector3(2.42-i*.16,.18,1.51-i*.11),stone)
  block(shrine,Vector3(0,.78+i*.19,0),Vector3(2.43-i*.16,.026,1.52-i*.11),bronze)
 if kind=="altar":
  for i in 8:
   var p=Vector3(-.84+i*.24,1.46,0.)
   block(shrine,p,Vector3(.219,.55,1.),iron)
   block(shrine,p+Vector3(0,0,.508),Vector3(.024,.44,.03),brass)
  for y in [1.21,1.72]:
   block(shrine,Vector3(0,y,0),Vector3(2.21,.12,1.19),brass)
  block(shrine,Vector3(0,1.88,0),Vector3(2.53,.22,1.49),stone)
  ring(shrine,Vector3(0,2.,0),.61,.045,aura)
  for x in [-.76,.76]:
   block(shrine,Vector3(x,1.42,.78),Vector3(.47,1.13,.052),red)
   block(shrine,Vector3(x,.87,.78),Vector3(.331,.331,.056),red).rotation.z=PI*.25
   block(shrine,Vector3(x,1.48,.825),Vector3(.21,.21,.03),brass).rotation.z=PI*.25
   for side in [-1,1]:block(shrine,Vector3(x+side*.19,1.42,.82),Vector3(.02,1.13,.02),brass)
  shard=Node3D.new()
  shrine.add_child(shard)
  for side in [-1,1]:
   var facet=lathe(shard,Vector3(0,side*.437,0),.015,.477,.89,red,5)
   facet.rotation.x=PI if side==-1 else 0.
  for i in 5:
   var angle=i*TAU/5
   var edge=Vector3(sin(angle),0,cos(angle))
   for side in [-1,1]:
    var vein=lathe(shard,edge*.24+Vector3.UP*.44*side,.011,.025,1.,aura,5)
    vein.rotation=Vector3(-.49*side,angle,0)
  ring(shard,Vector3.ZERO,.525,.049,brass)
  for side in [-1,1]:
   ring(shard,Vector3.ZERO,.73,.021,aura).rotation=Vector3(.42,.1,.76*side)
 else:
  var eye=Vector3(0,3.54,-1.15)
  for direction in [-1,1]:
   for i in 9:
    var angle=(i-4)*.26
    var p=eye+Vector3(sin(angle)*.76,direction*(cos(angle)-.48)*.7,.01)
    block(shrine,p,Vector3(.199,.042,.047),brass).rotation.z=-angle*direction
  ring(shrine,eye,.233,.038,aura).rotation.x=PI*.5
  block(shrine,eye,Vector3(.16,.16,.12),aura).rotation.z=PI*.25
  var lid=Node3D.new()
  shrine.add_child(lid)
  lids[kind]=lid
  lid.position=Vector3(0,2.24,-.56)
  for j in 4:
   block(shrine,Vector3(0,1.318+j*.25,0),Vector3(2.22,.243,1.2),oak)
  for j in 11:
   var a=(j-5)*PI/11
   block(lid,Vector3(0,.61*cos(a),.61+.61*sin(a)),Vector3(2.21,.131,.17),oak).rotation.x=a
  for x in [-1.04,-.73,.73,1.04]:
   block(shrine,Vector3(x,1.695,0),Vector3(.122,1.04,1.27),bronze)
   ring(lid,Vector3(x,0,.61),.65,.066,brass).rotation.z=PI*.5
   for j in 4:block(shrine,Vector3(x,1.33+.25*j,.654),Vector3(.061,.061,.061),brass).rotation.z=PI*.25
  for y in [1.22,2.19]:block(shrine,Vector3(0,y,0),Vector3(2.37,.11,1.29),brass)
  block(lid,Vector3(0,0,.61),Vector3(2.39,.14,1.36),brass)
  block(shrine,Vector3(0,2.25,0),Vector3(2.2,.079,1.21),aura)
  for r in [.31,.23]:ring(shrine,Vector3(0,1.89,.72),r,.044,brass).rotation.x=PI*.5
  block(shrine,Vector3(0,1.89,.745),Vector3(.21,.21,.091),aura).rotation.z=PI*.25
  if kind=="trap":
   for i in 11:
    var x=-.945+i*.187
    lathe(lid,Vector3(x,-.238,1.32),.091,.001,.38,bone,6)
    if absf(x)>.3:lathe(shrine,Vector3(x+.08,2.23,.687),.001,.089,.37,bone,6)
   for x in [-.37,.37]:
    block(lid,Vector3(x,.318,1.215),Vector3(.36,.127,.089),aura).rotation.z=sign(x)*.39
  else:
   for j in 11:
    var x=j*.18-.9
    for i in 3+j%3:lathe(shrine,Vector3(x,2.293+i*.042,.45),.096,.096,.041,brass,10)
   for i in 5:
    block(lid,Vector3(i*.22-.44,.32,1.24),Vector3(.131,.131,.052),aura if i%2==0 else brass).rotation.z=PI*.25

func show_site(world,t):
 var kind=world.game.s.site.get("kind","")
 if kind!="" and not shrines.has(kind):setup_site(kind)
 for k in shrines:shrines[k].visible=k==kind
 yoke.visible=kind==""
 for link in hanging:link.visible=yoke.visible
 if kind=="":return
 halos[kind].rotation.z=t*.13
 world.lamps[2].light_color=Color(ACCENTS[kind])
 world.lamps[2].light_energy=(3.1 if kind=="altar" else 1.15)+.37*sin(t*2.3)
 if kind=="altar":
  shard.position.y=3.34+.121*sin(t*1.82)
  shard.rotation.y=t*.8
 else:
  lids[kind].rotation.x=-.19-.08*sin(t*1.9)-(.14*pow(maxf(0.,sin(t*3.1)),6.) if kind=="trap" else 0.)
