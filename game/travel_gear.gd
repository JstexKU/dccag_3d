extends RefCounted
const Grasp=preload("res://grasp.gd")

const Surface=preload("res://gear_surface.gd")
const BeltFit=preload("res://belt_fit.gd")
const BowCase=preload("res://bow_case.gd")
const Relief=preload("res://relief.gd")
const Anatomy=preload("res://anatomy/outfit.gd")
const Motion=preload("res://hero_motion.gd")
const BladeFit=preload("res://blade_fit.gd")
const BLADES=BladeFit.TYPES
const DRAW_TIME=.36
var leather={}

# Use the same belt arc for the suspension straps and their keeper.
func hip_angle(kind):
 if kind in BLADES:return PI*.5+.28
 return PI-(.61 if kind=="claw" else .94)

# Measure the back of the pelvis in Spine space once per mesh. The upturned
# tip can be higher than the shield, but is well behind the back straps.
func tail_seat(a):
 var mesh=a.tail.mesh
 if not mesh.has_meta("carry_seat"):
  var vertices=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
  var seat=AABB(vertices[0],Vector3.ZERO)
  var limit=mesh.get_aabb().end.z-.26
  for p in vertices:
   if p.z>=limit:seat=seat.expand(p)
  mesh.set_meta("carry_seat",seat)
 return a.tail.transform*mesh.get_meta("carry_seat")

func book_angle(a,s):
 return PI-s*(1.12 if a.tail.visible else .32)

# Reuse the equipped mesh and its heraldry. Socket scale already compensates
# for the wielder's height, including the shorter dwarf skeleton.
func mount(a,side,item,kind):
 var s=-1. if side=="L" else 1.
 var width=absf(a["Sleeve"+side].position.x)
 var scale=a["Sleeve"+side].scale.x*a["wrist"+side].scale.x
 var back=-.233 if a.cape.visible else -.176
 if a.has("back_anchor"):back=a.back_anchor-(.032 if a.cape.visible else .0)
 var end=item.get_aabb().end.y*scale
 if a.has("belt_anchor"):width=maxf(width,a.belt_anchor.x)
 var pos=Vector3(s*(width+.055),.127,-.02)
 if a.has("belt_ring") and kind in BLADES:
  var loop=Surface.sample(a.belt_ring,s*hip_angle(kind))
  pos=loop+Vector3(s*(.012+item.get_aabb().size.z*scale*.32),-.048,-.022)
 var basis=Basis.IDENTITY
 match kind:
  "blade","thrust","knives","dagger":
   # Guard lies along the belt, tip trails the leg at a shallow angle.
   var tilt=acos(clampf((a.Spine.position.y/a.Spine.scale.y-.067)/end,.48,.89))
   basis=Basis(Vector3.RIGHT,PI+tilt)*Basis(Vector3.UP,s*PI*.5)
  "claw","fist":
   # Keep the wide knuckle bar along the hip, blades trailing the step.
   # Seat the claw keeper level with the belt. The long prongs slope
   # rearwards, clearing the upper thigh as it swings behind the pelvis.
   basis=Basis(Vector3.RIGHT,1.77)
   if kind=="claw":basis=Basis(Vector3.BACK,s*.065)*Basis(Vector3.RIGHT,2.1)
   if a.has("belt_ring"):
    var hook=Surface.sample(a.belt_ring,s*hip_angle(kind))
    pos=hook+Vector3(s*.039,0. if kind=="claw" else -.04,-.033)
  "book":
   basis=Basis(Vector3.UP,s*PI*.5)
   pos.y=.024
   if a.has("belt_ring"):
    # Let the binding hang vertically with the cover facing out.
    basis=Basis(Vector3.UP,PI)
    var loop=Surface.sample(a.belt_ring,book_angle(a,s))
    pos=Vector3(loop.x,loop.y-.127,loop.z+item.get_aabb().position.z*scale-.015)
    if a.tail.visible:
     # Hang the binding tangentially on the rear quarter of the belt.
     # Let the bottom of the cover follow the flare of the robe.
     basis=Basis(Vector3.UP,PI-s*.89)*Basis(Vector3.RIGHT,-.21)
     var bounds=item.get_aabb()
     pos=loop+basis.z*(.013-bounds.position.z*scale)-basis.y*.127
     var seat=tail_seat(a)
     var cover=Transform3D(basis,Vector3.ZERO)*bounds
     var inner=-cover.position.x if s>0. else cover.end.x
     var edge=seat.end.x if s>0. else -seat.position.x
     pos.x=s*maxf(s*pos.x,edge+.009+inner*scale)
  "shield":
   pos=Vector3(0,.307,back+item.get_aabb().position.z*scale if a.has("back_anchor") else back+.078)
   basis=Basis(Vector3.UP,PI)
   if a.tail.visible:
    if a.cape.visible and a.has("back_anchor"):
     # Tilt about the upper strap so the lower edge rests on the mantle.
     basis=Basis(Vector3.RIGHT,.16)*basis
     pos.z-=.088*scale*basis.y.z
    var lower=(Transform3D(basis,Vector3.ZERO)*item.get_aabb()).position.y
    pos.y=maxf(pos.y,tail_seat(a).end.y+.009-lower*scale)
  "bow":
   # Left shoulder to right hip in rear view. Keep the string outside
   # the outline of the case and the upper nock clear of the head.
   var short_cape=a.cape.visible and a.tail.visible
   var slope=.39 if short_cape else (.14 if a.cape.visible else .045)
   basis=Basis(Vector3.RIGHT,slope)*Basis(Vector3.BACK,-.54)*Basis(Vector3.UP,PI*.5)
   var depth=a.get("back_anchor",back)-(.15 if short_cape else (.041 if a.cape.visible else .018))
   pos=Vector3(.075*scale,.27,depth-.105*scale)
  "song","spell","axe","hammer","mace":
   var tilt=.48
   basis=Basis(Vector3.BACK,tilt)*Basis(Vector3.UP,PI)
   var midpoint=item.get_aabb().get_center().y*scale
   var depth=back+.019 if kind=="spell" else back-.045
   if a.has("back_anchor"):
    depth=back+minf(-.055,item.get_aabb().position.z)*scale
   if kind=="spell" and a.cape.visible and a.has("skirt") and a.skirt.visible and a.skirt.mesh.has_meta("articulated_hem"):
    # Follow the slope of the mantle instead of suspending an upright
    # staff at the depth of its most distant fold.
    var mantle=a.cape.transform*a.cape.get_aabb()
    var pitch=clampf((a.back_anchor-mantle.position.z)/mantle.size.y,.04,.22)
    basis=Basis(Vector3.RIGHT,pitch)*basis
    depth=minf(depth,mantle.position.z+(.273-mantle.position.y)*tan(pitch)-.047*scale)
   pos=Vector3(0,.273,depth)-basis.y*midpoint
   if a.shield:
    pos.x-=.206
    pos.z-=.043
 return Transform3D(basis.scaled(Vector3.ONE*scale),pos)

func holder(item,kind):
 var length=item.get_aabb().end.y
 var key=[kind,item.mesh if kind in BLADES else length]
 if kind=="bow" and not leather.has(key):leather[key]=BowCase.shell()
 if not leather.has(key):
  var m=Relief.new()
  if kind in BLADES:
   BladeFit.sheath(m,item.mesh)
  elif kind=="spell" or kind=="shield":
   var center=item.get_aabb().get_center().y if kind=="spell" else 0.
   var width=.051 if kind=="spell" else .042
   for y in [center-.088,center+.088]:
    for j in 8:
     var u=j*TAU/8.
     var v=(j+1)*TAU/8.
     m.bar(Vector3(width*cos(u),y,width*sin(u)),Vector3(width*cos(v),y,width*sin(v)),.011,0)
  elif kind in ["claw","fist","book"]:
   # Wrap the binding or knuckle bar with a narrow leather keeper.
   var w=.11 if kind=="book" else .067
   var y=.116 if kind=="book" else .036
   m.panel([-w,y-.027,-w,y+.019,w,y+.019,w,y-.027],.018,.032,0,1)
  else:
   var y=item.get_aabb().get_center().y
   for h in [y-.1,y+.1]:
    m.bar(Vector3(-.065,h,.052),Vector3(.065,h,.052),.011,0)
    for x in [-.065,.065]:m.bar(Vector3(x,h,.052),Vector3(x,h,-.063),.011,0)
  leather[key]=m.finish()
 var node=MeshInstance3D.new()
 node.name="TravelMount"
 node.mesh=leather[key]
 node.set_surface_override_material(0,BowCase.paint() if kind=="bow" else Relief.paint(["583728","b18a52","927349",0]))
 item.add_child(node)
 return node

# The straps live on the carrier, not the weapon. For a sword this
# keeps the empty scabbard hanging from the belt during the draw.
func sling(a,item,kind,carrier,at,side):
 if not a.has("belt_ring"):return
 if kind=="bow":
  var straps=MeshInstance3D.new()
  straps.name="Suspension"
  straps.mesh=BowCase.suspension(a,at)
  straps.material_override=BowCase.paint()
  carrier.add_child(straps)
  return
 var m=Relief.new()
 var belt=a.belt_anchor
 var waist=kind in BLADES or kind in ["book","claw","fist"]
 var sign_x=-1. if side=="L" else 1.
 for s in [-1.,1.]:
  var source=Vector3(s*belt.x*.58,.39,a.back_anchor)
  if a.has("shoulder_loops"):source=a.shoulder_loops[int(s)]
  var target=Vector3(0,item.get_aabb().get_center().y+.1*s,.052)
  if kind in ["shield","spell"]:
   var center=item.get_aabb().get_center().y if kind=="spell" else 0.
   target=Vector3(0.,center+.088*s,-.042)
   if kind=="spell" and s<0.:source=Surface.sample(a.belt_ring,PI+.48)
  if waist:
   var angle=hip_angle(kind)
   source=Surface.sample(a.belt_ring,sign_x*(angle-s*.24))
   target=Vector3(0,.236 if s>0. else .346,.032) if kind in BLADES else Vector3(.06*s,.036,.012)
  if kind=="book":
   source=Surface.sample(a.belt_ring,book_angle(a,sign_x)-s*.34)
   target=Vector3(-s*.105,.126,.024)
  var start=at.affine_inverse()*source
  var mid=start.lerp(target,.56)
  var r=(.011 if waist else .017)/at.basis.x.length()
  m.horn(start,mid,target,r,r,0,.49,2,6)
  m.bar(mid.lerp(start,.11),mid.lerp(target,.11),r*1.12,1)
 var links=MeshInstance3D.new()
 links.name="Suspension"
 links.mesh=m.finish()
 links.set_surface_override_material(0,carrier.get_active_material(0))
 carrier.add_child(links)

# Short mantles have a dedicated material in Spine space. Project the
# item and its carrier onto the plane of the back straps once on stow.
func pin_mantle(a,at,item,carrier):
 if not a.tail.visible or not a.cape.visible or not a.has("back_anchor"):return
 var slope=at.basis.y.z/at.basis.y.y
 var plane=Transform3D(Basis(Vector3.RIGHT,Vector3(0,1,-slope),Vector3.BACK),Vector3.ZERO)
 var frame=plane*at
 var bounds=(frame*item.get_aabb()).merge(frame*carrier.get_aabb())
 var width=maxf(absf(bounds.position.x),absf(bounds.end.x))
 a.mantle_plane=Vector4(bounds.end.z+.006,slope,width,1.)
 tension(a,1.)

func tension(a,weight,release=false):
 if not a.has("mantle_plane"):return
 var plane=a.mantle_plane
 plane.w=weight
 a.cape.get_active_material(0).set_shader_parameter("carry_plane",plane)
 if release:a.erase("mantle_plane")

func stow(a):
 if a.has("stowed") or not a.main.visible:return
 Anatomy.release_hands(a)
 Grasp.reset(a)
 a.stowed=[]
 for side in ["L","R"]:
  var item=a.main if side=="L" else a.off
  if not item.visible:continue
  var wrist=a["wrist"+side]
  var kind="shield" if side=="R" and a.shield else a.weapon
  var at=mount(a,side,item,kind)
  var closed=wrist.mesh
  if a.anatomy:
   if not closed.has_meta("open_palm"):
    var sculpt=Anatomy.Figure.new(a.design)
    var sign_x=-1. if side=="L" else 1.
    var arm=-a["Elbow"+side].position.y/sculpt.elbow
    var rest=Basis.from_euler(a["grip"+side]).inverse()
    var align=Transform3D(rest*Basis(Vector3.UP,-sign_x*1.148)*arm,rest*Vector3(0,.002,-.025))
    Anatomy.surface(wrist,[[sculpt.hand(sign_x,false),align.scaled(Vector3.ONE/wrist.scale)]],wrist.get_active_material(0))
    closed.set_meta("open_palm",wrist.mesh)
   else:wrist.mesh=closed.get_meta("open_palm")
  item.reparent(a.Spine,false)
  item.transform=at
  var carrier=holder(item,kind)
  if kind=="shield" or (not a.shield and kind in ["song","spell","axe","hammer","mace","bow"]):
   pin_mantle(a,at,item,carrier)
  sling(a,item,kind,carrier,at,side)
  # Raised bow filigree is under the cover until the grip is released.
  var ornament=null
  if kind=="bow" and a.has("reliefs"):
   var relief=a.reliefs.main if item==a.main else a.reliefs.off
   if relief.visible:
    ornament=relief
    ornament.hide()
  BeltFit.mount(a,side,item,carrier,kind in BLADES or kind in ["claw","fist"])
  a.stowed.append([side,item,closed,carrier,ornament])

func finish_draw(a):
 if a.has("drawing"):
  tension(a,0.,true)
  for pair in a.drawing:
   a[pair[0]].transform=Transform3D.IDENTITY
   if pair.size()>4:pair[4].carrier.transform=pair[2]
  a.erase("drawing")
  a.erase("draw_at")
  a.erase("return_pose")

func restore(a,draw_at=-1.):
 Grasp.reset(a)
 finish_draw(a)
 if a.has("sheaths"):
  for sheath in a.sheaths:sheath.free()
  a.erase("sheaths")
 if not a.has("stowed"):return
 Anatomy.release_hands(a)
 if draw_at<0.:tension(a,0.,true)
 else:
  a.drawing=[]
  a.draw_at=draw_at
 for entry in a.stowed:
  var wrist=a["wrist"+entry[0]]
  var item=entry[1]
  if entry[4]!=null:entry[4].show()
  if draw_at>=0.:a.drawing.append(["main" if item==a.main else "off",entry[0],item.transform,arm_pose(a,entry[0])])
  if draw_at>=0. and (a.weapon in BLADES or a.weapon=="bow") and (item==a.main or not a.shield):
   var sheath=entry[3]
   sheath.reparent(a.Spine,false)
   sheath.transform=item.transform
   if a.weapon=="bow":
    if not leather.has("open_bow"):leather.open_bow=BowCase.shell(true)
    sheath.mesh=leather.open_bow
   else:
    a.drawing.back().append(BladeFit.extraction(a,entry[0],item,entry[2],sheath))
   if not a.has("sheaths"):a.sheaths=[]
   a.sheaths.append(sheath)
  else:entry[3].free()
  item.reparent(wrist,false)
  item.transform=Transform3D.IDENTITY
  wrist.mesh=entry[2]
 a.erase("belt_load")
 a.erase("stowed")

# Snapshot only on phase changes. All poses are relative to the chest.
func arm_pose(a,side):
 return [a["Sleeve"+side].quaternion,a["Elbow"+side].quaternion,a["wrist"+side].transform]

func departing(a):
 return {"L":arm_pose(a,"L"),"R":arm_pose(a,"R"),"signature":a.signature}

func put_away(a,now,pose):
 if not a.main.visible or not a.anatomy or pose.signature!=a.signature:return
 stow(a)
 restore(a,now)
 a.return_pose=pose

# Let actual strikes and hits interrupt the transition.
func draw(a,game):
 if not a.has("drawing"):return
 var returning=a.has("return_pose")
 var elapsed=clampf((game.t-a.draw_at)/DRAW_TIME,0.,1.)
 if elapsed>=1. or (not returning and not game.action.is_empty()):
  if returning:
   restore(a)
   stow(a)
  else:finish_draw(a)
  return
 var u=1.-elapsed if returning else elapsed
 # The shield or instrument clears the shoulders halfway through the
 # swing. Keep the plane for the reverse transition even at zero tension.
 tension(a,1.-smoothstep(.31,.62,u))
 for pair in a.drawing:
  var side=pair[1]
  var item=a[pair[0]]
  var wrist=a["wrist"+side]
  var arm=a["Sleeve"+side]
  var fore=a["Elbow"+side]
  var start=pair[2]
  var opening=arm_pose(a,side) if returning and u<.21 else pair[3]
  if returning:
   var ready=a.return_pose[side]
   arm.quaternion=ready[0]
   fore.quaternion=ready[1]
   wrist.transform=ready[2]
  var final_grip=arm.transform*fore.transform*wrist.transform
  var sliding=pair.size()>4
  var back=start.origin.z<-.09 and not sliding
  var sign_x=-1. if side=="L" else 1.
  var reach=smoothstep(0.,.21,u)
  var close=smoothstep(.19,.31,u)
  var lift=smoothstep(.31,.61,u)
  var p=smoothstep(.61 if sliding else .31,.96,u)
  var target=start.origin
  if sliding:
   var fit=pair[4]
   start=BladeFit.swing(start,fit,lift*(1.-smoothstep(.66,.93,u)))
   target=start.origin-start.basis.y*fit.slide*lift
  target=target.lerp(final_grip.origin,p)
  # Clear the shoulder before bringing a back-mounted item forward.
  var arc=sin(PI*p)
  target.x+=sign_x*(.37 if back else .20)*arc
  if back:
   target.y+=.16*arc
   # Keep the inner rim behind the shoulder until the shield clears it.
   if item==a.off and a.shield:target.z-=.20*arc*(1.-p)
  var pose=start.interpolate_with(final_grip,p)
  var kind=wrist.mesh.get_meta("grasp","shaft")
  if u<.21:
   arm.quaternion=opening[0]
   fore.quaternion=opening[1]
   wrist.transform=opening[2]
   preload("res://anatomy/carpus.gd").enter_grip(a,side)
  Grasp.contact(a,side,target,pose.basis.y,kind,reach*(1.-smoothstep(.76,1.,u)),Motion.reach_hand,pose.basis.z)
  if close<1. and a.anatomy:
   Grasp.pose(a,side,kind,close)
   Grasp.seat(wrist)
  var grip=arm.transform*fore.transform*wrist.transform
  item.transform=Transform3D.IDENTITY if close>=1. else grip.affine_inverse()*start.interpolate_with(grip,close)
