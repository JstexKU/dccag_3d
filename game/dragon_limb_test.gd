extends "res://draw_review.gd"

# Probe the outside of the finished garment along the local radius.
# Exclude the open ends and test only the shin surface, never the toes.
func exposed(limb,garment,low,high):
 var shell=TriangleMesh.new()
 shell.create_from_faces(garment.transform*garment.mesh.get_faces())
 var misses=0
 var count=0
 var worst=0.
 var point=Vector3.ZERO
 for v in limb.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
  if v.y<=low or v.y>=high:continue
  var ray=Vector3(v.x,0,v.z).normalized()
  if ray.length_squared()<.9:continue
  count+=1
  var hit=shell.intersect_segment(v+ray*.5,v-ray*.15)
  if hit.is_empty():
   # A ray exactly on a shared edge can miss both adjacent faces.
   var skew=ray.cross(Vector3.UP)*.00001
   hit=shell.intersect_segment(v+ray*.5+skew,v-ray*.15+skew)
  if hit.is_empty() or (hit.position-v).dot(ray)<-.0001:
   misses+=1
   var depth=.15 if hit.is_empty() else (hit.position-v).length()
   if depth>worst:
    worst=depth
    point=v
 assert(count>0)
 if misses:print("EXPOSED ",[garment.name,low,high]," ",misses," ",worst," ",point)
 return misses

# Keep the same figure and weapon while toggling slots so stale material
# overrides cannot be hidden by rebuilding the underlying skeleton.
func check_slots(a,sex,picks):
 var kit=scene.Wardrobe.sample("warrior",3,1,0)
 var mesh=null
 for slots in [[true,true],[false,true],[true,false],[false,false]]:
  var gear=kit.kit.duplicate()
  if not slots[0]:gear[2]=-1
  if not slots[1]:gear[3]=-1
  scene.dress(a,"dragonkin",sex,"warrior",kit.skin,gear,0,picks,kit.parts)
  if mesh==null:mesh=a.SleeveL.mesh
  assert(mesh==a.SleeveL.mesh)
  var hem=a.ElbowL.get_active_material(0).get_shader_parameter("sleeve_hem")
  assert((hem!=null and hem<0.)==slots[0])
  assert((a.SleeveL.material_override!=null)==slots[0])
  assert((a.ThighR.material_override!=null)==slots[1])
  assert(a.breechesR.visible==(slots[0] or slots[1]))

func run():
 setup()
 var a=scene.actors[0]
 var misses=0
 var n=0
 for sex in 2:
  var picks=scene.Anatomy.Design.sample(scene.Anatomy.Design.RACES.find("dragonkin"),sex)
  var cuts={"paladin":4,"ranger":2,"monk":2,"civil":1,"warrior":3,"mage":1,
   "rogue":1,"tank":2,"bard":1,"cleric":3,"warlock":2}
  for job in cuts:
   var cut=cuts[job]
   picks[7]=3 if job in ["warrior","mage","rogue","tank","bard","cleric","warlock"] else 0
   if job=="civil":scene.dress(a,"dragonkin",sex,job,"",[-1,-1,-1,-1],0,picks)
   else:
    var kit=scene.Wardrobe.sample(job,cut,1,0)
    scene.dress(a,"dragonkin",sex,job,kit.skin,kit.kit,0,picks,kit.parts)
   n+=1
   for side in ["L","R"]:
    var upper=a["Sleeve"+side]
    var elbow=a["Elbow"+side]
    var thigh=a["Thigh"+side]
    var knee=a["Knee"+side]
    if job!="monk":
     assert(upper.material_override.get_shader_parameter("fitted_limb"))
     assert(elbow.get_active_material(0).get_shader_parameter("sleeve_hem")<0.)
    assert(thigh.material_override==knee.get_active_material(0))
    assert(thigh.material_override.get_shader_parameter("fitted_limb"))
    if a.has("puff"+side) and a["puff"+side].visible:
     misses+=exposed(upper,a["puff"+side],elbow.position.y*.86,.0)
    if job!="civil":
     var shin=a["shin"+side]
     var box=shin.get_aabb()
     assert(absf(thigh.position.x)/thigh.scale.x>(-box.position.x if side=="R" else box.end.x))
     misses+=exposed(knee,shin,box.position.y+.025,box.end.y-.026)
     misses+=exposed(thigh,a["breeches"+side],knee.position.y*.96,knee.position.y*.32)
  check_slots(a,sex,picks)
 print("TOTAL ",n," outfits, ",misses," exposed vertices")
 quit(1 if misses else 0)
