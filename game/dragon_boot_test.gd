extends "res://gait_test.gd"

# Check the actual geometry behind the covered-foot material. The boot
# and paw undergo the same ankle rotation, so compare them once at rest.
func check_shell(a,side):
 var knee=a["Knee"+side]
 var shoe=a["shoe"+side]
 var outside=shoe.transform*shoe.mesh.get_faces()
 var inside=knee.mesh.surface_get_arrays(1)
 var points=inside[Mesh.ARRAY_VERTEX]
 var indices=inside[Mesh.ARRAY_INDEX]
 var shell=TriangleMesh.new()
 shell.create_from_faces(outside)
 var open={}
 for i in range(0,outside.size(),3):
  for j in 3:
   var p=outside[i+j]
   var q=outside[i+(j+1)%3]
   if not p.is_finite() or p==q:return false
   if not open.erase([q,p]):open[[p,q]]=true
 if not open.is_empty():return false
 for i in range(0,indices.size(),3):
  for j in 3:
   var p=points[indices[i+j]]
   var q=points[indices[i+(j+1)%3]]
   if shell.intersect_segment(p,q):return false
 # Three protective lobes, with the longer central claw leading.
 var ends=[0.,0.,0.]
 var width=shoe.mesh.get_aabb().size.x
 var heel=0.
 for p in outside:
  var digit=1 if absf(p.x)<width*.18 else (0 if p.x<0. else 2)
  ends[digit]=maxf(ends[digit],p.z)
  if p.z<0.:heel=maxf(heel,absf(p.x))
 var paw=scene.ArmorFit.section(knee,-1.,0.,1)
 return heel<width*.44 and ends[1]>paw.end.z and minf(ends[0],ends[2])>paw.end.z*.84 and ends[1]>maxf(ends[0],ends[2])

func run():
 setup()
 var a=scene.actors[0]
 var worst=0.
 var count=0
 for sex in 2:
  var picks=scene.Anatomy.Design.sample(scene.Anatomy.Design.RACES.find("dragonkin"),sex)
  for mass in 4:
   picks[7]=mass
   for job in ["paladin","ranger","monk","civil"]:
    if job=="civil":scene.dress(a,"dragonkin",sex,job,"",[-1,-1,-1,-1],0,picks)
    else:
     var kit=scene.Wardrobe.sample(job,mass+1,1,0)
     scene.dress(a,"dragonkin",sex,job,kit.skin,kit.kit,0,picks,kit.parts)
    for side in ["L","R"]:
     if not check_shell(a,side):
      printerr("Invalid boot ",[sex,mass,job,side])
      quit(1)
      return
    a.root.transform=Transform3D.IDENTITY
    scene.travel_gear.stow(a)
    scene.Anatomy.hands(a)
    a.amount=1.
    for j in 16:
     a.phase=j*TAU/16.
     scene.HeroMotion.walk(a,"",.12)
     worst=maxf(worst,absf(clearance(a,"L" if j<8 else "R")))
     count+=1
    scene.Anatomy.reset_motion(a)
    scene.travel_gear.restore(a)
  scene.dress(a,"dragonkin",sex,"warrior","",[-1,-1,-1,-1],0,picks)
  assert(not a.shoeL.visible and not a.KneeR.has_meta("bare_leg"))
 print("Dragon boots ",count," footfalls, worst ",worst)
 assert(worst<.003)
 print("DRAGON BOOTS PASS")
 quit()
