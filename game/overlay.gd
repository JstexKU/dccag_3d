extends RefCounted

# A single overlay for the street, interiors, exploration and battle.
# Only this surface handles its hit rectangles, including the paused drawer.
const INK=Color("090e12f7")
const LINE=Color("886744")
const LIGHT=Color("ffe3ad")
const PALE=Color("eee6d4")
const SOFT=Color("b1c6c3")
const EMBER=Color("ff976a")
const MINT=Color("91e2ca")
const SYM=Color("e9b879")
const HELP=Rect2(1142,14,119,46)
const PACE=Rect2(927,14,70,46)
const AUTO=Rect2(998,14,140,46)
const PAUSE=Rect2(878,14,48,46)
const MOVE=Rect2(797,110,175,40)
const ATLAS=Rect2(779,13,143,45)
const BESTIARY=Rect2(925,13,174,45)
const BACK=Rect2(1106,13,140,45)
const BOOK=Rect2(19,12,395,59)
const HUB=Rect2(433,14,180,46)
const BAG=Rect2(620,14,117,46)
const GOALS=Rect2(743,14,122,46)
var chronicle=preload("res://chronicle.gd").new()
var opened=false
var selected=0
var shade=GradientTexture2D.new()
var hover_hero=-1

func _init():
 shade.gradient=Gradient.new()
 shade.gradient.colors=PackedColorArray([Color("040608fa"),Color("050809cc"),Color("05070b00")])
 shade.gradient.offsets=PackedFloat32Array([0.,.54,1.])
 shade.fill_to=Vector2(0,1)
 shade.width=8
 shade.height=144

func available(g):
 if not g.district or g.s.is_empty() or g.failure!="":return false
 return not (g.menu or g.start or g.preview>=0 or g.book>=0 or g.inspected>=0 or g.cycle_panel() or g.deciding() or g.camping() or g.s.dead or g.seed_entry or g.city_ui.opened or g.prefs_ui.opened or g.paths_ui.opened or g.signs.opened or g.journal or g.pack_open or g.pilot_open)

func entries(g):
 var rows=[]
 if not g.s.combat:
  rows.append(["F1","Дела столицы" if g.s.town else "Добыча и рецепты",KEY_F1])
  rows.append(["U","Рюкзак отряда",KEY_U])
  if g.s.reports:rows.append(["O","Итоги вылазки",KEY_O])
 rows.append_array([["T","Тактика отряда",KEY_T],["F4","Пути героев",KEY_F4],["F3","Полевой справочник",KEY_F3],["L","Журнал боя",KEY_L],["F9","Настройки",KEY_F9]])
 rows.append(["F11","Реликвии, узы и владыки",KEY_F11])
 return rows

func row(i):
 return Rect2(739,174+48*i,458,43)

func danger(g):
 return g.s.get("danger",{})

func warded(g,d):
 return g.s.get("wards",0)>0 and d.get("lord",0)>0 and d.get("flanks",0)!=0

func can_order(g):
 var d=danger(g)
 return d.has("main") and g.s.waiting and not d.safe and not g.s.vigil.candle

func dispatch(g,code):
 if code==KEY_F11:
  chronicle.show(g,true)
  return
 opened=false
 var key=g.prefs_ui.mapping.get(code,code)
 g.demo_key(key)
 g.queue_redraw()

func handle(g,e):
 if not opened and not available(g):return false
 var key=g.prefs_ui.translate(e).keycode if e is InputEventKey and e.pressed and not e.echo else KEY_NONE
 var click=e is InputEventMouseButton and e.pressed and e.button_index==1
 var pt=e.position if click else Vector2.ZERO
 if chronicle.opened:return chronicle.handle(g,e,key,click)
 if not opened and key==KEY_F11 and not g.paused:
  chronicle.show(g,false)
  return true
 if opened:
  var items=entries(g)
  if key in [KEY_ESCAPE,KEY_H] or (click and (pt.x<730 or pt.y<144 or pt.x>1235 or pt.y>668)):opened=false
  elif key in [KEY_UP,KEY_DOWN]:selected=posmod(selected+(1 if key==KEY_DOWN else -1),items.size())
  elif key in [KEY_ENTER,KEY_SPACE]:dispatch(g,items[selected][2])
  else:
   for i in items.size():
    if key==items[i][2] or (click and row(i).has_point(pt)):
     dispatch(g,items[i][2])
     return true
  g.queue_redraw()
  return true
 if g.paused:
  if click and PAUSE.has_point(pt):g.command("pause");return true
  return false
 if key==KEY_H or (click and (HELP.has_point(pt) or (not g.s.combat and GOALS.has_point(pt)))):
  selected=0
  opened=true
  g.queue_redraw()
  return true
 if can_order(g) and (key==KEY_E or (click and MOVE.has_point(pt))):
  if danger(g).canMove:g.command("rescue")
  return true
 if not click:return false
 if PAUSE.has_point(pt):g.command("pause")
 elif PACE.has_point(pt):g.command("speed")
 elif AUTO.has_point(pt):g.command("m")
 elif not g.s.combat and BAG.has_point(pt):dispatch(g,KEY_U)
 elif not g.s.combat and HUB.has_point(pt):dispatch(g,KEY_F1)
 elif BOOK.has_point(pt):
  if g.s.town:g.district.next_light()
  else:dispatch(g,KEY_F3)
 elif pt.y>=621 and pt.x>18 and pt.x<1262:
  g.orientation=0
  g.inspect_hero(clampi(int((pt.x-18)/250),0,4))
 else:return false
 return true

func inset(g,r,accent,on=false):
 var p=r.position
 var w=r.size.x
 var h=r.size.y
 var cut=7.
 var shape=PackedVector2Array([p+Vector2(cut,0),p+Vector2(w-cut,0),p+Vector2(w,cut),p+Vector2(w,h-cut),p+Vector2(w-cut,h),p+Vector2(cut,h),p+Vector2(0,h-cut),p+Vector2(0,cut)])
 g.draw_colored_polygon(shape,Color("2a2520f8") if on else Color("0d1114ef"))
 shape.append(shape[0])
 g.draw_polyline(shape,accent,1.15,true)

func key_label(g,r,text,col=SOFT):
 var on=r.has_point(g.get_local_mouse_position())
 if on:inset(g,r.grow(-1),LINE,true)
 g.center(text,r.get_center().x,r.get_center().y+6,16,LIGHT if on else col,r.size.x-6)

func title(g):
 var s=g.s
 var mouse=g.get_local_mouse_position()
 var c=SYM if s.town else Color(g.signs.data.regions[g.biome()].Tint)
 var heading=g.LABELS[int(s.phase)] if s.visit else ("Столица" if s.town else g.NAMES[g.biome()])
 var point=Vector2(48,39)
 g.draw_circle(point,24,INK)
 g.draw_arc(point,23,0,TAU,48,LINE,1.7,true)
 for j in 8:
  var axis=Vector2.from_angle(j*PI/4.)
  g.draw_line(point+axis*21,point+axis*27,c,1.2,true)
 if s.town:g.vigil.crest(g,point,15,SYM)
 else:g.center(str(int(s.floor)),48,46,19,LIGHT,39)
 g.vigil.label(g,heading,88,36,21,PALE,325)
 var line=g.district.period()+"   "+g.district.clock_text()+"     ·     %d зол."%s.gold if s.town else "F3    "+g.signs.data.regions[g.biome()].Hint
 if s.combat and g.biome()==9 and s.queue:line="F3    "+("Навык +35%" if int(s.queue[0].round)%2 else "Удар +35%    ·    враги +20%")
 g.txt(line,89,59,15,LIGHT if BOOK.has_point(mouse) else c,325)
 if not s.combat:
  key_label(g,HUB,"F1   "+("Сдать заказ" if s.city.ready and s.town else ("Лавки" if s.town else "Добыча")),LIGHT)
  key_label(g,BAG,"U   Рюкзак")
  key_label(g,GOALS,"Задания",LIGHT if s.done or s.city.ready or s.journey.ready else SOFT)
  for x in [616,740,871]:g.draw_line(Vector2(x,26),Vector2(x,50),LINE)
 else:timeline(g)
 if PAUSE.has_point(mouse):inset(g,PAUSE.grow(-2),LINE,true)
 for x in [896,905]:g.draw_rect(Rect2(x,29,4,16),LIGHT)
 key_label(g,PACE,"×"+str(int(g.speed)),PALE)
 key_label(g,AUTO,"M   "+("Вручную" if s.manual else "Автопилот"),MINT)
 inset(g,HELP,SYM if HELP.has_point(mouse) or s.party.any(g.paths_ui.pending) else LINE)
 for j in 3:g.draw_line(Vector2(1157,31+j*6),Vector2(1175,31+j*6),LIGHT,1.6,true)
 g.center("H   Ещё",1217,43,16,LIGHT,78)
 g.draw_line(Vector2(22,74),Vector2(1258,74),Color(LINE,.7),1.)
 g.vigil.lozenge(g,Vector2(640,74),4,SYM)
 if s.combat:return
 if not s.town:
  var tokens=[]
  if s.get("wards",0):tokens.append("Дозор ×%d"%s.wards)
  if s.shroud:tokens.append("Покров ×%d"%s.shroud)
  if s.vigil.candle:tokens.append("Чёрная свеча")
  if s.city.elixir==g.biome()+1:tokens.append("Настой −25%")
  if s.city.rumor==g.biome()+1:tokens.append("Слух")
  if tokens:g.txt("    ·    ".join(tokens),24,103,15,MINT,455)
  if s.vigil.stage=="oath":g.center("Клятва   %d / 2     ·     На кону 6 пепла и сердце"%(2-int(s.vigil.remaining)),640,102,16,LIGHT,466)
 if g.can_brand() and s.town and not s.visit:
  inset(g,g.FORGE_OFFER,LINE)
  g.center("6   Кузница    ·    Заклеймить оружие",1008,533,16,LIGHT,479)

func timeline(g):
 var order=g.action.order if g.action.has("order") and g.progress()<.82 else g.s.get("queue",[])
 if not order:return
 var mouse=g.get_local_mouse_position()
 var num=mini(6,order.size())
 var x0=640-24*(num-1)
 var hovering=-1
 g.txt("Р%d"%order[0].round,x0-77,45,15,SOFT,42)
 for i in num:
  var r=order[i]
  var p=Vector2(x0+i*48,37)
  var col=SYM if i==0 else (Color("83604c") if r.key>=0 else Color("507d78"))
  if mouse.distance_to(p)<22:col=LIGHT;hovering=i
  if i<num-1:g.draw_line(p,p+Vector2(48,0),LINE,1.)
  g.draw_circle(p,21,INK)
  if r.key<0:
   g.draw_texture_rect(g.faces[-1-int(r.key)].view.get_texture(),Rect2(p-Vector2(18,18),Vector2(36,36)),false)
  else:
   g.draw_circle(p,17,Color("452020"))
   g.center(str(int(r.key)),p.x,p.y+6,16,EMBER,29)
  g.draw_arc(p,20,0,TAU,36,col,2 if i==0 else 1,true)
  if i==0:g.vigil.lozenge(g,p+Vector2(0,24),4,LIGHT)
 if hovering>=0 and not danger(g).has("main"):
  var r=order[hovering]
  g.box(Rect2(450,79,381,36),LINE,INK)
  g.center(r.name+"    ·    "+r.intent,640,103,15,PALE,365)

func muster(g):
 g.draw_texture_rect(shade,Rect2(0,0,1280,137),false)
 g.vigil.crest(g,Vector2(50,38),20,SYM)
 g.vigil.label(g,"Отряд у Врат",87,46,24,PALE,238)
 if g.edit_mode:
  g.txt("1–5   Герой       A / D   Поворот       Enter   Готово",354,44,16,SOFT,629)
 else:
  g.txt("1–5   Изменить героя       R   Новый отряд",355,44,16,SOFT,408)
  key_label(g,ATLAS,"F6   Биомы")
  key_label(g,BESTIARY,"F7   Бестиарий")
  inset(g,BACK,LINE)
  key_label(g,BACK,"Esc   Меню",LIGHT)
  var city=Rect2(310,540,315,55)
  var gate=Rect2(650,540,320,55)
  inset(g,city,LINE,city.has_point(g.get_local_mouse_position()))
  inset(g,gate,SYM,true)
  key_label(g,city,"G   Войти в столицу",MINT)
  key_label(g,gate,"Enter   Начать вылазку",LIGHT)
 g.draw_line(Vector2(22,74),Vector2(1258,74),LINE)
 party(g)
 if g.edit_mode:g.creator_panel()
 else:hero_hint(g)

func party(g):
 var s=g.s
 var mouse=g.get_local_mouse_position()
 var d=danger(g)
 hover_hero=-1
 g.draw_set_transform(Vector2(0,720),0,Vector2(1,-1))
 g.draw_texture_rect(shade,Rect2(0,0,1280,140),false)
 g.draw_set_transform(Vector2.ZERO)
 g.draw_line(Vector2(22,624),Vector2(1258,624),LINE,1.)
 for i in 5:
  var h=s.party[i]
  var x=17+250*i
  var r=Rect2(x,628,241,85)
  var on=r.has_point(mouse)
  if on:hover_hero=i
  var active=(h.active and s.combat) or (g.start and g.edit_mode and i==g.slot)
  var hit=d.has("main") and (int(d.main)==i or int(d.flanks)&(1<<i)) and not g.s.vigil.candle
  var risk=hit and not (d.safe and d.main==i) and not (d.main!=i and (h.get("guard",false) or warded(g,d)))
  var accent=EMBER if risk else (LIGHT if active or on else LINE)
  if active or on or risk:
   g.draw_rect(r,Color(accent,.10))
   g.draw_line(Vector2(x+4,624),Vector2(x+237,624),accent,2.)
   g.vigil.lozenge(g,Vector2(x+119,624),6,accent)
  if i>0:g.draw_line(Vector2(x-5,645),Vector2(x-5,701),Color(LINE,.48))
  var p=Vector2(x+41,671)
  g.draw_circle(p,34,Color("10171c"))
  g.glow(p,47,Color(accent,.38))
  g.draw_texture_rect(g.faces[i].view.get_texture(),Rect2(p-Vector2(31,31),Vector2(62,62)),false,Color("767681") if h.hp<=0 else Color.WHITE)
  g.draw_arc(p,33,0,TAU,64,accent,1.65,true)
  g.draw_circle(p+Vector2(22,24),11,INK)
  g.center(str(int(h.level)),p.x+22,p.y+29,13,PALE,21)
  var hp=g.action.before[i] if s.combat and g.action.has("before") and g.progress()<g.IMPACT else h
  g.vigil.label(g,h.name,x+86,657,17,accent if active or risk else PALE,105)
  g.txt("%d"%maxi(0,hp.hp),x+188,657,16,Color("ff8a75") if hp.hp*3<hp.max else PALE,44,HORIZONTAL_ALIGNMENT_RIGHT)
  g.bar(x+86,666,146,7,hp.hp/hp.max,Color("ce5649"))
  g.bar(x+86,677,146,4,h.mp/maxf(1,h.mana),Color("68accc"))
  var state=h.get("state","") if s.combat else ""
  if not state and g.paths_ui.pending(h):state="F4   Выбор пути"
  if not state and h.stress>=70:state="Стресс %d"%h.stress
  if not state and not s.combat:state=h.role
  if active and not state:state="Ваш ход" if s.waiting else "Ход героя"
  if state:g.txt(state,x+86,701,13,EMBER if risk or h.stress>=70 else SOFT,149)
func hero_hint(g):
 var hovered=hover_hero
 var s=g.s
 if hovered>=0 and not opened and not g.paused:
  var h=s.party[hovered]
  var x=clampf(35+hovered*250,20,896)
  var pop=Rect2(x,473,364,138)
  inset(g,pop,LINE)
  g.vigil.label(g,h.name+"   ·   "+h.role,x+18,505,18,LIGHT,320)
  g.txt(h.lineage+"   ·   "+h.weapon,x+18,530,15,PALE,327)
  g.txt("%d / %d HP     %d / %d MP     Стресс %d"%[h.hp,h.max,h.mp,h.mana,h.stress],x+18,557,15,MINT,330)
  g.txt("Опыт %d / %d    ·    Зелья ×%d    ·    ПКМ   Осмотр"%[h.xp,h.need,h.potions],x+18,586,14,SOFT,330)

func panel(g):
 var s=g.s
 var j=s.journey
 g.draw_rect(Rect2(0,0,1280,720),Color("03070bc4"))
 var rect=Rect2(45,48,1190,624)
 g.box(rect,LINE,INK)
 g.vigil.corners(g,rect.grow(-8),SYM)
 g.vigil.crest(g,Vector2(99,101),20,SYM)
 g.vigil.label(g,"Походный журнал",143,113,31,PALE,504)
 g.txt("Пауза     ·     H / Esc   Назад",891,106,16,SOFT,299,HORIZONTAL_ALIGNMENT_RIGHT)
 g.vigil.rule(g,89,138,1098,LINE)
 var b=s.city.bounty
 var contract="Заказов нет   ·   Спросите Марту в таверне"
 if b.Land>0:contract="%s    %d / %d    ·    +%d зол."%[g.NAMES[int(b.Land)-1],b.Done,b.Need,b.Price]
 if s.city.ready:contract="Трофей добыт   ·   Вернитесь к Марте"
 var goods=s.city.cargo
 var loot="Вложено %d зол.   ·   %s   ·   Ур. %d"%[j.investment,j.rank,j.level] if s.town else "%s ×%d    ·    Трофеи ×%d"%[s.city.material,goods.Ore,goods.Relics]
 var quests=[["Гильдия",("Забрать награду" if s.done else "%s    %d / %d"%[s.quest,s.count,s.required])+"    ·    +%d зол."%s.reward],["Таверна",contract],["Поручение Корвина",j.task if j.task else "В гильдии можно взять поручение"],["Столица" if s.town else "Добыча этой земли",loot]]
 for i in quests.size():
  var y=186+82*i
  g.vigil.lozenge(g,Vector2(96,y-7),5,SYM)
  g.vigil.label(g,quests[i][0],115,y,19,SYM,531)
  g.txt(quests[i][1],115,y+29,17,PALE,543)
 g.draw_line(Vector2(701,167),Vector2(701,627),LINE)
 g.txt("Золото  %d    ·    Еда  %d    ·    Пепел  %d    ·    Сердца  %d"%[s.gold,s.food,s.vigil.ash,s.vigil.hearts],91,515,16,MINT,588)
 var guide=["1–9   Идти к зданию      F   Карта      N   Время","Стрелки   Идти     J   Парк     Колесо   Масштаб"]
 if s.visit:guide=["E   К управляющему      Esc   Выйти","Нажмите на гостя за столом для разговора"]
 if not s.town:guide=["Стрелки   Идти      C   Привал      X   Выйти у лестницы","F1   Добыча      F3   Условия боя и свойства рас"]
 if s.combat:guide=["Q   Прикрыть цель      E   Отвести её за 5 MP","Красный круг — цель, оранжевый — волна. D   Щит"]
 g.txt(guide[0],91,561,16,SOFT,580)
 g.txt(guide[1],91,589,16,SOFT,580)
 g.txt(s.promise if s.promise else "P   Пауза     Tab   Скорость     B   Музыка     V   Звуки",91,622,15,MINT if s.promise else SOFT,574)
 var items=entries(g)
 for i in items.size():
  var r=row(i)
  var on=selected==i or r.has_point(g.get_local_mouse_position())
  if on:inset(g,r,LINE,true)
  else:g.draw_line(r.position+Vector2(0,44),r.end,Color(LINE,.48))
  g.txt(items[i][0],r.position.x+22,r.position.y+28,16,SYM,53)
  g.txt(items[i][1],r.position.x+83,r.position.y+28,18,LIGHT if on else PALE,337)
 g.txt("↑ ↓   Выбор      Enter   Открыть",783,636,16,SOFT,370)

func threat(g):
 var d=danger(g)
 if not d.has("main"):return
 var h=g.s.party[int(d.main)]
 var order=g.s.get("queue",[])
 var turns=order.find_custom(func(r):return r.key==d.attacker)
 var short=d.name+("   II" if d.rage else "")+"   →   "+h.name
 var line="Волна   ·   "+d.effect.to_lower()+"    /    D   Щит"
 var tone=EMBER
 var rite=d.get("lord",0)>0 and d.rage
 if rite:
  line="Срыв волны   ·   Атаки разных героев %d/%d или комбо"%[d.hits,d.need]
  if d.broken:line="Волна сорвана   ·   Удар остаётся";tone=MINT
  elif not d.flanks:line="Только прямой удар"
 if g.s.vigil.candle:line="Свеча поглотит удар и волну";tone=MINT
 elif warded(g,d):
  line="Огонь дозора гасит волну   ·   "+("Цель в укрытии" if d.safe else "Удар остаётся")
  tone=MINT if d.safe else EMBER
 elif d.safe:
  line="Цель в укрытии" if not d.flanks else ("Цель в укрытии   ·   Срыв волны %d/%d"%[d.hits,d.need] if rite else "Цель в укрытии    ·    Волна остаётся")
  tone=MINT
 elif not g.s.manual and not rite:line+="     ·     M   Взять управление"
 var area=Rect2(308,93,664,72)
 inset(g,area,Color(tone,.75))
 g.vigil.lozenge(g,Vector2(337,129),12,tone)
 var width=419 if can_order(g) else 594
 g.vigil.label(g,short,359,123,20,tone,width)
 g.txt(line,359,148,15,PALE,width)
 if can_order(g):
  inset(g,MOVE,LINE,MOVE.has_point(g.get_local_mouse_position()) and d.canMove)
  g.center("E   Отвести · 5 MP" if d.canMove else "Нужно 5 MP",884,136,16,LIGHT if d.canMove else SOFT,165)
 elif turns==0:g.vigil.lozenge(g,Vector2(950,128),6,tone)
 if area.has_point(g.get_local_mouse_position()) and not MOVE.has_point(g.get_local_mouse_position()):
  var effect=g.s.journey.warning.split("  →  ")[0]
  g.box(Rect2(352,168,571,33),LINE,INK)
  g.center(effect,638,191,15,PALE,552)

func status(g):
 var s=g.s
 if s.dead or g.paused:return
 var text=""
 var voice=s.get("voice",{})
 var speak=voice and not s.manual and not g.paused
 if s.combat:
  threat(g)
  if s.waiting:
   g.draw_commands()
   return
  var queue=g.action.order if g.action.has("order") and g.progress()<.82 else s.get("queue",[])
  if queue:
   var r=queue[0]
   text=r.name+"    ·    "+r.intent
   if r.key<0:text=r.name+"    ·    Ход героя"
  if speak and voice.age<=1:text=voice.name+"    ·    «"+voice.line+"»"
  if not g.action.is_empty() and g.action.get("finish",false) and g.progress()>=g.IMPACT:
   text="Последний удар"
   if g.action.get("slain",false):text=g.signs.data.lords[g.biome()].name+"    /    Печать освобождена"
  elif not g.action.is_empty() and g.progress()>=g.IMPACT and s.get("events"):
   for ev in s.events:
    if ev.Kind=="ascend":text="Вторая фаза    /    "+dossier(g).effect;break
    if ev.Kind=="sunder":text="Волна сорвана    /    "+ev.From;break
    if speak and voice.age<=1 and ev.Kind not in ["candle","evade","crit"]:continue
    if ev.Kind in ["skill","crit","blast","shatter","guard","evade","rescue","candle","heal","block","miss","dodge","guarded","retaliate"]:
     text=ev.From+"    ·    "+g.KINDS.get(ev.Kind,ev.Kind)+"    ·    "+ev.To
 elif s.town:
  if s.visit:
   if not s.manual:text="M   Взять управление"
   elif g.trading:
    text="↑ ↓   Выбор      Enter   Подтвердить      Q   "+g.SPECIAL[int(s.phase)]+"      Esc   В зал"
    if g.orders_open:text="↑ ↓   Выбор     Enter   Заказать     Q / Esc   Основные услуги"
    elif s.phase==0:text+="      Tab   Купить / продать"
    elif s.phase==5:text+="      ← →   Чары"
   else:text="E   К управляющему       ·       Esc   На улицу"
  elif g.t<g.street_until:text=g.chat
  elif s.goal>=0:text="Отряд идёт    ·    "+(g.LABELS[int(s.goal)] if s.goal<9 else "Набережная")
  elif s.manual:text="1–9   К зданию       ·       F   Обзор       ·       N   Время суток"
  else:text="Отряд готовится к походу     ·     M   Взять управление"
 else:
  if s.get("near") and g.writing_error=="":
   g.atlas.choices(g)
   return
  if g.atlas.following:text="По отмеченному пути   ·   Esc   Остановиться"
  elif s.manual:text="Стрелки   Идти       ·       C   Привал       ·       X   У лестницы"
  elif speak:text=voice.name+"    ·    «"+voice.line+"»"
  else:text="M   Взять управление"
 if not s.combat and s.result!="" and not (s.visit and g.trading):text=s.result
 if g.writing_error!="":text=g.writing_error
 elif not s.combat and not g.trading and g.t>=g.street_until and Time.get_ticks_msec()<g.note_until:text=g.note
 if text!="":
  var w=clampf(g.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+70,238,1160)
  var r=Rect2(640-w*.5,570,w,39)
  inset(g,r,Color(LINE,.7))
  g.center(text,640,595,16,PALE,w-25)

func draw(g):
 g.draw_texture_rect(shade,Rect2(0,0,1280,137),false)
 title(g)
 party(g)
 status(g)
 hero_hint(g)
 if not opened and not g.paused:
  var mouse=g.get_local_mouse_position()
  var hint=""
  if PAUSE.has_point(mouse):hint="P   Пауза"
  elif PACE.has_point(mouse):hint="Tab   Сменить скорость"
  elif AUTO.has_point(mouse):hint="M   Сменить управление"
  elif HELP.has_point(mouse):hint="H   Журнал и команды"
  if hint:
   inset(g,Rect2(1002,78,256,37),LINE)
   g.center(hint,1130,102,15,LIGHT,238)
 if chronicle.opened:chronicle.draw(g)
 elif opened:panel(g)

func dossier(g):
 return g.signs.data.lords[g.biome()]

func lord_plate(g,h,p,plate,at):
 var l=dossier(g)
 var live=h
 if g.action and g.progress()>=g.IMPACT:
  if not g.s.enemies or g.s.enemies[0].id!=h.id:return
  live=g.s.enemies[0]
 var color=Color("f68cb3") if h.black else (Color(l.hue) if live.second else LIGHT)
 var x=p.x
 var y=plate.position.y
 var over=Rect2(plate.position,Vector2(plate.size.x,p.y-y+8)).has_point(g.get_local_mouse_position())
 inset(g,plate,color if h.target or over else LINE)
 g.vigil.lozenge(g,Vector2(x-124,y+20),14,color)
 g.vigil.lozenge(g,Vector2(x-124,y+20),12,INK)
 g.center("II" if live.second else "I",x-124,y+25,14,color,22)
 g.vigil.label(g,h.name,x-101,y+21,17,color,192)
 g.txt("%d / %d"%[live.hp,h.max],x+72,y+20,13,PALE,66,HORIZONTAL_ALIGNMENT_RIGHT)
 g.bar(x-100,y+29,237,6,float(live.hp)/h.max,EMBER if live.second else Color("bd413a"))
 g.vigil.lozenge(g,Vector2(x+18,y+32),5,LIGHT)
 if h.black:
  var bonus="Испытание сорвано" if live.fallen else "Без падений   ·   Сердце +1"
  var tone=SOFT if live.fallen else color
  inset(g,Rect2(x-120,y+43,240,23),LINE)
  g.center(bonus,x,y+60,14,tone,232)
 if h.target and g.s.waiting:
  g.draw_arc(at,52+sin(g.t*5)*3,0,TAU,48,color,2,true)
  g.vigil.lozenge(g,at+Vector2(0,20),7,color)
 var hint=live.get("state","")
 var combo=live.get("combo","")
 if g.signs.COMBO.has(combo) and g.s.waiting:hint=g.signs.COMBO[combo]+"    "+hint
 if hint!="":
  var w=clampf(g.font.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+30,91.,304.)
  inset(g,Rect2(x-w*.5,p.y+37,w,25),LINE)
  g.center(hint,x,p.y+55,15,MINT,w-12)
