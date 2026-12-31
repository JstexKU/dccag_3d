extends "res://halls_review.gd"
const Fit=preload("res://head_fit.gd")
const SLOTS=["weapon","head","chest","legs"]
const LABELS=["Оружие","Голова","Корпус","Ноги"]

func run():
 var scene=game.district
 var rows=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("DCCAG_EQUIPMENT_CATALOG")))
 var groups={}
 for row in rows:
  if not groups.has(row.job):groups[row.job]={}
  groups[row.job][row.slot+str(int(row.form))]=row
 assert(groups.size()==scene.Wardrobe.WEAPONS.size())
 var report=PackedStringArray([
  "# Каталог снаряжения DCCAG","",
  "Каждая строка получена на рынке для свободного слота и сверена с изготовлением в городе и примеркой в Godot. Для занятого слота рынок предлагает выигрыш от двух очков общей оценки. Конкретный ассортимент меняется.",
  "",
  "Номера земель показывают, из каких материалов можно заказать вещь. Звезда отмечает оружие реликвария. Остальное оружие заказывают по рецепту дозора, броню шьют у портного. Для покупки нужны золото и соответствующие запасы.",
  "",
  "Общая основа означает, что несколько классов используют один крой. Указаны ключи моделей и фасонов. Наличие модели не подтверждает художественную готовность каждой расовой посадки.",
  ""])
 var a=scene.actors[0]
 var picks=scene.Anatomy.Design.sample(scene.Anatomy.Design.RACES.find("human"),0)
 var counts=[{},{},{},{}]
 for job in groups:
  var items=groups[job]
  report.append("## "+items.weapon1.title+" · "+job+"\n")
  report.append("| Слот | Вариант | Название | Земли | Модель или фасон | Состояние |")
  report.append("|---|---:|---|---|---|---|")
  for form in range(1,5):
   var kit=scene.Wardrobe.sample(job,form,0,0)
   for i in 4:
    var row=items[SLOTS[i]+str(form)]
    assert(row.part.category==kit.parts[i].category and scene.Wardrobe.MATERIALS.has(row.part.material),row.key)
    kit.parts[i]=row.part
   assert(kit.skin==items["weapon"+str(form)].skin,job)
   scene.dress(a,"human",0,job,kit.skin,kit.kit,0,picks,kit.parts)
   var category=kit.parts[2].category
   var style=scene.millinery[job][form-1]
   var ids=["item_"+job+str(form),style,"bib_"+category+str(form),"greave_"+category+str(form)]
   assert(a.anatomy and a.main.visible and a.main.mesh==scene.kit[ids[0]])
   assert(a.Hat.visible and Fit.style(a)==style and a.Hat.mesh==scene.kit[a.headgear])
   assert(a.bib.visible and a.bib.mesh.get_surface_count()>0 and scene.kit.has(ids[2]))
   var robe=scene.ArmorFit.Cut.Robes.applies(a,job)
   var long_hem=robe and job!="monk"
   assert((a.has("skirt") and a.skirt.visible)==long_hem)
   if long_hem:assert(a.skirt.mesh.get_meta("robe")==job+str(form))
   if job=="monk":
    assert(a.tassetL.visible and a.tassetR.visible)
    assert(a.SleeveL.material_overlay==null and a.ElbowR.material_overlay==null)
   for side in ["L","R"]:
    var plate=a["plate"+side]
    var standard=scene.kit["pauldron_"+category+str(form)+side]
    if robe or scene.ArmorFit.Limbs.CUTS.has(job):
     assert(plate.mesh!=standard and plate.mesh.get_surface_count()==1)
     assert(plate.get_active_material(0)==a.bib.get_active_material(0))
    else:assert(plate.mesh==standard)
    var shin=a["shin"+side]
    assert(shin.visible)
    if robe or scene.ArmorFit.Limbs.CUTS.has(job):
     assert(shin.mesh.get_meta("fitted_greave")==job+str(form))
     assert((a["wrist"+side].material_override==null)==robe and a["shoe"+side].visible)
    else:
     assert(shin.mesh==scene.kit[ids[3]] and a["wrist"+side].material_override==null)
   var status=["Классовая модель","Готовый фасон","Общая основа и подгонка","Общая основа и обувь"]
   if job in ["ranger","rogue","tank","warrior","paladin"]:status[2]="Свой крой и наплечники для людей, эльфов и дварфов"
   if robe or scene.ArmorFit.Limbs.CUTS.has(job):
    ids[3]="fitted_greave_"+job+str(form)
    status[3]="Поножи и обувь для людей, эльфов и дварфов"
   if robe:
    status[2]="Ряса или мантия с подвижным подолом для людей, эльфов и дварфов"
    status[3]="Мягкие поножи и обмотки для людей, эльфов и дварфов"
   if job=="bard":status[2]="Камзол с фигурным подолом для людей, эльфов и дварфов"
   if job=="cleric":status[2]="Облачение с отделкой по сану для людей, эльфов и дварфов"
   if job=="monk":status[2]="Боевая куртка и обмотки для людей, эльфов и дварфов"
   if a.shield:
    assert(a.off.visible and a.off.mesh==scene.kit["item_guard_"+job+str(form)])
    status[0]+=" и щит"
   if (job=="cleric" and form==4) or (job=="paladin" and form==3):
    var emblem="light_mace" if job=="cleric" else "sun_morningstar"
    assert(a.reliefs.main.visible and a.reliefs.main.mesh==scene.Wardrobe.Armorial.library[[emblem]])
    status[0]+=" · отдельный рельеф"
   var hidden=[]
   var adapted=[]
   for race in scene.RACES:
    if not Fit.show_item(race,style):hidden.append(race)
    elif Fit.bespoke(race,style):adapted.append(race)
   if adapted:status[1]+=" · открытая версия для "+", ".join(adapted)
   if hidden:status[1]+=" · скрыт у "+", ".join(hidden)
   for i in 4:
    var row=items[SLOTS[i]+str(form)]
    counts[i][ids[i]]=true
    report.append("| %s | %d | %s | %s | `%s` | %s |"%[LABELS[i],form,row.name,", ".join(row.lands),ids[i],status[i]])
  report.append("")
 # Mixed drops must change the leg garment independently of the chest.
 var sample=scene.Wardrobe.sample("ranger",1,0,0)
 var shades=[]
 var lengths=[]
 for pair in [[1,1],[4,1],[4,4]]:
  sample.kit[6]=pair[0]
  sample.kit[7]=pair[1]
  scene.dress(a,"human",0,"ranger",sample.skin,sample.kit,0,picks,sample.parts)
  lengths.append(Vector2(a.cuffL.mesh.get_aabb().size.y,a.shinL.mesh.get_aabb().size.y))
  shades.append(a.breechesL.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR][0])
 assert(shades[0]==shades[1] and shades[1]!=shades[2])
 assert(lengths[0].x!=lengths[1].x and lengths[0].y==lengths[1].y)
 assert(lengths[1].x==lengths[2].x and lengths[1].y!=lengths[2].y)
 scene.travel_gear.stow(a)
 sample.kit[2]=-1
 scene.dress(a,"human",0,"ranger",sample.skin,sample.kit,0,picks,sample.parts)
 assert(a.wristL.get_active_material(0)==a.Spine.get_active_material(0))
 assert(a.wristL.material_override==null and not a.cuffL.visible and a.shoeL.visible)
 var file=FileAccess.open(OS.get_environment("DCCAG_MATRIX"),FileAccess.WRITE)
 file.store_string("\n".join(report))
 file.close()
 print("CATALOG PASS ",rows.size()," items, distinct bases ",counts.map(func(c):return c.size()))
 quit()
