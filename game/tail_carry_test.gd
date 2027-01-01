extends "res://all_fit_review.gd"

# Match the tail deformation in anatomy/studio.gdshader. The attachment and
# tail share the spine, but the animated part has no CPU-side transform.
func posed_tail(a,phase):
 var arrays=a.tail.mesh.surface_get_arrays(0)
 var points=arrays[Mesh.ARRAY_VERTEX]
 var uv=arrays[Mesh.ARRAY_TEX_UV]
 for i in points.size():
  var w=uv[i].y if uv[i].x<-.5 else smoothstep(.04,1.,-points[i].z)
  points[i].x+=w*(.18*sin(phase*.5-2.8*w)+.17*sin(phase-3.*w))
  points[i].y+=w*.038*cos(phase*.5-3.*w)
 var faces=PackedVector3Array()
 if arrays[Mesh.ARRAY_INDEX]!=null:
  for i in arrays[Mesh.ARRAY_INDEX]:faces.append(points[i])
 else:faces=points
 var surface=TriangleMesh.new()
 surface.create_from_faces(faces)
 return surface

func intersects_tail(a,surface,node):
 var local=a.tail.global_transform.affine_inverse()*node.global_transform
 var faces=local*node.mesh.get_faces()
 for i in range(0,faces.size(),3):
  for j in 3:
   if surface.intersect_segment(faces[i+j],faces[i+(j+1)%3]):return true
 return false

func run():
 game.menu=false
 game.step("new42")
 game.command("city")
 var scene=game.district
 scene.update_world(.016)
 var a=scene.actors[0]
 var hits=0
 var count=0
 for race in ["dragonkin","demonkin","beastman"]:
  for sex in 2:
   for variant in (3 if race=="dragonkin" else 1):
    for job in ["warlock","paladin","tank"]:
     var form=3 if job=="tank" else 4
     if job=="warlock" and (sex+variant)%2:form=2
     var kit=scene.Wardrobe.sample(job,form,1,0)
     var picks=scene.Anatomy.Design.sample(scene.Anatomy.Design.RACES.find(race),sex)
     picks[15]=variant
     if variant==1:picks[7]=3
     scene.dress(a,race,sex,job,kit.skin,kit.kit,0,picks,kit.parts)
     scene.travel_gear.stow(a)
     a.amount=1.
     var item=a.main if job=="warlock" else a.off
     assert(a.tail.visible and item.visible and item.has_node("TravelMount"))
     var carrier=item.get_node("TravelMount")
     for step in 8:
      a.phase=step*TAU/8.
      scene.HeroMotion.walk(a)
      scene.carry(a,sin(a.phase),0.)
      scene.ArmorFit.shoulders(a)
      var surface=posed_tail(a,a.phase)
      for node in [item,carrier,carrier.get_node("Suspension")]:
       count+=1
       if intersects_tail(a,surface,node):
        print("HIT ",race,sex,variant," ",job,form," ",step," ",node.name," tail")
        hits+=1
       for tag in ["cuffL","cuffR","wristL","wristR","ThighL","ThighR","plateL","plateR","Head"]:
        if not a[tag].visible:continue
        count+=1
        if overlaps(node,a[tag]):
         print("HIT ",race,sex,variant," ",job,form," ",step," ",node.name," ",tag)
         hits+=1
     if a.shield:
      var cloth=a.cape.get_active_material(0)
      assert(cloth.get_shader_parameter("carry_plane").w==1.)
      scene.travel_gear.restore(a,game.t)
      scene.travel_gear.draw(a,game)
      assert(cloth.get_shader_parameter("carry_plane").w==1.)
      scene.travel_gear.finish_draw(a)
      assert(cloth.get_shader_parameter("carry_plane").w==0.)
 print("TOTAL ",count," checks, ",hits," intersections")
 quit(1 if hits or not count else 0)
