extends RefCounted
const Figure=preload("res://anatomy/figure.gd")
const Design=preload("res://anatomy/design.gd")
const OPEN=Rect2(568,445,232,38)
const EXAMPLE=Rect2(320,12,175,40)
const CANCEL=Rect2(794,636,178,51)
const ACCEPT=Rect2(986,636,256,51)
const VIEWS=["Фигура","Голова","Ладонь","Хват","Стопа","В снаряжении"]
var view
var camera
var model
var picks=[]
var design
var rows=[]
var selected=0
var mode=0
var angle=0.
var zoom=1.

func open(g):
 var h=g.s.party[g.slot]
 picks=Design.values(h.race,g.looks[g.slot])
 rows=[6,7,8,9,0,3,10,11,12,2,13,1,4,5]
 if not h.sex or h.race not in ["human","elf","dwarf"]:rows.append(14)
 if h.race in ["beastman","dragonkin","demonkin"]:rows.append(15)
 angle=-.36
 selected=0
 zoom=1.
 mode=0
 view=SubViewport.new()
 view.own_world_3d=true
 view.transparent_bg=true
 view.msaa_3d=Viewport.MSAA_4X
 view.size=Vector2i(744,537)
 g.add_child(view)
 camera=Camera3D.new()
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 view.add_child(camera)
 camera.current=true
 rebuild(g)

func close(g,apply):
 if apply:g.looks[g.slot]=picks.duplicate()
 view.queue_free()
 view=null
 camera=null
 model=null
 g.district.update_world(0.)
 g.update_portraits()
 g.queue_redraw()

func rebuild(g):
 if model:model.free()
 var h=g.s.party[g.slot]
 design=Design.new(h.race,h.sex,picks)
 var sculpt=Figure.new(design)
 if mode==5:
  var actor=g.district.actors[g.slot]
  g.district.dress(actor,h.race,h.sex,h["class"],h.skin,h.gear+h.forms,g.slot,picks,h.wardrobe)
  model=actor.root.duplicate()
  model.visible=true
  model.position=Vector3.ZERO
  model.rotation=Vector3.ZERO
  model.scale=Vector3(actor.width,1.,1.)*actor.size
  g.district.Wardrobe.pose(model,h.skin)
  model.find_child("Spine",true,false).rotation=Vector3.ZERO
  model.find_child("Head",true,false).rotation=Vector3.ZERO
  # The preview owns a duplicate. Return the actual party member to its
  # saved appearance before processing any further UI event.
  g.district.update_world(0.)
 elif mode in [2,3,4]:
  model=Node3D.new()
  var mesh=sculpt.foot(1) if mode==4 else sculpt.hand(1,mode==3)
  Figure.joint(model,"Study",Vector3.ZERO,mesh)
  Figure.illuminate(model)
 else:
  model=sculpt.model()
  Figure.illuminate(model)
 view.add_child(model)
 focus()
 g.queue_redraw()

func focus():
 var target=Vector3(0,1.195,0)
 var span=2.57
 var tilt=0.
 if mode==1:
  var unit=design.h/design.heads
  target=Vector3(0.,design.h-unit*.574,0.)
  span=2.495*unit
 elif mode in [2,3]:
  target=Vector3(0,-.331,.086)
  span=1.175
 elif mode==4:
  tilt=.45
  target=Vector3(0,-.061,.233)
  span=1.088
 elif mode==5:
  span=3.12
  target.y=1.287
  tilt=.061
 camera.position=target+Vector3(sin(angle),tilt,cos(angle))*8.
 camera.look_at(target)
 camera.size=span*zoom
 view.render_target_update_mode=SubViewport.UPDATE_ONCE

func example(g):
 var h=g.s.party[g.slot]
 picks=Design.sample(Design.RACES.find(h.race),int(h.sex))
 rebuild(g)

func change(g,step):
 var i=rows[selected]
 picks[i]=posmod(picks[i]+step,Design.choices(design.race,i).size())
 rebuild(g)

func tab(g,i):
 mode=i
 zoom=1.
 rebuild(g)

func row(i):
 return Rect2(794,65+i*35,448,33)

func button(i):
 return Rect2(30+i*124,623,119,42)

func handle(g,e):
 if e is InputEventKey and e.pressed:
  match e.keycode:
   KEY_R:example(g)
   KEY_ESCAPE:close(g,false)
   KEY_ENTER,KEY_KP_ENTER:close(g,true)
   KEY_TAB:tab(g,posmod(mode+(-1 if e.shift_pressed else 1),VIEWS.size()))
   KEY_UP,KEY_DOWN:selected=posmod(selected+(1 if e.keycode==KEY_DOWN else -1),rows.size())
   KEY_LEFT,KEY_RIGHT:change(g,1 if e.keycode==KEY_RIGHT else -1)
   KEY_A,KEY_D:
    angle+=PI/12*(1 if e.keycode==KEY_D else -1)
    focus()
   KEY_1,KEY_2,KEY_3,KEY_4:
    angle=[0.,-PI/4,-PI/2,PI][e.keycode-KEY_1]
    focus()
 elif e is InputEventMouseButton and e.pressed:
  var pos=e.position
  if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and pos.x<780:
   zoom=clampf(zoom*(.91 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.1),.61,1.42)
   focus()
  elif e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
   if EXAMPLE.has_point(pos):example(g)
   elif CANCEL.has_point(pos):close(g,false)
   elif ACCEPT.has_point(pos):close(g,true)
   else:
    for i in rows.size():
     if row(i).has_point(pos):
      selected=i
      change(g,-1 if pos.x<1026 or e.button_index==MOUSE_BUTTON_RIGHT else 1)
      break
    for i in VIEWS.size():
     if button(i).has_point(pos):tab(g,i)
 elif e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT and e.position.x<780:
  angle-=e.relative.x*.012
  focus()
 g.queue_redraw()

func labels(i):
 var race=design.race
 var options=Design.choices(race,i)
 var value=options[picks[i]]
 var name=Design.LABELS[i]
 if i==0:
  name={"beastman":"Мех","dragonkin":"Чешуя","olongr":"Минерал"}.get(race,name)
 if i==1:
  name={"beastman":"Грива","dragonkin":"Рога","olongr":"Кристалл"}.get(race,name)
 if i==4 or i==5:name=Design.Appearance.traits(race)[i-3][0]
 if i==4 and race=="beastman":name="Линия"
 if i==5 and race in ["dragonkin","olongr","beastman"]:name="Узор"
 if i==13 and race in ["dragonkin","olongr"]:name="Наросты"
 if i==14:name="Борода" if race in ["human","dwarf","elf"] else "Форма"
 if i<3 and not (i==0 and race=="olongr"):value="Тон %d / %d"%[picks[i]+1,options.size()]
 return [name,value]

func draw(g):
 var h=g.s.party[g.slot]
 g.draw_rect(Rect2(0,0,1280,720),Color("101823"))
 g.box(Rect2(30,65,744,537),Color("716650"),Color("354154"))
 g.txt("Мастерская",32,44,25,g.GOLD)
 g.box(EXAMPLE)
 g.center("R   Из атласа",408,38,16,g.JADE,164)
 g.txt(h.lineage+"   ·   "+("Женский" if h.sex else "Мужской"),501,43,18,g.IVORY,270,HORIZONTAL_ALIGNMENT_RIGHT)
 g.txt("Внешность",794,43,23,g.GOLD)
 g.txt("↑ ↓  Выбор    ← →  Вариант",974,42,16,g.JADE,268,HORIZONTAL_ALIGNMENT_RIGHT)
 if mode==0:
  for i in range(1,12):
   var y=333.5+(1.195-i*.2)*537./camera.size
   if y<82 or y>583:continue
   g.draw_line(Vector2(81,y),Vector2(748,y),Color("d9dfed24"))
   g.txt(str(i*20),42,y+5,13,Color("abb9cb"))
  g.txt("%d см"%roundi(design.h*100),682,585,15,g.IVORY)
 g.draw_texture(view.get_texture(),Vector2(30,65))
 for i in rows.size():
  var k=rows[i]
  var rect=row(i)
  var y=rect.position.y
  var pair=labels(k)
  var active=selected==i
  var fg=g.GOLD if active else g.JADE
  g.draw_rect(rect,Color("344454") if active else Color("1d2838"))
  g.txt(pair[0],810,y+22,16,g.IVORY,165)
  if k<3:
   var colour=[design.skin,design.hair,design.eye][k].linear_to_srgb()
   g.draw_rect(Rect2(969,y+8,17,17),colour)
  g.txt("‹",1001,y+23,20,fg)
  g.center(pair[1],1117,y+22,16,fg,183)
  g.txt("›",1218,y+23,20,fg)
 for i in VIEWS.size():
  var fg=g.GOLD if i==mode else g.JADE
  g.box(button(i),fg if i==mode else Color("554e4b"))
  g.center(VIEWS[i],button(i).get_center().x,650,15,fg,114)
 g.center("1–4   Ракурс      A / D   Поворот      Колесо   Масштаб      Tab   Вид",401,698,16,g.IVORY,737)
 g.box(CANCEL)
 g.box(ACCEPT,g.JADE,Color("193a38"))
 g.center("Esc   Отмена",CANCEL.get_center().x,668,17,g.IVORY,166)
 g.center("Enter   Применить",ACCEPT.get_center().x,668,18,g.JADE,234)
