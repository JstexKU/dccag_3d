extends "res://draw_review.gd"

const Glove=preload("res://dragon_glove.gdshader")
const Palm=preload("res://anatomy/human_hand.gd")
const Fit=preload("res://all_fit_review.gd")
var checked=0

func check_hands(a,gloved):
 for side in ["L","R"]:
  var hand=a["wrist"+side]
  var fore=a["Elbow"+side]
  var material=hand.material_override
  var dye=fore.get_active_material(0).get_shader_parameter("glove")
  if not gloved:
   assert(material==null and dye.a==0.)
   assert(hand.get_active_material(0)==a.Spine.get_active_material(0))
   continue
  assert(material.shader==Glove and dye==material.get_shader_parameter("leather"))
  var cuff=a["cuff"+side]
  assert(cuff.visible and cuff.get_active_material(0)==fore.get_active_material(0))
  assert(hand.global_transform.is_finite())
  var data=hand.mesh.surface_get_arrays(0)
  var fit=data[Mesh.ARRAY_TEX_UV]
  # Channels must survive both the free-hand bone binding and grip changes.
  assert(fit==Palm.back_and_finger and data[Mesh.ARRAY_TEX_UV2]==Palm.pattern)
  var opening=material.get_shader_parameter("opening")
  for i in Palm.TIPS:
   assert(fit[i].y>opening and fit[i].x<=0.)
  for rim in Palm.RIMS:
   for i in rim:assert(fit[i].y>opening)
  checked+=1

func run():
 setup()
 var a=scene.actors[0]
 var gear=scene.travel_gear
 for sex in 2:
  var picks=scene.Anatomy.Design.sample(scene.Anatomy.Design.RACES.find("dragonkin"),sex)
  for job in ["warrior","ranger","paladin","rogue","tank","monk","mage"]:
   var gloved=scene.ArmorFit.Limbs.CUTS.has(job)
   var cut=3 if job=="warrior" else (4 if sex else 2)
   var kit=scene.Wardrobe.sample(job,cut,1,0)
   picks[7]=3 if cut==3 else 0
   scene.dress(a,"dragonkin",sex,job,kit.skin,kit.kit,0,picks,kit.parts)
   a.root.visible=true
   a.root.transform=Transform3D.IDENTITY
   a.amount=1.
   gear.stow(a)
   scene.Anatomy.hands(a)
   scene.HeroMotion.walk(a)
   scene.carry(a,sin(a.phase),0.)
   scene.ArmorFit.shoulders(a)
   check_hands(a,gloved)
   var start=game.t
   gear.restore(a,start)
   for u in [.14,.22,.26,.30,.57,1.]:
    game.t=start+u*gear.DRAW_TIME+.0001
    scene.HeroMotion.walk(a)
    scene.HeroMotion.combat(a,a.weapon,.25,game.IMPACT,"",0.,false)
    gear.draw(a,game)
    scene.ArmorFit.shoulders(a)
    check_hands(a,gloved)
    if job=="ranger" and u>=.22 and u<=.30:
     assert(a.weapon=="bow" and a.has("sheaths"))
     assert(not Fit.overlaps(a.sheaths[0],a.wristL))
     assert(not Fit.overlaps(a.main,a.wristL))
   assert(not a.has("drawing"))
   gear.stow(a)
   kit.kit[2]=-1
   scene.dress(a,"dragonkin",sex,job,kit.skin,kit.kit,0,picks,kit.parts)
   scene.ArmorFit.shoulders(a)
   check_hands(a,false)
 assert(checked==140)
 print("DRAGON GLOVES PASS ",checked," hands")
 quit()
