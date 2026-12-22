extends RefCounted

const TABS=["Наём","Заказы","Кузница","Портной","Алхимик","Рынок","Врата"]
const TITLES=["Наёмники Марты","Таверна у Врат","Оружие Бранна","Мастерская Руны","Тёмная аптека","Меновой двор","Последний дар"]
const VENUES=["Рынок","Магистрат","Храм","Таверна","Гильдия","Кузница","Дубильня","Алхимик","Врата"]
const COLORS=["e59f74","e4b976","ffa16d","c6afff","8cd9ac","f2c56b","87d3e6"]
const PALE=Color("f3e5c7")
const MUTED=Color("c2c7c3")
const BRASS=Color("997048")
const BLACK=Color("0d1114f7")
const GO=Rect2(604,553,588,55)
const CLOSE=Rect2(1202,19,53,46)
const CLOCK=Rect2(725,19,267,45)
const LAND=Rect2(605,206,586,51)
const HERO=Rect2(42,558,471,48)
var opened=false
var tab=0
var hero=1
var land=0
var pick=0
var first=0
var yaw=0.
var board={}
var feedback=""
var confirm=false
var travel=-1
var archive={}
var flash=-10.
var clock=0.
var previous_walk=Vector2.ZERO
var previous_goal=Vector2.ZERO
var initiated=false
var displayed={}
var pigments=[]
var time_arg=0
var guests=[]
var guest_labels=[]

# The first two seats belong to actual recruits (or reserve members).
func set_tables(g):
 guests=[]
 guest_labels=[]
 var list=g.bridge("cityview 0 1 0 480")
 if list.is_empty():return
 for i in mini(2,list.rows.size()):
  guests.append(list.rows[i].Preview)
  guest_labels.append("Резерв" if list.rows[i].Title.contains("Резерв") else "Наём")

func seat(g,j):
 var pt=g.district.camera.unproject_position(g.district.actors[6+j].root.position+Vector3.UP*2.15)
 return Rect2(pt.x-94,pt.y-30,188,33)

func at_table(g,j):
 if not available(g) or not g.s.visit or g.s.phase!=3 or j>=guests.size():return
 g.orders_open=false
 g.chat=""
 start(g)
 select(g,j)
 g.queue_redraw()


func remember(g,old,next):
 if next==null or not next.has("party"):return
 if old.is_empty() or not old.has("party"):return
 for i in 5:
  var h=old.party[i]
  var a=next.party[i]
  if h.roster==a.roster:continue
  archive[str(int(h.roster))]=g.looks[i].duplicate()
  g.looks[i]=colors_for(g,a)

func colors_for(g,h):
 var key=str(int(h.roster))
 if not archive.has(key):return g.Appearance.roll(951+int(h.roster)*37)
 return archive[key].map(func(value):return int(value))

func button(g):
 if g.s.town:
  return Rect2(18,76,254,45) if g.s.visit else Rect2(1031,74,232,38)
 return Rect2(18,291,353,35)

func available(g):
 if g.s.is_empty() or not g.district or g.failure!="":return false
 return not (g.menu or g.start or g.paused or g.pack_open or g.pilot_open or g.journal or g.inspected>=0 or g.book>=0 or g.preview>=0 or g.s.dead or g.s.combat or g.deciding() or g.cycle_panel() or g.camping() or g.seed_entry or g.signs.opened or g.paths_ui.opened or g.prefs_ui.opened)

func hud(g):
 if not available(g) or g.trading:return
 if g.s.visit and g.s.phase==3 and g.s.manual:
  for j in guests.size():
   var label=seat(g,j)
   g.box(label,g.GOLD if label.has_point(g.get_local_mouse_position()) else BRASS,BLACK)
   g.center(guests[j].name+"  ·  "+guest_labels[j],label.get_center().x,label.get_center().y+6,15,PALE,179)
 var r=button(g)
 var c=g.s.city
 var active=r.has_point(g.get_local_mouse_position())
 var accent=g.GOLD if active else g.JADE
 var b=c.bounty
 var ready=c.ready
 var title="F1   Дела столицы"
 if g.s.visit and int(g.s.phase) not in [1,2,4]:title="F1   "+TABS[venue_tab(g)]+"   ·   Услуги"
 if g.s.town and not g.s.visit and ready:title="F1   Сдать заказ"
 if not g.s.town:
  title="F1    Сырьё  %d    ·    Трофеи  %d"%[c.cargo.Ore,c.cargo.Relics]
  if b.Land>0:title+="    ·    Заказ  %d/%d"%[b.Done,b.Need]
 g.box(r,g.GOLD if active or ready else BRASS,BLACK)
 g.center(title,r.get_center().x,r.get_center().y+6,16,g.GOLD if ready else accent,r.size.x-14)
 if not g.s.town and (c.elixir==g.biome()+1 or c.rumor==g.biome()+1):
  var state=[]
  if c.elixir==g.biome()+1:state.append("Настой · защита 25%")
  if c.rumor==g.biome()+1:state.append("Слух")
  g.center("   /   ".join(state),184,350,16,g.JADE,315)

func venue_tab(g):
 if not g.s.visit:return 1 if g.s.city.bounty.Land else 0
 return [5,1,1,0,1,2,3,4,6][int(g.s.phase)]

func start(g,arrived=false):
 if not arrived:
  tab=venue_tab(g) if g.s.town else 5
  hero=1
  land=int(g.s.city.bounty.Land)-1 if tab==1 and g.s.city.bounty.Land else g.biome()
  pick=0
  yaw=0.
 opened=true
 travel=-1
 initiated=g.s.visit
 previous_walk=Vector2(0,3.4) if arrived else g.district.walk
 previous_goal=Vector2(0,1.36) if arrived else g.district.cursor_goal
 clock=g.t
 refresh(g)
 g.cue("ward",-11)
 g.district.update_world(0.)
 g.queue_redraw()

func close(g):
 opened=false
 confirm=false
 g.district.update_world(0.)
 if initiated and g.s.visit:
  g.district.walk=previous_walk
  g.district.cursor_goal=previous_goal
 g.update_portraits()
 g.queue_redraw()

func args():
 return "%d %d %d %d"%[tab,hero,land,time_arg]

func refresh(g):
 time_arg=int(g.district.hour*60.)%1440
 board=g.bridge("cityview "+args())
 if board.is_empty():
  opened=false
  return
 pick=clampi(pick,0,board.rows.size()-1)
 select(g,pick)

func select(g,n):
 pick=posmod(n,board.rows.size())
 first=clampi(first,maxi(0,pick-2),mini(pick,maxi(0,board.rows.size()-3)))
 confirm=false
 feedback=""
 var row=board.rows[pick]
 displayed=row.Preview if row.Preview else g.s.party[hero]
 pigments=g.looks[hero] if displayed.roster==g.s.party[hero].roster else colors_for(g,displayed)

func switch_to(g,n):
 tab=posmod(n,TABS.size())
 if tab==1 and g.s.city.bounty.Land:land=int(g.s.city.bounty.Land)-1
 if tab==0 and hero==0:hero=1
 pick=0
 refresh(g)

func visit(g):
 var venue=int(board.venue)
 close(g)
 if not g.s.manual:g.step("m")
 if g.s.visit:g.step("back")
 g.trading=false
 g.orders_open=false
 travel=venue
 g.step("walk"+str(venue))
 g.note="Идём в здание · "+VENUES[venue]
 g.note_until=Time.get_ticks_msec()+1500
 g.queue_redraw()

func after_step(g,cmd):
 if travel<0:return
 if g.s.visit and g.s.manual and int(g.s.phase)==travel:
  start(g,true)
 elif not g.s.town or not g.s.manual or (cmd!="tick" and cmd!="walk"+str(travel)) or g.s.goal<0:travel=-1

func here(g):
 return g.s.town and g.s.manual and g.s.visit and int(g.s.phase)==int(board.venue)

func reason(g):
 var row=board.rows[pick]
 if row.Lock!="":return row.Lock
 if row.Cost>g.s.gold:return "Не хватает %d золота"%(row.Cost-g.s.gold)
 return ""

func act(g):
 if not g.s.town:
  close(g)
  return
 if not here(g):
  visit(g)
  return
 if reason(g)!="":
  feedback=reason(g)
  confirm=false
  return
 if not confirm:
  confirm=true
  feedback=""
  return
 var version=g.s.city.revision
 g.step("deal "+args()+" %d %d"%[pick,version])
 var result=g.s.result
 var ok=g.s.city.revision!=version
 if tab==0 and ok:pick=0
 refresh(g)
 feedback=result
 if ok:
  flash=clock
  g.cue("ward",-6)
  g.district.rooms.last_order=g.t

func tab_rect(n):
 return Rect2(31+n*175,80,168,45)

func option(n):
 return Rect2(604,305+79*n,588,72)

func flip(g,n):
 if tab in [0,6]:change_hero(g,n)
 else:
  land=posmod(land+n,11)
  refresh(g)

func change_hero(g,n):
 hero=posmod(hero+n,5)
 refresh(g)

func new_time(g):
 if not g.s.town:return
 g.district.next_light()
 refresh(g)
 g.save_progress()

func handle(g,e):
 var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else 0
 var click=e is InputEventMouseButton and e.pressed and e.button_index==1
 if not opened:
  if key!=KEY_F1 and not click:return false
  if not available(g):return false
  if click and not g.trading and g.s.visit and g.s.phase==3 and g.s.manual:
   for j in guests.size():
    if seat(g,j).has_point(e.position):
     g.district.meet(6+j)
     return true
  if click and (g.trading or not button(g).has_point(e.position)):return false
  start(g)
  return true
 match key:
  KEY_F1:close(g)
  KEY_ESCAPE:
   if confirm:confirm=false
   else:close(g)
  KEY_TAB:switch_to(g,tab+(-1 if e.shift_pressed else 1))
  KEY_1,KEY_2,KEY_3,KEY_4,KEY_5:hero=key-KEY_1;refresh(g)
  KEY_UP,KEY_DOWN:select(g,pick+(1 if key==KEY_DOWN else -1))
  KEY_LEFT,KEY_RIGHT:flip(g,1 if key==KEY_RIGHT else -1)
  KEY_A,KEY_D:yaw+=.49 if key==KEY_D else -.49
  KEY_N:new_time(g)
  KEY_ENTER,KEY_SPACE:act(g)
  KEY_F5:g.save_progress()
 if click:
  var pos=e.position
  if CLOSE.has_point(pos):close(g)
  elif GO.has_point(pos):act(g)
  elif CLOCK.has_point(pos):new_time(g)
  elif HERO.has_point(pos):change_hero(g,1 if pos.x>HERO.get_center().x else -1)
  elif LAND.has_point(pos) and tab not in [0,6]:flip(g,1 if pos.x>LAND.get_center().x else -1)
  else:
   for j in TABS.size():
    if tab_rect(j).has_point(pos):switch_to(g,j)
   for j in mini(3,board.rows.size()-first):
    if option(j).has_point(pos):select(g,first+j)
 if e is InputEventMouseButton and e.pressed and e.button_index in [4,5]:
  select(g,pick+(1 if e.button_index==5 else -1))
 if e is InputEventMouseMotion and e.button_mask&1 and e.position.x<520:yaw+=e.relative.x*.012
 g.queue_redraw()
 return true

func frame(g,dt):
 clock+=dt
 g.district.update_world(0.)
 g.queue_redraw()

func diff_line(g):
 var row=board.rows[pick]
 if not row.Preview:return displayed.persona if displayed.persona else "Уровень %d    ·    %s    ·    %s"%[displayed.level,displayed.lineage,displayed.role]
 var line=[]
 for i in 4:
  var d=int(displayed.stats[i]-board.before[i])
  if d:line.append(["Атака","Защита","Скорость","HP"][i]+" %+d"%d)
 return "    ".join(line) if not line.is_empty() else "Характеристики без изменений"

func draw(g):
 var v=g.vigil
 var accent=Color(COLORS[tab])
 var mouse=g.get_local_mouse_position()
 g.draw_rect(Rect2(0,0,1280,139),Color("070b10e8"))
 g.draw_line(Vector2(0,137),Vector2(1280,137),BRASS,1.)
 g.draw_texture_rect(g.art.shade,Rect2(0,0,1280,720),false,Color.WHITE)
 v.crest(g,Vector2(63,41),19,g.GOLD)
 v.label(g,"Дела столицы",110,54,31,PALE,445)
 g.box(CLOCK,BRASS,BLACK)
 g.center(("N    " if g.s.town else "")+g.district.period()+"   ·   "+g.district.clock_text(),858,49,17,g.JADE,258)
 g.center("%d золота"%g.s.gold,1096,50,21,g.GOLD,186)
 g.center("×",1227,53,32,PALE,46)
 for n in TABS.size():
  var r=tab_rect(n)
  var c=Color(COLORS[n])
  g.box(r,c if n==tab or r.has_point(mouse) else Color("514739"),Color(c,.18) if n==tab else BLACK)
  if n==tab:v.corners(g,r,c)
  g.center(TABS[n],r.get_center().x,109,18,c if n==tab else MUTED,157)
 var panel=Rect2(550,154,696,513)
 g.box(panel,BRASS,BLACK)
 v.corners(g,panel.grow(-6),accent)
 v.label(g,TITLES[tab],603,193,25,accent,420)
 g.txt("%s  /  %d"%[VENUES[int(board.venue)],int(board.venue)+1],1011,191,16,MUTED,177,HORIZONTAL_ALIGNMENT_RIGHT)
 var store=board.stock[land]
 var cargo=board.cargo[land]
 if tab in [0,6]:
  v.rule(g,605,214,585,BRASS)
  var notice="В сумерках наём дешевле на 8 золота" if tab==0 else "Рассвет и день · пища     Сумерки · щит     Ночь · трофей"
  g.center(notice,897,245,17,PALE,586)
 else:
  g.box(LAND,BRASS,Color("1d2426"))
  g.center("‹",632,239,24,accent,32)
  g.center("›",1167,239,24,accent,32)
  g.center("%02d    ·    %s"%[land+1,g.NAMES[land]],898,239,19,PALE,487)
 var materials=board.materials[land]
 var detail=materials.Name+" ×%d     /     "%(store.Ore+cargo.Ore)+materials.Trophy+" ×%d"%(store.Relics+cargo.Relics)
 if tab==0:
  detail="В резерве сохраняются опыт и экипировка героя"
  if board.rows.size()>3:detail="Список   %d / %d    ·    ↓ или колесо мыши для резерва"%[pick+1,board.rows.size()]
 if tab==6:
  detail=["Выберите время выхода клавишей N","Взята провизия","Принят покров сумерек","Принят дар ночи"][int(g.s.city.omen)]
 if tab==5 and g.s.town:detail="Спрос   ·   "+g.NAMES[int(board.need)]+"     /     Ночью цены выше"
 g.center(detail,898,282,16,g.JADE,582)
 for n in mini(3,board.rows.size()-first):
  var j=first+n
  var row=board.rows[j]
  var r=option(n)
  var y=r.position.y
  var on=j==pick
  var col=accent if on else Color("71634c")
  g.box(r,col if not r.has_point(mouse) else PALE,Color(accent,.108) if on else Color("161b1c"))
  if on:v.corners(g,r,accent)
  v.lozenge(g,Vector2(626,y+35),6,accent if on else BRASS)
  v.label(g,row.Title,646,y+23,18,PALE if on else MUTED,407)
  if row.Cost:g.txt("%d зол."%row.Cost,1056,y+24,16,g.GOLD if row.Cost<=g.s.gold else g.RED,114,HORIZONTAL_ALIGNMENT_RIGHT)
  g.txt(row.Text,647,y+44,15,g.JADE,529)
  g.txt(row.Detail,647,y+63,15,v.RUST if tab==0 and j<3 and not row.Title.contains("Резерв") else MUTED,529)
 if board.rows.size()>3:
  var y=306+(226-46)*float(pick)/(board.rows.size()-1)
  g.draw_rect(Rect2(1205,306,2,226),BRASS)
  g.draw_rect(Rect2(1203,y,6,46),accent)
 var action="Enter   ·   Подтвердить" if confirm else "Enter   ·   "+["Нанять","Выбрать заказ","Выковать","Сшить","Сварить","Продать","Принять дар"][tab]
 if tab==1 and not confirm:action="Enter   ·   "+board.rows[pick].Title
 if tab==0 and board.rows[pick].Title.contains("Резерв") and not confirm:action="Enter   ·   Обменять героев"
 if not g.s.town:action="F1   ·   Вернуться в поход"
 elif not here(g):action="Идти   ·   "+VENUES[int(board.venue)]+"     [Enter]"
 elif reason(g)!="":action=reason(g)
 g.box(GO,accent if reason(g)=="" or not here(g) else BRASS,Color("503120") if confirm else Color("212727"))
 v.corners(g,GO.grow(-4),accent if GO.has_point(mouse) or confirm else BRASS)
 v.label(g,action,618,588,20,PALE,553,HORIZONTAL_ALIGNMENT_CENTER)
 var caption=feedback
 if caption=="":
  if not g.s.town:caption="Добыча попадёт на склад при возвращении."
  elif not here(g):caption="Отряд сам дойдёт до двери и откроет лавку."
  elif confirm:caption="Esc   ·   Отменить"
  else:caption=["Командир остаётся в отряде.","Победы в тренировочных походах не считаются.","Днём скидка 5 золота. Старое оружие уйдёт на склад.","Новая вещь защищена от автопродажи.","Настой действует в выбранной земле до возврата.","Спрос меняется каждые два возвращения.","После выбора нажмите Esc и поговорите с привратником."][tab]
 if g.writing_error!="":caption=g.writing_error
 g.center(caption,897,640,16,g.JADE if feedback!="" else MUTED,598)
 var left=Rect2(34,502,488,165)
 g.box(left,BRASS,BLACK)
 v.corners(g,left.grow(-5),accent)
 v.label(g,displayed.name+"   ·   "+displayed.role,56,540,21,PALE,443,HORIZONTAL_ALIGNMENT_CENTER)
 var role="Вместо" if tab==0 else "Герой"
 g.center("‹    %s %d   ·   %s    ›"%[role,hero+1,g.s.party[hero].name],278,585,17,accent,430)
 v.rule(g,89,607,377,BRASS)
 g.center(diff_line(g),278,642,16,g.JADE,456)
 if clock-flash<.7:g.glow(Vector2(281,381),216,Color(accent,.53*(1.-smoothstep(0.,.7,clock-flash))))
 g.center("Tab   Лавка      ↑ ↓   Выбор      ← →   Земля      1–5   Герой      A / D   Поворот      F1 / Esc   Назад",640,701,16,PALE,1190)
