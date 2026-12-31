extends RefCounted

const ACTIONS={
 KEY_UP:"Вперёд",KEY_DOWN:"Назад",KEY_LEFT:"Влево",KEY_RIGHT:"Вправо",
 KEY_A:"Удар / поворот",KEY_D:"Защита / поворот",KEY_SPACE:"Навык / действие",KEY_C:"Привал",
 KEY_Y:"Защитить спасителя",KEY_X:"Выход / перенос",KEY_E:"Разговор / отвод",KEY_Q:"Услуги",KEY_G:"Город / карта",
 KEY_J:"Набережная / лицо",KEY_N:"Время суток / черты",KEY_F:"Обзор / фильтр / узор",KEY_M:"Автопилот",
 KEY_P:"Пауза",KEY_TAB:"Скорость",KEY_T:"Тактика",KEY_L:"Боевой журнал",
 KEY_I:"Осмотр",KEY_U:"Рюкзак",KEY_O:"Отчёт",KEY_S:"Продажа",
 KEY_Z:"Замок / раса",KEY_R:"Новый отряд / запас",KEY_B:"Музыка",KEY_V:"Эффекты",
 KEY_H:"Журнал / волосы",KEY_K:"Зелья / кожа"}
const ARROWS={KEY_UP:"↑",KEY_DOWN:"↓",KEY_LEFT:"←",KEY_RIGHT:"→",KEY_SPACE:"Пробел",KEY_TAB:"Tab"}
const LABELS=["Размер текста","Музыка","Эффекты","Окружение","Пиксель","Эффекты в заведениях"]
const LIMITS=[[85,125],[0,100],[0,100],[0,100],[0,1],[0,2]]
const BUTTON=Rect2(962,633,263,55)
var values=[100,85,90,65,1,1]
var mapping={}
var opened=false
var page=0
var row=0
var capture=false
var hint=""
var warning=""
var token=RegEx.new()
var labels={}
var cache={}

func _init():
 token.compile("(?<![A-Za-z0-9])([A-Z]|Tab|Пробел|Стрелки)(?![A-Za-z0-9])")
 reset_keys()

func keyname(k):
 return ARROWS.get(k,OS.get_keycode_string(k))

func reset_keys():
 for k in ACTIONS:mapping[k]=k
 rebuild()

func rebuild():
 cache.clear()
 labels.clear()
 for k in mapping:
  if k!=mapping[k]:labels[keyname(k)]=keyname(mapping[k])
 if [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN].any(func(k):return mapping[k]!=k):
  labels["Стрелки"]=directions()

func directions():
 return "%s %s %s %s"%[keyname(mapping[KEY_LEFT]),keyname(mapping[KEY_UP]),keyname(mapping[KEY_RIGHT]),keyname(mapping[KEY_DOWN])]

func describe(s):
 if labels.is_empty():return s
 if cache.has(s):return cache[s]
 var text=s
 var hits=token.search_all(s)
 hits.reverse()
 for hit in hits:
  var word=hit.get_string()
  if labels.has(word):text=text.left(hit.get_start())+labels[word]+text.substr(hit.get_end())
 if cache.size()>512:cache.clear()
 cache[s]=text
 return text

func valid(k):
 return k in ARROWS or (k>=KEY_A and k<=KEY_Z)

func assign(k,target):
 var other=mapping.find_key(target)
 if other!=null:mapping[other]=mapping[k]
 mapping[k]=target
 rebuild()

func read_config(cfg):
 for i in [0,1,2,3,5]:
  var v=cfg.get_value("controls","level"+str(i),values[i])
  if typeof(v)==TYPE_INT:values[i]=clampi(v,LIMITS[i][0],LIMITS[i][1])
 for k in ACTIONS:
  var key=cfg.get_value("bindings",str(k),k)
  if typeof(key)==TYPE_INT and valid(key):assign(k,key)

func save_config(cfg):
 for i in [0,1,2,3,5]:cfg.set_value("controls","level"+str(i),values[i])
 for k in mapping:cfg.set_value("bindings",str(k),mapping[k])

func code(e):
 if e.physical_keycode>=KEY_A and e.physical_keycode<=KEY_Z:return e.physical_keycode
 return e.keycode

func translate(e):
 if not e is InputEventKey:return e
 var k=code(e)
 if not valid(k):return e
 var key=mapping.find_key(k)
 var copy=e.duplicate()
 copy.keycode=KEY_NONE if key==null else key
 return copy

func held(k):
 var target=mapping[k]
 return Input.is_physical_key_pressed(target) or (target in ARROWS and Input.is_key_pressed(target))

func move_axis():
 return Vector2(int(held(KEY_RIGHT))-int(held(KEY_LEFT)),int(held(KEY_DOWN))-int(held(KEY_UP))).limit_length()

func rows():
 return 6 if page==0 else 15

func cell(i):
 return Rect2(216,152+i*68,848,62) if page==0 else Rect2(215+(i%2)*432,153+floori(i/2.)*52,419,46)

func action():
 return ACTIONS.keys()[(page-1)*15+row]

func adjust(g,sign):
 if page:
  capture=true
  hint=""
  return
 if row==4:values[row]=1-values[row]
 else:values[row]=clampi(values[row]+sign*(1 if row==5 else 5),LIMITS[row][0],LIMITS[row][1])
 if row==1:g.muted=false
 if row==2:g.sfx_on=true
 if row==4:g.district.fine_pixels=values[row]==1
 g.apply_levels()
 if row==2:g.cue("ward",-14)

func close(g):
 capture=false
 if g.store_preferences():opened=false
 else:warning="Ошибка записи. Повторите или нажмите Esc ещё раз для выхода."

func change(p):
 page=posmod(p,3)
 row=0
 capture=false
 hint=""

func handle(g,e):
 var key=e is InputEventKey and e.pressed and not e.echo
 var click=e is InputEventMouseButton and e.pressed and e.button_index==1
 if not opened:
  if not ((key and e.keycode==KEY_F9) or (click and g.menu and g.preview<0 and g.book<0 and BUTTON.has_point(e.position))):return false
  opened=true
  warning=""
  change(0)
  values[4]=int(g.district.fine_pixels)
  return true
 if capture:
  if key:
   var target=code(e)
   if target==KEY_ESCAPE:capture=false
   elif valid(target):
    assign(action(),target)
    capture=false
    hint="Назначено   ·   "+keyname(target)
   else:hint="Выберите букву, стрелку, Tab или пробел"
  elif click:capture=false
  return true
 if key:
  match e.keycode:
   KEY_ESCAPE,KEY_F9:
    if warning!="":opened=false
    else:close(g)
   KEY_TAB,KEY_PAGEDOWN:change(page+1)
   KEY_PAGEUP:change(page-1)
   KEY_UP,KEY_DOWN:
    var step=1 if page==0 else 2
    row=posmod(row+(step if e.keycode==KEY_DOWN else -step),rows())
   KEY_LEFT,KEY_RIGHT:
    var sign=1 if e.keycode==KEY_RIGHT else -1
    if page:row=posmod(row+sign,rows())
    else:adjust(g,sign)
   KEY_ENTER,KEY_SPACE:adjust(g,1)
   KEY_BACKSPACE:
    if page:reset_keys();hint="Исходные клавиши восстановлены"
 if click:
  var p=e.position
  for i in 3:
   if Rect2(216+i*288,92,272,46).has_point(p):change(i);return true
  if Rect2(866,608,196,51).has_point(p):close(g);return true
  if page and Rect2(210,608,310,51).has_point(p):reset_keys();hint="Исходные клавиши восстановлены";return true
  for i in rows():
   if cell(i).has_point(p):
    row=i
    if not page and row<4 and p.x>=591 and p.x<=897:
     values[row]=roundi(lerpf(LIMITS[row][0],LIMITS[row][1],(p.x-591)/306.)/5.)*5
     adjust(g,0)
    else:adjust(g,-1 if p.x<591 else 1)
    break
 return true

func draw(g):
 var gold=g.GOLD
 var jade=g.JADE
 var white=g.IVORY
 g.draw_rect(Rect2(0,0,1280,720),Color("050513c9"))
 g.box(Rect2(181,19,918,674),gold,Color("101123ff"))
 g.txt("Настройки",217,69,29,gold)
 g.txt("Tab   Вкладки     ·     Esc   Сохранить и выйти",600,65,16,jade,464,HORIZONTAL_ALIGNMENT_RIGHT)
 for i in 3:
  var c=gold if page==i else Color("968560")
  g.box(Rect2(216+i*288,92,272,46),c,Color("382739") if page==i else g.INK)
  g.center(["Звук и экран","Управление","Действия"][i],352+i*288,122,18,white,258)
 for i in rows():
  var r=cell(i)
  var x=r.position.x
  var y=r.position.y
  var c=gold if row==i else Color("53506a")
  g.box(r,c,Color("372738") if row==i else g.INK)
  if page:
   var k=ACTIONS.keys()[(page-1)*15+i]
   g.txt(ACTIONS[k],x+16,y+30,17,white,279)
   g.center("…" if row==i and capture else keyname(mapping[k]),x+350,y+30,18,jade,111)
  else:
   var muted=(i==1 and g.muted) or (i==2 and not g.sfx_on)
   g.txt(LABELS[i],x+21,y+40,20,white,271)
   g.center("−",556,y+40,23,gold,48)
   g.center("+",1026,y+40,23,gold,48)
   if i==5:g.center(["Низкие","Средние","Высокие"][values[i]],757,y+40,18,jade,310)
   elif i==4:g.center("Мелкий" if values[4] else "Крупный",757,y+40,18,jade,310)
   else:
    var f=inverse_lerp(LIMITS[i][0],LIMITS[i][1],values[i])
    g.draw_rect(Rect2(591,y+29,306,6),Color("474059"))
    g.draw_rect(Rect2(591,y+29,306*f,6),jade)
    g.draw_circle(Vector2(591+306*f,y+32),7,gold)
    g.center("Выкл." if muted else str(values[i])+"%",952,y+40,16,white,85)
 var msg="← →   Изменить    ·    ↑ ↓   Выбрать строку" if not page else "Enter   Назначить    ·    Занятые клавиши меняются местами"
 if capture:msg="Нажмите новую клавишу    ·    Esc   Отмена"
 g.center(warning if warning else (hint if hint else msg),640,592,16,jade,844)
 if page:g.txt("Backspace   Сбросить клавиши",217,641,16,gold,379)
 else:g.txt("Образец текста журнала",217,641,17,white,550)
 g.box(Rect2(866,608,196,51),gold)
 g.center("Готово",964,641,19,gold,184)
