extends RefCounted

# Local joint centres in the open Studio hand, before fitting. Only the
# bind pose depends on body measurements. Grip drives rotations exclusively.
const Cage=preload("res://anatomy/human_hand_data.gd")
const NAMES=["Index","Middle","Ring","Little","Thumb"]
const CENTRES=[
 [Vector3(.34,-1.10,-.04),Vector3(.394,-1.41,-.018),Vector3(.425,-1.66,.018)],
 [Vector3(.09,-1.10,-.09),Vector3(.11,-1.45,-.067),Vector3(.124,-1.76,-.028)],
 [Vector3(-.15,-1.09,-.09),Vector3(-.164,-1.40,-.064),Vector3(-.18,-1.66,-.034)],
 [Vector3(-.364,-1.01,-.06),Vector3(-.391,-1.25,-.038),Vector3(-.42,-1.46,-.012)],
 [Vector3(.36,-.31,.08),Vector3(.568,-.622,.231),Vector3(.719,-.842,.314)]]
var centers=[Vector3.ZERO]
var turns=[Quaternion.IDENTITY]
var bones=PackedInt32Array()
var weights=PackedFloat32Array()

static func fit(p,s):
 if p.race=="dwarf":
  return Vector3(s*(.971 if p.female else 1.),.859 if p.female else .838,(.952 if p.female else 1.)*lerpf(1.,p.mass,.21))*p.palm
 return Vector3(s*(.959 if p.female else .988),1.032 if p.female else .996,(.94 if p.female else 1.)*lerpf(1.,p.mass,.322))*p.palm

# Fit the rest mesh and joint centres together. Leave the wrist unchanged
# and add more length past the metacarpals than at the base of the palm.
static func rest_point(v,p):
 if p.elf:
  var t=maxf(0.,-v.y)
  v.y-=.056*t+.074*maxf(0.,t-1.)
 elif p.race=="demonkin":
  var t=maxf(0.,-v.y)
  v.y-=.036*t+.066*maxf(0.,t-1.)
 return v

# Six lineages share the same rest cage. Its weights depend only on the
# cage coordinates, even when the joint centres and claws differ.
static var cage_bones=PackedInt32Array()
static var cage_weights=PackedFloat32Array()
var knuckles=[]

func _init(p,s,paths=[]):
 knuckles=paths
 # Compact fingers wrap around the same shaft axis with a shallower bend
 # at the middle joint and greater opposition at the thumb base.
 var dwarf=p.race=="dwarf"
 var thumb_flex=.635 if dwarf else (.82 if p.race in ["demonkin","beastman","dragonkin"] else .44)
 var base=.62 if dwarf else .73
 for k in 5:
  if knuckles.is_empty():
   for v in CENTRES[k]:centers.append(rest_point(v,p)*fit(p,s))
  else:
   for j in 3:centers.append(knuckles[k][1][j])
  if k<4:
   turns.append(Quaternion(Vector3.LEFT,base+.046*k)*Quaternion(Vector3.BACK,s*(k-1.5)*.043))
   turns.append(Quaternion(Vector3.LEFT,1.08 if dwarf else 1.12))
   turns.append(Quaternion(Vector3.LEFT,.72 if dwarf else .73))
  else:
   turns.append(Quaternion(Vector3.UP,-s*.52)*Quaternion(Vector3.LEFT,thumb_flex))
   turns.append(Quaternion(Vector3.RIGHT,.62)*Quaternion(Vector3.UP,-s*.82))
   turns.append(Quaternion(Vector3.UP,-s*.71))
 if not knuckles.is_empty():return
 if not cage_bones.is_empty():
  bones=cage_bones
  weights=cage_weights
  return
 var digit=-1
 for i in Cage.STARTS[5]:
  if i==Cage.STARTS[digit+1]:digit+=1
  var a=0
  var b=0
  var w=0.
  var v=Vector3(Cage.OPEN[3*i],Cage.OPEN[3*i+1],Cage.OPEN[3*i+2])*.0001
  if digit>=0:
   for j in 3:
    var offset=v-CENTRES[digit][j]
    var t=-offset.y
    var radius=[.196,.128,.108][j]
    if digit==4:
     t=offset.dot(Vector3(.56,-.74,.37))
     radius=[.36,.18,.12][j]
    if t< -radius:break
    b=1+3*digit+j
    a=b-1 if j else 0
    w=smoothstep(-radius,radius,t)
  var influence=1.
  if digit==4:
   influence=smoothstep(.35,.8,v.x+.57*v.z)
  # glTF importers may overwrite repeated joint indices. Merge palm weights.
  if a==0:
   w*=influence
   influence=1.
  bones.append_array(PackedInt32Array([a,b,0,0]))
  weights.append_array(PackedFloat32Array([(1.-w)*influence,w*influence,1.-influence,0.]))

 cage_bones=bones
 cage_weights=weights

# The mineral hand is swept from five actual polylines. Blend on either
# side of each knuckle, keeping the facets and nail on their own digit.
func mineral_weights(points,inverse):
 var digit=-1
 for i in points.size():
  if digit<4 and i==knuckles[digit+1][0]:digit+=1
  var previous=0
  var current=0
  var blend=0.
  if digit>=0:
   var point=inverse*points[i]
   var path=knuckles[digit][1]
   for j in 3:
    var axis=path[j+1]-path[j]
    var t=(point-path[j]).dot(axis)/axis.length_squared()
    if t<-.32:break
    previous=current
    current=1+3*digit+j
    blend=smoothstep(-.32,.32,t)
  bones.append_array(PackedInt32Array([previous,current,0,0]))
  weights.append_array(PackedFloat32Array([1.-blend,blend,0.,0.]))

func parent(i):
 return i-1 if (i-1)%3 else 0

func transforms(amounts):
 var pose=[Transform3D.IDENTITY]
 for i in range(1,16):
  var q=Quaternion.IDENTITY.slerp(turns[i],amounts[(i-1)/3])
  var joint=Transform3D(Basis(q),centers[i]-q*centers[i])
  pose.append(pose[parent(i)]*joint)
 return pose

func deform(points,amounts):
 var pose=transforms(amounts)
 for i in points.size():
  var v=points[i]
  var a=pose[bones[4*i]]*v
  var b=pose[bones[4*i+1]]*v
  points[i]=a*weights[4*i]+b*weights[4*i+1]+v*weights[4*i+2]

func attach(wrist,anim):
 var side=String(wrist.name).right(1)
 var mesh=wrist.mesh
 var arrays=mesh.surface_get_arrays(0)
 arrays[Mesh.ARRAY_BONES]=bones
 arrays[Mesh.ARRAY_WEIGHTS]=weights
 var rig=Skeleton3D.new()
 rig.name="Digits"+side
 var anchor=Node3D.new()
 anchor.transform=wrist.transform
 var elbow=wrist.get_parent()
 elbow.remove_child(wrist)
 anchor.name=wrist.name
 elbow.add_child(anchor)
 anchor.add_child(rig)
 for i in 16:
  var label="Palm"+side if i==0 else NAMES[(i-1)/3]+str((i-1)%3+1)+side
  rig.add_bone(label)
  if i==0:continue
  rig.set_bone_parent(i,parent(i))
  rig.set_bone_rest(i,Transform3D(Basis.IDENTITY,centers[i]-centers[parent(i)]))
  var track=anim.add_track(Animation.TYPE_ROTATION_3D)
  anim.track_set_path(track,NodePath("Spine/Sleeve"+side+"/Elbow"+side+"/Wrist"+side+"/Digits"+side+":"+label))
  # Explicit arc samples keep DCC importers using component interpolation
  # in sync with the runtime quaternion curve.
  for step in 9:
   var amount=step/8.
   anim.rotation_track_insert_key(track,amount,Quaternion.IDENTITY.slerp(turns[i],amount))
 rig.reset_bone_poses()
 var hand=wrist
 hand.transform=Transform3D.IDENTITY
 hand.name="Hand"+side
 rig.add_child(hand)
 hand.mesh=ArrayMesh.new()
 hand.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 hand.mesh.surface_set_material(0,mesh.surface_get_material(0))
 hand.skin=rig.create_skin_from_rest_transforms()
 hand.skeleton=NodePath("..")

# Runtime hands keep Wrist as the original item socket. Express the
# existing joint centres and rotation axes in the fitted mesh frame.
const RELAXED=[.138,.19,.228,.287,.16]
var fitted_turns=[Quaternion.IDENTITY]
var digits:Skeleton3D
var last_flow=-1.
var last_phase=0.

func bind_free_hand(wrist,align):
 var mesh=wrist.mesh
 var arrays=mesh.surface_get_arrays(0)
 if not knuckles.is_empty():mineral_weights(arrays[Mesh.ARRAY_VERTEX],align.affine_inverse())
 assert(bones.size()==4*arrays[Mesh.ARRAY_VERTEX].size())
 arrays[Mesh.ARRAY_BONES]=bones
 arrays[Mesh.ARRAY_WEIGHTS]=weights
 digits=Skeleton3D.new()
 digits.name="FreeDigits"
 wrist.add_child(digits)
 digits.add_bone("Palm")
 var frame=align.basis.get_rotation_quaternion()
 for i in range(1,16):
  digits.add_bone(NAMES[(i-1)/3]+str((i-1)%3+1))
  digits.set_bone_parent(i,parent(i))
  var origin=align*centers[i]
  if parent(i)!=0:origin-=align*centers[parent(i)]
  digits.set_bone_rest(i,Transform3D(Basis.IDENTITY,origin))
  fitted_turns.append(frame*turns[i]*frame.inverse())
 digits.reset_bone_poses()
 var fitted=ArrayMesh.new()
 fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 fitted.surface_set_material(0,mesh.surface_get_material(0))
 wrist.mesh=fitted
 wrist.skin=digits.create_skin_from_rest_transforms()
 wrist.skeleton=NodePath("FreeDigits")
 relax(0.,0.)

func relax(flow,phase):
 # A paused scene or a stationary pedestrian needs no new bone uploads.
 if flow==last_flow and (flow==0. or phase==last_phase):return
 last_flow=flow
 last_phase=phase
 for digit in 5:
  var amount=RELAXED[digit]+flow*.047*sin(phase-.85-.12*digit)
  for j in 3:
   var i=1+3*digit+j
   digits.set_bone_pose_rotation(i,Quaternion.IDENTITY.slerp(fitted_turns[i],amount))

func release(wrist):
 wrist.skeleton=NodePath("")
 wrist.skin=null
 digits.free()
