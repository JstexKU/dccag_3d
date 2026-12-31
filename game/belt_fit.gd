extends RefCounted

# Cache local bounds when stowing. No mesh reads in the walk cycle.
static func mount(a,side,item,carrier,on_hip):
 if not a.has("belt_load"):a.belt_load={}
 for hand in ([side] if on_hip else ["L","R"]):
  if not a.belt_load.has(hand):
   var cuff=a["cuff"+hand]
   var sleeve=cuff.transform*cuff.get_aabb() if cuff.visible else a["Elbow"+hand].get_aabb()
   a.belt_load[hand]={"gear":[],"hand":a["wrist"+hand].get_aabb(),"sleeve":sleeve}
  var boxes=a.belt_load[hand].gear
  if on_hip:
   boxes.append((item.transform*item.get_aabb()).merge(item.transform*carrier.get_aabb()))
   continue
  # Split long diagonal items along the shaft. A single rotated box would
  # force both arms wide even where the shaft passes behind the spine.
  var sign_x=-1. if hand=="L" else 1.
  var pivot=a["Sleeve"+hand].position
  for node in [item,carrier]:
   var b=node.get_aabb()
   var count=clampi(ceili(b.size.y/.19),1,12)
   b.size.y/=count
   for i in count:
    var piece=item.transform*b
    b.position.y+=b.size.y
    if piece.position.y>pivot.y-.14:continue
    var edge=piece.end.x if hand=="R" else -piece.position.x
    if edge>sign_x*pivot.x-.16:boxes.append(piece)

# Rotate in the torso XY plane. The same Z interval is valid before and
# after the correction. Ease in before the hand reaches the belt.
static func clearance(gear,box,pivot,s):
 var gap=maxf(gear.position.z-box.end.z,box.position.z-gear.end.z)
 if gap>=.14 or gear.end.y<box.position.y-.04:return 0.
 var edge=gear.end.x if s>0. else -gear.position.x
 var inside=box.position.x if s>0. else -box.end.x
 if inside>=edge+.009:return 0.
 var x=inside-s*pivot.x
 var y=maxf(.18,pivot.y-box.end.y)
 var radius=sqrt(x*x+y*y)
 var angle=asin(clampf((edge+.009-s*pivot.x)/radius,-1.,1.))-atan2(x,y)
 # When the sleeve extends above the belt, the outer top corner of
 # the load clears its inner face before the entire sleeve moves past.
 var dx=edge+.009-s*pivot.x
 var dy=pivot.y-gear.end.y
 if dy>0.:
  var corner=atan2(dx,dy)-asin(clampf(x/sqrt(dx*dx+dy*dy),-1.,1.))
  angle=minf(angle,corner)
 return clampf(angle,0.,.54)*(1.-smoothstep(.0,.14,gap))

static func clear_path(a):
 for side in a.belt_load:
  var load=a.belt_load[side]
  var s=-1. if side=="L" else 1.
  var arm=a["Sleeve"+side]
  var fore=arm.transform*a["Elbow"+side].transform
  var hand=fore*a["wrist"+side].transform*load.hand
  var sleeve=fore*load.sleeve
  var angle=0.
  for gear in load.gear:
   angle=maxf(angle,clearance(gear,hand,arm.position,s))
   angle=maxf(angle,clearance(gear,sleeve,arm.position,s))
  if angle>0.:
   arm.quaternion=Quaternion(Vector3.BACK,s*angle)*arm.quaternion
