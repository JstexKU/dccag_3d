extends RefCounted

# The floor is sampled once, while simulation is suspended.
const MINI=Rect2(1052,81,210,137)
const CLOSE=Rect2(1022,72,168,45)
const PAPER=Rect2(94,147,844,386)
const MINT=Color("82ffdd")
const BRASS=Color("e7b775")
const PALE=Color("eee3cb")
const DIM=Color("a7b3b0")
const INK=Color("090e12")
const LINE=Color("845f40")
const KEY_COLORS={"@":MINT,"%":Color("ffb64f"),"V":Color("b89bff"),"i":MINT,"o":Color("da9662"),"!":Color("ff6557"),"H":Color("ff9158"),"S":Color("ff6a53"),"T":Color("ff7c84"),"~":Color("69cfff"),">":Color("fff4db"),"<":Color("fff4db"),"v":DIM}
const SYMBOLS={"@":"◆","%":"ϟ","V":"✦","i":"✦","o":"●","!":"!","H":"♢","S":"×","T":"△","~":"≈",">":"↓","<":"↑","v":"·","_":"✧","?":"?","§":"§"}
const LABELS={"@":"Отряд","%":"Хрупкая стена","V":"Огонь дозора","i":"Огонь зажжён","o":"Бочка","!":"Враги","H":"Костёр","S":"Печать","T":"Ловушка","~":"Источник",">":"Спуск","<":"Выход","v":"Пустой алтарь","_":"Алтарь","?":"Событие","§":"Записи","$":"Сундук","K":"Тайник","*":"Реликвия"}
var opened=false
var rows=[]
var known=[]
var scale_px=1.
var offset=Vector2.ZERO
var route=[]
var following=false
var fit=1.
var initial_offset=Vector2.ZERO
var message=""

func tint(ch):
 return KEY_COLORS.get(ch,BRASS)

func position_of(g):
 return Vector2i(int(g.s.x),int(g.s.y))

func reveal(g):
 var data=g.bridge("atlas")
 if not data.has("rows"):return
 rows=data.rows
 known.clear()
 var bounds=Rect2i(position_of(g),Vector2i.ONE)
 for y in rows.size():
  var row=rows[y]
  for x in row.length():
   if row[x]==" ":continue
   var p=Vector2i(x,y)
   known.append(p)
   bounds=bounds.expand(p).expand(p+Vector2i.ONE)
 scale_px=minf(29.,minf(PAPER.size.x/(bounds.size.x+2.),PAPER.size.y/(bounds.size.y+2.)))
 offset=PAPER.get_center()-(Vector2(bounds.position)+Vector2(bounds.size)*.5)*scale_px
 fit=scale_px
 initial_offset=offset
 opened=true
 message=""
 g.queue_redraw()

func zoom_at(mouse,direction):
 var old=scale_px
 scale_px=clampf(scale_px*pow(1.45,direction),fit,34.)
 offset=mouse+(offset-mouse)*(scale_px/old)
 if scale_px==fit:offset=initial_offset

func cell(p):
 if p.y<0 or p.x<0 or p.y>=rows.size() or p.x>=rows[p.y].length():return " "
 return rows[p.y][p.x]

func point(p):
 return offset+(Vector2(p)+Vector2(.5,.5))*scale_px

func walkable(ch):
 return ch not in [" ","#","|","%"]

# Breadth-first over the visible record only. Never move the party, open
# unknown tiles or plot a path through an occupied square.
func plot(g,goal):
 route.clear()
 var start=position_of(g)
 message=""
 if goal==start:return
 var ch=cell(goal)
 if ch==" ":
  message="Здесь ещё темно"
  return
 var queue=[start]
 var prev={start:start}
 var j=0
 while j<queue.size():
  var p=queue[j]
  j+=1
  if p==goal or (ch=="%" and (p-goal).length_squared()==1):
   while p!=start:
    route.append(p)
    p=prev[p]
   route.reverse()
   if route.is_empty():message="Стена рядом"
   return
  for d in [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
   var q=p+d
   var tile=cell(q)
   if prev.has(q) or not walkable(tile):continue
   if q!=goal and tile in ["!",">","<"]:continue
   prev[q]=p
   queue.append(q)
 message="Нет разведанного пути"

func advance(before,after,cmd):
 if after.town or cmd.begins_with("new") or cmd=="resume" or before.get("floor",0)!=after.floor:
  route.clear()
 elif route and (after.x!=before.x or after.y!=before.y):
  if Vector2i(after.x,after.y)==route.front():route.pop_front()
  else:route.clear()

 if not route or after.combat or after.dead or after.get("near") or not after.manual:following=false

# A marked walk uses ordinary manual turns. Never walk onto loot,
# an exit, a pressure plate, a patrol or a newly revealed encounter.
func walk(g):
 if not following:return
 following=false
 if not route or not g.s.manual or not g.hud.available(g) or g.s.combat or g.s.town:return
 var d=route.front()-position_of(g)
 var cmd={Vector2i.UP:"up",Vector2i.LEFT:"left",Vector2i.DOWN:"down",Vector2i.RIGHT:"right"}.get(d,"")
 if not cmd or g.s.sightings or g.s.grid[7+d.y][12+d.x] not in [".","v","i"]:
  g.note="Путь прерван   ·   Дальше вручную"
  g.note_until=Time.get_ticks_msec()+2300
  return
 var before=position_of(g)
 following=true
 g.step(cmd)
 if before==position_of(g) or g.deciding() or g.s.sightings:following=false

func choice(i):
 return Rect2(256+384*i,563,376,46)

func handle(g,e):
 if not opened and (not g.hud.available(g) or g.hud.opened or g.hud.chronicle.opened or g.s.town or g.s.combat or g.paused):return false
 var key=g.prefs_ui.translate(e).keycode if e is InputEventKey and e.pressed and not e.echo else KEY_NONE
 var click=e is InputEventMouseButton and e.pressed and e.button_index==1
 var pt=e.position if click else Vector2.ZERO
 if following and (key!=KEY_NONE or click):
  following=false
  if key==KEY_ESCAPE:return true
 if opened:
  if key in [KEY_ENTER,KEY_KP_ENTER] and route:
   opened=false
   if not g.s.manual:g.step("m")
   following=true
   walk(g)
  elif e is InputEventMouseButton and e.pressed and PAPER.has_point(e.position) and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   zoom_at(e.position,1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
  elif key in [KEY_ESCAPE,KEY_G] or (click and CLOSE.has_point(pt)):opened=false
  elif click and PAPER.has_point(pt):plot(g,Vector2i(((pt-offset)/scale_px).floor()))
  elif key==KEY_X or (e is InputEventMouseButton and e.pressed and e.button_index==2):
   route.clear()
   message=""
  g.queue_redraw()
  return true
 if key==KEY_G or (click and MINI.has_point(pt)):
  reveal(g)
  return true
 if g.s.get("near"):
  for i in 2:
   if key==[KEY_E,KEY_Q][i] or (click and choice(i).has_point(pt)):
    var a=g.s.near
    g.step("use" if i==0 else "offer")
    if g.s.near!=a:
     g.district.sanctum.impact(g,a,i)
     g.cue("crush" if i==0 and a.kind!="votive" else "ward",-7)
    g.queue_redraw()
    return true
 return false

func choices(g):
 var a=g.s.near
 var title=""
 var labels=[]
 var blocked=-1
 match a.kind:
  "wall":
   title="Треснувшая кладка"
   labels=["E    Проломить   ·   стресс +6","Q    Вскрыть тихо   ·   1 пепел"]
   if g.s.vigil.ash==0:blocked=1
  "votive":
   title="Огонь дозора    ·    Выберите дар"
   labels=["E    "+a.prize+" и 2 материала","Q    Поглотить волну владыки"]
  "keg":
   title="Бочка с порохом    ·    Врагов рядом   %d"%a.hits
   labels=["E    Поджечь   ·   −33% здоровья","Q    Разобрать   ·   +1 пепел"]
   if a.hits==0:blocked=0
 if g.s.result!="":title=g.s.result
 var pos=Rect2(419,525,442,36)
 g.hud.inset(g,pos,LINE)
 g.center(title,640,549,16,PALE,424)
 for i in 2:
  var r=choice(i)
  var c=[BRASS,MINT][i] if blocked!=i else DIM
  g.hud.inset(g,r,c,r.has_point(g.get_local_mouse_position()))
  g.center(labels[i],r.get_center().x,592,16,c,r.size.x-16)

func mini(g):
 var me=position_of(g)
 g.box(MINI,BRASS if MINI.has_point(g.get_local_mouse_position()) else Color("657677"),Color("080917e9"))
 for y in 31:
  for x in 49:
   var ch=g.s.survey[y][x]
   if ch==" ":continue
   var c=Color("667c88") if ch=="." else tint(ch)
   var pt=Vector2(1061+x*4,89+y*4)
   g.draw_rect(Rect2(pt-Vector2(2,2),Vector2(4,4)),c)
   if ch in ["%","V","!"]:g.vigil.lozenge(g,pt,4,c)
 for p in route:
  var q=p-me
  if absi(q.x)<=24 and absi(q.y)<=15:g.draw_circle(Vector2(1157,149)+Vector2(q)*4,1.8,MINT)
 g.vigil.lozenge(g,Vector2(1157,149),6,INK)
 g.vigil.lozenge(g,Vector2(1157,149),4,MINT)
 g.txt("G",1063,105,14,BRASS,20)
 if route:g.txt("%d ш."%route.size(),1063,207,14,MINT,78)

func draw(g):
 var mouse=g.get_local_mouse_position()
 g.draw_rect(Rect2(0,0,1280,720),Color("040608ce"))
 g.box(Rect2(56,44,1168,632),LINE,Color("101719fb"))
 g.draw_rect(Rect2(64,52,1152,616),Color("483b2d"),false)
 var region=g.NAMES[g.biome()]
 g.vigil.crest(g,Vector2(115,100),22,BRASS)
 g.txt(region,158,99,27,PALE,670)
 g.txt("КАРТА ЭТАЖА   /   %02d    ·    ВРЕМЯ ОСТАНОВЛЕНО"%g.s.floor,159,124,14,BRASS,683)
 g.hud.inset(g,CLOSE,LINE,CLOSE.has_point(mouse))
 g.center("G   Закрыть",1106,101,17,PALE,148)
 g.box(PAPER,Color("544736"),Color("090e12"))
 for x in range(1,20):
  var px=PAPER.position.x+x*42
  g.draw_line(Vector2(px,148),Vector2(px,532),Color("192127"))
 for y in range(1,10):
  var py=PAPER.position.y+y*42
  g.draw_line(Vector2(95,py),Vector2(937,py),Color("192127"))
 var marks=[]
 var me=position_of(g)
 for p in known:
  if not PAPER.grow(-scale_px*.5).has_point(point(p)):continue
  var ch=cell(p)
  var c=Color("2b3338") if ch in ["#","|","%"] else Color("546a70")
  if ch=="|":c=Color("353b47")
  g.draw_rect(Rect2(offset+Vector2(p)*scale_px,Vector2.ONE*scale_px).grow(-minf(1.,scale_px*.055)),c)
  if p!=me and LABELS.has(ch):marks.append(p)
 if route:
  var prev=point(me)
  for p in route:
   if PAPER.has_point(prev) and PAPER.has_point(point(p)):g.draw_line(prev,point(p),MINT,3,true)
   prev=point(p)
  if PAPER.grow(-9).has_point(prev):g.draw_arc(prev,9,0,TAU,32,MINT,2,true)
 if PAPER.grow(-13).has_point(point(me)):marks.append(me)
 var hover=""
 for p in marks:
  var pt=point(p)
  if not PAPER.grow(-12).has_point(pt):continue
  var ch=cell(p) if p!=me else "@"
  var r=clampf(scale_px*.46,3.,13.)
  var c=tint(ch)
  if mouse.distance_to(pt)<=maxf(8,r):hover=LABELS[ch]
  if r>=7 or p==me or ch in ["%","V","<",">"]:
   g.draw_circle(pt,maxf(9.,r),INK)
   g.draw_arc(pt,maxf(9.,r),0,TAU,28,c,1.2,true)
   g.center(SYMBOLS.get(ch,"◆"),pt.x,pt.y+5,15,c,26)
  else:g.draw_circle(pt,r,c)
 var legend=["@","%","V","o","!","H","T","<",">"]
 for i in legend.size():
  var ch=legend[i]
  var y=177+i*41
  g.center(SYMBOLS[ch],982,y,20,tint(ch),34)
  g.txt(LABELS[ch],1008,y,17,PALE,188)
 var line="Выберите клетку, чтобы проложить путь"
 if route:line="Путь отмечен на мини-карте    ·    Шагов до цели   %d"%route.size()
 if message!="":line=message
 if hover!="":line=hover
 g.txt(line,98,579,19,MINT,858)
 g.txt("ЛКМ   Проложить путь     ·     Колесо   Масштаб     ·     Enter   Идти до препятствия     ·     X   Стереть",98,631,16,DIM,1060)
 if g.s.wards:g.txt("Огонь дозора ×%d"%g.s.wards,965,579,16,BRASS,220)
