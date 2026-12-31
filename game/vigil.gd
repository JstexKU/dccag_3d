extends RefCounted

const TIME_TO_CHOOSE=16.
const COPPER=Color("94704b")
const PALE=Color("f7e6bf")
const HONEY=Color("eac180")
const FOG=Color("b1bdbb")
const RUST=Color("ee956d")
const SAGE=Color("acccb7")
const NIGHT=Color("101415f7")
var tale=preload("res://tale.gd").new()
var letters=FontFile.new()
var selection=0
var remaining=0.
var held=false
var entered=0.

func _init():
 letters.load_dynamic_font(ProjectSettings.globalize_path("res://fonts/NotoSerif-Bold.ttf"))
 letters.antialiasing=TextServer.FONT_ANTIALIASING_GRAY

func label(g,text,x,y,size,c,width,align=HORIZONTAL_ALIGNMENT_LEFT):
 while size>14 and letters.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:size-=1
 g.draw_string(letters,Vector2(x+1,y+2),text,align,width,size,Color("060707"))
 g.draw_string(letters,Vector2(x,y),text,align,width,size,c)

func lozenge(g,p,r,c):
 # A shrinking sparkle collapses to a point at the ends of the cast.
 if r<.5:return
 g.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r*.74,p+Vector2.DOWN*r,p+Vector2.LEFT*r*.74]),c)

func rule(g,x,y,w,c):
 var middle=Vector2(x+w*.5,y)
 for sign_x in [-1,1]:
  var axis=Vector2.RIGHT*sign_x
  g.draw_line(middle+axis*16,middle+axis*w*.5,c,1.,true)
  lozenge(g,middle+axis*11,2.4,c)
 lozenge(g,middle,5.3,c)

func corners(g,r,c):
 for d in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(1,1)]:
  var p=r.get_center()+r.size*.5*d
  var x=Vector2(-d.x,0)
  var y=Vector2(0,-d.y)
  g.draw_polyline(PackedVector2Array([p+x*31,p,p+y*31]),c,1.8,true)
  g.draw_polyline(PackedVector2Array([p+x*17,p+x*8+y*8,p+y*17]),c,1.,true)
  lozenge(g,p+(x+y)*3,3.,c)

func crest(g,p,r,c):
 g.draw_arc(p,r,0,TAU,56,c,1.2,true)
 g.draw_arc(p,r*.82,0,TAU,56,Color(c,.6),1.,true)
 for i in 12:
  var a=Vector2.from_angle(PI*i/6.)
  g.draw_line(p+a*r*.92,p+a*r*(1.39 if i%3==0 else 1.12),c,1.2,true)
 for side in [-1,1]:
  var path=PackedVector2Array()
  for v in [Vector2(0,-.52),Vector2(.23,-.33),Vector2(.29,.1),Vector2(.47,.35),Vector2(0,.35)]:
   path.append(p+v*Vector2(side,1)*r)
  g.draw_polyline(path,c,1.8,true)
 lozenge(g,p+Vector2(0,r*.5),.124*r,c)

func embers(g,at,t,span=1.):
 for i in 62:
  var life=fposmod(t*(.094+.013*(i%9))+i*.618,1.)
  var p=at+Vector2((i*71%137-68)*span+life*36+sin(t*.72+i+life*3.)*life*68,-life*(228+i%7*34))
  var power=sin(PI*life)
  if i%4==0:g.glow(p,10.,Color(1.,.34,.08,.54*power))
  g.draw_line(p,p+Vector2(1,-1.7-i%3),Color(1.,.53+i%4*.09,.24,power*.94),1.2,true)

var black=false
const RISK=Rect2(970,346,207,32)

func change_risk(g):
 black=not black
 held=true
 selection=1
 g.cue("knell",-14)
 g.queue_redraw()

func open(g):
 black=false
 entered=g.t
 remaining=TIME_TO_CHOOSE
 selection=int(g.s.tale.auto)-1 if g.at_tale() else (int(g.s.site.auto)-1 if g.at_site() else 0)
 held=g.s.manual
 g.cue("knell",-5)

func option_rect(i):
 return Rect2(674,245+i*93,517,82)

func choose(g,i,timed=false):
 if timed and g.at_site():
  g.step("tick")
 elif black and g.at_bell() and g.s.vigil.stage=="bell" and i==1:
  g.step("bell black")
 else:
  g.step(("tale " if g.at_tale() else ("site " if g.at_site() else "bell "))+str(i+1))
 if g.at_site():
  held=true
  g.cue("knell",-12)
  g.queue_redraw()
  return
 g.cue("knell" if i==1 else "ward",-7)
 g.district.update_world(0.)
 g.queue_redraw()

func frame(g,dt):
 g.t+=dt
 g.district.update_world(dt)
 g.update_portraits()
 if not held:
  remaining-=dt
  if remaining<=0:
   black=false
   choose(g,int(g.s.tale.auto if g.at_tale() else (g.s.site.auto if g.at_site() else g.s.vigil.auto))-1,true)
 g.queue_redraw()

func offer(g,j):
 held=true
 selection=1
 g.step("offer "+str(j))
 g.queue_redraw()

func handle(g,e):
 if g.at_tale() and tale.input(g,self,e):return
 if e is InputEventKey and e.pressed and not e.echo:
  match e.keycode:
   KEY_1,KEY_2,KEY_3:choose(g,e.keycode-KEY_1)
   KEY_LEFT,KEY_RIGHT:
    if g.at_bell() and g.s.vigil.stage=="bell":change_risk(g)
    elif g.s.site.get("kind")=="altar":
     var shift=1 if e.keycode==KEY_RIGHT else -1
     for n in 5:
      var j=posmod(int(g.s.site.get("slot",0))+shift*(n+1),5)
      if g.s.party[j].hp>0:
       offer(g,j)
       break
   KEY_UP,KEY_DOWN:
    selection=posmod(selection+(1 if e.keycode==KEY_DOWN else -1),3)
    held=true
   KEY_ENTER,KEY_SPACE:choose(g,selection)
   KEY_M:
    black=false
    g.step("m")
    held=g.s.manual
    remaining=TIME_TO_CHOOSE
   KEY_P:
    if not g.s.manual:
     held=not held
     if not held:black=false
   KEY_ESCAPE:
    g.save_progress()
    g.menu_paused=false
    g.menu=true
    g.menu_index=0
    g.paused=true
   KEY_F5:g.save_progress()
 elif not g.at_tale() and (e is InputEventMouseMotion or e is InputEventMouseButton):
  if g.at_bell() and g.s.vigil.stage=="bell" and e is InputEventMouseButton and e.button_index==1 and e.pressed and RISK.has_point(e.position):
   change_risk(g)
   return
  if g.s.site.get("kind")=="altar" and e is InputEventMouseButton and e.button_index==1 and e.pressed:
   for j in 5:
    if Rect2(18+250*j,610,242,94).has_point(e.position):
     offer(g,j)
     return
  for i in 3:
   if not option_rect(i).has_point(e.position):continue
   selection=i
   if e is InputEventMouseButton and e.button_index==1 and e.pressed:choose(g,i)
   break
 g.queue_redraw()

func draw(g):
 if g.at_tale():
  tale.draw(g,self)
  return
 var v=g.s.vigil
 var site=g.s.site
 var encounter=g.at_site()
 var won=v.stage=="spoils"
 var lord=g.signs.data.lords[g.biome()]
 var info=site_info(g) if encounter else {}
 var glow_color=Color("6fecc8") if won else Color("ff8e31")
 if encounter:glow_color=info.color
 g.glow(Vector2(327,360),167.+9.*sin(g.t*3.),Color(glow_color,.36))
 embers(g,Vector2(326,474),g.t,2.8)
 g.draw_rect(Rect2(626,46,613,570),Color("07090bdc"))
 g.box(Rect2(630,50,605,560),COPPER,NIGHT)
 corners(g,Rect2(636,56,593,548),HONEY)
 if encounter:g.signs.sigil(g,Vector2(696,113),26,info.color,g.biome())
 else:crest(g,Vector2(696,113),26,HONEY)
 g.txt(g.NAMES[g.biome()].to_upper()+"     /     %02d"%g.s.floor if encounter else g.NAMES[g.biome()].to_upper()+"     /     "+("ПОБЕДА" if won else "ВЫЗОВ"),747,98,14,HONEY,409)
 label(g,info.title if encounter else (lord.seal if won else lord.name),745,141,37,PALE,459)
 rule(g,675,164,515,COPPER)
 var lines=["Вторая фаза при 50% здоровья    ·    "+lord.spell,"Волна    ·    "+lord.effect]
 if won:
  lines=["Печать останется у отряда при любом выборе.",lord.power]
  if v.etched:lines[0]="Чёрная печать даёт ещё +2 к инициативе отряда."
  if v.wins==0:lines=["Победа в походе из прошлой версии.","В новом походе можно получить печать."]
 elif black:lines[0]="Чёрный звон    ·    Здоровье ×2    /    Атака +75%"
 if encounter:lines=info.lines
 g.txt(lines[0],675,198,18,PALE,519)
 g.txt(lines[1],675,223,18,PALE,519)
 var choices=[
  ["Собрать пепел","Забрать 2 пепла и продолжить путь.",SAGE],
  ["Ударить в колокол","За победу — печать, 6 пепла и сердце. Риск — 2 пепла.",RUST],
  ["Открыть Врата","Вернуться с добычей и 2 пепла в столицу.",HONEY]]
 if won:choices=[
  ["Запечатать трофей","Сохранить 6 пепла и сердце. Остаться в подземелье.",SAGE],
  ["Дать клятву","Ещё 2 победы за 12 пепла и 2 сердца. Уход сожжёт ставку.",RUST],
  ["Открыть Врата","Сохранить 6 пепла и сердце. Вернуться в столицу.",HONEY]]
 if encounter:choices=info.choices
 elif not won:
  if v.wins>0:choices[1][1]="За победу — трофей, 6 пепла и сердце. Риск — 2 пепла."
  if black:
   choices[1][1]="Без падений — ещё сердце и +2 к инициативе."
   if g.s.party.any(func(h):return h.hp<=0):choices[1][1]="Есть павшие. Дополнительной награды не будет."
 for i in 3:
  var r=option_rect(i)
  var y=r.position.y
  var row=choices[i]
  var active=selection==i
  var fill=Color("3c221d") if i==1 else Color("23302d")
  g.box(r,row[2] if active else Color("534735"),fill if active else Color("171b1b"))
  if active:corners(g,r,row[2])
  if i==1 and not encounter and not won:
   var edge=RUST if black or RISK.has_point(g.get_local_mouse_position()) else FOG
   g.hud.inset(g,RISK,edge,black)
   g.center("← →   Чёрный звон" if black else "← →   Обычный звон",RISK.get_center().x,RISK.get_center().y+6,15,edge,RISK.size.x-10)
  lozenge(g,Vector2(708,y+41),22.,row[2])
  lozenge(g,Vector2(708,y+41),19.,Color("171818"))
  g.center(str(i+1),708,y+47,17,row[2],28)
  label(g,row[0],745,y+33,21,row[2],421)
  g.txt(row[1],745,y+61,15,PALE if active else FOG,433)
 var status="Вручную    ·    1   2   3     /     Enter    ·    M   Автопилот"
 if not g.s.manual:
  status="Решение за вами    ·    P   Продолжить отсчёт" if held else ("Авто  %d   через  %d с     ·     P   Без таймера"%[site.auto if encounter else v.auto,ceili(remaining)])
  if black:status="2   Вызов    ·    P   Вернуть обычный отсчёт"
  g.draw_rect(Rect2(675,541,515*remaining/TIME_TO_CHOOSE,2),HONEY)
 g.center(status,932,576,16,FOG,524)
 if not encounter and g.s.memory!="" and Time.get_ticks_msec()<g.note_until and g.note==g.s.memory and g.writing_error=="":
  g.center(g.note,630,35,17,HONEY,1096)
 g.box(Rect2(44,534,532,76),COPPER,NIGHT)
 if encounter:
  var advice=site.get("plan",info.advice) if not held else info.advice
  g.center(g.s.result if g.s.result!="" else advice,310,564,16,RUST if g.s.result!="" else PALE,500)
  g.center("Пепел  %d     ·     Сумка  %d / %d     ·     F3  Знаки"%( [v.ash,v.used,v.cap] ),310,590,15,HONEY,497)
 elif won:
  g.center("F11   Владыки    ·    Выбрать печать в столице",310,564,16,PALE,500)
  g.center("В столице   ·   6   Кузница    /    Q   Клеймо",310,590,15,HONEY,497)
 else:
  var tip=("Три героя" if black else "Два героя")+" или комбо срывают волну во II фазе."
  if v.candle:tip="Чёрная свеча поглотит первый удар по метке."
  g.center(tip,310,564,16,PALE,500)
  var mode="Ручной бой" if g.s.manual else "M   Вручную"
  g.center(mode+"    ·    Q   Прикрыть    ·    E   Отвести    ·    D   Щит",310,590,15,HONEY,497)
 g.party()
 if site.get("kind")=="altar" and site.has("slot"):
  corners(g,Rect2(18+250*site.slot,626,242,85),RUST)
 var fade=1.-smoothstep(0.,.39,g.t-entered)
 if fade>0.:g.draw_rect(Rect2(0,0,1280,720),Color(.02,.016,.012,fade*.75))

func mark(g,point,t):
 var pulse=.5+.5*sin(t*7.)
 var r=48+4*pulse
 var red=Color("ff683a")
 g.draw_set_transform(point,0,Vector2(1,.61))
 g.draw_circle(Vector2.ZERO,r,Color(.91,.18,.04,.12+.08*pulse))
 g.draw_arc(Vector2.ZERO,r,0,TAU,60,red,2.7,true)
 for i in 8:
  var a=PI*.25*i+t*.7
  g.draw_arc(Vector2.ZERO,r+7,a,a+.48,10,Color("f7ad72"),1.8,true)
  var v=Vector2.from_angle(a)
  g.draw_colored_polygon(PackedVector2Array([v*34,v*(r-3)+v.orthogonal()*4,v*(r-3)-v.orthogonal()*4]),red)
 g.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
 var tip=point-Vector2(0,109+4*pulse)
 lozenge(g,tip,16,red)
 lozenge(g,tip,13,Color("310f0b"))
 g.center("!",tip.x,tip.y+5,16,PALE,18)

func objective(g):
 var v=g.s.vigil
 if v.stage=="oath":
  var x=449 if g.s.combat else 504
  var y=181 if g.s.combat else 121
  g.box(Rect2(x,y,433,34),COPPER,NIGHT)
  g.center("Клятва   %d / 2      ·      На кону 6 пепла и сердце"%(2-int(v.remaining)),x+216,y+23,15,HONEY,422)
 elif v.stage=="hunt":
  g.box(Rect2(449,181,383,34),COPPER,NIGHT)
  g.center("Награда за победу   ·   Печать, 6 пепла и сердце",640,204,14,HONEY,377)
 elif not g.s.combat and v.candle:
  g.box(Rect2(753,121,268,34),COPPER,NIGHT)
  g.center("Чёрная свеча   ·   Зажжена",887,144,15,HONEY,256)

func site_info(g):
 var s=g.s.site
 var ash=g.s.vigil.ash
 var dim=Color("999797")
 match s.kind:
  "altar":
   return {"title":"Алтарь безымянных","color":Color("fc4555"),
    "lines":["Камень иссечён именами. Последняя строка","ещё пуста. Чью кровь запомнит этот алтарь?"],
    "choices":[
     ["Прочесть имена","Отряд сбросит до 12 стресса. Жертва не нужна.",SAGE],
     ["Вписать имя кровью","%s  ·  −%d HP, +25 стресса, +3 к атаке навсегда."%[s.name,s.cost] if s.hp>s.cost else "Ритуал смертелен. Нужен герой с запасом здоровья.",RUST if s.hp>s.cost else dim],
     ["Зажечь погребальный огонь","2 пепла  ·  Вдвое ослабит три попадания врагов.",HONEY if ash>=2 else dim]],
    "advice":"← →  Герой   ·   %s   ·   После обряда  %d из %d HP"%[s.name,s.hp-s.cost,s.hp] if s.hp>s.cost else "← →  Сменить героя   ·   Не хватает здоровья"}
  "trap":
   return {"title":"Костяной замок","color":Color("c4e358"),
    "lines":["Из скважины тянется серебряная нить.","Под крышкой блестят осколки кости."],
    "choices":[
     ["Срезать проволоку","Обезвредить ловушку, пожертвовав добычей.",SAGE],
     ["Поддеть пружину","Шанс %d%%  ·  Золото и вещь с этажа глубже."%s.chance if not s.full else "Нет места для добычи.",RUST if not s.full else dim],
     ["Засыпать замок пеплом","1 пепел  ·  Забрать добычу без риска." if not s.full else "Нет места для добычи.",HONEY if ash and not s.full else dim]],
    "advice":"Провал ранит каждого на 10–21 HP и даст 25 стресса."}
  _:
   return {"title":"Тайник смотрителя","color":Color("69e4ce"),
    "lines":["Под плитой тлеет последний уголь.","До обвала вы успеете забрать что-то одно."],
    "choices":[
     ["Снять печать","Забрать золото и снаряжение." if not s.full else "Нет места для добычи.",SAGE if not s.full else dim],
     ["Собрать прах","2 пепла  ·  Пригодится у алтаря или в кузнице.",HONEY],
     ["Испить живой воды","Вернуть каждому до 20% здоровья и маны.",SAGE]],
    "advice":"На развилке ищите костёр. За ним скрыт тайник."}
