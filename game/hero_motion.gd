extends RefCounted
const Grasp=preload("res://grasp.gd")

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

# Arm excursion, stance yield, heel and toe pitch. Stride and clearance
# stay in Physique.WALK, shared with the distance-driven march clock.
const FREE_GAIT={
 "human":Vector4(.425,.018,.145,.31),"elf":Vector4(.377,.024,.145,.31),
 "dwarf":Vector4(.332,.014,.105,.23),"beastman":Vector4(.394,.028,.102,.32),
 "demonkin":Vector4(.402,.021,.134,.29),"dragonkin":Vector4(.346,.019,.106,.25),
 "olongr":Vector4(.284,.012,.09,.19)}

static func free_walk(a):
 return a.get("anatomy",false) and not a.has("drawing") and (a.has("stowed") or (not a.main.visible and not a.off.visible))

static func walk(a,injury="",turn=0.):
 var limping=injury=="fracture"
 Grasp.reset(a)
 var u=a.amount
 var gait=a.gait
 var rhythm=a.rhythm
 var phase=a.phase
 var contact=cos(phase)
 var swing_size=a.free_gait.x if a.get("anatomy",false) else 0.
 var relaxed=free_walk(a)
 var blend=smoothstep(0.,1.,u)
 # Sink just after each footfall. Solve the knee against the same change
 # in hip height so the planted foot does not bounce with the shoulders.
 var sink=(.068*contact*contact+rhythm.y*pow(maxf(0.,cos(2.*phase-.56)),3))*u
 var load=pow(maxf(0.,-sin(phase)),2)*u
 if limping:sink+=.048*load
 var soft_step=relaxed and a.has("ankles")
 if soft_step:
  # Keep the reach at contact. A yielding support knee reduces the
  # vertical bounce, especially for the narrower, lighter stride.
  var cushion=a.free_gait.y
  sink+=u*(1.-contact*contact)*(cushion+.009*sin(2.*phase))
  # Heel contact adds ankle height. Avoid a double knee dip.
  sink-=.013*u*pow(contact,4)
 a.root.position.y=.035-sink*a.size*a.ThighL.scale.y
 a.Spine.rotation=Vector3(gait[2]+.32*rhythm.y*sin(2.*phase),rhythm.x*contact,gait[3]*sin(phase-.22))*u
 if relaxed:
  # Counter-rotate the chest against the leading leg and settle over
  # the supporting hip. The head anticipates the heading during a turn.
  a.Spine.rotation.x+=.014*sin(2.*phase-.53)*blend
  a.Spine.rotation.y=(-rhythm.x*cos(phase-.24)+.34*turn)*blend
  a.Spine.rotation.z=(gait[3]*sin(phase-.12)-.19*turn)*blend
 if limping:a.Spine.rotation+=Vector3(.085*load,0,.065+.105*load)
 elif injury=="burn":a.Spine.rotation.y*=.32
 a.Head.rotation=Vector3(-.72*a.Spine.rotation.x,-.77*a.Spine.rotation.y,-.73*a.Spine.rotation.z)
 if relaxed:a.Head.rotation.y+=.55*turn*blend
 for side in ["L","R"]:
  var p=phase+(PI if side=="R" else 0.)
  var v=fposmod(p,TAU)/PI
  var reach=(1.-2.*v if v<1 else -1.+2.*smoothstep(1,2,v))*gait[0]*u
  var lift=gait[1]*pow(maxf(0.,-sin(p)),2)*u
  if limping:lift*=.56 if side=="R" else 1.12
  if soft_step:
   var heel=-a.free_gait.z
   var toe=a.free_gait.w
   var pitch=heel*(1.-smoothstep(0.,.21,v))+toe*smoothstep(.70,1.,v)
   if v>=1.:
    pitch=lerpf(toe,heel,smoothstep(1.16,1.81,v))
    lift*=.43+.16*cos(PI*(v-1.))
   if limping and side=="R":pitch*=.58
   plant(a,side,reach,lift,sink,pitch*u)
  else:
   var drop=.715-lift-sink
   var knee=2.*acos(clampf(Vector2(drop,reach).length()/.72,0.,1.))
   a["Thigh"+side].rotation=Vector3(-atan2(reach,drop)-knee*.5,0,0)
   a["Knee"+side].rotation=Vector3(knee,0,0)
  if relaxed and injury!="burn":
   # Positive X sends the arm back as the leg on this side advances.
   # The forearm trails the shoulder and folds more on the forward arc.
   var arc=cos(p-.09)-.055*sin(2.*p)
   var spread=.16+(.048*arc-.021+.021*sin(p-.32))*blend
   a["Sleeve"+side].rotation=Vector3(-.18+(.266+.89*swing_size*arc)*blend,0.,
    -spread if side=="L" else spread)
   a["Elbow"+side].rotation.x=-.23+(.212*cos(p-.56)-.119+.028*sin(2.*p))*blend
   continue
  var swing=.37*cos(p-.17)*u
  if injury=="burn":swing*=.28
  a["Sleeve"+side].rotation=Vector3(swing-.18,0,-.16 if side=="L" else .16)
  a["Elbow"+side].rotation.x=-.23-.14*u+.45*minf(0.,swing)

# The bare humanoid ankle lies above the end of the shin. Account for
# non-uniform thigh scale before solving the two-link chain in the YZ plane.
static func plant(a,side,reach,lift,sink,pitch):
 var thigh=a["Thigh"+side]
 var knee=a["Knee"+side]
 var ankle=a.ankles[side]
 var upper=-knee.position.y
 var lower=ankle.length
 var sy=thigh.scale.y
 var sz=thigh.scale.z
 var offset=ankle.roll.offset(pitch)
 reach+=offset.x
 var height=offset.y
 var drop=thigh.position.y-height-(lift+sink)*sy
 # Squared distance yields A*cos(k)^2 + 2B*cos(k) + C = 0.
 var aa=(sy*sy-sz*sz)*lower*lower
 var b=sy*sy*upper*lower
 var c=sy*sy*upper*upper+sz*sz*lower*lower-drop*drop-reach*reach
 var cosine=clampf(-c/(b+sqrt(maxf(0.,b*b-aa*c))),-1.,1.)
 var bend=acos(cosine)
 thigh.rotation=Vector3(-atan2(reach,drop)-atan2(sz*lower*sin(bend),sy*(upper+lower*cosine)),0,0)
 knee.rotation=Vector3(bend,0,0)
 # Cancel the leg rotations and apply just the intended sole angle.
 var target=Basis(Vector3.RIGHT,pitch).scaled_local(thigh.scale)
 var correction=(thigh.basis*knee.basis).inverse()*target
 if ankle.has("material"):ankle.material.set_shader_parameter("ankle_basis",correction)
 if ankle.has("shoe"):
  var pivot=Vector3.DOWN*ankle.length
  ankle.shoe.transform=Transform3D(correction,pivot-correction*pivot)*ankle.rest

# Apply after weapon grips and before evacuation takes control of the arm.
static func condition_pose(a,h,time,index):
 var phase=time*3.65+index*1.73
 var breath=sin(phase)+.18*sin(2.*phase)
 match h.get("injury",""):
  "wound":
   a.Spine.rotation+=Vector3(.16+.021*breath,-.045,-.075)
   if a.off.visible and not a.has("stowed"):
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
   if not a.off.visible or a.has("stowed"):
    a.SleeveR.rotation.z+=.17
    a.ElbowR.rotation.x-=.21
   if not a.main.visible or a.has("stowed"):a.SleeveL.rotation.z-=.17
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

# Author the target in torso space. Resolve joint limits after all attack layers.
static func aim(a,side,angles):
 var wrist=a["wrist"+side]
 var arm=a["Sleeve"+side].quaternion*a["Elbow"+side].quaternion
 wrist.quaternion=arm.inverse()*Quaternion.from_euler(angles)

static func carry(a,beat,sway):
 a.wristL.rotation=a.gripL
 a.wristR.rotation=a.gripR
 if free_walk(a):
  # Free palms follow the forearm with a small delayed flexion. Start
  # from the fitted rest frame each tick, including after dropping gear.
  var flow=smoothstep(0.,1.,a.amount)
  for side in ["L","R"]:
   var left=side=="L"
   var sign_x=-1. if left else 1.
   var phase=a.phase+(0. if left else PI)
   var lag=sin(phase-.76)
   var angles=Vector3(.158*lag,sign_x*.187*cos(phase-.54),sign_x*.069*sin(phase-.24))
   var wrist=a["wrist"+side]
   wrist.quaternion=Quaternion.from_euler(angles*flow*(a.free_gait.x/.425))*Quaternion.from_euler(a["grip"+side])
   if a.has("digits") and a.digits.has(side):a.digits[side].relax(flow,phase)
  return
 if a.has("stowed") or a.has("return_pose"):return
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
 if a.main.visible:Grasp.constrain(a,"L")
 if a.off.visible:Grasp.constrain(a,"R")

# A shared ready stance is also the first and last frame of every action.
static func combat(a,style,u,impact,result,recoil,critical,targets=[]):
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
  bow_pose(a,u,style=="bow",impact,targets)
 elif heavy or a.weapon=="blade":
  var pitch=.49-.99*wind+1.02*strike+.29*follow
  aim(a,"L",Vector3(pitch,-.07-.38*wind+.17*strike,.35+.32*wind-.16*strike))
 elif a.weapon in ["fist","claw"]:
  # The crossbar runs along Y. Point local +Z down the forearm,
  # including when the elbow bends to recover from a punch.
  a.wristL.rotation=Vector3(PI*.5,0.,.20)
  if paired:a.wristR.rotation=Vector3(PI*.5,0.,-.20)
 elif paired:
  aim(a,"L",Vector3(.93+.56*strike,-.14,.36))
  aim(a,"R",Vector3(.93+.56*strike,.14,-.36))
 if a.shield:aim(a,"R",Vector3(-.08+.11*brace,.46-.14*brace,-.13+.10*brace))
 if a.weapon!="bow":Grasp.constrain(a,"L")
 if a.off.visible:Grasp.constrain(a,"R")
 elif not a.has("drawing") and a.weapon in ["axe","hammer","song","spell"]:
  var support=.34 if a.weapon!="spell" else -.32
  var grip="shaft"
  var point=Vector3(0,support,0)
  var grip_weight=1.
  if a.weapon=="song":
   grip="pluck"
   point=Vector3(.034*sin(u*TAU*3.)*strike,-.345,.145)
  elif a.weapon=="spell":grip_weight=1.-smoothstep(.0,.24,u)*(1.-smoothstep(.61,.96,u)) if active else 1.
  var item=Grasp.shared(a,point,grip_weight)
  Grasp.contact(a,"R",item*point,item.basis.y,grip,grip_weight,reach_hand)

# The four ranger bows and the plain bow share the same string plane.
const STRING_GRIP=Vector3(0,.146,-.27)

const Bow=Grasp.Bow

# Rotate the entire lead arm towards the shot. Leave a small bend in the
# elbow with the arrow just above the knuckles.
static func draw_arm(a,ready,forward):
 var arm=a.SleeveL
 var fore=a.ElbowL
 var hand=a.wristL
 var initial=[arm.quaternion,fore.quaternion,hand.quaternion]
 var right=Vector3.UP.cross(forward).normalized()
 var up=forward.cross(right)
 var local=a.Spine.global_basis.orthonormalized().inverse()
 var basis=local*Basis(right,up,forward)*Basis(Vector3.UP,-Bow.PASS_ANGLE)
 var reach=(fore.position.length()+Grasp.pivot(hand).length())*arm.scale.y
 var rise=clampf(.23-STRING_GRIP.y*hand.scale.y*arm.scale.y/reach,.025,.13)
 var axis=local*(forward+up*rise+right*.08).normalized()
 # Solve the two reach spheres with the bow orientation fixed. Turning
 # the whole bow towards the second shoulder would deflect the shot.
 var nock=STRING_GRIP+Vector3.FORWARD*Bow.DRAW
 var offset=hand.mesh.get_meta("offset",Vector3.ZERO)
 var to_rear=a.SleeveR.position-arm.position-basis*(offset+nock*hand.scale.y)*arm.scale.y
 var rear=(a.ElbowR.position.length()+Grasp.pivot(a.wristR).length())*a.SleeveR.scale.y
 var along=axis.dot(to_rear)
 var room=sqrt(maxf(0.,rear*rear-to_rear.length_squared()+along*along))
 var extension=clampf(along+room,reach*.86,reach*.986)
 # Wide shoulders need an inward reach. Move the elbow with the grip, so
 # correcting the string contact does not torque the wrist out of line.
 var lateral=to_rear-axis*along
 if lateral.length_squared()>.00001:
  var limit=(extension*extension+to_rear.length_squared()-rear*rear)/(2.*extension)
  var angle=atan2(lateral.length(),along)-acos(clampf(limit/to_rear.length(),-1.,1.))
  if angle>0.:axis=axis.rotated(axis.cross(lateral).normalized(),angle)
 var pole=local*(right*.68-up)
 reach_hand(a,"L",arm.position+axis*extension,1.,pole)
 var chain=arm.quaternion*fore.quaternion
 hand.quaternion=chain.inverse()*basis.get_rotation_quaternion()
 arm.quaternion=initial[0].slerp(arm.quaternion,ready)
 fore.quaternion=initial[1].slerp(fore.quaternion,ready)
 hand.quaternion=initial[2].slerp(hand.quaternion,ready)

static func bow_pose(a,u,shoot,impact,targets):
 var ready=smoothstep(0.,.23,u)*(1.-smoothstep(.53,.92,u)) if shoot else 0.
 var release=smoothstep(Bow.LOOSE,.40,u)*(1.-smoothstep(.52,.81,u)) if shoot else 0.
 var turn=smoothstep(0.,.16,u)*(1.-smoothstep(.65,.97,u)) if shoot else 0.
 a.Spine.rotation.y+=.88*turn
 a.Head.rotation.y-=.86*turn
 aim(a,"L",Vector3(.18,-.42,.52))
 if ready>0.:
  var forward=a.root.global_basis.z.normalized()
  if targets:
   var delta=targets[0]-a.SleeveL.global_position
   # A modest elevation leaves room for the fall of the shaft in flight.
   forward=(delta.normalized()+Vector3.UP*.10).normalized()
  draw_arm(a,ready,forward)
 Grasp.constrain(a,"L")
 var pull=smoothstep(0.,.23,u)*(1.-smoothstep(.46,.81,u)) if shoot else 0.
 if pull<=0.:
  Bow.clear(a)
  return
 var drawn=STRING_GRIP+Vector3.FORWARD*Bow.DRAW*pull
 var free=drawn+Bow.SHAFT*(Bow.DRAW*pull/Bow.SHAFT.z)
 var nock=drawn.lerp(free,pow(smoothstep(Bow.LOOSE,Bow.FREE,u),2.))
 nock=nock.lerp(STRING_GRIP,smoothstep(Bow.FREE,.38,u))
 if not Bow.pull(a,nock):drawn=STRING_GRIP
 var bow=a.SleeveL.transform*a.ElbowL.transform*a.wristL.transform
 # The fingers follow through independently once the string is released.
 var target=bow*drawn+Vector3(.14,.035,-.09)*release
 Grasp.contact(a,"R",target,bow.basis.y,"string",pull,reach_hand)
 if a.has("bow_rest"):Bow.flight(a,free if u>Bow.FREE else nock,u,impact,targets)

static func reach_string(a,target,weight):
 reach_hand(a,"R",target,weight)

static func reach_hand(a,side,target,weight,pole_hint=Vector3.ZERO):
 var arm=a["Sleeve"+side]
 var elbow=a["Elbow"+side]
 var delta=target-arm.position
 var upper=elbow.position.length()*arm.scale.y
 # Arms are scaled differently along and across the sleeve. The wrist
 # traces an ellipse in the elbow plane. Solve for the bend before scaling.
 var offset=Grasp.pivot(a["wrist"+side])
 var long_axis=offset.length()*arm.scale.y
 var short_axis=offset.length()*arm.scale.z
 var length=clampf(delta.length(),.04,upper+long_axis-.001)
 var b=upper*long_axis
 var c=upper*upper+short_axis*short_axis-length*length
 var disc=b*b-(long_axis*long_axis-short_axis*short_axis)*c
 var flex=acos(clampf(-c/(b+sqrt(maxf(0.,disc))),-1.,1.))
 var axis=delta.normalized()
 var guide=Vector3(.8 if side=="R" else -.8,-.72,0.)
 if pole_hint.length_squared()>.001:guide=pole_hint
 var pole=guide.slide(axis).normalized()
 var joint=axis*(upper+long_axis*cos(flex))+pole*short_axis*sin(flex)
 var x=axis.cross(pole).normalized()
 var y=-joint.normalized()
 var basis=Basis(x,y,x.cross(y))
 arm.quaternion=arm.quaternion.slerp(basis.get_rotation_quaternion(),weight)
 elbow.rotation.x=lerpf(elbow.rotation.x,-flex+atan2(offset.z,-offset.y),weight)

static func touch(a,side,point,axis,kind,amount=1.,hint=Vector3.ZERO,pole=Vector3.ZERO):
 var chest=a["Sleeve"+side].get_parent()
 var inv=chest.global_basis.inverse()
 Grasp.contact(a,side,chest.to_local(point),inv*axis,kind,amount,reach_hand,inv*hint,pole)
