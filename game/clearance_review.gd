extends "res://draw_review.gd"

# Intersect the actual shoulder plate edges with the shield triangles.
# The centreline test measures the tip relative to the moving throat.
func run():
 setup()
 var failures=0
 var a=scene.actors[0]
 var kit=scene.travel_gear
 for n in 28:
  var i=n%14
  var blade=n<14
  var job="tank" if i%2==0 else "paladin"
  var d=scene.Wardrobe.sample(job,[1,2,4][i%3] if blade else 3,1,0)
  scene.dress(a,scene.Anatomy.Design.RACES[i/2],i%2,job,d.skin,d.kit,0,scene.Anatomy.Design.sample(i/2,i%2),d.parts)
  a.root.visible=true
  a.amount=0.
  kit.stow(a)
  kit.restore(a,0.)
  var plate=a.plateR
  var shield=TriangleMesh.new()
  shield.create_from_faces(a.off.mesh.get_faces())
  var edges=plate.mesh.get_faces()
  for reverse in [false,true]:
   if reverse:kit.put_away(a,0.,kit.departing(a))
   var hits=[]
   var peak=0.
   var depth=0.
   for tick in 81:
    var k=80-tick if reverse else tick
    a.root.transform=Transform3D.IDENTITY
    scene.HeroMotion.walk(a)
    a.wristL.rotation=a.gripL
    a.wristR.rotation=a.gripR
    if not reverse:scene.HeroMotion.combat(a,"",0.,game.IMPACT,"",0.,false)
    game.t=kit.DRAW_TIME*tick/80.
    kit.draw(a,game)
    scene.ArmorFit.shoulders(a)
    var tr=a.off.global_transform.affine_inverse()*plate.global_transform
    if a.off.get_aabb().intersects(tr*plate.get_aabb()):
     for j in edges.size():
      var end=j-2 if j%3==2 else j+1
      if not shield.intersect_segment(tr*edges[j],tr*edges[end]).is_empty():
       hits.append(k)
       break
    if blade and k>0 and k<=52:
     var rel=a.sheaths[0].global_transform.affine_inverse()*a.main.global_transform
     var tip=rel*(Vector3.UP*a.main.get_aabb().end.y)
     if tip.y>.238:peak=maxf(peak,Vector2(tip.x,tip.z).length())
     if k==48:depth=tip.y-.238
    if blade and not folder.is_empty() and i in [0,5] and k in [40,44,48,52,56]:
     var key=("return-" if reverse else "draw-")+str(i)+"-"+str(k/2)
     await frame_at(a,"L",key,1.96,1)
     if i==5:await frame_at(a,"R",key+"-top",1.85,5)
   print("FIT ",n," reverse ",reverse," lateral ",snappedf(peak,.0001)," depth ",snappedf(depth,.0001)," shield ",hits)
   if not hits.is_empty() or (blade and (peak>.005 or depth>=0.)):failures+=1
  kit.restore(a)
 print("CLEARANCE failures ",failures)
 quit(1 if failures else 0)
