extends RefCounted

const Crowns=preload("res://hunt_crowns.gd")
const GOLD=Color("f1c885")
const FOG=Color("b1c2c3")
const BONE=Color("f9eed6")
const BRASS=Color("866041")
const SEA=Color("91e7cd")
const RED=Color("ff957c")
const BUTTON=Rect2(18,240,374,41)
const FRAME=Rect2(607,39,619,642)
var reading=false
var choice=0
var wearer=0
var feedback=""

func stage(g):
 return g.s.get("hunt",{}).get("stage","")

func showing(g):
 if g.s.is_empty() or g.start or g.menu or g.preview>=0 or g.book>=0 or g.s.dead:return false
 return (reading and stage(g)=="offer") or stage(g) in ["prison","reward"]

func available(g):
 return stage(g)=="offer" and not g.paused and not g.hud.opened and not g.hud.chronicle.opened and not g.atlas.opened and g.hud.available(g)

func after_step(g,previous,cmd):
 if cmd.begins_with("new") or cmd=="resume" or stage(g)!=previous:
  reading=false
  choice=0
  feedback=""
  wearer=0
  if stage(g)=="reward":
   if g.s.party[0].hp<=0:cycle(g,1)
   g.cue("ward",-6)
  elif stage(g)=="prison":g.cue("knell",-9)
 if cmd.begins_with("hunt "):
  if showing(g):feedback=g.s.result
  elif g.s.result!="":
   g.note=g.s.result
   g.note_until=Time.get_ticks_msec()+3550

func cycle(g,step):
 for i in 5:
  wearer=posmod(wearer+step,5)
  if g.s.party[wearer].hp>0:break
 g.cue("door",-18)
 choice=0

func options(g):
 var h=g.s.hunt
 match h.stage:
  "offer":
   return [["Принять проклятие","Победите стаю, затем выследите охотника.","hunt swear",GOLD],
           ["Пройти мимо","Вернуться к развилке без проклятия.","",FOG]]
  "prison":
   return [["Освободить душу","Восстановить 25% HP перед боем. Чистый венец.","hunt free",SEA],
           ["Сковать душу","Охотник получит +50% HP. Сила венца удвоится.","hunt bind",RED],
           ["Сломать цепи","Завершить охоту без венца. Забрать 2 пепла.","hunt leave",FOG]]
  "reward":
   return [["Надеть венец","Прежний убор останется в рюкзаке или на складе.","hunt wear "+str(wearer),SEA],
           ["Переплавить","Отказаться от венца и получить 2 сердца.","hunt melt",GOLD]]
 return []

func rect(g,i):
 return Rect2(643,(340 if stage(g)=="prison" else 411)+i*83,547,74)

func change(i):
 return Rect2(667+i*458,300,46,54)

func execute(g,i):
 var rows=options(g)
 if i>=rows.size():return
 var cmd=rows[i][2]
 reading=false
 if cmd!="":
  g.step(cmd)
 else:
  g.route_wait=4. if not g.s.manual else 0.
  g.cue("door",-14)
 g.queue_redraw()

func handle(g,e):
 if not showing(g) and not available(g):return false
 var key=g.prefs_ui.translate(e).keycode if e is InputEventKey and e.pressed and not e.echo else KEY_NONE
 var click=e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT
 if not showing(g):
  if key!=KEY_3 and not (click and BUTTON.has_point(e.position)):return false
  reading=true
  choice=0
  feedback=""
  g.atlas.following=false
  g.cue("knell",-12)
  g.queue_redraw()
  return true
 var rows=options(g)
 if key==KEY_F5 and g.persistent:
  if g.save_progress():feedback="Сохранено   ·   "+g.saved.stamp
 elif key==KEY_ESCAPE and reading:execute(g,1)
 elif key in [KEY_UP,KEY_DOWN]:
  choice=posmod(choice+(1 if key==KEY_DOWN else -1),rows.size())
  g.cue("steel",-20)
 elif key in [KEY_LEFT,KEY_RIGHT] and stage(g)=="reward":cycle(g,1 if key==KEY_RIGHT else -1)
 elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:execute(g,choice)
 elif key in [KEY_1,KEY_2,KEY_3]:execute(g,key-KEY_1)
 elif e is InputEventMouseMotion:
  for i in rows.size():
   if rect(g,i).has_point(e.position):choice=i
 elif click:
  if stage(g)=="reward":
   for i in 2:
    if change(i).has_point(e.position):
     cycle(g,1 if i else -1)
     return true
  for i in rows.size():
   if rect(g,i).has_point(e.position):
    execute(g,i)
    return true
 g.queue_redraw()
 return true

func tint(g):
 return Color(Crowns.LIGHT[int(g.s.hunt.mark)-1])

func teaser(g):
 if stage(g)=="offer":
  var c=tint(g)
  g.hud.inset(g,BUTTON,c,BUTTON.has_point(g.get_local_mouse_position()))
  g.txt("3    Чёрная охота",33,267,16,GOLD,165)
  g.txt(g.s.hunt.name,193,267,15,c,183,HORIZONTAL_ALIGNMENT_RIGHT)
 elif stage(g)=="trail" and not g.s.combat:
  var y=255 if g.s.get("crossing") and g.s.crossing.choice else 172
  g.hud.inset(g,Rect2(18,y,374,39),BRASS)
  g.txt("Охота   /   Победите первую стаю",32,y+26,16,tint(g),346)

func battle(g):
 var h=g.s.get("hunt",{})
 if h.get("stage","") not in ["duel","trail"]:return
 var rules=wrap_lines(g,h.rule,247,15)
 var tactic=wrap_lines(g,h.tactic,247,15) if h.stage=="duel" else []
 g.hud.inset(g,Rect2(16,79,270,42+20*(rules.size()+tactic.size())),BRASS)
 g.vigil.label(g,h.name,27,105,17,tint(g),246)
 for i in rules.size():g.txt(rules[i],27,129+i*20,15,BONE,249)
 for i in tactic.size():g.txt(tactic[i],27,129+(i+rules.size())*20,15,GOLD,249)

func wrap_lines(g,text,w,n):
 var list=[]
 var line=""
 for word in text.split(" "):
  var value=word if line=="" else line+" "+word
  if g.font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x>w:
   list.append(line)
   line=word
  else:line=value
 list.append(line)
 return list

func paragraph(g,text,y,c,w=535,n=18):
 for line in wrap_lines(g,text,w,n):
  g.txt(line,652,y,n,c,w)
  y+=n+8

func draw(g):
 var h=g.s.hunt
 var v=g.vigil
 var mouse=g.get_local_mouse_position()
 var c=tint(g)
 var reward=h.stage=="reward"
 var index=["offer","prison","reward"].find(h.stage)
 g.draw_texture_rect(g.art.shade,Rect2(0,0,1280,720),false,Color(1,1,1,.89))
 g.draw_rect(Rect2(0,0,1280,720),Color("06041129"))
 for i in 80:
  g.draw_rect(Rect2(0,480+i*3,1280,3),Color("050910",.86*smoothstep(0.,1.,i/52.)))
 g.hud.inset(g,FRAME,BRASS)
 g.draw_rect(FRAME.grow(-8),Color("4b3b2e"),false)
 v.corners(g,FRAME,GOLD)
 v.label(g,"ЧЁРНАЯ ОХОТА",647,91,17,GOLD,256)
 for i in 3:
  var at=Vector2(1054+50*i,84)
  v.lozenge(g,at,11,GOLD if i<=index else BRASS)
  v.lozenge(g,at,7,c if i==index else Color("27333d"))
  if i<2:g.draw_line(at+Vector2(12,0),at+Vector2(38,0),BRASS,1.3,true)
 v.label(g,[h.name,"Судьба пленника",h.crown][index],647,154,36,BONE,548)
 v.rule(g,649,177,534,BRASS)
 if h.stage=="offer":
  paragraph(g,h.trail,212,FOG)
  paragraph(g,h.rule,282,c)
  v.label(g,h.crown,652,355,21,GOLD,530)
  paragraph(g,h.power,384,BONE)
 elif h.stage=="prison":
  paragraph(g,h.prison,210,BONE)
  paragraph(g,"Тёмный венец   ·   "+h.boost+"   ·   до +6 стресса в начале боя",278,RED,536,16)
 else:
  var hero=g.s.party[wearer]
  v.label(g,"Тёмный венец" if h.bound else "Чистый венец",651,212,19,RED if h.bound else SEA,530)
  paragraph(g,h.power,246,BONE)
  for i in 2:
   g.hud.inset(g,change(i),GOLD,change(i).has_point(mouse))
   g.center("→" if i else "←",change(i).get_center().x,334,22,GOLD,36)
  v.label(g,hero.name+"   /   "+hero.role,721,334,20,GOLD,399,HORIZONTAL_ALIGNMENT_CENTER)
  g.center("Сейчас надето   ·   "+hero.items[1],917,382,15,FOG,530)
 var rows=options(g)
 for i in rows.size():
  var row=rows[i]
  var r=rect(g,i)
  var active=choice==i
  g.hud.inset(g,r,row[3] if active else Color("645642"),active)
  var p=r.position
  v.lozenge(g,p+Vector2(35,37),23,row[3])
  v.lozenge(g,p+Vector2(35,37),20,Color("101416"))
  g.center(str(i+1),p.x+35,p.y+43,17,row[3],32)
  v.label(g,row[0],p.x+72,p.y+30,20,row[3],451)
  g.txt(row[1],p.x+72,p.y+55,15,BONE if active else FOG,465)
 var hint="← →   Выбрать героя     ·     Enter   Подтвердить" if reward else "↑ ↓   Выбор     ·     Enter   Подтвердить"
 if h.stage=="offer":hint+="     ·     Esc   Назад"
 if feedback:hint=feedback
 if g.writing_error:hint=g.writing_error
 g.center(hint,917,634,16,FOG,542)
 v.rule(g,88,588,434,GOLD)
 v.label(g,g.s.party[wearer].name if reward else h.hunter,39,628,28,BONE,529,HORIZONTAL_ALIGNMENT_CENTER)
 var caption="Примерка   /   %d из 5"%(wearer+1) if reward else ("Элитный охотник" if index==0 else h.tactic)
 var lines=wrap_lines(g,caption,524,16)
 for i in lines.size():g.center(lines[i],306,656+i*21,16,c,533)
