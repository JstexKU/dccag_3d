extends RefCounted
const Armorial=preload("res://armorial.gd")

# Body, edge, setting, surface finish. Independent of enchant and refinement.
const MATERIALS={
 "iron":["57596c","acb4b9","bc8354",5],
 "steel":["7185a5","deefff","eac570",5],
 "mithril":["38a6ba","c4fff9","faf0ba",5],
 "adamant":["49336f","bd9dfe","f6be57",5],
 "yew":["804333","ffc479","b98a46",6],
 "ash":["bb8859","ffe0a2","644151",6],
 "crystal":["388ebe","affdff","f4d794",7],
 "aether":["8551bb","febafa","a6fafa",7],
 "raw_leather":["754333","c88a5a","bc9555",8],
 "boiled_leather":["522936","ac6050","ffa353",8],
 "basilisk_skin":["28684d","8dc466","ddac53",3],
 "dragon_scale":["8b2437","f5834a","ffca68",3],
 "linen":["aca087","f7e1b4","9d6541",9],
 "silk":["4285b1","a2fff5","e5cd75",9],
 "brocade":["952758","f39982","ffcf62",10],
 "void_cloth":["321c5c","977be4","96efef",10]}
const EFFECT={"fire":"ff5726","poison":"8aef38","frost":"52e5ff","lightning":"c890ff","piercing":"ffe581"}
const SUFFIX={"vampirism":"dc1746","fury":"ff8329","mana":"457eff","titan":"ffda61"}
const BASE=["637591","52617b","374d73","424764","39466e","596688","415376","334064","4b5070","474d6b","444a65","9552d8"]
const EDGE=["b8d3e2","c1d9e3","effbff","8faccb","c3e3ed","f6ffff","a6bed6","7591ae","e8faff","8895b1","ebfbff","91a9c5","d6ebfb"]
const TRIMS=["По материалу вещи","Чернёное серебро","Медь и бирюза","Розовое золото","Полярная эмаль"]
const INLAYS=[[],["a3adc6","44455c","cebdff"],["c37446","237878","6ffff4"],["ffa67d","7c3047","ff6786"],["c2edff","415eab","85eeff"]]
static func mount(scene,a):
 a.bib=scene.attach(a.Spine,"bib_heavy1")
 a.temple=scene.attach(a.Hat,"temple_human")
 a.gorget=scene.attach(a.bib,"gorget_human")
 for hand in ["L","R"]:
  a["cuff"+hand]=scene.attach(a["Elbow"+hand],"cuff_human")
  a["instep"+hand]=scene.attach(a["Knee"+hand],"instep_human")
 a.badge=scene.attach(a.bib,"badge_titan")
 a.diadem=scene.attach(a.Hat,"diadem_1")
 for side in ["L","R"]:
  a["plate"+side]=scene.attach(a["Sleeve"+side],"pauldron_heavy1"+side)
  a["shin"+side]=scene.attach(a["Knee"+side],"greave_heavy1")

static func decorate(node,info,weapon=false):
 if info.is_empty():return
 var palette=MATERIALS.get(info.get("material",""))
 if not palette:return
 var primary=info.get("enchant",info.get("prefix",""))
 var secondary=info.get("prefix","")
 var upgrade=int(info.upgrade)
 for i in node.mesh.get_surface_count():
  var src=node.mesh.surface_get_material(i)
  var key=src.resource_name.trim_prefix("gaze_").left(6)
  var finish=palette[3]
  var color=""
  var effect=""
  var trim=int(info.get("trim",0))
  if key in ["63efdb","54ffed","28baba","86eaff"]:
   effect=primary
   color=palette[1]
   finish=7
  elif key=="d8598e":
   color=SUFFIX.get(info.get("suffix",""),palette[2])
   finish=7
  elif key in EDGE:
   color=palette[1]
   if finish!=7:finish=5
   if weapon:effect=primary
  elif key in ["e4a452","dfa553","b97d3c","efe29e"]:
   color=palette[2]
   finish=5
   if info.has("enchant") and secondary!=primary:effect=secondary
  elif weapon and key in ["835038","593143","d78a44"]:
   # Binding and grip remain leather even on crystal or metal weapons.
   color=key
   finish=8
  elif key=="a64776":
   color=Color(palette[0]).lerp(Color("ac2358"),.51).to_html(false)
   finish=17
  elif key=="834934":
   color=key
   finish=8
  elif key in BASE:
   color=Color(palette[0]).darkened(.22).to_html(false)
  elif key=="3d82a6":
   color=Color(palette[0]).lerp(node.get_active_material(i).albedo_color,.48).to_html(false)
  else:continue
  if info.get("millinery",false):
   if key=="3d82a6":finish=18 if finish!=9 else 19
   if key=="637591" and finish!=5:finish=5
   if trim>0:
    if key=="e4a452":color=INLAYS[trim][0]
    elif key=="b8d3e2":color=INLAYS[trim][1]
    elif key=="63efdb":color=INLAYS[trim][2]
  var mat=src.duplicate()
  mat.resource_name=src.resource_name
  mat.set_meta("finish",finish)
  mat.metallic=.59 if finish==5 else (.23 if finish==7 else .03)
  mat.albedo_color=Color(color)
  mat.emission_enabled=false
  if EFFECT.has(effect):
   mat.albedo_color=mat.albedo_color.lerp(Color(EFFECT[effect]),.39)
   mat.emission_enabled=true
   mat.emission=Color(EFFECT[effect])
   mat.emission_energy_multiplier=clampf(.42+.12*info.get("level",0),.42,1.05)
   mat.set_meta("enchanted",true)
  elif key=="d8598e" or (upgrade>0 and finish==5):
   mat.emission_enabled=true
   mat.emission=mat.albedo_color
   mat.emission_energy_multiplier=minf(.19+.066*upgrade,.72)
  node.set_surface_override_material(i,mat)

static func relief_palette(part,race,hat):
 var base=MATERIALS.get(part.get("material",""),MATERIALS.iron)
 var stone=EFFECT.get(part.get("enchant",part.get("prefix","")),Armorial.SIGIL[race])
 var edge=base[2]
 var trim=int(part.get("trim",0))
 if hat and trim>0:
  edge=INLAYS[trim][0]
  stone=INLAYS[trim][2]
 return [Color(base[0]).darkened(.39).to_html(false),edge,stone,base[3]]

static func outfit(scene,a,race,job,gear,details):
 var dressed=details.size()==4 and gear.size()>=8 and job!="civil"
 a.bib.visible=dressed and gear[2]>=0
 a.badge.visible=a.bib.visible and SUFFIX.has(details[2].get("suffix",""))
 a.diadem.visible=dressed and a.Hat.visible and not a.soft_hood
 for side in ["L","R"]:
  a["plate"+side].visible=a.bib.visible
  a["shin"+side].visible=dressed and gear[3]>=0
 if not a.Head.has_meta("street"):
  if not a.has("reliefs"):Armorial.mount(a)
  var finishes=[]
  if dressed:
   for i in 4:finishes.append(relief_palette(details[i],race,i==1))
  Armorial.fit(a,race,job,finishes,dressed and details[2].get("category","")=="heavy",int(gear[4]) if dressed else 0)
 if not dressed:return
 var shape=[]
 for i in 4:shape.append(str(clampi(int(gear[4+i]),1,4)))
 if a.main.visible:
  var named="item_"+job+shape[0]
  scene.put(a.main,named)
  decorate(a.main,details[0],true)
  if a.off.visible:
   scene.put(a.off,"item_guard_"+job+shape[0] if job in ["tank","paladin"] else named)
   decorate(a.off,details[0],true)
 if dressed and a.Hat.visible:
  a.diadem.position=Vector3(0,.356,.39)
  scene.put(a.diadem,"diadem_"+shape[1])
  var lining=details[1].duplicate()
  lining.millinery=true
  decorate(a.diadem,lining)
  decorate(a.Hat,lining)
 if a.bib.visible:
  scene.put(a.bib,"bib_"+details[2].get("category","medium")+shape[2])
  a.bib.position.z=.044 if race=="olongr" else 0.
  if a.badge.visible:
   scene.put(a.badge,"badge_"+details[2].suffix)
   decorate(a.badge,details[2])
  for obj in [a.bib,a.cape]:decorate(obj,details[2])
  if not a.anatomy:decorate(a.Spine,details[2])
 for side in ["L","R"]:
  if a.bib.visible:
   var plate=a["plate"+side]
   scene.put(plate,"pauldron_"+details[2].get("category","medium")+shape[2]+side)
   plate.position.x=(-1 if side=="L" else 1)*(.106 if race=="olongr" else .049)
   decorate(plate,details[2])
   if not a.anatomy:
    for obj in [a["Sleeve"+side],a["wrist"+side]]:decorate(obj,details[2])
  if gear[3]>=0:
   var shin=a["shin"+side]
   scene.put(shin,"greave_"+details[3].get("category","medium")+shape[3])
   shin.position.z=.06 if race=="olongr" else 0.
   decorate(shin,details[3])
   if not a.anatomy:
    for obj in [a["Knee"+side],a["Thigh"+side]]:decorate(obj,details[3])

const WEAPONS={
 "tank":["blade","blade","mace","blade"],"warrior":["blade","blade","axe","blade"],
 "paladin":["blade","blade","mace","blade"],"mage":["spell","spell","spell","spell"],
 "warlock":["spell","book","dagger","book"],"monk":["fist","claw","claw","claw"],
 "ranger":["bow","bow","bow","bow"],"bard":["thrust","song","thrust","thrust"],
 "rogue":["knives","knives","knives","knives"],"cleric":["hammer","hammer","hammer","hammer"]}
const FINISHES={"heavy":["iron","steel","mithril","adamant"],"medium":["raw_leather","boiled_leather","basilisk_skin","dragon_scale"],"light":["linen","silk","brocade","void_cloth"],"arcane":["yew","ash","crystal","aether"]}
const LABELS={"iron":"Железо","steel":"Сталь","mithril":"Мифрил","adamant":"Адамант","yew":"Тис","ash":"Ясень","crystal":"Кристалл","aether":"Эфир","raw_leather":"Сыромять","boiled_leather":"Варёная кожа","basilisk_skin":"Кожа василиска","dragon_scale":"Драконья чешуя","linen":"Лён","silk":"Шёлк","brocade":"Парча","void_cloth":"Ткань Пустоты"}
const SPELLS=["","fire","poison","frost","lightning","piercing"]
const TITLES=["Без чар","Огонь","Яд","Лёд","Молния","Бронебой"]

const SIGILS=["","titan","vampirism","mana","fury"]
const SIGIL_NAMES=["Без знака","Титан","Вампиризм","Мана","Ярость"]

static func sample(job,form,material,spell,mark=0):
 var group="heavy" if job in ["tank","paladin","warrior"] else ("light" if job in ["mage","warlock","monk"] else "medium")
 var family="arcane" if job in ["mage","warlock"] else ("heavy" if job in ["bard","cleric"] else group)
 var pieces=[]
 for i in 4:
  var piece={"material":FINISHES[family if i==0 else group][material],"category":group,"upgrade":0}
  if i==0 and spell>0:
   piece.enchant=SPELLS[spell]
   piece.level=2
  if i==2 and mark:piece.suffix=SIGILS[mark]
  pieces.append(piece)
 return {"skin":WEAPONS[job][form-1],"kit":[0,0,0,0,form,form,form,form],"parts":pieces}

static func pose(doll,kind):
 for side in ["L","R"]:
  var wrist=doll.find_child("Wrist"+side,true,false)
  var left=side=="L"
  var tilt=.96 if left else .89
  if left and kind in ["hammer","axe","spell","mace","song"]:tilt=.66
  if left and kind=="bow":tilt=1.21
  wrist.rotation=Vector3(tilt,-1.24 if left and kind=="bow" else 0.,.39 if left else (-.36 if kind in ["knives","claw","fist"] else -.09))
  doll.find_child("Sleeve"+side,true,false).rotation=Vector3(-.29,0,-.16 if left else .16)
  doll.find_child("Elbow"+side,true,false).rotation=Vector3(-.57,0,0)

# Width, height, depth of chest piece, shoulder span, shoulder rise,
# shin width, forward clearance at knee, hat width and depth.
const CUTS={
 "human":[1.,1.,1.,.049,0.,1.,0.,1.,1.],
 "elf":[.94,1.04,.98,.038,.006,.93,0.,.99,1.01],
 "dwarf":[1.10,.88,1.04,.058,-.018,1.14,.011,1.04,1.04],
 "beastman":[1.04,.96,1.02,.054,-.014,1.04,.012,1.08,1.04],
 "demonkin":[.98,1.02,1.01,.052,.007,.98,.006,1.025,1.02],
 "dragonkin":[1.07,.95,1.06,.067,-.019,1.055,.019,1.10,1.075],
 "olongr":[1.15,.93,1.04,.113,.038,1.12,.069,1.13,1.08]
}
static func detail(scene,node,key,enabled,material):
 node.visible=enabled
 if not enabled:return
 scene.put(node,key)
 decorate(node,material)

static func tailor(scene,a,race,sex,style,gear,parts,picks):
 var circlet=style in ["crown","tiara","circlet","ribbon","wrap"]
 if a.anatomy:a.Hat.transform=Transform3D.IDENTITY
 else:legacy_cut(scene,a,race,sex,style,picks,circlet)
 var dressed=parts.size()==4 and gear.size()>=8 and style!=""
 var lining=parts[1].duplicate() if dressed else {}
 lining.millinery=true
 detail(scene,a.temple,"temple_"+race,a.Hat.visible and style!="" and not circlet and not a.soft_hood,lining)
 detail(scene,a.gorget,"gorget_"+race,a.bib.visible,parts[2] if dressed else {})
 for side in ["L","R"]:
  detail(scene,a["cuff"+side],"cuff_"+race,dressed and gear[2]>=0,parts[2] if dressed else {})
  detail(scene,a["instep"+side],"instep_"+race,dressed and gear[3]>=0,parts[3] if dressed else {})

static func legacy_cut(scene,a,race,sex,style,picks,circlet):
 var cut=CUTS[race]
 var option=scene.pigments.option(picks,1)
 var face=scene.pigments.option(picks,0)
 var side_room=.025 if face==1 else 0.
 var soft=style in ["hood","cowl","leaves","coif"]
 var height=1.
 if not circlet:
  if race in ["demonkin","dragonkin","olongr"] and option==2:height=1.055
  if race=="dwarf":height=.97
  if soft and race in ["beastman","dragonkin"]:side_room+=.038
 if a.soft_hood:
  a.Hat.scale.x+=side_room
 elif style!="":
  a.Hat.scale=Vector3(cut[7]+side_room,height,cut[8])
  a.Hat.position.y-=.35*(height-1.)
  if not circlet:
   if race=="beastman":a.Hat.position.y+=.034
   if race=="elf":a.Hat.position.y+=.023
   if race=="demonkin":a.Hat.position.y+=.018
   if race=="dwarf":a.Hat.position.y+=.016
 a.bib.scale=Vector3(cut[0]*(.966 if sex else 1.),cut[1],cut[2])
 a.bib.position=Vector3(0,.29*(1.-cut[1]),.044 if race=="olongr" else 0.)
 for side in ["L","R"]:
  var sign_x=-1. if side=="L" else 1.
  var shoulder=a["plate"+side]
  shoulder.position=Vector3(sign_x*(cut[3]-(.006 if sex else 0.)),cut[4],0.)
  shoulder.scale=Vector3(cut[0],.92 if race in ["dragonkin","dwarf"] else 1.,cut[2])
  var shin=a["shin"+side]
  shin.position=Vector3(0,0,cut[6])
  shin.scale=Vector3(cut[5],.88 if race in ["dragonkin","beastman"] else 1.,1.)
