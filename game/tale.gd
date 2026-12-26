extends RefCounted

const HAZE=Color("090d11f8")
const LABEL=Color("b1c7c9")
const COPPER=Color("896441")
const GOLD=Color("efbf75")
const MINT=Color("90dfc6")
const FOG=Color("eee3cf")
const ROSE=Color("ff986f")
const LILAC=Color("d4afff")
const PREV=Rect2(44,537,55,72)
const NEXT=Rect2(544,537,55,72)
const PAUSE=Rect2(689,593,492,55)

func option(i):
 return Rect2(674,226+[0,139,249][i],522,[127,98,76][i])

func input(g,v,e):
 var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else KEY_NONE
 var click=e is InputEventMouseButton and e.pressed and e.button_index==1
 if key in [KEY_LEFT,KEY_RIGHT] or (click and (PREV.has_point(e.position) or NEXT.has_point(e.position))):
  if g.s.tale.get("personal",false):return true
  v.held=true
  v.selection=1
  g.step("partner "+("-" if key==KEY_LEFT or (click and PREV.has_point(e.position)) else "+"))
  g.district.update_world(0.)
  g.queue_redraw()
  return true
 if click and PAUSE.has_point(e.position) and not g.s.manual:
  v.held=not v.held
  return true
 if click or e is InputEventMouseMotion:
  for i in 3:
   if not option(i).has_point(e.position):continue
   v.selection=i
   if click:v.choose(g,i)
   g.queue_redraw()
   break
  return true
 return false

func draw(g,v):
 var o=g.s.tale
 var a=g.s.party[o.speaker]
 var b=g.s.party[o.partner]
 var personal=o.get("personal",false)
 var rare=o.rare!=""
 var color=LILAC if rare else GOLD
 var mouse=g.get_local_mouse_position()
 g.glow(Vector2(312,274),130.+6*sin(g.t*2.),Color(LILAC if rare else MINT,.19))
 g.draw_rect(Rect2(0,0,1280,67),Color("050910bc"))
 v.rule(g,39,66,566,COPPER)
 g.center(("ЛИЧНОЕ ОБЕЩАНИЕ" if personal else ("РЕДКАЯ ВСТРЕЧА" if rare else "ВСТРЕЧА"))+"      /      "+g.NAMES[g.biome()].to_upper(),322,42,16,color,548)
 # The two heroes in the scene are the actual participants.
 g.hud.inset(g,Rect2(44,533,555,132),COPPER)
 v.label(g,a.name+"   и   "+b.name,101,568,24,v.PALE,438,HORIZONTAL_ALIGNMENT_CENTER)
 g.center(o.trait+"   ·   "+o.trust,321,596,16,MINT,420)
 v.rule(g,124,613,395,COPPER)
 g.center("Долг перед товарищем" if personal else "←   →      Выбрать напарника",321,645,16,LABEL,420)
 for side in [PREV,NEXT]:
  if personal:break
  var x=side.get_center().x
  var sign_x=-1 if side==PREV else 1
  var p=Vector2(x,571)
  var c=FOG if side.has_point(mouse) else GOLD
  g.draw_polyline(PackedVector2Array([p+Vector2(-6*sign_x,-10),p+Vector2(4*sign_x,0),p+Vector2(-6*sign_x,10)]),c,2.4,true)
 var frame=Rect2(637,39,596,639)
 g.box(frame,COPPER,HAZE)
 v.corners(g,frame.grow(-6),color)
 v.label(g,o.name,674,101,34,color,521)
 g.txt(o.line1,676,140,19,FOG,513)
 g.txt(o.line2,676,168,19,FOG,513)
 g.txt("До возвращения в город" if personal else "Награда после победы в следующем бою",676,205,16,LABEL,513)
 var rows=[]
 if personal:
  rows=[["Дать слово","Y   Защитить спасителя · ход и 3 MP","Нарушенное слово снизит доверие на 1",MINT],["Отложить разговор","Вернёмся к этому в следующей вылазке","",GOLD],["Не давать обещания","Доверие и ответная защита сохранятся","",LABEL]]
 else:
  rows=[[o.take,o.item+"   ·   "+o.price,o.trial,ROSE],[o.spare,o.gain+"    ·    "+o.gift,"",MINT],["Пройти мимо","Без испытания и награды","",LABEL]]
 for i in 3:
  var r=option(i)
  var y=r.position.y
  var active=i==v.selection
  var row=rows[i]
  var ink=row[3]
  g.box(r,ink if active else Color("4c4539"),Color("141c20").lerp(ink,.104 if active else .008))
  if active:v.corners(g,r,ink)
  var p=Vector2(708,r.get_center().y)
  v.lozenge(g,p,19.,ink)
  v.lozenge(g,p,16.,HAZE)
  g.center(str(i+1),p.x,p.y+6,16,ink,34)
  v.label(g,row[0],742,y+31,21,ink,433)
  g.txt(row[1],742,y+57,16,FOG,430)
  if i==0:
   g.txt("Доверие +1 (до +2) · обоим −12 стресса" if personal else o.power,742,y+82,15,LABEL,432)
   g.txt(row[2],742,y+108,15,ROSE,432)
  if i==1:g.txt("При травме доверие не пострадает" if personal else "Оба героя должны остаться в строю",742,y+81,15,LABEL,432)
 g.center("1 – 3    Выбор     ·     ↑ ↓    и    Enter    Подтвердить",935,585,15,LABEL,508)
 var hint="Ручное управление     ·     M   Автопилот"
 if not g.s.manual:
  hint="P   Возобновить отсчёт" if v.held else "Авто  %d     ·     %d с     /     P   Без таймера"%[o.auto,ceili(v.remaining)]
  g.draw_rect(Rect2(689,603,492*clampf(v.remaining/v.TIME_TO_CHOOSE,0.,1.),2),color)
 g.center(hint,935,636,16,color,495)
 var fade=1.-smoothstep(0.,.32,g.t-v.entered)
 if fade>0.:g.draw_rect(Rect2(0,0,1280,720),Color(.02,.016,.012,fade*.74))
