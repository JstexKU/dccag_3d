extends RefCounted

const BUTTON=Rect2(908,74,114,38)
const APPLY=Rect2(726,548,410,58)
const CLEAR=Rect2(144,548,360,58)
var opened=false
var member=0
var branch=1
var armed=false
var feedback=""
var from_inspection=false

func available(g):
 return not (g.menu or g.start or g.preview>=0 or g.book>=0 or g.seed_entry or g.pack_open or g.pilot_open or g.journal or g.cycle_panel() or g.s.is_empty() or g.s.dead)

func pending(h):
 return h.level>=2 and not h.path and h.hp>0

func select(g,n):
 member=posmod(n,5)
 var h=g.s.party[member]
 branch=int(h.planned) if h.planned else (2 if h.path==1 else 1)
 armed=false
 feedback=""

func price(h):
 return int(h.tuition) if h.path else 0

func locked(g,h):
 if g.s.combat:return "В бою доступен только просмотр"
 if h.get("dead",false):return "Герой погиб · Память о нём в мемориале F11"
 if h.hp<=0:return "Герою нужно восстановление"
 if branch==h.path or (h.level<2 and branch==h.planned):return "Уже выбрано"
 if h.path and not h.guild:return "Для смены посетите гильдию"
 if price(h)>g.s.gold:return "Не хватает золота"
 return ""

func submit(g):
 var h=g.s.party[member]
 if locked(g,h)!="":return
 if not armed:
  feedback=""
  armed=true
  return
 g.step("path %d %d %d"%[member,branch,price(h)])
 feedback=g.s.result
 armed=false
 g.cue("ward",-14)

func card(i):
 return Rect2(144+504*i,275,488,196)

func handle(g,e):
 var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else KEY_NONE
 var click=e is InputEventMouseButton and e.pressed and e.button_index==1
 if not opened:
  if not available(g):return false
  if key!=KEY_F4:return false
  from_inspection=g.inspected>=0
  var idx=g.inspected if from_inspection else g.s.party.find_custom(pending)
  select(g,idx if idx>=0 else g.slot)
  opened=true
  return true
 if key in [KEY_ESCAPE,KEY_F4] or (click and Rect2(1084,64,70,50).has_point(e.position)):
  if armed and key==KEY_ESCAPE:armed=false;return true
  opened=false
  if from_inspection:
   g.district.update_world(0.)
   g.inspect_hero(member)
  return true
 for i in 5:
  if key==KEY_1+i or (click and Rect2(144+201*i,134,188,77).has_point(e.position)):
   select(g,i)
   return true
 if key in [KEY_UP,KEY_DOWN]:
  select(g,member+(1 if key==KEY_DOWN else -1))
 elif key in [KEY_LEFT,KEY_RIGHT] or (click and (card(0).has_point(e.position) or card(1).has_point(e.position))):
  branch=(1 if card(0).has_point(e.position) else 2) if click else 3-branch
  armed=false
  feedback=""
 elif key in [KEY_ENTER,KEY_SPACE] or (click and APPLY.has_point(e.position)):submit(g)
 elif key==KEY_BACKSPACE or (click and CLEAR.has_point(e.position)):
  var h=g.s.party[member]
  if h.planned and not g.s.combat:
   g.step("path %d 0 0"%member)
   feedback=g.s.result
   armed=false
 return true

func draw(g):
 var h=g.s.party[member]
 g.draw_rect(Rect2(0,0,1280,720),Color("050512c9"))
 g.box(Rect2(110,46,1060,620),g.GOLD,Color("111325ff"))
 g.txt("Пути отряда",144,105,34,g.GOLD)
 g.txt("Специализации    /    %d зол."%g.s.gold,662,99,18,g.IVORY,392,HORIZONTAL_ALIGNMENT_RIGHT)
 g.center("×",1118,104,28,g.GOLD,48)
 for i in 5:
  var x=144+201*i
  var ally=g.s.party[i]
  g.box(Rect2(x,134,188,77),g.GOLD if member==i else Color("524660"))
  g.draw_face(i,Rect2(x+8,144,56,56),ally.hp<=0)
  g.txt(ally.name,x+72,164,16,g.IVORY,111)
  var tag="Выбор" if pending(ally) else ("План" if ally.planned else ("Путь %d"%ally.path if ally.path else "Ур. %d"%ally.level))
  if ally.get("dead",false):tag="Погиб"
  elif ally.hp<=0:tag="Без сознания"
  g.txt(tag,x+72,190,14,g.GOLD if pending(ally) else g.JADE,112)
 g.txt("%s   ·   %s   ·   Ур. %d"%[h.name,h.role,h.level],145,252,20,g.IVORY,710)
 g.txt("Опыт   %d / %d"%[h.xp,h.need],861,252,16,g.JADE,274,HORIZONTAL_ALIGNMENT_RIGHT)
 for i in 2:
  var r=card(i)
  var p=h.paths[i]
  var x=r.position.x+22
  var c=g.JADE if i==0 else g.GOLD
  g.box(r,c if branch==i+1 else Color("544c65"),Color("19303b" if i==0 else "38273a") if branch==i+1 else g.INK)
  g.txt(p.Name,x,318,23,c,305)
  var tag="Активно" if h.path==i+1 else ("В плане" if h.planned==i+1 else ("◆" if branch==i+1 else ""))
  g.txt(tag,x+304,316,15,c,137,HORIZONTAL_ALIGNMENT_RIGHT)
  g.txt(p.Trigger,x,354,16,g.IVORY,446)
  g.draw_line(Vector2(x,373),Vector2(x+440,373),Color("555271"))
  var line=""
  var y=405
  for word in p.Effect.split(" "):
   if g.font.get_string_size(line+" "+word,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x>439:
    g.txt(line,x,y,16,g.IVORY,442)
    line=""
    y+=25
   line=(line+" "+word).strip_edges()
  g.txt(line,x,y,16,g.IVORY,442)
 var msg="Выбор можно отложить. Автопилот не назначит путь сам."
 if h.level<2:msg="План сработает на 2-м уровне после боя. До этого его можно отменить."
 if h.path:msg="Переобучение в гильдии   ·   "+("50 зол." if price(h) else "Первая смена бесплатно")
 if armed:msg="Подтвердите выбор   ·   "+h.paths[branch-1].Name
 g.center(feedback if feedback else msg,640,517,17,g.IVORY,982)
 var reason=locked(g,h)
 var label="В план" if h.level<2 else ("Сменить путь" if h.path else "Выбрать путь")
 if armed:label="Подтвердить"
 if h.path:label+="   ·   %d зол."%price(h)
 g.box(APPLY,g.GOLD if not reason else Color("574d5b"))
 g.center(reason if reason else label,931,585,18,g.GOLD if not reason else Color("c2b9c9"),390)
 if h.planned and not g.s.combat:
  g.box(CLEAR,g.JADE)
  g.center("Backspace   Отменить план",324,585,16,g.JADE,339)
 else:g.txt("Esc   Вернуться",146,585,17,g.JADE,440)
 g.center("1–5   Герой       ← →   Путь       Enter   Выбрать       F4   Закрыть",640,640,15,g.IVORY,960)
