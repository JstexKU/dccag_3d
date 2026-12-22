extends RefCounted

const NIGHT=Color("090e12fb")
const COPPER=Color("896441")
const GOLD=Color("edc07e")
const IVORY=Color("f9eccf")
const FAINT=Color("acbfc2")
const COOL=Color("92d9c1")
const HOT=Color("ff976a")
const TABS=["Реликвии","Узы отряда","Летопись"]
const USE=Rect2(686,518,388,54)
const BACK=Rect2(1086,58,108,58)
var opened=false
var page=0
var cursor=0
var info={}
var from_journal=false

func show(g,inside):
 info=g.bridge("chronicle")
 opened=true
 from_journal=inside
 page=0
 cursor=maxi(0,int(info.worn)-1)
 g.hud.opened=true
 g.queue_redraw()

func tab(i):
 return Rect2(371+i*220,62,212,50)

func row(i):
 return Rect2(95,163+i*39,421,36)

func go(g,n):
 page=posmod(n,3)
 cursor=maxi(0,int(info.worn)-1) if page==0 else 0
 if page==1:
  var active=info.bonds.find_custom(func(b):return b.rank!=0)
  if active>=0:cursor=active

func handle(g,e,key,click):
 var pt=e.position if click else Vector2.ZERO
 var wheel=e is InputEventMouseButton and e.pressed and e.button_index in [4,5]
 if key in [KEY_ESCAPE,KEY_H,KEY_F11] or (click and BACK.has_point(pt)):
  opened=false
  g.hud.opened=from_journal and key not in [KEY_H,KEY_F11]
 elif key in [KEY_TAB,KEY_LEFT,KEY_RIGHT]:go(g,page+(-1 if key==KEY_LEFT else 1))
 elif key in [KEY_UP,KEY_DOWN] or wheel:
  var count=[11,10,maxi(0,info.entries.size()-9) if info.entries else 0][page]
  var shift=1 if key==KEY_DOWN or (wheel and e.button_index==5) else -1
  cursor=clampi(cursor+shift,0,count) if page==2 else posmod(cursor+shift,count)
 elif (key in [KEY_SPACE,KEY_ENTER] or (click and USE.has_point(pt))) and page==0:
  if g.s.town and info.items[cursor].owned and info.worn!=cursor+1:
   g.step("attune "+str(cursor+1))
   info=g.bridge("chronicle")
   g.cue("ward",-11)
 elif click:
  for i in 3:
   if tab(i).has_point(pt):go(g,i)
  if page!=2:
   for i in (11 if page==0 else 10):
    if row(i).has_point(pt):cursor=i
 g.queue_redraw()
 return true

func draw(g):
 var v=g.vigil
 var mouse=g.get_local_mouse_position()
 g.draw_rect(Rect2(0,0,1280,720),Color("010609ca"))
 var area=Rect2(45,40,1190,640)
 g.box(area,COPPER,NIGHT)
 v.corners(g,area.grow(-7),GOLD)
 v.label(g,"Живая Бездна",93,98,28,IVORY,267)
 for i in 3:
  var active=i==page
  g.hud.inset(g,tab(i),GOLD if active else COPPER,active or tab(i).has_point(mouse))
  g.center(TABS[i],tab(i).get_center().x,94,18,GOLD if active else FAINT,193)
 g.center("Esc    Назад",1140,94,16,IVORY if BACK.has_point(mouse) else FAINT,107)
 v.rule(g,92,137,1097,COPPER)
 if page==2:history(g)
 else:
  g.draw_line(Vector2(541,167),Vector2(541,584),COPPER)
  for i in (11 if page==0 else 10):
   var r=row(i)
   var y=r.position.y+24
   if i==cursor or r.has_point(mouse):g.hud.inset(g,r,COOL if i==cursor else COPPER,true)
   if page==0:
    var item=info.items[i]
    var c=GOLD if info.worn==i+1 else (IVORY if item.owned else FAINT)
    g.center(g.signs.ROMAN[i],132,y,15,c,56)
    g.txt(item.name,173,y,17,c,292)
    if item.owned:v.lozenge(g,Vector2(487,y-6),8,GOLD if info.worn==i+1 else COOL)
   else:
    var b=info.bonds[i]
    var names=g.s.party[b.left].name+"  /  "+g.s.party[b.right].name
    g.txt(names,110,y,16,IVORY,236)
    g.txt(b.label,353,y,15,tone(b.rank),149,HORIZONTAL_ALIGNMENT_RIGHT)
  if page==0:relic(g)
  else:pairing(g)
 v.rule(g,92,609,1097,COPPER)
 var hint=info.vow if info.vow!="" else "←  →   Разделы       ·       ↑  ↓   Выбор       ·       F11   Закрыть"
 g.center(hint,640,649,16,COOL if info.vow else FAINT,1088)

func relic(g):
 var item=info.items[cursor]
 var n=info.items.filter(func(a):return a.owned).size()
 var c=Color(g.signs.data.regions[cursor].Tint)
 g.center("Собрано   %d / 11      ·      %s"%[n,g.NAMES[cursor]],880,189,17,FAINT,580)
 g.glow(Vector2(880,306),116,Color(c,.28))
 g.signs.sigil(g,Vector2(880,306),76.,c,cursor)
 g.vigil.label(g,item.name,571,441,30,IVORY,618,HORIZONTAL_ALIGNMENT_CENTER)
 g.center(item.power,880,482,18,COOL,604)
 var active=info.worn==cursor+1
 var enabled=g.s.town and not active and item.owned
 var line="Победите в испытании этой земли"
 if item.owned:line="Действует на весь отряд" if active else ("Enter    Взять в поход" if enabled else "Сменить можно в столице")
 if enabled:g.hud.inset(g,USE,GOLD,USE.has_point(g.get_local_mouse_position()))
 g.center(line,880,552,18,GOLD if active or enabled else FAINT,530)

func tone(rank):
 return COOL if rank>0 else (HOT if rank<0 else FAINT)

func pairing(g):
 var b=info.bonds[cursor]
 var c=tone(b.rank)
 for j in 2:
  var index=int(b.left if j==0 else b.right)
  var x=880+(j*2-1)*121
  var p=Vector2(x,268)
  g.glow(p,97,Color(c,.12))
  g.draw_circle(p,75,NIGHT)
  g.draw_texture_rect(g.faces[index].view.get_texture(),Rect2(p-Vector2(69,69),Vector2(138,138)),false)
  g.draw_arc(p,76,0,TAU,64,c,2.,true)
  g.center(g.s.party[index].name,x,378,20,IVORY,226)
 g.vigil.rule(g,842,268,76,c)
 g.vigil.label(g,b.label,580,437,28,c,600,HORIZONTAL_ALIGNMENT_CENTER)
 var n=int(b.rank)
 var rule="Совместная победа после обета укрепляет доверие."
 if n>0:rule="Первый удар по каждому из двоих слабее на %d%%."%(20*n)
 if n<0:rule="Первый удар по каждому из двоих сильнее на %d%%."%(-10*n)
 g.center(rule,880,480,18,IVORY,602)
 g.center("В бою учитывается один живой напарник.",880,526,16,FAINT,602)
 g.center("Сначала помогает тот, кому герой доверяет больше.",880,553,16,FAINT,602)

func history(g):
 var list=info.entries
 if not list:
  g.center("Здесь останутся решения отряда и их последствия.",640,361,22,FAINT,962)
  return
 for i in mini(9,list.size()):
  var n=list.size()-cursor-i-1
  var y=196+i*45
  g.vigil.lozenge(g,Vector2(123,y-6),6,COOL if n==list.size()-1 else COPPER)
  g.txt(list[n],152,y,18,IVORY,1009)
  g.draw_line(Vector2(150,y+15),Vector2(1165,y+15),Color(COPPER,.36))
 g.center("Записи  %d – %d  из  %d"%[cursor+1,mini(list.size(),cursor+9),list.size()],640,588,16,FAINT,610)
