extends "res://halls_review.gd"

var scene
var folder
const VIEWS=[Vector3(0,0,1),Vector3(-1,.18,0),Vector3(0,0,-1),Vector3(.74,.32,1)]
func frame_at(a,side,name_key,size,angle=0):
 var camera=scene.camera
 var h=a["wrist"+side]
 var target=h.global_position
 var eye=a.root.global_basis.orthonormalized()*VIEWS[angle].normalized()
 camera.size=size
 camera.position=target+eye*1.35
 camera.look_at(target)
 await RenderingServer.frame_post_draw
 assert(root.get_texture().get_image().save_jpg(folder.path_join(name_key+".jpg"),.97)==OK)



# Sample the actual primitives baked by Joinery, in their own local frames.
# Depth in scene units. Ellipsoids use a conservative lower bound.
func depth(part,prop):
 var worst=0.
 var points=part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 for child in prop.get_children():
  if not child is MultiMeshInstance3D:continue
  var mm=child.multimesh
  for i in mm.instance_count:
   var at=child.global_transform*mm.get_instance_transform(i)
   var tr=at.affine_inverse()*part.global_transform
   var bounds=tr*part.get_aabb()
   if not bounds.intersects(mm.mesh.get_aabb()):continue
   var scale=at.basis.get_scale().abs()
   var kind=mm.mesh
   for j in range(0,points.size(),4):
    var p=(tr*points[j]).abs()
    var d=0.
    if kind is CylinderMesh:
     d=minf((.5-Vector2(p.x,p.z).length())*scale.x,(.5-p.y)*scale.y)
    elif kind is BoxMesh:
     var gap=(Vector3.ONE*.5-p)*scale
     d=gap[gap.min_axis_index()]
    elif kind is SphereMesh:d=(.5-p.length())*scale[scale.min_axis_index()]
    elif kind is TorusMesh:d=(.045-Vector2(Vector2(p.x,p.z).length()-.455,p.y).length())*scale.x
    worst=maxf(worst,d)
 return worst

func run():
 game.menu=false
 game.step("new42")
 game.command("city")
 scene=game.district
 folder=OS.get_environment("SHOTS")
 if not folder.is_empty():DirAccess.make_dir_recursive_absolute(folder)
 game.visible=false
 var failures=0
 var samples=0
 scene.update_world(.016)
 for index in [41,42,43,44,53,54]:
  var guard=scene.actors[index]
  if guard.root.visible and guard.main.visible:
   assert(guard.has("stowed") and guard.main.get_parent()==guard.Spine)
   print("Street watch ",index," stowed")
 for n in [5,1,7,6,0,3,8,4,2]:
  game.command("walk"+str(n))
  for j in 160:
   if game.s.visit:break
   game.step("tick")
  assert(game.s.visit and game.s.phase==n)
  scene.hour=19. if n==3 else 14.
  scene.update_world(.016)
  if n==3:
   for j in 40:scene.update_world(.1)
  var props=scene.rooms.service.props.duplicate()
  if scene.rooms.tool:props[-1]=scene.rooms.tool
  if n==3:
   for k in 3:props[5+k]=scene.daily.trio.props[k]
  var stats={}
  for t in [0.,.19,.36,.52,.71,.92,1.15,1.85,2.12,2.61,3.285,3.74,4.2,4.9,5.1,5.56,6.1,6.8]:
   game.t=t
   scene.update_world(.016)
   if n==4:
    for i in [7,9]:
     var fighter=scene.actors[i]
     if fighter.root.visible and fighter.main.visible and not fighter.has("stowed"):
      assert(fighter.main.global_transform.is_equal_approx(fighter.wristL.global_transform))
      if not folder.is_empty() and t==.71:await frame_at(fighter,"L","training"+str(i),1.,3)
   for j in props:
    var a=scene.actors[6+j]
    if not a.root.visible:continue
    for side in ["L","R"]:
     var w=a["wrist"+side]
     var e=a["Elbow"+side]
     var key="%d-%02d%s"%[n,6+j,side]
     samples+=1
     var hand=depth(w,props[j])
     var fore=depth(e,props[j])
     var angle=rad_to_deg(w.basis.z.angle_to(Vector3.DOWN)) if w.mesh.has_meta("grasp") else 0.
     var s=stats.get(key,[0.,0.,0.,0.])
     if hand>s[0]:s[3]=t
     stats[key]=[maxf(hand,s[0]),maxf(fore,s[1]),maxf(angle,s[2]),s[3]]
     if not folder.is_empty() and (t==2.61 or (t==.36 and n in [0,5,6]) or (t==3.285 and n==3)) and (side=="R" or angle>0):
      await frame_at(a,side,key+"-"+str(t),.88,3)
  for key in stats:
   var s=stats[key]
   # A centimetre-scale intrusion warrants visual inspection. This is a
   # geometric regression check, not a proof of mesh separation.
   if s[0]>.012 or s[1]>.012 or s[2]>90.:failures+=1
   if s[0]+s[1]+s[2]>0.:print("NPC ",key," %.4f %.4f %.1f %.3f"%s)
  game.command("back")
 print("NPC samples ",samples," failures ",failures)
 quit(1 if failures else 0)
