extends RefCounted

var data={}
var opened=false
var page=0
var index=0
const EDGE=Color("796549")
const ASH=Color("bec7c4")
const NIGHT=Color("101415fa")
const COMBO={"blast":"Взрыв","shatter":"Раскол"}
const TONES={"blast":Color("ff9867"),"shatter":Color("83eaff")}
const TABS=["Земли","Народы и комбо"]
const ROMAN=["I","II","III","IV","V","VI","VII","VIII","IX","X","XI"]

func tab(n):
 return Rect2(730+209*n,68,199,46)

func row(n):
 return Rect2(132,161+n*42,362,38)

func badge(battle):
 return Rect2(18,222 if battle else 247,415,36)

func handle(g,e):
 if data.is_empty() or g.seed_entry:return false
 var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else 0
 var click=e is InputEventMouseButton and e.pressed and e.button_index==1
 if not opened:
  if g.pack_open or g.pilot_open or g.journal or g.inspected>=0:return false
  if key!=KEY_F3:
   if not click or g.menu or g.start or g.preview>=0 or g.book>=0 or g.s.town or g.deciding() or g.cycle_panel() or g.camping() or not badge(g.s.combat).has_point(e.position):return false
  opened=true
  index=g.preview if g.preview>=0 else g.biome()
  page=1 if g.edit_mode and g.start and not g.menu else 0
 elif key in [KEY_ESCAPE,KEY_F3]:opened=false
 elif key in [KEY_LEFT,KEY_RIGHT,KEY_TAB]:page=1-page
 elif key in [KEY_UP,KEY_DOWN]:
  index=posmod(index+(1 if key==KEY_DOWN else -1),11)
  page=0
 elif click:
  if Rect2(1138,58,65,56).has_point(e.position):opened=false
  for i in 2:
   if tab(i).has_point(e.position):page=i
  if page==0:
   for i in 11:
    if row(i).has_point(e.position):index=i
 return true

func hint(g):
 if g.s.dead or g.camping() or data.is_empty():return
 var region=data.regions[g.biome()]
 var c=Color(region.Tint)
 var rect=badge(g.s.combat)
 var y=rect.position.y
 g.box(rect,c if rect.has_point(g.get_local_mouse_position()) else EDGE,NIGHT)
 g.txt("F3",31,y+24,16,c,28)
 g.vigil.lozenge(g,Vector2(70,y+18),5,c)
 var line=region.Hint
 if g.s.combat and g.biome()==9:line="Навык +35%" if int(g.s.queue[0].round if g.s.queue else g.s.round)%2 else "Удар +35%    ·    враги +20%"
 g.txt(line,85,y+24,16,g.IVORY,249 if g.s.shroud else 338)
 if g.s.shroud:g.txt("Покров ×%d"%g.s.shroud,338,y+24,14,g.JADE,90)

func sigil(g,p,r,c,b):
 # Different constellation and facets for every entry.
 g.draw_arc(p,r,0,TAU,80,c,1.3,true)
 g.draw_arc(p,r*.91,0,TAU,80,Color(c,.4),1.,true)
 var n=5+b%4
 for i in n:
  var dir=Vector2.from_angle(i*TAU/n-PI/2.)
  var a=p+dir*r*.81
  var w=p+dir.rotated(TAU*(2+floori(b/4.))/n)*r*.81
  g.draw_line(a,w,Color(c,.78),1.4,true)
  g.vigil.lozenge(g,p+dir*r,r*.08,c)
  g.draw_line(a,p+dir*r*1.12,c,1.,true)
 g.draw_circle(p,r*.42,NIGHT)
 g.draw_arc(p,r*.42,0,TAU,40,c,1.,true)
 g.vigil.lozenge(g,p,r*.29,c)
 g.vigil.lozenge(g,p,r*.19,NIGHT)

func draw(g):
 var v=g.vigil
 var panel=Rect2(87,41,1106,638)
 g.draw_rect(Rect2(0,0,1280,720),Color("060708bc"))
 g.box(panel,EDGE,NIGHT)
 v.corners(g,panel.grow(-6),g.GOLD)
 v.label(g,"Знаки Бездны",133,108,38,v.PALE,450)
 v.rule(g,131,137,1018,EDGE)
 for i in 2:
  var rect=tab(i)
  g.box(rect,g.GOLD if page==i else EDGE,Color("3c2a20") if page==i else NIGHT)
  g.center(TABS[i],rect.get_center().x,97,17,g.GOLD if page==i else ASH,188)
 g.center("×",1161,99,29,ASH,40)
 if page==0:
  for i in 11:
   var rect=row(i)
   var ink=Color(data.regions[i].Tint)
   if index==i:
    g.box(rect,ink,Color(ink,.13))
    v.corners(g,rect,ink)
   if i==g.biome():v.lozenge(g,Vector2(474,rect.position.y+19),5,ink)
   g.center(ROMAN[i],161,rect.position.y+25,16,ink,45)
   g.txt(g.NAMES[i],197,rect.position.y+25,17,v.PALE if i==index else ASH,268)
  var region=data.regions[index]
  var accent=Color(region.Tint)
  g.draw_line(Vector2(517,164),Vector2(517,616),EDGE,1)
  g.glow(Vector2(838,261),152,Color(accent,.24))
  sigil(g,Vector2(838,261),76.,accent,index)
  v.label(g,region.Name,549,395,31,accent,578,HORIZONTAL_ALIGNMENT_CENTER)
  g.center(region.Rule,838,444,18,g.IVORY,587)
  v.rule(g,684,477,308,EDGE)
  g.center("ТАКТИКА",838,522,16,g.JADE,580)
  g.center(region.Counter,838,562,18,v.PALE,595)
 else:
  g.txt("Дар срабатывает один раз за бой при первом попадании ударом или навыком.",141,179,17,ASH,1010)
  for i in 7:
   var gift=data.races[i]
   var y=220+i*42
   var own=g.s.party.any(func(h):return h.race==gift.id)
   if own:g.draw_rect(Rect2(132,y-27,1019,39),Color("26312fc2"))
   v.lozenge(g,Vector2(154,y-6),6,g.JADE if own else EDGE)
   g.txt(gift.title,179,y,18,g.IVORY,147)
   v.label(g,gift.gift.Name,342,y,18,g.GOLD,209)
   g.txt(gift.gift.Effect,570,y,17,ASH,580)
  v.rule(g,131,506,1018,EDGE)
  for i in 2:
   var x=136+i*519
   var c=TONES.shatter if i else TONES.blast
   v.label(g,"Холод + дробление   /   Раскол" if i else "Яд + огонь   /   Взрыв",x,543,21,c,480)
   g.txt("Дварф, олонгр, воин, танк или монах" if i else "Демонит, драконит, маг, чернокнижник или чары огня",x,574,16,g.IVORY,488)
   g.txt("+10 и уровень. Следующий удар врага вдвое слабее." if i else "+8, уровень героя и два тика яда. Яд сгорает.",x,601,16,ASH,488)
 g.center("← →   Разделы      ·      ↑ ↓   Земли      ·      F3 / Esc   Назад      ·      Игра на паузе",640,651,16,g.JADE,1021)

func gift_hint(g,h):
 for row_data in data.races:
  if row_data.id!=h.race:continue
  g.box(Rect2(534,595,532,53),EDGE,NIGHT)
  g.center("F3    ·    "+row_data.gift.Name+"    /    Первое попадание",800,615,15,g.GOLD,510)
  g.center(row_data.gift.Effect,800,637,15,g.IVORY,510)

func burst(g,p,kind,age):
 if not TONES.has(kind) or age<0. or age>.62:return
 var u=age/.62
 var c=Color(TONES[kind],1.-u)
 g.glow(p,97*(1.-u*u),Color(c,.48*(1.-u)))
 g.draw_arc(p,16+66*sqrt(u),0,TAU,52,c,2.,true)
 for i in 21:
  var dir=Vector2.from_angle(i*TAU/21.)
  var point=p+dir*(14+(55+17*(i%4))*sqrt(u))+Vector2.DOWN*36*u*u
  g.draw_line(point,point-dir*(14 if kind=="shatter" else 6),c,2.,true)
