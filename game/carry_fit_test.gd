extends "res://all_fit_review.gd"

# Cycle the race and sex independently of the four equipment tiers.
# A second pass covers the long claws on every body, including both dwarves.
func run():
 game.menu=false
 game.step("new42")
 game.command("city")
 var scene=game.district
 scene.hour=12.
 scene.update_world(.016)
 var a=scene.actors[0]
 var races=scene.Anatomy.Design.RACES
 var cases=[]
 for job in scene.Wardrobe.WEAPONS:
  for form in range(1,5):
   cases.append([job,form,cases.size()%races.size(),cases.size()%2])
 for r in races.size():
  for sex in 2:
   if not ["monk",4,r,sex] in cases:cases.append(["monk",4,r,sex])
 var excessive=0
 var hits=0
 var checks=0
 for row in cases:
  var job=row[0]
  var race=races[row[2]]
  var kit=scene.Wardrobe.sample(job,row[1],1,0)
  var picks=scene.Anatomy.Design.sample(row[2],row[3])
  scene.dress(a,race,row[3],job,kit.skin,kit.kit,0,picks,kit.parts)
  a.root.transform=Transform3D.IDENTITY
  scene.travel_gear.stow(a)
  a.amount=1.
  var peak=0.
  # The peak on a short, wide arm can occur between the usual samples.
  var dwarf_blade=race=="dwarf" and a.weapon in ["blade","thrust"]
  var phases=16 if job=="monk" else 8
  if dwarf_blade:phases=32
  for n in phases:
   a.phase=n*TAU/phases
   scene.HeroMotion.walk(a)
   scene.carry(a,sin(a.phase),0.)
   var left=a.SleeveL.quaternion
   var right=a.SleeveR.quaternion
   scene.ArmorFit.shoulders(a)
   peak=maxf(peak,maxf(a.SleeveL.quaternion.angle_to(left),a.SleeveR.quaternion.angle_to(right)))
   for entry in a.stowed:
    for node in [entry[1],entry[3]]:
     for side in ["L","R"]:
      for tag in ["wrist","cuff","Thigh","shin","plate","shoe"]:
       var limb=a[tag+side]
       if not limb.visible:continue
       checks+=1
       if overlaps(node,limb):
        hits+=1
        print("HIT ",row," phase ",n," ",entry[0]," ",node.name," ",tag,side)
  if dwarf_blade and rad_to_deg(peak)>=30.:
   print("Excessive shoulder correction ",row," ",rad_to_deg(peak))
   excessive+=1
  print("FIT ",job,row[1]," ",race,row[3]," ",snappedf(rad_to_deg(peak),.1))
 print("TOTAL ",cases.size()," outfits, ",checks," checks, ",hits," intersections")
 quit(1 if hits or excessive or not checks else 0)
