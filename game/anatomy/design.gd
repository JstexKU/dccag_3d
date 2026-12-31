extends RefCounted
const Appearance=preload("res://appearance.gd")
const RACES=["human","elf","dwarf","dragonkin","demonkin","beastman","olongr"]
# Stature in metres, head count, half shoulder span, waist, hip, jaw, skull,
# forearm girth, palm width and shoe width. Breadths are in head lengths.
const FRAME={
 "human":[1.81,7.26,.865,.545,.653,.258,.388,.233,.385,.407],
 "elf":[1.93,7.83,.819,.507,.612,.205,.356,.208,.346,.37],
 "dwarf":[1.43,5.25,.931,.704,.741,.334,.451,.297,.425,.501],
 "dragonkin":[2.06,7.64,1.052,.681,.772,.309,.431,.28,.414,.495],
 "demonkin":[1.87,7.51,.859,.523,.64,.212,.368,.215,.377,.392],
 "beastman":[1.84,7.16,.889,.57,.642,.247,.397,.239,.39,.412],
 "olongr":[2.14,7.21,1.096,.693,.776,.344,.451,.294,.437,.502]}
# Shoulder span, waist, pelvis and forward garment allowance in head units.
const FEMALE_FRAME={
 "human":[.854,.808,1.142,.268],
 "elf":[.843,.796,1.124,.219],
 "dwarf":[.876,.839,1.141,.249],
 "dragonkin":[.843,.813,1.164,.162],
 "demonkin":[.841,.779,1.163,.287],
 "beastman":[.861,.806,1.139,.238],
 "olongr":[.865,.836,1.175,.141]}
var bust=0.
const Shape=preload("res://anatomy/body_shape.gd")
var dyes
var relief
var seat
var thigh
var thigh_depth
const RANGE=["Средне","Меньше","Больше"]

# The first six entries deliberately match existing campaign colours and traits.
const LABELS=["Тон","Волосы","Глаза","Контур","Тип","Рисунок","Рост","Масса","Мышцы","Возраст","Челюсть","Нос","Разрез глаз","Причёска","Детали","Хвост","Телосложение","Объём груди","Форма груди","Бельё","Рельеф","Мягкость тела","Ширина плеч","Грудная клетка","Талия","Таз","Ягодицы","Бёдра","Руки"]
const CHOICES=[[],[],[],["Классика","Квадрат","Узкий","Рельеф"],
 [],[],["Средний","Ниже","Выше"],["Средняя","Лёгкая","Плотная","Крупная"],
 ["Средние","Мягкие","Выражены"],["Взрослый","Зрелый","Пожилой"],
 ["Средняя","Узкая","Широкая"],["Прямой","Тонкий","Широкий","С горбинкой"],
 ["Прямой","Вверх","Глубокий","Округлый"],[],[],["Обычный","Длинный","Короткий","Без хвоста"]]
const HAIR=["Пряди","Короткие","Коса","Зачёс","Грива","Две косы","Пучок","Гребень","Волны","Чёлка","Подрез","Хвост","Венок","Каре","Висок","Бритый"]
const CREST=["Стрела","Пластины","Корона","Гребень","Клин","Веер","Шипы","Гребни","Грани","Склон","Луч","Лезвия","Диадема","Свод","Осколок","Гладкий"]
const FORMS=["Классика","Малые","Крупные","Скол"]
const FUR=["Волк","Кошка","Лиса","Рысь"]
const BEARD=["Классика","Без бороды","Клин","Косы"]
const MINERALS=["Гранит","Базальт","Мрамор","Песчаник","Обсидиан","Кварц"]
const STONE=["67798a","494658","c1c4cb","c08e64","372e4b","709eab"]
var race
var shared_anatomy
var elf
var head_width
var mandible
var female
var v
var h
var heads
var width
var waist
var pelvis
var jaw
var skull
var arm
var palm
var foot
var skin
var hair
var eye
var light
var shade
var ink
var cloth
var seam
var age
var muscle
var mass
var feline
var ear
var beard
var cut
var is_tail

const STYLES=[[0,11],[3,8],[0,5],[0,5],[10,8],[3,4],[0,8]]
const TONES=[[1,3,1],[2,6,0],[1,2,3],[3,0,3],[4,7,3],[4,1,3],[0,0,0]]
const ALT=[[2,0,2],[3,7,3],[0,3,2],[1,5,1],[2,6,5],[1,0,0],[2,2,5]]
static func sample(i,sex):
 var race=RACES[i]
 var picks=values(race,ALT[i] if sex else TONES[i])
 picks[13]=STYLES[i][sex]
 if i==0 and not sex:picks[5]=1
 if i==1:picks[4]=1
 if i==2 and not sex:picks[14]=3
 if i==3 or i==4:picks[4]=2 if sex else 0
 if i==5 and sex:picks[4]=1
 if i==6 and sex:picks[7]=1
 return picks

static func choices(r,i):
 if i==16:return Shape.NAMES[1]
 if i==17:return ["Базовый","Очень малый","Малый","Средний","Большой","Очень большой"]
 if i==18:return ["Естественная","Высокая","Широкая","Низкая"]
 if i==19:return ["Лён","Кант","Вышивка","Шёлк","Шнуровка"]
 if i>=20:return RANGE
 if i<3:return MINERALS if r=="olongr" and i==0 else Appearance.choices(r)[i]
 if i==4 and r=="beastman":return FUR
 if i==4 or i==5:return Appearance.traits(r)[i-3].slice(1)
 if i==13:return CREST if r in ["dragonkin","olongr"] else HAIR
 if i==15 and r=="dragonkin":return ["Мощный","Гибкий","Панцирный","Без хвоста"]
 if i==14:return BEARD if r in ["human","dwarf","elf"] else FORMS
 return CHOICES[i]

static func values(r,picks):
 var out=[]
 for i in LABELS.size():
  out.append(clampi(int(picks[i]),0,choices(r,i).size()-1) if i<picks.size() else 0)
 return out

func _init(r,sex,picks):
 race=r
 elf=r=="elf"
 shared_anatomy=r=="human" or elf
 female=bool(sex)
 v=values(r,picks)
 dyes=preload("res://anatomy/underwear.gd").palette(self)
 var p=FRAME[r]
 age=v[9]
 cut=v[13]
 muscle=[1.,.87,1.13][v[8]]
 mass=[1.,.89,1.125,1.24][v[7]]
 var build=Shape.build(self)
 feline=r=="beastman" and v[4] in [1,3]
 ear=v[4]
 beard=v[14] if not female and r in ["human","dwarf","elf"] else 1
 h=p[0]*(.952 if female else 1.)*[1.,.947,1.054][v[6]]
 heads=p[1]-(.095 if female else 0.)+([0.,-.13,.12][v[6]])
 if r=="beastman":heads+=[0.,.33,.47,.12][ear]
 var slim=.926 if feline or (r=="beastman" and ear==2) else 1.
 var frame=FEMALE_FRAME[r]
 bust=frame[3]*[1.,.32,.64,.94,1.25,1.54][v[17]] if female else 0.
 width=p[2]*slim*(frame[0] if female else 1.)*lerpf(1.,mass,.49)*lerpf(1.,muscle,.45)
 waist=p[3]*slim*(frame[1] if female else 1.)*pow(mass,1.48)
 var hip_gain=lerpf(1.,mass,.82)*(1.+build[4]+.048*Shape.delta(v[25]))
 width*=1.+build[2]+.045*Shape.delta(v[22])
 waist*=1.+build[3]+.052*Shape.delta(v[24])
 pelvis=p[4]*(frame[2] if female else 1.)*Shape.soften_gain(hip_gain,1.12,.122)
 thigh_depth=smoothstep(1.11,1.38,hip_gain+thigh+.25*(muscle-1.))
 skull=p[6]*(.957 if female else 1.)*[1.,1.086,.953,1.018][v[3]]
 jaw=p[5]*(.88 if female else 1.)*[1.,1.115,.897,1.04][v[3]]*[1.,.87,1.1][v[10]]
 if elf:
  head_width=skull*(.993 if female else 1.014)
  mandible=clampf(jaw*(1.365 if female else 1.357),head_width*.616,head_width*.873)
 elif shared_anatomy:
  head_width=skull*(.905 if female else .933)
  mandible=clampf(jaw*(1.019 if female else 1.081),.179,head_width*.916)
 var arm_gain=muscle*lerpf(1.,mass,.7)*(1.+.057*Shape.delta(v[28]))
 arm=p[7]*slim*Shape.soften_gain(arm_gain,1.20,.19)*(.86 if female else 1.)
 palm=p[8]*(.93 if female else 1.)*lerpf(1.,mass,.32)
 foot=p[9]*(.954 if female else 1.)
 skin=Color((STONE if r=="olongr" else Appearance.SKIN[r])[v[0]])
 hair=Color(choices(r,1)[v[1]])
 if r=="beastman":hair=skin.darkened(.29).lerp(hair,.24)
 if age>0 and r not in ["dragonkin","olongr"]:hair=hair.lerp(Color("dbd6cd"),age*.32)
 eye=Color(choices(r,2)[v[2]]).lerp(Color("bec4bd"),.09)
 light=skin.lerp(Color("f9dcbc"),.28)
 shade=skin.lerp(Color("321d31"),.31)
 ink=Color("281d2a")
 cloth=Color("414e62")
 seam=Color("8b877e")
 is_tail=r in ["dragonkin","demonkin","beastman"] and v[15]!=3
 for key in ["skin","hair","eye","light","shade","ink","cloth","seam"]:
  set(key,get(key).srgb_to_linear())
