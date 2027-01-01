extends "res://halls_review.gd"

var current=0
var state=1
var clock=0.
var stopped=false
var focus=0
var layer_id=0
var weights=false
var slow=false
var axes
var show_axes=false
var armor=true
var yaw=2.09 if "--dragonkin" in OS.get_cmdline_user_args() else .47
var size=3.35
var vertical=1.04
var actor
var scene
var caption
var previous={}
var elapsed=0.
var review=-1
var leather="--leather" in OS.get_cmdline_user_args()
var heavy="--heavy" in OS.get_cmdline_user_args()
var robes="--robes" in OS.get_cmdline_user_args()
var fitting=leather or heavy or robes
var profession=8 if "--all-fit" in OS.get_cmdline_user_args() else 7 if "--monk" in OS.get_cmdline_user_args() else (5 if robes else (2 if heavy else 0))
var armed=true
const ROLES=["ranger","rogue","tank","warrior","paladin", "mage", "warlock", "monk", "bard", "cleric"]
const LABELS=["Следопыт","Разбойник","Танк","Воин","Паладин", "Маг", "Чернокнижник", "Монах", "Бард", "Клирик"]
var leg_cut=0
const LEGS=[["Плотные гетры", "Походные поножи", "Кожаные сапоги", "Следопытские краги"], ["Краги", "Плотные гетры", "Мягкие сапоги", "Поножи бесшумности"], ["Наголенники", "Шарнирные поножи", "Латные поножи", "Протекторы цитадели"], ["Чешуйчатые гетры", "Чулки", "Пластины", "Поножи витязя"], ["Латные чулки", "Наголенники веры", "Поножи крестоносца", "Протекторы Света"], ["Обмотки", "Штаны чародея", "Ленты левитации", "Поножи эфира"], ["Тёмные обмотки", "Брюки еретика", "Ленты скверны", "Поножи Погибели"], ["Тканевые обмотки", "Сандалии монаха", "Мягкие поножи", "Поступь Ветра"], ["Пёстрые чулки", "Туфли акробата", "Кожаные штаны", "Сапоги Пилигрима"], ["Наголенники веры", "Сапоги паломника", "Инквизиторские сапоги", "Наколенники света"]]
var cut=1
var hat=false
const COATS=[
 ["Кожаный колет","Бригантина следопыта","Куртка зверолова","Дублет Василиска"],
 ["Колет","Гамбезон","Куртка теневика","Плащ ассасина"],
 ["Бригантина","Полудоспех","Кираса бастиона","Панцирь цитадели"],
 ["Хауберк","Кираса ярости","Чешуйчатый доспех","Нагрудник витязя"],
 ["Кольчуга веры","Латы храмовника","Броня Солнца","Панцирь Искупителя"], ["Роба ученика", "Мантия чародея", "Одеяние эфира", "Астральная мантия"], ["Культистская роба", "Ритуальная мантия", "Роба праха", "Облачение Бездны"], ["Простая ряса", "Ряса ветра", "Одеяние кулака", "Доспех Спокойствия"], ["Шёлковый дублет", "Колет музыканта", "Мантия менестреля", "Бархатный наряд"], ["Сутана", "Хабит инквизитора", "Пресвитерский панцирь", "Священный доспех"]]

const MODES=["Стойка","Ходьба","Атака"]
const SPECIES=["human","elf","dwarf","demonkin","dragonkin","beastman","olongr"]
const NAMES_RU=["Человек","Эльф","Дварф","Демонит","Драконид","Зверолюд","Олонгр"]
const JOBS=["rogue","warrior","ranger","warrior","warrior","cleric","tank","ranger"]
const FORMS=[1,1,1,3,3,2,3,4]

func run():
 for race in SPECIES:
  if "--"+race in OS.get_cmdline_user_args():
   current=2*SPECIES.find(race)
   break
 game.visible=false
 game.set_process_input(false)
 game.set_process_unhandled_input(false)
 scene=game.district
 scene.update_world(0.)
 scene.ring.visible=false
 for i in range(1,scene.actors.size()):scene.actors[i].root.visible=false
 actor=scene.actors[0]
 var layer=CanvasLayer.new()
 root.add_child(layer)
 var strip=ColorRect.new()
 strip.color=Color("090e18e6")
 strip.position=Vector2(0,612)
 strip.size=Vector2(1280,108)
 layer.add_child(strip)
 caption=Label.new()
 caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 caption.size=strip.size
 caption.add_theme_color_override("font_color",Color("ffe3aa"))
 caption.add_theme_font_size_override("font_size",15 if fitting else 17)
 strip.add_child(caption)
 if "--review" in OS.get_cmdline_user_args():review=0
 select()
 process_frame.connect(frame)

var body_id=0
var linen_id=0
var bust_id=0
var dragon_tail=0
var mineral_crest=-1
func select():
 var race=SPECIES[current/2]
 var race_id=scene.Anatomy.Design.RACES.find(race)
 var sex=current%2
 var job=ROLES[profession] if fitting else JOBS[current%8]
 var d=scene.Wardrobe.sample(job,cut if fitting else FORMS[current%8],1,0)
 if fitting and leg_cut:d.kit[7]=leg_cut
 if not armed:d.kit[0]=-1
 if not hat:d.kit[1]=-1
 if not armor:
  d.kit[2]=-1
  d.kit[3]=-1
 scene.travel_gear.restore(actor)
 scene.Anatomy.release_motion(actor)
 actor.signature=""
 actor.erase("figure_key")
 var picks=scene.Anatomy.Design.sample(race_id,sex)
 if race=="dragonkin":picks[15]=dragon_tail
 if race=="olongr" and mineral_crest>=0:picks[13]=mineral_crest
 picks[16]=mini(body_id,7 if sex else 6)
 picks[17]=bust_id
 picks[19]=linen_id
 scene.dress(actor,race,sex,job,d.skin,d.kit,0,picks,d.parts)
 for side in ["L","R"]:
  var fore=actor["Elbow"+side]
  if layer_id in [1,3,4]:actor["wrist"+side].material_override=null
  if layer_id in [1,2,4]:actor["cuff"+side].hide()
  if layer_id in [1,2,3]:
   fore.material_overlay=null
   actor["Sleeve"+side].material_overlay=null
   actor["Sleeve"+side].material_override=null
   fore.get_active_material(0).set_shader_parameter("sleeve_hem",1.)
   actor["plate"+side].hide()
  if weights:
   var mat=actor["carpus"+side][0]
   var values=[]
   for key in ["side","wrist_size","length_arm"]:values.append(mat.get_shader_parameter(key))
   mat.shader=preload("res://inspect_wrist.gdshader")
   mat.set_shader_parameter("side",values[0])
   mat.set_shader_parameter("wrist_size",values[1])
   mat.set_shader_parameter("length_arm",values[2])
 mode()

func mode():
 scene.Anatomy.reset_motion(actor)
 if state==2:
  scene.travel_gear.restore(actor)
  scene.Anatomy.release_hands(actor)
 else:
  scene.travel_gear.stow(actor)
  scene.Anatomy.hands(actor)
 label()

func label():
 describe()
 caption.text+="\nG Кисть/рука   U Слой · %s   Y Веса   X Оси   T ×¼   . Шаг   F1–F7 Раса   F8 Пол" % ["Комплект","Без экипировки руки","Перчатка","Наруч","Рукав"][layer_id]
 caption.text+="\nM Телосложение · %s    I Бельё · %s    O Объём груди · %s"%[scene.Anatomy.Design.Shape.NAMES[current%2][mini(body_id,7 if current%2 else 6)],scene.Anatomy.Design.choices("",19)[linen_id],scene.Anatomy.Design.choices("",17)[bust_id]]
 if SPECIES[current/2]=="dragonkin":
  caption.text+="    R Хвост · "+scene.Anatomy.Design.choices("dragonkin",15)[dragon_tail]
 elif SPECIES[current/2]=="olongr":
  caption.text+="    R Гребень · "+scene.Anatomy.Design.choices("olongr",13)[actor.design.cut]
func describe():
 if fitting:
  caption.text="%s · %s    /    %s    /    %d. %s    /    %s%s\n1–8 Герой   C Класс   Q/E Набор   L Ноги   H Убор   V Оружие   B Броня   Tab Поза   ← → Поворот   ↑ ↓ Зум   W/S Высота   Пробел Пауза   Esc Выход"%[NAMES_RU[current/2],"Ж" if current%2 else "М",LABELS[profession],cut,COATS[profession][cut-1]+" · "+LEGS[profession][(leg_cut if leg_cut else cut)-1] if armor else "Без брони",MODES[state]," · Пауза" if stopped else ""]
  return
 caption.text="%s   ·   %s   ·   %s   ·   %s%s\n1–8   Герой       ← →   Поворот       ↑ ↓   Масштаб       W / S   Высота       Tab   Движение       B   Броня       Пробел   Пауза       Esc   Выход"%[NAMES_RU[current/2],"Ж" if current%2 else "М",MODES[state],"В броне" if armor else "Без брони","   ·   Пауза" if stopped else ""]

func pressed(key):
 var held=Input.is_key_pressed(key)
 var edge=held and not previous.get(key,false)
 previous[key]=held
 return edge

func frame():
 var now=Time.get_ticks_msec()*.001
 var dt=clampf(now-elapsed,0.,.065)
 elapsed=now
 if pressed(KEY_ESCAPE):quit();return
 for i in 8:
  if pressed(KEY_1+i):current=i;select()
 if fitting:
  if pressed(KEY_C):profession=(profession+1)%ROLES.size();select()
  if pressed(KEY_V):armed=not armed;select()
  if pressed(KEY_L):leg_cut=(leg_cut if leg_cut else cut)%4+1;select()
  if pressed(KEY_Q):leg_cut=0;cut=posmod(cut-2,4)+1;select()
  if pressed(KEY_E):leg_cut=0;cut=cut%4+1;select()
  if pressed(KEY_H):hat=not hat;select()
 if pressed(KEY_TAB):state=(state+1)%3;mode()
 if pressed(KEY_M):body_id=(body_id+1)%(8 if current%2 else 7);select()
 if pressed(KEY_I):linen_id=(linen_id+1)%5;select()
 if pressed(KEY_O):bust_id=(bust_id+1)%6;select()
 if pressed(KEY_B):armor=not armor;select()
 if pressed(KEY_R):
  match SPECIES[current/2]:
   "dragonkin":
    dragon_tail=(dragon_tail+1)%scene.Anatomy.Design.choices("dragonkin",15).size()
    select()
   "olongr":
    mineral_crest=(actor.design.cut+1)%scene.Anatomy.Design.choices("olongr",13).size()
    select()
 if pressed(KEY_SPACE):stopped=not stopped;label()
 yaw+=dt*2.*(int(Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_LEFT)))
 size=clampf(size+dt*2.*(int(Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_UP))),.85,4.6)
 vertical=clampf(vertical+dt*(int(Input.is_key_pressed(KEY_W))-int(Input.is_key_pressed(KEY_S))),.22,2.1)
 if pressed(KEY_U):layer_id=(layer_id+1)%5;select()
 if pressed(KEY_Y):weights=not weights;select()
 if pressed(KEY_G):focus=(focus+1)%5
 if pressed(KEY_X):show_axes=not show_axes
 if pressed(KEY_T):slow=not slow
 if pressed(KEY_PERIOD):
  stopped=true
  clock+=1./60.
  label()
 for id in 7:
  if pressed(KEY_F1+id):current=id*2+current%2;select()
 if pressed(KEY_F8):current=current^1;select()
 if not stopped:clock+=dt*(.25 if slow else 1.)
 if review>=0:
  if review>=SPECIES.size()*6:print("PASS 14 figures, 3 poses");quit();return
  state=review%3
  current=review/3
  if fitting:
   profession=5+current%3 if robes else (2+current%3 if heavy else current%2)
   cut=[4,1,3,2,3,4,3,4][current%8] if heavy else [1,2,3,4,2,3,1,4][current%8]
   leg_cut=cut%4+1
   hat=current in [2,5,7]
  clock=.61
  if state==0:select()
  else:mode()
  review+=1
 var target=Vector3(45,vertical,28)
 scene.camera.size=size
 scene.camera.position=target+Vector3(0,.61,3.8)
 scene.camera.look_at(target)
 actor.root.rotation=Vector3(0,yaw,0)
 actor.root.position=Vector3(45,.05,28)
 actor.amount=1. if state==1 else 0.
 actor.phase=clock*5.7
 actor.wristL.rotation=actor.gripL
 actor.wristR.rotation=actor.gripR
 if state==2:
  scene.place(actor,scene.camera.unproject_position(actor.root.position),yaw,0.)
  actor.root.position=Vector3(45,.05,28)
  scene.HeroMotion.combat(actor,actor.weapon,fposmod(clock/1.41,1.),game.IMPACT,"",0.,false)
 else:
  scene.HeroMotion.walk(actor)
  if state==0:scene.HeroMotion.idle(actor,clock,current,1.)
  scene.carry(actor,sin(actor.phase)*actor.amount,sin(clock))
 scene.ArmorFit.shoulders(actor)
 if focus:
  var hand=actor.wristL if focus%2 else actor.wristR
  var center=hand.global_position
  if focus>=3:center=center.lerp(hand.get_parent().global_position,.36)
  scene.camera.size=size*(.28 if focus>=3 else .15)
  scene.camera.position=center+Vector3(0,.61,3.8)
  scene.camera.look_at(center)
 if show_axes:markers(actor.wristR if focus in [2,4] else actor.wristL)
 elif axes:axes.hide()
 for mat in actor.eyes:mat.set_shader_parameter("blink",scene.HeroMotion.blink(clock,current))
 for cloth in actor.fabric:cloth.set_shader_parameter("motion",Vector4(clock*2.8,actor.phase,actor.amount,0.))
 if review in [2,6,8,11,14,17,20,23]:save_frame(review)

func save_frame(frame_id):
 await RenderingServer.frame_post_draw
 var path=OS.get_environment("SHOTS").path_join("inspect-%02d.png"%frame_id)
 root.get_texture().get_image().save_png(path)

func markers(w):
 if not axes:
  axes=MeshInstance3D.new()
  axes.mesh=ImmediateMesh.new()
  var mat=StandardMaterial3D.new()
  mat.vertex_color_use_as_albedo=true
  mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  mat.no_depth_test=true
  axes.material_override=mat
  scene.add_child(axes)
 axes.show()
 var m=axes.mesh
 m.clear_surfaces()
 m.surface_begin(Mesh.PRIMITIVE_LINES)
 var fore=w.get_parent()
 var joint=fore.to_global(scene.HeroMotion.Grasp.pivot(w))
 m.surface_set_color(Color.WHITE)
 for v in [fore.global_position,joint,joint,w.global_position]:m.surface_add_vertex(scene.to_local(v))
 for i in 3:
  m.surface_set_color([Color.RED,Color.GREEN,Color.CYAN][i])
  m.surface_add_vertex(scene.to_local(w.global_position))
  m.surface_add_vertex(scene.to_local(w.global_position+w.global_basis[i].normalized()*.19))
 m.surface_end()
