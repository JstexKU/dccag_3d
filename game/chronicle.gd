extends RefCounted

const NIGHT=Color("090e12fb")
const COPPER=Color("896441")
const GOLD=Color("edc07e")
const IVORY=Color("f9eccf")
const FAINT=Color("acbfc2")
const COOL=Color("92d9c1")
const HOT=Color("ff976a")
const TABS=["Реликвии","Узы отряда","Летопись","Владыки","Мемориал"]
const USE=Rect2(686,530,388,46)
const BACK=Rect2(1086,58,108,58)
var opened=false
var page=0
var cursor=0
var info={}
var from_journal=false
var gallery

func show(g,inside):
 info=g.bridge("chronicle")
 opened=true
 from_journal=inside
 page=0
 cursor=maxi(0,int(info.worn)-1)
 g.hud.opened=true
 g.queue_redraw()

func tab(i):
 return Rect2(344+i*148,62,142,50)

func row(i):
 return Rect2(95,163+i*39,421,36)

func go(g,n):
 page=posmod(n,TABS.size())
 if gallery:gallery.render_target_update_mode=SubViewport.UPDATE_DISABLED
 cursor=maxi(0,int(info.worn)-1) if page==0 else 0
 if page==3:cursor=maxi(0,int(info.seal)-1)
 if page==1:
  var active=info.bonds.find_custom(func(b):return b.rank!=0)
  if active>=0:cursor=active

func handle(g,e,key,click):
 var pt=e.position if click else Vector2.ZERO
 var wheel=e is InputEventMouseButton and e.pressed and e.button_index in [4,5]
 if key in [KEY_ESCAPE,KEY_H,KEY_F11] or (click and BACK.has_point(pt)):
  opened=false
  if gallery:gallery.render_target_update_mode=SubViewport.UPDATE_DISABLED
  g.hud.opened=from_journal and key not in [KEY_H,KEY_F11]
 elif key in [KEY_TAB,KEY_LEFT,KEY_RIGHT]:go(g,page+(-1 if key==KEY_LEFT else 1))
 elif key in [KEY_UP,KEY_DOWN] or wheel:
  var count=[11,10,maxi(0,info.entries.size()-9) if info.entries else 0,11,maxi(1,info.memorial.size())][page]
  var shift=1 if key==KEY_DOWN or (wheel and e.button_index==5) else -1
  cursor=clampi(cursor+shift,0,count) if page==2 else posmod(cursor+shift,count)
 elif (key in [KEY_SPACE,KEY_ENTER] or (click and USE.has_point(pt))) and page==0:
  if g.s.town and info.items[cursor].owned and info.worn!=cursor+1:
   g.step("attune "+str(cursor+1))
   info=g.bridge("chronicle")
   g.cue("ward",-11)
 elif (key in [KEY_SPACE,KEY_ENTER] or (click and USE.has_point(pt))) and page==3:
  if g.s.town and info.lords[cursor].wins>0 and info.seal!=cursor+1:
   g.step("seal "+str(cursor+1))
   info=g.bridge("chronicle")
   g.cue("ward",-11)
 elif click:
  for i in TABS.size():
   if tab(i).has_point(pt):go(g,i)
  if page==4:
   var first=memorial_start()
   for i in mini(9,info.memorial.size()):
    if row(i).has_point(pt):cursor=first+i
  elif page!=2:
   for i in (10 if page==1 else 11):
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
 for i in TABS.size():
  var active=i==page
  g.hud.inset(g,tab(i),GOLD if active else COPPER,active or tab(i).has_point(mouse))
  g.center(TABS[i],tab(i).get_center().x,94,17,GOLD if active else FAINT,137)
 g.center("Esc    Назад",1140,94,16,IVORY if BACK.has_point(mouse) else FAINT,107)
 v.rule(g,92,137,1097,COPPER)
 if page==2:history(g)
 elif page==4:memorial(g)
 else:
  g.draw_line(Vector2(541,167),Vector2(541,584),COPPER)
  for i in (10 if page==1 else 11):
   var r=row(i)
   var y=r.position.y+24
   if i==cursor or r.has_point(mouse):g.hud.inset(g,r,COOL if i==cursor else COPPER,true)
   if page==3:
    var lord=info.lords[i]
    var tone=Color(lord.hue) if lord.wins>0 else FAINT
    g.center(g.signs.ROMAN[i],132,y,15,tone,56)
    g.txt(lord.name,173,y,17,IVORY if lord.wins>0 or cursor==i else FAINT,278)
    if lord.wins>0:v.lozenge(g,Vector2(487,y-6),8,GOLD if info.seal==i+1 else tone)
   elif page==0:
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
  if page==3:dominion(g)
  elif page==0:relic(g)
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
  g.center(g.s.party[index].name,x,374,20,IVORY,226)
  if b.has("rescues") and b.rescues[j]>0:
   g.center("Спасений от напарника · %d"%b.rescues[j]+("   ·   Y" if b.ready[j] else ""),x,397,14,COOL,232)
 g.vigil.rule(g,842,268,76,c)
 g.vigil.label(g,b.label,580,437,28,c,600,HORIZONTAL_ALIGNMENT_CENTER)
 var n=int(b.rank)
 var rule="Совместная победа после обета укрепляет доверие."
 if n>0:rule="Первый удар по каждому из двоих слабее на %d%%."%(20*n)
 if n<0:rule="Первый удар по каждому из двоих сильнее на %d%%."%(-10*n)
 g.center(rule,880,480,18,IVORY,602)
 g.center(b.get("history","Совместных побед пока нет"),880,515,16,FAINT,602)
 if b.has("ready") and true in b.ready:
  g.center("Y   Защитить спасителя   ·   ход и 3 MP   ·   следующий удар −50%",880,553,16,COOL,602)
 else:
  g.center("Доверие влияет на первый удар. Помогает один живой союзник.",880,553,16,FAINT,602)

func memorial_start():
 return clampi(cursor-4,0,maxi(0,info.memorial.size()-9))

func memorial(g):
 var list=info.memorial
 var v=g.vigil
 if list.is_empty():
  g.icons.paint(g,Vector2(640,286),"fire",GOLD,64)
  g.center("Здесь хранятся имена павших",640,368,27,IVORY,840)
  g.center("В этой экспедиции нет безвозвратных потерь.",640,411,18,FAINT,840)
  return
 var first=memorial_start()
 for i in mini(9,list.size()):
  var n=first+i
  var r=row(i)
  var active=n==cursor
  if active or r.has_point(g.get_local_mouse_position()):g.hud.inset(g,r,GOLD if active else COPPER,active)
  var y=r.position.y+24
  g.txt(list[n].name,110,y,16,IVORY if active else FAINT,291)
  g.txt("Этаж %d"%list[n].floor,407,y,15,GOLD,95,HORIZONTAL_ALIGNMENT_RIGHT)
 g.center("Запись %d из %d"%[cursor+1,list.size()],305,565,16,FAINT,385)
 g.draw_line(Vector2(541,167),Vector2(541,584),COPPER)
 var f=list[cursor]
 g.icons.paint(g,Vector2(875,189),"fire",GOLD,42)
 v.label(g,f.name,572,250,29,GOLD,605,HORIZONTAL_ALIGNMENT_CENTER)
 var role=f.role
 if f.has("level"):role+="    ·    "+f.race+"    ·    Ур. %d"%f.level
 g.center(role,875,281,17,COOL,595)
 g.center("Этаж %d    ·    "%f.floor+(f.cause if f.cause else "Причина гибели неизвестна"),875,316,16,IVORY,592)
 v.rule(g,594,339,562,COPPER)
 if not f.has("feats"):
  g.center("В старой летописи не сохранились подробности.",875,418,17,FAINT,592)
  return
 var labels=["Побеждено врагов","Боссов","Блоков","Исцелено HP","Подъёмов","Тайн"]
 for i in 6:
  var x=592+188*(i%3)
  var y=373+35*int(i/3)
  g.txt(labels[i],x,y,14,FAINT,144)
  g.txt(str(int(f.feats[i])),x+135,y,16,IVORY,44,HORIZONTAL_ALIGNMENT_RIGHT)
 v.rule(g,594,430,562,COPPER)
 g.center("ПАМЯТНАЯ ВЕЩЬ",875,461,14,GOLD,548)
 if f.item:g.icons.item(g,f.item,602,490,17,IVORY,548)
 else:g.center("Именной жетон",875,490,17,IVORY,548)
 if f.witness:
  g.center(f.witness,875,536,17,COOL,565)
  g.center("«"+f.words+"»",875,568,16,IVORY,592)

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

# Only the selected rig is live. The combat clock stays paused while the
# miniature breathes in its own world, independent of arena lighting.
const Creature=preload("res://monster.gd")
var model
var rim
var eye
var seconds=0.

func advance(g,dt):
 if not opened or page!=3:return
 if not gallery:
  gallery=SubViewport.new()
  gallery.size=Vector2i(548,416)
  gallery.own_world_3d=true
  gallery.transparent_bg=true
  gallery.msaa_3d=Viewport.MSAA_2X
  g.add_child(gallery)
  eye=Camera3D.new()
  eye.projection=Camera3D.PROJECTION_ORTHOGONAL
  gallery.add_child(eye)
  var key=DirectionalLight3D.new()
  key.light_color=Color("ffe2c8")
  key.light_energy=1.6
  key.rotation_degrees=Vector3(-36,42,0)
  gallery.add_child(key)
  rim=DirectionalLight3D.new()
  rim.light_energy=2.15
  rim.rotation_degrees=Vector3(-18,-137,0)
  gallery.add_child(rim)
  model=Creature.new()
  gallery.add_child(model)
 var l=info.lords[cursor]
 gallery.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 if model.kind!=l.form:
  model.build(l.form,g.district.layout[l.form],g.district.kit)
  rim.light_color=Color(l.hue)
  var frame=Creature.book_frame(l.form)
  eye.size=frame.x*.87
  eye.position=Vector3(0,frame.y+.3,8.0)
  eye.look_at(Vector3(0,frame.y,0))
 seconds+=dt
 model.rotation.y=-.19+.45*sin(seconds*.65)
 model.animate(seconds,0.,"",0.,0.)

func dominion(g):
 var l=info.lords[cursor]
 var ink=Color(l.hue)
 var progress=info.lords.filter(func(a):return a.wins>0).size()
 var p=Vector2(880,296)
 g.center(g.NAMES[cursor]+"    /    Печати  %d из 11"%progress,880,176,17,FAINT,595)
 g.glow(p,116,Color(ink,.3))
 g.signs.sigil(g,p,91,ink.darkened(.24),cursor)
 if gallery and model.kind==l.form:g.draw_texture_rect(gallery.get_texture(),Rect2(p-Vector2(147,112),Vector2(294,224)),false)
 g.vigil.label(g,"II    "+l.spell,569,427,24,ink,618,HORIZONTAL_ALIGNMENT_CENTER)
 g.center("Волна    ·    "+l.effect,880,453,16,IVORY,608)
 g.vigil.rule(g,649,468,462,COPPER)
 var extra="    ·    Инициатива +2" if l.black else ""
 g.center(l.seal+"    /    Побед  "+str(int(l.wins))+extra,880,495,18,GOLD,556)
 g.center(l.power,880,519,16,IVORY,606)
 var active=info.seal==cursor+1
 var enabled=g.s.town and l.wins>0 and not active
 var line="Ударьте в колокол после первой победы"
 if l.wins>0:line="Печать действует на весь отряд" if active else ("Enter    Взять печать" if enabled else "Сменить можно в столице")
 if enabled:g.hud.inset(g,USE,GOLD,USE.has_point(g.get_local_mouse_position()))
 g.center(line,880,559,17,GOLD if active or enabled else FAINT,546)
