extends RefCounted

# Split once in weapon space, preserving edges that span several bands
# (staff shafts, bowstrings and long blades often have no middle vertices).
static func sections(mesh):
 if mesh.has_meta("carry_sections"):return mesh.get_meta("carry_sections")
 var bounds=mesh.get_aabb()
 if bounds.size.y<=.115:return [bounds]
 var bands=slice_edges(bounds,mesh.get_faces())
 mesh.set_meta("carry_sections",bands)
 return bands

static func slice_edges(bounds,points):
 var count=clampi(ceili(bounds.size.y/.115),1,16)
 if count==1:return [bounds]
 var step=bounds.size.y/count
 var bands=[]
 bands.resize(count)
 for i in range(0,points.size(),3):
  for j in 3:
   var p=points[i+j]
   var q=points[i+(j+1)%3]
   if p.y>q.y:
    var temp=p
    p=q
    q=temp
   var first=clampi(floori((p.y-bounds.position.y)/step),0,count-1)
   var last=clampi(floori((q.y-bounds.position.y)/step),first,count-1)
   var start=p
   for k in range(first,last+1):
    var end=q if k==last else p.lerp(q,(bounds.position.y+step*(k+1)-p.y)/(q.y-p.y))
    var box=bands[k] if bands[k]!=null else AABB(start,Vector3.ZERO)
    bands[k]=box.expand(start).expand(end)
    start=end
 while bands.has(null):bands.erase(null)
 return bands

# The cover lies diagonally across the hip. Separate the spine of the book
# from its raised centrepiece along the direction of the arm swing. A box
# enclosing both pushes the elbow out even in front of the book.
static func book_sections(item):
 var rotation=item.basis.orthonormalized()
 var key="book_left" if rotation.z.x<0. else "book_right"
 if item.mesh.has_meta(key):return item.mesh.get_meta(key)
 var swap=Basis(Vector3.RIGHT,Vector3.BACK,Vector3.UP)
 var frame=Transform3D(swap*rotation,Vector3.ZERO)
 var bands=slice_edges(frame*item.get_aabb(),frame*item.mesh.get_faces())
 for i in bands.size():bands[i]=Transform3D(swap,Vector3.ZERO)*bands[i]
 item.mesh.set_meta(key,bands)
 return bands

# Cache local bounds when stowing. No mesh reads in the walk cycle.
static func mount(a,side,item,carrier,on_hip):
 if not a.has("belt_load"):a.belt_load={}
 for hand in ([side] if on_hip else ["L","R"]):
  if not a.belt_load.has(hand):
   var cuff=a["cuff"+hand]
   var sleeve=cuff.transform*cuff.get_aabb() if cuff.visible else a["Elbow"+hand].get_aabb()
   # A bent forearm sweeps a diagonal. Track the cuff ends separately
   # so its wrist end cannot force the elbow past a high guard.
   sleeve.size.y*=.5
   var upper=AABB(sleeve.position+Vector3.UP*sleeve.size.y,sleeve.size)
   a.belt_load[hand]={"gear":[],"hand":a["wrist"+hand].get_aabb(),"lower":sleeve,"upper":upper}
  var boxes=a.belt_load[hand].gear
  if on_hip:
   # Keep one continuous envelope for the blade and its suspension.
   # Rotate the sections first so the crossguard cannot artificially
   # extend the pommel upwards into the elbow.
   var envelope=item.transform*carrier.get_aabb()
   for band in sections(item.mesh):
    envelope=envelope.merge(item.transform*band)
   # Model the rounded end of the bracer when it sweeps past a long hilt.
   if a.weapon in ["blade","thrust"] and a["cuff"+hand].visible:
    var load=a.belt_load[hand]
    var cuff=load.lower.merge(load.upper)
    load.sword=envelope
    load.radius=maxf(cuff.size.x,cuff.size.z)*.5
    # A short bell-shaped cuff pivots about its middle. On a longer
    # bracer track the elbow end, allowing for the rounded lip.
    var offset=maxf(0.,minf(cuff.size.y-2.*load.radius,(cuff.size.y-load.radius)*.5))
    load.axis=cuff.get_center()+Vector3.UP*offset
   else:boxes.append(envelope)
   continue
  var sign_x=-1. if hand=="L" else 1.
  var pivot=a["Sleeve"+hand].position
  for node in [item,carrier]:
   var book=node==item and item==a.main and a.weapon=="book" and a.tail.visible and a.has("belt_ring")
   var frame=Transform3D(Basis.from_scale(item.scale),item.position) if book else item.transform
   for band in (book_sections(item) if book else sections(node.mesh)):
    var piece=frame*band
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
  var lower=fore*load.lower
  var upper=fore*load.upper
  var angle=0.
  if load.has("sword"):
   var gear=load.sword
   var center=fore*load.axis
   var radius=fore.basis.x.length()*load.radius
   var edge=gear.end.x if s>0. else -gear.position.x
   var v=Vector2(s*(center.x-arm.position.x),arm.position.y-center.y)
   var goal=asin(clampf((edge+.01+radius-s*arm.position.x)/maxf(v.length(),.18),-1.,1.))
   var gap=maxf(gear.position.z-upper.end.z,upper.position.z-gear.end.z)
   var avoid=clampf(goal-atan2(v.x,v.y),0.,.54)*(1.-smoothstep(radius,.14+radius,gap))
   # A round section can release the elbow sooner. Keep the original
   # wrist clearance and never increase the correction for this blade.
   var sleeve=maxf(clearance(gear,lower,arm.position,s),clearance(gear,upper,arm.position,s))
   angle=maxf(minf(avoid,sleeve),clearance(gear,hand,arm.position,s))
  for gear in load.gear:
   angle=maxf(angle,clearance(gear,hand,arm.position,s))
   angle=maxf(angle,clearance(gear,lower,arm.position,s))
   angle=maxf(angle,clearance(gear,upper,arm.position,s))
  if angle>0.:
   arm.quaternion=Quaternion(Vector3.BACK,s*angle)*arm.quaternion
