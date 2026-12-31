extends RefCounted

const Grasp=preload("res://grasp.gd")
const LOOP_X=.134
const MUG_CONTACT=Vector3(LOOP_X+Grasp.MUG_ARC,0,0)
const Motion=preload("res://hero_motion.gd")
# Nodes live under their owners so a change of shift hides their loads too.
var props={}

func make_prop(a,art,items):
 var node=Node3D.new()
 a.root.add_child(node)
 art.bake(node)
 items.append(node)
 return node

func mug(art,x,y,z):
 art.pot(x,y,z,.221,.246,art.OAK)
 for dy in [-.087,.092]:art.pot(x,y+dy,z,.232,.027,art.BRASS,1)
 art.pot(x,y+.126,z,.192,.013,"d9ab70")
 art.hoop(x+LOOP_X,y,z,Grasp.MUG_LOOP,art.BRASS,true)

func apple(art,x,y,z,tone):
 art.oval(x,y,z,.209,.191,.209,tone)
 art.pot(x,y+.104,z,.023,.068,art.OAK)
 art.oval(x+.046,y+.106,z,.093,.027,.046,art.HERB)

func setup(world,n,art,items):
 if n in [2,4,8]:
  for j in {2:[-1],4:[-1,0],8:[-1,0,1]}[n]:
   art.ceremony_prop(n,j)
   props[j]=make_prop(world.actors[6+j],art,items)
  return
 for j in range(-1,3 if n==0 else 5):
  var a=world.actors[6+j]
  if n==0 and j==2:
   art.pot(0,-.045,0,.625,.323,art.OAK)
   for k in 5:art.hoop(0,-.18+k*.068,0,.683,art.PINE,false,0)
   for k in 7:apple(art,.206*cos(k*TAU/7.),.136,.206*sin(k*TAU/7.),art.RED if k%3 else "cc903c")
   apple(art,0,.201,0,art.HERB)
  elif n==0:
   if j==-1:art.oval(0,0,0,.28,.21,.38,"be864b")
   else:apple(art,0,0,0,art.RED if j==0 else "dda453")
  elif j==4:
   art.pot(0,0,0,.802,.065,art.OAK)
   art.hoop(0,.034,0,.824,art.BRASS)
   for z in [-.146,.146]:mug(art,-.09,.164,z)
  elif j==-1 or j%2==0:
   mug(art,0,0,0)
  else:
   art.oval(0,0,0,.215,.126,.163,"c38143")
   for k in [-1,0,1]:art.box(k*.045,.056,0,.016,.014,.073,art.PAPER)
  props[j]=make_prop(a,art,items)

func reach(a,side,point,amount=1.,axis=Vector3.UP,kind="handle"):
 Motion.touch(a,side,point,axis,kind,amount)

func carry(a,j,t):
 var basket=j==2
 var basis=Basis(Vector3.UP,a.root.rotation.y)
 var shoulders=(a.SleeveL.global_position+a.SleeveR.global_position)*.5
 var centre=shoulders+basis*Vector3(0,-.237+.014*sin(t*4.),.456)
 props[j].global_transform=Transform3D(basis,centre)
 for side in ["L","R"]:
  var offset=Vector3((-.32 if side=="L" else .32),-.027,0.)
  if not basket:offset.y=-.068
  Motion.touch(a,side,centre+basis*offset,basis.y if basket else basis.x*signf(offset.x),"rim" if basket else "support",1.,basis.z)

# The object rests on the counter during approach and release.
func pickup(a,j,rest,target,grip,turn,progress,kind):
 a.SleeveR.rotation=Vector3(-.34,.0,.16)
 a.ElbowR.rotation=Vector3(-.76,0,0)
 var reach_in=smoothstep(.02,.18,progress)*(1.-smoothstep(.76,.92,progress))
 var lift=smoothstep(.18,.39,progress)*(1.-smoothstep(.55,.76,progress))
 var at=rest.lerp(target,lift)+Vector3.UP*.096*sin(PI*lift)
 var basis=Basis(Vector3.UP,a.root.rotation.y)*Basis(Vector3.RIGHT,turn*lift)
 var approach=grip+Vector3.RIGHT*.26*(1.-reach_in)
 var guide=Vector3(1.,-.3,0.) if kind!="mug" else Vector3.ZERO
 Motion.touch(a,"R",at+basis*approach,basis.y,kind,reach_in,basis.z,guide)
 if lift>.0:at=at.lerp(a.wristR.global_position-basis*grip,smoothstep(0.,.12,lift))
 props[j].global_transform=Transform3D(basis,at)

func shop(a,j,t,pulse):
 var merchant=j==-1
 var u=fposmod(t/(5.8+j*.66)+.24*j,1.)
 var lift=smoothstep(.18,.39,u)*(1.-smoothstep(.55,.76,u))
 var rest=Vector3(.264,1.108,-1.28)
 if merchant:
  a.root.position.z=-1.935
  a.root.rotation.y=0.
  a.SleeveL.rotation.x-=.71*pulse
 else:
  a.root.position=Vector3(-4.55,.05,-.045) if j==0 else Vector3(5.58,.05,-.795)
  a.root.rotation.y=PI
  rest=a.root.position+Vector3(-.223,1.066,-.711)
 a.Spine.rotation=Vector3(.39-.26*lift,0.,0.)
 a.Head.rotation=Vector3(.36-.18*lift,.24*sin(t*1.6)*lift,0.)
 var target=a.Head.global_position+Basis(Vector3.UP,a.root.rotation.y)*Vector3(.18,-.116,.44)
 pickup(a,j,rest,target,Vector3(.14 if merchant else .105,0,0),.34,u,"loaf" if merchant else "apple")

func table(a,j,t,pulse):
 if j==-1:
  a.root.position.z=-1.92
  a.root.rotation.y=0.
  a.Spine.rotation=Vector3(.29,0,0)
  var at=Vector3(.23+.15*sin(t*1.6),1.127,-1.24+.102*pulse)
  Motion.touch(a,"R",at+MUG_CONTACT,Vector3.UP,"mug",1.,Vector3.BACK)
  props[j].global_transform=Transform3D(Basis.IDENTITY,a.wristR.global_position-MUG_CONTACT)
  return
 var drink=j%2==0
 var u=fposmod(t/(7.3+.49*j)+.31*j,1.)
 var lift=smoothstep(.18,.39,u)*(1.-smoothstep(.55,.76,u))
 var lean=smoothstep(.01,.17,u)*(1.-smoothstep(.78,.97,u))
 a.Spine.rotation.x=.06+.38*lean-.49*lift
 a.Head.rotation=Vector3(.21*lean-(.37 if drink else .24)*lift,.26*cos(t*1.6+j)*(1.-lean),0)
 var facing=Basis(Vector3.UP,a.root.rotation.y)
 var rest=a.root.position+facing*(Vector3(.24,0,.58) if drink else Vector3(0,0,.66))
 rest.y=1.117 if drink else 1.097
 var target=a.Head.global_position+facing*Vector3(.037,.02 if drink else .071,.318 if drink else .24)
 var grip=MUG_CONTACT if drink else Vector3(.108,0,0)
 pickup(a,j,rest,target,grip,-.73 if drink else -.62,u,"mug" if drink else "snack")

func both(a,centre,half_span):
 for side in [-1,1]:
  var hand="L" if side<0 else "R"
  var at=centre+Vector3.RIGHT*side*half_span
  if half_span<.1:Motion.reach_hand(a,hand,a.Spine.to_local(at),1.)
  else:Motion.touch(a,hand,at,Vector3.UP,"chalice",1.,Vector3.BACK)

func offering(a,t,elapsed):
 var lift=smoothstep(.0,.32,elapsed)*(1.-smoothstep(.68,1.38,elapsed))
 a.root.position.z=-2.02
 a.root.rotation.y=0.
 a.Spine.rotation=Vector3(.28-.29*lift,0.,0.)
 a.Head.rotation.x=.24-.38*lift+.04*sin(t)
 var cup=Vector3(0,1.35+.28*lift,-1.41-.128*lift)
 props[-1].global_transform=Transform3D(Basis.IDENTITY,cup)
 both(a,cup+Vector3.UP*.044,.218+Grasp.CHALICE_LOOP*.455)

func pray(a,effort):
 var centre=a.Head.global_position+Vector3(0,-.21+.068*effort,-.339)
 both(a,centre,.058)

func contract(a,t,offer):
 a.root.position.z=-2.66
 a.root.rotation.y=0.
 a.Spine.rotation=Vector3(.19+.23*offer,0.,0.)
 a.Head.rotation.x=.31-.33*offer
 var sheet=Vector3(0,1.433+.032*sin(t*1.6)-.21*offer,-2.14+.287*offer)
 props[-1].global_transform=Transform3D(Basis(Vector3.RIGHT,.87-.79*offer),sheet)
 var basis=props[-1].global_basis
 for side in ["L","R"]:
  var point=sheet+basis.x*(-.334 if side=="L" else .334)
  Motion.touch(a,side,point,-basis.z,"scroll",1.,basis.y)

# Trace the marked trail beyond the third flag.
func trace_route(a,t):
 var u=.5+.5*sin(.87*t)
 var step=6.17+.8*u
 var tip=Vector3(-5.35+(step-4.)*.26,1.08,.49+.52*sin(step*.64))
 var basis=Basis(Vector3.RIGHT,-1.01)
 reach(a,"R",tip+basis.y*.676,1.,basis.y,"pointer")
 props[0].global_transform=Transform3D(basis,a.wristR.global_position)
 a.Head.rotation.y=.33*u

func follow_route(a,t):
 var look=smoothstep(.25,.91,sin(t*.87))
 a.Head.rotation.x=.37-.34*look
 a.Head.rotation.y=-.32+.25*look
 a.SleeveL.rotation.x=-.33-.74*look
 a.ElbowL.rotation.x=-.88

func register(a,t,ready):
 a.root.position.z=-1.94
 a.root.rotation.y=0.
 var u=fposmod(t*.24,1.)
 var press=smoothstep(.51,.68,u)*(1.-smoothstep(.73,.85,u))
 a.Spine.rotation=Vector3(.29+.134*press,0.,0.)
 a.Head.rotation.x=.22+.12*press
 a.SleeveL.rotation.x=-.57-(.74 if ready else 0.)
 a.ElbowL.rotation.x=-.88
 var at=Vector3(.39+.1*sin(t*1.5)*(1.-press),1.565-.222*press,-1.204)
 reach(a,"R",at)
 props[-1].global_transform=Transform3D(Basis.IDENTITY,a.wristR.global_position)

func guard(a,j,t,alert):
 var side=-1. if j==0 else 1.
 a.root.rotation.y=-side*.27
 a.Head.rotation.y=(1.-alert)*.43*sin(t*.89+j*2.)-side*.24*alert
 var base=a.root.position+Vector3(side*.46,-.04,.319)
 var angle=side*(.097+.018*sin(t*1.3+j)-.09*alert)
 var basis=Basis(Vector3.BACK,angle)
 props[j].global_transform=Transform3D(basis,base)
 var grip=base+basis.y*(a.SleeveR.global_position.y-.28+.16*alert)
 reach(a,"L" if j==0 else "R",grip,1.,basis.y,"pike")
 var shoulder=a["SleeveR" if j==0 else "SleeveL"]
 shoulder.rotation.x=-.22-alert*.81
 a["ElbowR" if j==0 else "ElbowL"].rotation.x=-.59-alert*1.29
