extends RefCounted
const Bow=preload("res://bow_grip.gd")

# Wrist is the item socket. Its anatomical pivot is the end of Elbow,
# stored independently of the centre of contact inside the hand.
const Figure=preload("res://anatomy/figure.gd")
const RADII={"axe":.061,"hammer":.061,"mace":.061,"spell":.059,"claw":.042,"fist":.042,"bow":.052,"song":.052}
# Joinery props are world-sized. Socket units vary with each skeleton.
const FLUTE_RINGS=[.02,.096,.374,.533]
const FLUTE_LEFT=.338
const FLUTE_RIGHT=.18
const PRODUCE={"apple":Vector3(.105,.096,.105),"loaf":Vector3(.14,.105,.19),"snack":Vector3(.108,.063,.082)}
# Joinery torus has inner/outer radii .41 and .50 in mesh units.
const MUG_LOOP=.172
const MUG_ARC=MUG_LOOP*.455
const CHALICE_LOOP=.17
const TOOL_RADII={"chalice":CHALICE_LOOP*.045,"mug":MUG_LOOP*.045,"quill":.016,"awl":.046,"pestle":.0455,"forge":.0325,
 "pointer":.022,"pike":.0355,"scroll":.0475}
const CURL={
 "quill":[.94,.97,.72,.69,1.05],"pointer":[.96,.97,.82,.81,1.05],
 "rim":[.71,.78,.77,.71,.83],"scroll":[.76,.85,.85,.81,.94],
 "pinch":[.91,.87,.61,.58,1.05],"string":[.91,1.,.88,.55,.72],
 "support":[.37,.43,.48,.54,.73],"drum":[.14,.11,.14,.18,.36],
 "pluck":[.55,.38,.54,.61,.76],"flute":[.74,.79,.78,.72,.95],
 "apple":[.65,.71,.72,.76,.87],"loaf":[.53,.61,.62,.65,.78],"snack":[.72,.8,.82,.86,.93],
 "chalice":[.98,1.,1.,.98,1.],"mug":[1.,1.,1.,.98,1.],"handle":[1.,1.,.96,.79,1.],"fruit":[.64,.66,.68,.71,.82],
 "book":[.95,.99,.97,.92,1.],"song":[.85,.94,.96,.93,1.04],
 "bow":[.88,.99,1.,.97,1.06],"shield":[.96,1.,1.,.96,1.06]}
const PALM={"support":Vector2(.94,.29),"drum":Vector2(1.34,.17),"pluck":Vector2(1.45,.37),
 "pinch":Vector2(1.13,.48),"string":Vector2(1.23,.51),"flute":Vector2(1.08,.44),
 "fruit":Vector2(.91,.34)}
static func pivot(w):
 if not w.has_meta("joint"):w.set_meta("joint",w.position)
 return w.get_meta("joint")

# Build only at dressing or first use. Both the grip centre and the radius
# are in the sculpt's rest space. Cancel the weapon socket scale exactly once.
static func mesh(sculpt,s,kind,arm,scale,opening=1.,world=1.):
 var p=sculpt.p
 var radius=RADII.get(kind,.046)*scale/arm
 # Flute geometry is authored in chest units, independent of weapon scale.
 var cylindrical=(not PALM.has(kind) or kind=="flute") and kind not in ["apple","loaf","snack","rim"]
 if kind=="flute":radius=.0225/arm
 if TOOL_RADII.has(kind):radius=TOOL_RADII[kind]*scale/(arm*world)
 var r=clampf(radius/p.palm,.115,.41)
 var pad=PALM.get(kind,Vector2(.82 if p.race!="dwarf" else .74,.215+r))
 var center=Vector3(0,-pad.x,pad.y)*p.palm
 var curl=CURL.get(kind,[.98,1.,1.,.99,1.]).duplicate()
 for i in 5:
  if not PALM.has(kind):curl[i]*=clampf(1.+(.226-r)*.74,.81,1.085)
  curl[i]*=opening
 var hand=sculpt.hand(s,curl)
 var data=hand.surface_get_arrays(0)
 var pts=data[Mesh.ARRAY_VERTEX]
 var normals=data[Mesh.ARRAY_NORMAL]
 var frame=Basis(Vector3.UP,-s*PI*.5)*Basis(Vector3.BACK,s*PI*.5)
 var thumb=sculpt.finger_starts[4]
 var end=sculpt.finger_starts[5]
 var oppose=Vector2(.86,.51).normalized()
 # The bow is already at the palm while the fingers are closing on the
 # back. Respect its bore at each cached stage, including the open palm.
 var seated=cylindrical and (opening>.95 or kind=="bow")
 for j in pts.size():
  var v=pts[j]-center
  if seated:
   # The grip is a cylinder along the row of knuckles. Only displace
   # inward pad vertices, keeping the wrist and the outer silhouette.
   var d=Vector2(v.y,v.z)
   if j>=thumb and j<end:
    # Keep the whole thumb pad on the heel side of the shaft. Radial
    # projection alone can send adjacent vertices to opposite sides.
    var inset=radius-d.dot(oppose)
    if inset>0.:
     var tangent=absf(d.cross(oppose))
     d+=oppose*inset*(1.-smoothstep(.44,1.14,tangent/radius))
   if d.length_squared()<radius*radius and d.length_squared()>.00000001:
    d=d.normalized()*radius
   v.y=d.x
   v.z=d.y
  pts[j]=frame*v*(arm/scale)
  normals[j]=frame*normals[j]
 if seated:
  var tube=radius*arm/scale
  round_pads(pts,data[Mesh.ARRAY_INDEX],tube)
  if kind=="flute" or TOOL_RADII.has(kind):
   # Adjacent triangle corrections can push a pad back across the bore.
   for i in pts.size():
    var radial=Vector3(pts[i].x,0.,pts[i].z)
    var limit=tube
    if kind=="flute":
     var along=(FLUTE_LEFT if s<0. else FLUTE_RIGHT)+pts[i].y*scale
     for band in FLUTE_RINGS:
      var t=absf(along-band-.011)
      if t<.02:limit=maxf(limit,lerpf(.0295,.0225,smoothstep(.011,.02,t))/scale)
    if radial.length_squared()<limit*limit:
     pts[i]+=radial.normalized()*limit-radial
 # The upper and lower fingers wrap the arc, not its vertical tangent.
 # Project only penetrating pads, once per cached grip and skeleton.
 if kind in ["mug","chalice"] and opening>.95:
  var arc=MUG_ARC if kind=="mug" else CHALICE_LOOP*.455
  var tube=TOOL_RADII[kind]
  for i in pts.size():
   var q=pts[i]*world+Vector3.RIGHT*s*arc
   var radial=Vector3(q.x,q.y,0.).normalized()
   var gap=q-radial*arc
   if gap.length_squared()<tube*tube:
    pts[i]+=(gap.normalized()*tube-gap)/world
 var offset=frame*center*arm
 # Seat the whole palm against the supporting surface. Correct the socket
 # offset too, so no finger is shortened and the wrist stays at its joint.
 if kind in ["rim","support","apple","loaf","snack"]:
  var shift=-INF
  for v in pts:
   var pnt=v*world
   var boundary=.342-.32 if kind=="rim" else -.0355
   if PRODUCE.has(kind):
    var ext=PRODUCE[kind]
    var q=Vector2(pnt.y/ext.y,pnt.z/ext.z)
    boundary=ext.x*(sqrt(maxf(0.,1.-q.length_squared()))-1.)
   shift=maxf(shift,boundary-s*pnt.x)
  var correction=Vector3.RIGHT*s*shift/world
  for i in pts.size():pts[i]+=correction
  offset-=correction*scale
 data[Mesh.ARRAY_VERTEX]=pts
 data[Mesh.ARRAY_NORMAL]=normals
 var result=ArrayMesh.new()
 result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 result.set_meta("offset",offset)
 result.set_meta("grasp",kind)
 return result

static func release(a):
 if not a.has("contacts"):return
 for side in a.contacts:
  var w=a["wrist"+side]
  var rest=a.contacts[side]
  w.mesh=rest[0]
  w.position=pivot(w)
  w.quaternion=rest[1]
 a.erase("contacts")

static func pose(a,side,kind,amount=1.):
 var w=a["wrist"+side]
 if not a.has("contacts"):a.contacts={}
 if not a.contacts.has(side):a.contacts[side]=[w.mesh,w.quaternion]
 var base=a.contacts[side][0]
 var stage=clampi(roundi(amount*4.),0,4)
 if stage==4 and base.get_meta("grasp","")==kind:
  w.mesh=base
  return
 var key="pose_"+kind+str(stage)
 if not base.has_meta(key):
  var sculpt=Figure.new(a.design)
  var arm=-a["Elbow"+side].position.y/sculpt.elbow
  base.set_meta(key,mesh(sculpt,-1. if side=="L" else 1.,kind,arm,w.scale.x,stage*.25,w.global_basis.x.length()))
 w.mesh=base.get_meta(key)

static func seat(w):
 w.position=pivot(w)+w.quaternion*w.mesh.get_meta("offset",Vector3.ZERO)

# Transfer excess swing upstream in the forearm frame, retaining the
# weapon's authored orientation for small corrections. No accumulated pose.
static func constrain(a,side):
 var w=a["wrist"+side]
 if not w.mesh.has_meta("offset"):return
 var arm=a["Sleeve"+side]
 var fore=a["Elbow"+side]
 var forward=w.quaternion*Vector3.BACK
 var angle=forward.angle_to(Vector3.DOWN)
 a.grasp_ready=true
 var span=a.design.palm/a.design.arm
 var tool=w.mesh.get_meta("grasp")
 var limit=clampf(.62-.08*(span-1.),.45,.64)
 if tool in ["shield","bow","book"]:limit*=.83
 if angle>limit*.65:
  var axis=Vector3.DOWN.cross(forward).normalized()
  if axis==Vector3.ZERO:axis=Vector3.RIGHT
  var soft=limit*.35
  var excess=angle-limit*.65-soft*tanh((angle-limit*.65)/soft)
  var share=minf(excess,.82)
  var q=fore.quaternion
  fore.set_meta("unturned",q)
  arm.quaternion=arm.quaternion*Quaternion(q*axis,share*.39)
  fore.quaternion=q*Quaternion(axis,share*.61)
  w.quaternion=Quaternion(axis,-excess)*w.quaternion
 seat(w)

# Solve the contact point in chest space. The second pass uses the actual
# forearm direction from the first pass, without feeding back item motion.
static func contact(a,side,target,axis,kind,weight,solver,hint=Vector3.ZERO,pole=Vector3.ZERO):
 if weight<=.0001:return
 if not a.get("anatomy",false):
  solver.call(a,side,target,weight)
  return
 var arm=a["Sleeve"+side]
 var fore=a["Elbow"+side]
 var w=a["wrist"+side]
 var start=arm.quaternion
 var bend=fore.quaternion
 var initial=w.quaternion
 # During a pickup, interpolate in the grip frame even before fingers close.
 if weight<1. and not w.mesh.has_meta("offset") and kind in ["loaf","apple","snack","handle","mug"]:
  preload("res://anatomy/carpus.gd").enter_grip(a,side)
  var aligned=w.quaternion
  w.quaternion=initial
  initial=aligned
 var direction=target-arm.position
 var y=axis.normalized()
 var offset=Vector3.ZERO
 pose(a,side,kind,weight)
 var frame=Basis.IDENTITY
 # An explicit palm direction is independent of the solved forearm.
 var fixed=hint.length_squared()>.001
 for k in (1 if fixed else 2):
  var z=(hint if fixed else direction).slide(y)
  if z.length_squared()<.00001:z=Vector3.BACK.slide(y)
  if z.length_squared()<.00001:z=Vector3.DOWN.slide(y)
  z=z.normalized()
  frame=Basis(y.cross(z),y,z)
  offset=frame*w.mesh.get_meta("offset")*arm.scale.y
  arm.quaternion=start
  fore.rotation=Vector3.ZERO
  w.position=pivot(w)
  if pole==Vector3.ZERO:solver.call(a,side,target-offset,1.)
  else:solver.call(a,side,target-offset,1.,pole)
  direction=arm.basis*fore.basis*Vector3.DOWN
 var basis=arm.basis*fore.basis
 var turn=(basis.inverse()*frame).orthonormalized().get_rotation_quaternion()
 arm.quaternion=start.slerp(arm.quaternion,weight)
 fore.quaternion=bend.slerp(fore.quaternion,weight)
 w.quaternion=initial.slerp(turn,weight)
 seat(w)

static func reset(a):
 Bow.clear(a)
 release(a)
 if not a.has("grasp_ready"):return
 for side in ["L","R"]:
  var w=a["wrist"+side]
  w.position=pivot(w)
  var fore=a["Elbow"+side]
  if fore.has_meta("unturned"):
   fore.quaternion=fore.get_meta("unturned")
   fore.remove_meta("unturned")
 a.erase("grasp_ready")

# Project the secondary grip into the reachable sphere by rotating the
# leading shoulder, preserving wrist angle, shaft length and elbow bend.
static func shared(a,point,amount):
 var arm=a.SleeveL
 var item=arm.transform*a.ElbowL.transform*a.wristL.transform
 var ray=item*point-arm.position
 var across=a.SleeveR.position-arm.position
 var reach=(a.ElbowR.position.length()+pivot(a.wristR).length())*a.SleeveR.scale.y
 var radius=ray.length()
 if radius<.001 or across.length()<.001:return item
 var cosine=(radius*radius+across.length_squared()-reach*reach)/(2.*radius*across.length())
 var error=ray.angle_to(across)-acos(clampf(cosine,-1.,1.))
 var axis=ray.cross(across)
 if error>0. and axis.length_squared()>.000001:
  arm.quaternion=Quaternion(axis.normalized(),error*amount)*arm.quaternion
  item=arm.transform*a.ElbowL.transform*a.wristL.transform
 return item

# Run only while building a closed pose. A chord between two contact
# vertices can cut through a cylindrical grip even with both ends outside.
static func round_pads(points,indices,r):
 var r2=r*r*.94
 for k in range(0,indices.size(),3):
  var i=indices[k]
  var j=indices[k+1]
  var l=indices[k+2]
  var v=(points[i]+points[j]+points[l])/3.
  v.y=0.
  var d=v.length_squared()
  if d>=r2 or d<.00000001:continue
  var move=v*minf(1.,r/sqrt(d)-1.)
  points[i]+=move
  points[j]+=move
  points[l]+=move
