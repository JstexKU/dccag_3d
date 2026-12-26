extends RefCounted

# A temporary layer over the normal walking pose. Restore before dressing,
# switching scenes or handing the same actors back to combat.
var poses={}
var visibility={}

func restore():
 for node in poses:node.transform=poses[node]
 for node in visibility:node.visible=visibility[node]
 poses.clear()
 visibility.clear()

func hide_gear(a,parts):
 for key in parts:
  var node=a[key]
  visibility[node]=node.visible
  node.visible=false

func apply(scene):
 if scene.scene_id not in ["map","town","rest"]:return
 if scene.march.size()==scene.game.s.party.size():return
 var party=scene.game.s.party
 var available=scene.march.duplicate()
 var bed=0
 var patients=[]
 for i in party.size():
  if party[i].get("dead",false) or not party[i].get("downed",false):continue
  if scene.scene_id=="rest":
   lie_down(scene.actors[i],bed,scene.game.t)
   bed+=1
   continue
  patients.append(i)
 patients.sort_custom(func(a,b):return party[a].get("rescueRank",a)<party[b].get("rescueRank",b))
 for i in patients:
  if available.is_empty():break
  # Follow rescue order. Prefer a sturdy carrier without changing march slots.
  var best=available[0]
  for slot in available:
   if party[slot].max>party[best].max:best=slot
  available.erase(best)
  shoulder(scene.actors[best],scene.actors[i],scene.game.t, .79 if scene.scene_id=="map" else 1.)

func prepare(b):
 for node in [b.root,b.Spine,b.Head,b.Hat]:poses[node]=node.transform
 hide_gear(b,["main","off","Pack","cape","shade"])
 visibility[b.root]=b.root.visible
 b.root.visible=true
 if not b.stone.visible and b.blink!=1.:
  for eye in b.eyes:eye.set_shader_parameter("blink",1.)
  b.blink=1.
 b.Hat.rotation=Vector3.ZERO
 for side in ["L","R"]:
  for part in ["Sleeve","Elbow","wrist","Thigh","Knee"]:
   var node=b[part+side]
   poses[node]=node.transform

func shoulder(a,b,time,scale_factor):
 prepare(b)
 for node in [a.Spine,a.Head,a.SleeveR,a.ElbowR,a.wristR]:poses[node]=node.transform
 hide_gear(a,["off","Pack","cape"])
 var sway=sin(a.phase-.4)*a.amount
 var breath=sin(time*1.9)*.012
 a.Spine.rotation+=Vector3(.14,0,.085)
 a.Head.rotation+=Vector3(-.09,-.14,.18)
 a.SleeveR.rotation=Vector3(-.82,0,.66)
 a.ElbowR.rotation=Vector3(-1.26,.14,-.94)
 a.wristR.rotation=Vector3(-.15,0,-.28)

 # Patient faces down, head behind the carrier. Anchor the abdomen to the
 # shoulder in world space so the carrier's width never stretches the patient.
 var frame=a.Spine.global_basis.orthonormalized()
 var size=b.size*scale_factor
 # Give broad armour clearance beside a smaller carrier's face.
 var overhang=maxf(0.,b.SleeveR.position.x*b.width*size-a.SleeveR.position.x*a.width*a.size*scale_factor)
 var support=a.SleeveR.global_position+frame*Vector3(.13*size+.55*overhang,.13*a.size*scale_factor+.14*size,0)
 b.root.global_basis=frame*Basis(Vector3.LEFT,Vector3.FORWARD,Vector3.DOWN).scaled_local(Vector3(b.width,1,1)*size)
 b.Spine.rotation=Vector3(.37+breath+.026*sway,0,0)
 b.root.global_position+=support-b.Spine.to_global(Vector3(0,.19,0))
 b.Head.rotation=Vector3(.42+.06*sway,.27,-.11)
 for side in ["L","R"]:
  var sign_x=-1 if side=="L" else 1
  b["Sleeve"+side].rotation=Vector3(-1.94+.08*sway,0,sign_x*.13)
  b["Elbow"+side].rotation=Vector3(-.28+.07*sway,0,0)
  b["wrist"+side].rotation=Vector3(-.23,0,sign_x*.11)
  b["Thigh"+side].rotation=Vector3(-1.32+.04*sway,0,sign_x*.06)
  b["Knee"+side].rotation=Vector3(.35+.1*sway+.06*sign_x,0,0)

func lie_down(b,bed,time):
 prepare(b)
 # The two bedrolls in bivouacs.py share a bolster line across all biomes.
 # Extra patients rest in the open space in front of the seated party.
 var on_roll=bed<2
 var side=-1 if bed%2==0 else 1
 var x=side*3.94 if on_roll else (side*1.94 if bed<4 else 0.)
 var floor_y=.105 if on_roll else .03
 var size=b.size*1.04
 var breath=sin(time*1.65+bed)
 b.root.rotation=Vector3(-PI*.5,0,0)
 b.root.scale=Vector3(b.width,1,1)*size
 var lift=asin(clampf(.27/(size*b.Spine.scale.y*b.Head.position.y),0.,.65)) if on_roll else .045
 b.Spine.rotation=Vector3(lift+.015*breath,0,0)
 b.Head.rotation=Vector3(-lift*.62+.07,-side*.33,.04*side)
 var hip_z=.43+size*b.Spine.scale.y*b.Head.position.y*cos(lift) if on_roll else (1.72 if bed<4 else 2.64)
 b.root.position=Vector3(x,floor_y+.17*size,hip_z)-b.root.basis*b.Spine.position
 for hand in ["L","R"]:
  var sign_x=-1 if hand=="L" else 1
  var bent=sign_x==side
  b["Sleeve"+hand].rotation=Vector3(-.14 if bent else .04,0,sign_x*.19)
  b["Elbow"+hand].rotation=Vector3(-.51 if bent else -.15,0,-sign_x*(1.15 if bent else .19))
  b["wrist"+hand].rotation=Vector3(.1,0,sign_x*.08)
  var knee=.14 if bent else .36
  b["Thigh"+hand].rotation=Vector3(-knee,0,sign_x*.09)
  b["Knee"+hand].rotation=Vector3(knee*2.+.13,0,0)
