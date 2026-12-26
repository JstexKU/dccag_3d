extends RefCounted

# Shoulder rotation, weight on landing, breathing rate.
# Stride length still comes from Physique and distance travelled.
const RHYTHM={
 "human":Vector3(.107,.010,1.79),
 "elf":Vector3(.077,.003,1.60),
 "dwarf":Vector3(.139,.032,1.66),
 "beastman":Vector3(.146,.011,2.14),
 "demonkin":Vector3(.128,.007,1.97),
 "dragonkin":Vector3(.119,.018,1.74),
 "olongr":Vector3(.086,.041,1.26)}

static func walk(a,injury=""):
 var u=a.amount
 var gait=a.gait
 var rhythm=a.rhythm
 var phase=a.phase
 var contact=cos(phase)
 # Sink just after each footfall. Solve the knee against the same change
 # in hip height so the planted foot does not bounce with the shoulders.
 var sink=(.068*contact*contact+rhythm.y*pow(maxf(0.,cos(2.*phase-.56)),3))*u
 # Unload the right leg after heel strike. Include the dip in both knee
 # solves so the supporting foot stays on the ground.
 var limping=injury=="fracture"
 var load=pow(maxf(0.,-sin(phase)),2)*u if limping else 0.
 sink+=.048*load
 a.root.position.y=.035-sink*a.size*a.ThighL.scale.y
 a.Spine.rotation=Vector3(gait[2]+.32*rhythm.y*sin(2.*phase),rhythm.x*contact,gait[3]*sin(phase-.22))*u
 if limping:a.Spine.rotation+=Vector3(.085*load,0,.065+.105*load)
 elif injury=="burn":a.Spine.rotation.y*=.32
 a.Head.rotation=Vector3(-.72*a.Spine.rotation.x,-.77*a.Spine.rotation.y,-.73*a.Spine.rotation.z)
 for side in ["L","R"]:
  var p=phase+(PI if side=="R" else 0.)
  var v=fposmod(p,TAU)/PI
  var reach=(1.-2.*v if v<1 else -1.+2.*smoothstep(1,2,v))*gait[0]*u
  var lift=gait[1]*pow(maxf(0.,-sin(p)),2)*u
  if limping:lift*=.56 if side=="R" else 1.12
  var drop=.715-lift-sink
  var knee=2.*acos(clampf(Vector2(drop,reach).length()/.72,0.,1.))
  a["Thigh"+side].rotation=Vector3(-atan2(reach,drop)-knee*.5,0,0)
  a["Knee"+side].rotation=Vector3(knee,0,0)
  var swing=.37*cos(p-.17)*u
  if injury=="burn":swing*=.28
  a["Sleeve"+side].rotation=Vector3(swing-.18,0,-.16 if side=="L" else .16)
  a["Elbow"+side].rotation.x=-.23-.14*u+.45*minf(0.,swing)

# Apply after weapon grips and before evacuation takes control of the arm.
static func condition_pose(a,h,time,index):
 var phase=time*3.65+index*1.73
 var breath=sin(phase)+.18*sin(2.*phase)
 match h.get("injury",""):
  "wound":
   a.Spine.rotation+=Vector3(.16+.021*breath,-.045,-.075)
   if a.off.visible:
    # Keep an equipped shield or second weapon outside the rib cage.
    a.SleeveR.rotation.x=-.39
    a.ElbowR.rotation.x=-.89
    if a.shield:aim(a,"R",Vector3(-.08,.44,-.16))
   else:
    reach_string(a,Vector3(.055,.185+.009*breath,.225),1.)
    a.wristR.rotation=Vector3(-.12,.15,-.22)
  "burn":
   a.Spine.rotation.x+=.057
   a.Head.rotation.x+=.075
   if not a.off.visible:
    a.SleeveR.rotation.z+=.17
    a.ElbowR.rotation.x-=.21
   if not a.main.visible:a.SleeveL.rotation.z-=.17
 if h.hp*4<=h.max:
  a.Spine.rotation.x+=.105+.052*breath
  a.Head.rotation.x+=.19-.035*breath
 if h.stress>=70:
  var t=fposmod(time+index*1.31,5.6)
  var glance=smoothstep(.15,.43,t)-smoothstep(.76,1.18,t)
  glance-=smoothstep(3.1,3.34,t)-smoothstep(3.51,3.87,t)
  var tension=lerpf(.65,1.,smoothstep(70.,100.,h.stress))
  a.Head.rotation.y+=tension*(.54*glance+.027*sin(phase*2.7))
  a.Spine.rotation.y+=.087*glance*tension

# Use the game clock for all secondary motion, including a short closing
# phase and a slower reopening. Pausing or sampling twice gives the same pose.
static func blink(time,index):
 var period=3.62+.23*(index%5)
 var t=fposmod(time+index*2.39+period-1.42,period)
 return smoothstep(0.,.068,t)*(1.-smoothstep(.091,.208,t))

static func idle(a,time,index,weight):
 var phase=time*a.rhythm.z+index*2.31
 var breath=sin(phase)+.16*sin(phase*2.-.54)
 var shift=sin(.47*phase-.73)
 var glance=smoothstep(.22,.88,sin(.84*phase-.92))-.83*smoothstep(.31,.91,-sin(.84*phase-.92))
 a.Spine.rotation+=Vector3(-.032*breath,.042*shift,.041*shift)*weight
 a.Head.rotation+=Vector3(.028*breath+.021*cos(phase*.53),.172*glance-.033*shift,-.054*shift)*weight
 a.SleeveL.rotation.x+=.028*breath*weight
 a.SleeveR.rotation.x+=.034*breath*weight

# Aim the shaft in torso space. Only the wrist turns, so an ornament, weapon
# and glove always share the very same socket. Do not copy the arm scale.
static func aim(a,side,angles):
 var wrist=a["wrist"+side]
 var arm=a["Sleeve"+side].quaternion*a["Elbow"+side].quaternion
 wrist.quaternion=arm.inverse()*Quaternion.from_euler(angles)

static func carry(a,beat,sway):
 a.wristL.rotation=a.gripL
 a.wristR.rotation=a.gripR
 var bow=a.weapon=="bow"
 if a.main.visible:
  var steady=.56 if a.weapon=="spell" else (.35 if bow else .17)
  a.SleeveL.rotation.x=lerpf(a.SleeveL.rotation.x,-.34,steady)
  a.SleeveL.rotation.z=-.60 if bow else -.39
  if bow:a.ElbowL.rotation.x-=.19
  if a.weapon=="spell":a.ElbowL.rotation.x-=.25
 if a.off.visible:
  a.SleeveR.rotation.z=.35
  if a.shield:
   a.SleeveR.rotation.x=lerpf(a.SleeveR.rotation.x,-.38,.67)
   a.ElbowR.rotation.x-=.17
 a.SleeveL.rotation.x+=.028*sway
 a.SleeveR.rotation.x+=.032*sway
 var tilt=.28 if bow else (.86 if a.weapon in ["knives","dagger"] else .54)
 a.wristL.rotation.x=clampf(tilt-.87*(a.SleeveL.rotation.x+a.ElbowL.rotation.x)+.043*beat+.018*sway,.54,1.76)
 a.wristR.rotation.x=clampf((.82 if a.weapon=="knives" else .23)-.87*(a.SleeveR.rotation.x+a.ElbowR.rotation.x)-.047*beat-.018*sway,.43,1.76)
 a.wristL.rotation.y=(-1.24 if bow else 0.)+.075*beat
 if a.weapon=="spell" and a.main.visible:aim(a,"L",Vector3(.11+.052*beat,-.14,.20+.037*sway))
 if a.weapon in ["axe","hammer","mace","blade"] and a.main.visible:
  aim(a,"L",Vector3(.51+.15*beat,-.12,.43+.048*sway))
 if a.off.visible and a.shield:aim(a,"R",Vector3(-.08,.44,-.16))

# A shared ready stance is also the first and last frame of every action.
static func combat(a,style,u,impact,result,recoil,critical):
 var light=a.weapon in ["bow","knives","claw","fist","dagger"]
 var heavy=a.weapon in ["axe","hammer","mace"]
 var staff=a.weapon=="spell"
 var paired=a.off.visible and not a.shield
 if a.main.visible:
  a.SleeveL.rotation.y=-.23
  a.SleeveL.rotation.z=-.44
  a.SleeveL.rotation.x-=.22 if light else .09
  a.ElbowL.rotation.x=-.78 if light else -.65
 if a.off.visible:
  a.SleeveR.rotation=Vector3(-.49,.18,.32)
  a.ElbowR.rotation.x=-.73
 if light:
  a.Spine.rotation.x+=.082
  a.ThighL.rotation.x-=.19
  a.ThighR.rotation.x+=.08
  a.KneeL.rotation.x+=.17
  a.root.position.y-=.03*a.size
 elif heavy:
  a.ThighL.rotation.z-=.087
  a.ThighR.rotation.z+=.087
  a.Spine.rotation.y-=.13

 var active=style!=""
 var wind=smoothstep(0.,.27,u)*(1.-smoothstep(.28,impact,u)) if active else 0.
 var strike=smoothstep(.27,impact,u)*(1.-smoothstep(.56,.96,u)) if active else 0.
 var follow=smoothstep(impact,.62,u)*(1.-smoothstep(.62,.95,u)) if active else 0.
 var defend=style=="guard" or result in ["block","guarded"]
 var brace=smoothstep(.15,.43,u)*(1.-smoothstep(.64,.94,u)) if defend else 0.
 var weight=.0
 if style in ["axe","hammer","blade"]:
  var overhead=style!="blade"
  a.Spine.rotation.y+=(-.49*wind+.61*strike+.16*follow)*(.68 if overhead else 1.)
  a.Spine.rotation.x+=-.14*wind+.22*strike+.08*follow
  a.SleeveL.rotation.x+=(-1.38 if overhead else -.81)*wind-1.02*strike+.29*follow
  a.SleeveL.rotation.y+=-.36*wind+(.18 if overhead else .38)*strike+.08*follow
  a.SleeveL.rotation.z+=-.25*wind+.19*strike
  a.ElbowL.rotation.x+=-.45*wind+.52*strike
  a.SleeveR.rotation.x+=.28*strike-.15*wind
  weight=.056*wind+.065*strike
 elif style in ["spell","heal","song"]:
  var gather=smoothstep(.0,.28,u)*(1.-smoothstep(.31,.57,u))
  a.Spine.rotation.y+=.21*gather-.37*strike
  a.Spine.rotation.x+=-.12*gather+.13*strike
  a.SleeveL.rotation.x-=.46*gather+.63*strike
  a.ElbowL.rotation.x+=-.21*gather+.17*strike
  a.SleeveR.rotation+=Vector3(-.46*gather-1.26*strike,-.44*gather-.16*strike,.37*gather+.12*strike)
  a.ElbowR.rotation.x+=-1.06*gather+.38*strike
  a.wristR.rotation.x+=.81*gather+.46*strike
  a.Head.rotation.x+=.094*gather-.065*strike
  weight=.034*strike
 elif style in ["knives","claw","fist","thrust"]:
  var second=smoothstep(.46,.61,u)*(1.-smoothstep(.64,.87,u)) if paired else 0.
  var jab=strike*(1.-second)
  a.Spine.rotation.y+=.61*jab-.54*second-.28*wind
  a.Spine.rotation.x+=.14*strike
  a.SleeveL.rotation.x+=.34*wind-.89*jab
  a.ElbowL.rotation.x+=.64*jab
  a.SleeveR.rotation.x+=.25*jab-.96*second
  a.ElbowR.rotation.x+=.6*second
  weight=.05*strike
 if defend:
  a.Spine.rotation.y-=.38*brace
  a.SleeveR.rotation+=Vector3(-.61,-.26,-.12)*brace
  a.ElbowR.rotation.x+=.36*brace-.13*recoil
  a.SleeveL.rotation.x-=.24*brace
  weight=.073*brace+.035*recoil
 elif result=="dodge":
  a.root.rotation.y+=.74*recoil
  a.root.rotation.z=-.22*recoil
  a.KneeR.rotation.x+=.66*recoil
 a.Spine.rotation.x-=recoil*(.16 if defend else (.51 if critical else .31))
 if critical and active:a.root.rotation.z+=.13*(wind-strike)
 a.Head.rotation.y-=.62*a.Spine.rotation.y
 a.Head.rotation.x-=.5*a.Spine.rotation.x
 a.root.position.y-=weight*a.size
 for side in ["L","R"]:
  a["Thigh"+side].rotation.x-=weight*2.65
  a["Knee"+side].rotation.x+=weight*5.3

 if not a.main.visible:return
 if staff:
  aim(a,"L",Vector3(.08-.33*wind+.61*strike,-.1,.20+.12*wind))
 elif a.weapon=="bow":
  bow_pose(a,u,style=="bow")
 elif heavy or a.weapon=="blade":
  var pitch=.49-.99*wind+1.02*strike+.29*follow
  aim(a,"L",Vector3(pitch,-.07-.38*wind+.17*strike,.35+.32*wind-.16*strike))
 elif paired:
  aim(a,"L",Vector3(.93+.56*strike,-.14,.36))
  aim(a,"R",Vector3(.93+.56*strike,.14,-.36))
 if a.shield:aim(a,"R",Vector3(-.08+.11*brace,.46-.14*brace,-.13+.10*brace))

# The four ranger bows and the plain bow share the same string plane.
const STRING_GRIP=Vector3(0,-.18,-.27)

static func bow_pose(a,u,shoot):
 var ready=smoothstep(0.,.23,u)*(1.-smoothstep(.53,.92,u)) if shoot else 0.
 var release=smoothstep(.29,.40,u)*(1.-smoothstep(.52,.81,u)) if shoot else 0.
 # Turn side-on before raising the bow to clear the muzzle and beard.
 var turn=smoothstep(0.,.16,u)*(1.-smoothstep(.65,.97,u)) if shoot else 0.
 a.Spine.rotation.y+=1.28*turn
 a.Head.rotation.y-=1.21*turn
 var arc=sin(PI*ready)
 var width=maxf(a.SleeveR.position.x-.27,0.)
 a.SleeveL.rotation=a.SleeveL.rotation.lerp(Vector3(-1.30,.04+2.*width,-.10),ready)
 if a.drake:a.SleeveL.rotation.z-=.45*arc
 a.ElbowL.rotation.x=lerpf(a.ElbowL.rotation.x,-.18,ready)
 aim(a,"L",Vector3(.18+.41*ready,-.42-.87*ready-.45*arc,.52-.59*ready-.24*arc))
 # Bring the string hand to the nock, then follow through past the cheek.
 var pull=smoothstep(.0,.23,u)*(1.-smoothstep(.46,.81,u)) if shoot else 0.
 if pull>0.:
  var bow=a.SleeveL.transform*a.ElbowL.transform*a.wristL.transform
  var target=bow*STRING_GRIP+Vector3(.20,.04,-.11)*release
  reach_string(a,target,pull)

static func reach_string(a,target,weight):
 var arm=a.SleeveR
 var elbow=a.ElbowR
 var delta=target-arm.position
 var upper=elbow.position.length()*arm.scale.y
 # Arms are scaled differently along and across the sleeve. The wrist
 # traces an ellipse in the elbow plane. Solve for the bend before scaling.
 var offset=a.wristR.position
 var long_axis=offset.length()*arm.scale.y
 var short_axis=offset.length()*arm.scale.z
 var length=clampf(delta.length(),.04,upper+long_axis-.001)
 var b=upper*long_axis
 var c=upper*upper+short_axis*short_axis-length*length
 var disc=b*b-(long_axis*long_axis-short_axis*short_axis)*c
 var flex=acos(clampf(-c/(b+sqrt(maxf(0.,disc))),-1.,1.))
 var axis=delta.normalized()
 var pole=Vector3(.8,-.72,0.).slide(axis).normalized()
 var joint=axis*(upper+long_axis*cos(flex))+pole*short_axis*sin(flex)
 var x=axis.cross(pole).normalized()
 var y=-joint.normalized()
 var basis=Basis(x,y,x.cross(y))
 arm.quaternion=arm.quaternion.slerp(basis.get_rotation_quaternion(),weight)
 elbow.rotation.x=lerpf(elbow.rotation.x,-flex+atan2(offset.z,-offset.y),weight)
