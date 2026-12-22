extends RefCounted

const HAIR=["322638","603932","8b5033","bd4824","dc9353","f3cd81","c0babe","faf1db","862845","53477d"]
const EYES=["54e8d6","58a9ff","63d168","e59a36","984d2d","ceb4ff","eb4976","dee8ed"]
const SKIN={
 "human":["f9d1ac","e8a577","c78461","a96242","864735","593136"],
 "elf":["ffe3c3","f7c395","dd9674","a66149","875051","655380"],
 "dwarf":["f3bf97","dc9264","c27b46","ae603c","844430","613837"],
 "beastman":["ddd4c6","988584","767489","4e516a","b86131","59362c"],
 "demonkin":["dca1b3","ab74bd","875da1","634785","ae4855","5468a6"],
 "dragonkin":["be502c","dd8632","59884d","298c8a","496cb1","794061"],
 "olongr":["52657a","887991","aa775a","50796e","534964","aaacb6"]
}
const CRYSTALS=["6ce6d8","739cd3","897cb2","a5508b","eda44f","a2beb9","bd6752","747693","68a18e","947355"]
const HORNS=["cea676","945739","c68b51","624353","8381a0","e4cdaf","6c807e","867142","a95842","3b3648"]
const DEFAULTS=[[2,6,3],[1,5,1],[3,1,4],[1,9,6],[1,3,2]]
var ramps=JSON.parse_string(FileAccess.get_file_as_string("res://pigments.json"))

static func choices(race):
 return [SKIN[race],CRYSTALS if race=="olongr" else (HORNS if race=="dragonkin" else HAIR),EYES]

static func roll(seed_value):
 var rng=RandomNumberGenerator.new()
 rng.seed=seed_value
 return [rng.randi_range(0,5),rng.randi_range(0,9),rng.randi_range(0,7),rng.randi_range(0,3),rng.randi_range(0,3),rng.randi_range(0,3)]

func apply(actor,id,race,picks):
 var palette=choices(race)
 var tones=[]
 for n in 3:tones.append(Color(palette[n][picks[n]]))
 var parts=[actor.Head,actor.body]
 if race in ["beastman","dragonkin"]:
  parts.append_array([actor.tail,actor.KneeL,actor.KneeR,actor.wristL,actor.wristR])
 if race=="olongr":
  parts.append_array([actor.stone,actor.guardL,actor.guardR,actor.cuirass_kneeL,actor.cuirass_kneeR,actor.ElbowL,actor.ElbowR])
 var ramp=ramps[id]
 for node in parts:
  for i in node.mesh.get_surface_count():
   var src=node.get_active_material(i)
   var key=node.mesh.surface_get_material(i).resource_name.trim_prefix("gaze_").left(6)
   if not ramp.has(key):continue
   var band=ramp[key]
   var tone=tones[int(band[0])]*band[1]
   if band.size()>2:tone=tone.lerp(Color("b23e3d"),band[2])
   tone.a=1.
   var paint=src.duplicate()
   paint.resource_name=node.mesh.surface_get_material(i).resource_name
   paint.albedo_color=tone.clamp()
   if paint.emission_enabled and band[0]==2:paint.emission=paint.albedo_color
   node.set_surface_override_material(i,paint)

const TYPES=["human","elf","dwarf","beastman","demonkin","dragonkin","olongr"]
const STYLE={
 "human":["Волосы","Классика","Набок","Высокие","Зачёс"],
 "elf":["Уши","Прямые","Длинные","Вверх","Назад"],
 "dwarf":["Косы","Классика","Клин","Пышные","Асимметрия"],
 "beastman":["Уши","Стойка","Широкие","Вверх","Назад"],
 "demonkin":["Рога","Дуга","Разлёт","Корона","Сабли"],
 "dragonkin":["Гребень","Классика","Разлёт","Высокий","Назад"],
 "olongr":["Кристаллы","Грань","Разлёт","Пики","Наклон"]}
const MARKS={
 "human":["Кожа","Чистая","Веснушки","Румянец","Полосы"],
 "elf":["Знаки","Нет","Созвездие","Лепестки","Стрелы"],
 "dwarf":["Окрас","Ровный","С проседью","Медь","Иней"],
 "beastman":["Шерсть","Однотонная","Тигровая","Пятна","Маска"],
 "demonkin":["Знаки","Нет","Искры","Пламя","Когти"],
 "dragonkin":["Чешуя","Ровная","Ромбы","Волны","Крап"],
 "olongr":["Порода","Сланец","Базальт","Мрамор","Яшма"]}

static func traits(race):
 return [["Лицо","Исходное","Широкое","Узкое","Рельефное"],STYLE[race],MARKS[race]]

static func option(picks,i):
 return clampi(int(picks[3+i]),0,3) if picks.size()>3+i else 0

static func cycle(picks,i,direction):
 while picks.size()<6:picks.append(0)
 picks[3+i]=posmod(option(picks,i)+direction,4)

func individual(actor,id,race,picks,liner):
 var face=option(picks,0)
 var style=option(picks,1)
 var motif=option(picks,2)
 var hood=actor.soft_hood and actor.Hat.visible
 var custom=face+style+motif>0 or hood
 var kind=TYPES.find(race)+1
 actor.eyes=[]
 actor.blink=0.
 var nodes=[actor.Head]
 if race in ["beastman","dragonkin"]:nodes.append(actor.tail)
 if race=="olongr":nodes.append_array([actor.stone,actor.guardL,actor.guardR,actor.cuirass_kneeL,actor.cuirass_kneeR,actor.ElbowL,actor.ElbowR])
 for node in nodes:
  var head=node==actor.Head
  if head:node.extra_cull_margin=.24
  for i in node.mesh.get_surface_count():
   var src=node.mesh.surface_get_material(i)
   var band=ramps[id].get(src.resource_name.trim_prefix("gaze_").left(6),[-1])[0]
   var marked=band==0 or (band==1 and race in ["dwarf","beastman"])
   if race=="dwarf":marked=band==1
   if src.resource_name.begins_with("gaze_"):marked=false
   var ink=motif if marked else 0
   if not head and ink==0:continue
   var mat=node.get_active_material(i).duplicate()
   if head:
    mat.set_shader_parameter("lineage",float(kind))
    if src.resource_name.begins_with("gaze_") and race!="olongr":actor.eyes.append(mat)
   if head and hood:mat.set_shader_parameter("under_hood",true)
   if custom:mat.set_shader_parameter("features",Vector4(kind if head else -kind,face,-style if liner else style,ink))
   node.set_surface_override_material(i,mat)
