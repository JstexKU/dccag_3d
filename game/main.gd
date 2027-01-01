extends Node2D
const Formation=preload("res://formation.gd")
const GOLD=Color("eac180")
const IVORY=Color("f4e8d0")
const JADE=Color("9acabc")
const INK=Color("111414f5")
const RED=Color("e6544a")
var vigil=preload("res://vigil.gd").new()
var hunt=preload("res://hunt.gd").new()
var atlas=preload("res://atlas.gd").new()
var icons=preload("res://field_icons.gd").new()
var hud=preload("res://overlay.gd").new()
var city_ui=preload("res://city.gd").new()
var signs=preload("res://signs.gd").new()
var impacts=true

func at_site():
 return not (menu or start or book>=0 or preview>=0 or s.is_empty() or s.dead) and not s.get("site",{}).is_empty()

func at_tale():
 return not (menu or start or book>=0 or preview>=0 or s.is_empty() or s.dead) and not s.get("tale",{}).is_empty()

func deciding():
 return at_site() or at_bell() or at_tale()


func at_bell():
 return not (menu or start or book>=0 or preview>=0 or s.is_empty() or s.dead) and s.get("vigil",{}).get("stage","") in ["bell","spoils"]
const NAMES=["Гнилые Катакомбы","Затопленные Гроты","Пепельные Недра","Кристальный Лабиринт","Затонувший Лес","Грибные Топи","Забытые Архивы","Обсидиановые Шахты","Осквернённый Санктуарий","Астральный Разлом","Трон Бездны"]
var core
var s={}
var art={}
var t=0.0
var cooldown=0.0
var route_wait=0.0
var rest_until=-1.0
var camp_auto=false
var rest_start=0.0
var rest_count=0
var rest_hp=0
var rest_mp=0
func camping():
 return not start and not s.town and not s.combat and not s.dead and (t<rest_until or camp_auto)

func rest_stats(state,key):
 var v=0
 for h in state.party:v+=int(h[key])
 return v

func rest_transition(next,cmd):
 if cmd.begins_with("new") or next.town or next.combat or next.dead:
  rest_until=-1.0
  camp_auto=false
  return
 var begin=next.manualRest or (next.rest>0 and not camp_auto and not next.manual)
 if begin:
  rest_start=t
  rest_count=int(next.rest)
  rest_hp=rest_stats(s,"hp")
  rest_mp=rest_stats(s,"mp")
  camp_auto=not next.manualRest
  rest_until=t+(1.0 if camp_auto else 5.5)
  slide=Vector2.ZERO
  damage.clear()
 if camp_auto and next.rest<=0:
  camp_auto=false
  rest_until=t+1.1

var paused=false
var speed=1
var start=true
const Appearance=preload("res://appearance.gd")
var looks=[]
var hide_hat=false
var slot=0
var edit_mode=false
const Design=preload("res://anatomy/design.gd")
const DETAIL_BUTTON=Rect2(829,104,219,43)
var edit_backup={}
var details_page=false
var detail_row=0
var preview_linen=false
var detail_offset=6
const BODY_BUTTON=Rect2(554,542,294,41)
const LINEN_BUTTON=Rect2(855,542,190,41)
func next_details():
 detail_offset={6:16,16:26,26:6}[detail_offset]
 detail_row=0

func detail_choices(h,key):
 if key==16:return Design.Shape.NAMES[int(h.sex)]
 return Design.choices(h.race,key)


func open_editor(index):
 if edit_backup.is_empty():
  active_run=true
  edit_backup={"looks":looks.duplicate(true),"slot":slot,"hat":hide_hat,"angle":hero_angle}
  step("edit begin")
  details_page=false
  detail_row=0
  detail_offset=6
  preview_linen=false
 slot=index
 edit_mode=true

func finish_editor(accept):
 if not accept:
  looks=edit_backup.looks
  slot=edit_backup.slot
  hide_hat=edit_backup.hat
  hero_angle=edit_backup.angle
 step("edit accept" if accept else "edit cancel")
 edit_backup.clear()
 edit_mode=false
 details_page=false
 if accept:save_progress()

func roll_party():
 open_editor(0)
 edit_mode=false
 step("edit random")
 for i in 5:
  var h=s.party[i]
  var seed_value=hash([int(s.seed),int(h.roster),i])
  var picks=Design.values(h.race,Appearance.roll(seed_value))
  var rng=RandomNumberGenerator.new()
  rng.seed=seed_value+1
  for key in range(6,16):
   picks[key]=rng.randi_range(0,Design.choices(h.race,key).size()-1)
  Design.Shape.assign(picks,h["class"],h.sex,seed_value)
  looks[i]=picks

func detail_rect(i):
 return Rect2(554+250*(i%2),162+66*int(i/2),241,59)

func detail_label(h,key):
 if key>=Design.LABELS.size() or (key in [17,18] and not h.sex):return ""
 if key==13 and h.race in ["dragonkin","olongr"]:return "Гребень"
 if key==14:
  if h.race in ["human","elf","dwarf"]:return "Борода" if not h.sex else ""
  return {"beastman":"Уши","olongr":"Кристаллы"}.get(h.race,"Рога")
 if key==15 and h.race not in ["dragonkin","beastman","demonkin"]:return ""
 return Design.LABELS[key]

func change_detail(row,direction):
 var key=row+detail_offset
 var h=s.party[slot]
 if detail_label(h,key)=="":return
 detail_row=row
 var picks=Design.values(h.race,looks[slot])
 picks[key]=posmod(picks[key]+direction,detail_choices(h,key).size())
 looks[slot]=picks

func draw_details(h):
 var picks=Design.values(h.race,looks[slot])
 for i in 10:
  var rect=detail_rect(i)
  var key=i+detail_offset
  var label=detail_label(h,key)
  if label=="":continue
  var x=rect.get_center().x
  box(rect,JADE if detail_row==i or rect.has_point(get_local_mouse_position()) else Color("766143"))
  center(label,x,rect.position.y+22,15,GOLD,228)
  var options=detail_choices(h,key)
  center(options[mini(picks[key],options.size()-1)]+"  ›",x,rect.position.y+46,17,JADE,228)
 center("↑ ↓   Параметр      Пробел   Сменить      Shift   Назад",800,527,16,IVORY,505)
 box(BODY_BUTTON,JADE)
 center("G   "+{6:"Телосложение и бельё",16:"Бёдра и руки",26:"Черты лица и рост"}[detail_offset]+"   ›",701,570,16,JADE,288)
 box(LINEN_BUTTON,JADE)
 center("U   "+("Экипировка" if preview_linen else "Бельё"),950,570,16,JADE,182)

var damage=[]
var slide=Vector2.ZERO
var town_stride=0.0
var map_stride=0.0
var failure=""
var test=false
var font=ThemeDB.fallback_font

var district
var press=ColorRect.new()
func _ready():
 press.show_behind_parent=true
 press.mouse_filter=Control.MOUSE_FILTER_IGNORE
 press.size=Vector2(1280,720)
 press.material=ShaderMaterial.new()
 press.material.shader=preload("res://print.gdshader")
 add_child(press)
 texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
 for key in ["land0","land1","land2"]:
  var im=Image.load_from_file(ProjectSettings.globalize_path("res://"+key+".png"))
  art[key]=ImageTexture.create_from_image(im)
 var halo=GradientTexture2D.new()
 halo.width=256
 halo.height=256
 halo.fill=GradientTexture2D.FILL_RADIAL
 halo.fill_from=Vector2(.5,.5)
 halo.fill_to=Vector2(1,.5)
 halo.gradient=Gradient.new()
 halo.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
 art.halo=halo
 var shade=halo.duplicate(true)
 shade.fill_to=Vector2(1.17,.5)
 shade.gradient=Gradient.new()
 shade.gradient.offsets=PackedFloat32Array([0,.52,.79,1])
 shade.gradient.colors=PackedColorArray([Color("05051200"),Color("05051200"),Color("06051944"),Color("020311da")])
 art.shade=shade
 if DisplayServer.get_name()!="headless":load_bank()
 open_profile()
 var windows=OS.get_name()=="Windows"
 var binary="res://dccag-core.exe" if windows else "res://dccag-core"
 core=OS.execute_with_pipe(ProjectSettings.globalize_path(binary),["--campaign",campaign_path] if persistent else [],true)
 if core.is_empty():
  failure="Ядро не запущено. Откройте игру через "+("run.bat" if windows else "run.sh")
  return
 signs.data=bridge("codex")
 init_score()
 if persistent:
  saved=bridge("status")
  landing=saved.get("available",false)
  if not saved.get("ok",false):writing_error=saved.get("error",failure)
 step("new42" if not persistent else "new"+str(randi_range(1,999999999)))
 if landing:
  var previous=bridge("resume")
  if previous.has("view"):
   s.party=previous.party
   apply_saved_looks(previous.view)
 district=preload("res://borough.gd").new()
 add_child(district)
 district.setup(self)
 if persistent:
  var prefs=ConfigFile.new()
  if prefs.load(campaign_path+".ini")==OK:district.fine_pixels=prefs.get_value("video","fine",true)
 district.update_world(0.0)
 update_portraits()
 test="--check" in OS.get_cmdline_user_args()
 if test: check()
 elif "--rest-test" in OS.get_cmdline_user_args():
  test=true
  rest_test()
 elif "--gallery" in OS.get_cmdline_user_args():
  test=true
  gallery()
 elif "--city-walk" in OS.get_cmdline_user_args():
  if "--race-preview" in OS.get_cmdline_user_args():
   preview_company("--reverse" in OS.get_cmdline_user_args())
   if "--fight-preview" in OS.get_cmdline_user_args():
    command("go")
    for tick in 240:
     if s.combat or s.dead:break
     step("tick")
    cooldown=1.3
   else:
    district.zoom=7.5 if "--headwear-preview" in OS.get_cmdline_user_args() else 9.
    command("city")
    if "--headwear-preview" in OS.get_cmdline_user_args():
     district.update_world(0.)
     for i in 5:
      var doll=district.actors[i]
      print("Headwear ",s.party[i].race," ",doll.headgear," visible=",doll.Hat.visible," ports=",doll.Head.mesh.has_meta("passages"))
  else:command("city")
 elif "--tour" in OS.get_cmdline_user_args():
  test=true
  tour()

func check():
 for stage in ["city","map","battle","manual","after"]:
  if stage=="map": command("go")
  if stage=="battle":
   for i in 100:
    if s.combat: break
    step("tick")
   assert(s.combat)
  if stage=="manual":
   command("m")
   for i in 30:
    if s.waiting:break
    step("tick")
   assert(s.waiting)
   command("right")
  if stage=="after":
   command("a")
   command("m")
   for i in 100:
    if not s.combat:break
    step("tick")
   assert(not s.combat)
  queue_redraw()
  if DisplayServer.get_name()=="headless":
   await get_tree().process_frame
   await get_tree().process_frame
  else:
   await RenderingServer.frame_post_draw
   get_viewport().get_texture().get_image().save_png("/tmp/dc-"+stage+".png")
  print(stage," ",s.log)
 get_tree().quit()

func _exit_tree():
 if core and core.has("stdio"):core.stdio.close()

var paths_ui=preload("res://paths.gd").new()
var prefs_ui=preload("res://preferences.gd").new()
var bank={}
var voices=[]
var voice=0
var sfx_on=true
var cue_rng=RandomNumberGenerator.new()
var previous_clip={}
var step_after=0.
func paving(pos:Vector2):
 if pos.y>=48 and pos.y<=53 and pos.x in [4.,5.,16.,17.,74.,75.,84.,85.]:return "timber"
 return "stone"

func load_bank():
 preload("res://hall_sounds.gd").fill(bank)
 for k in ["sweep","arrow","steel","crush","bite","spell","heal","ward","door","drums","stone","timber","coins","page","seal","anvil","shears","vial","mug"]:
  bank[k]=[]
  for n in 3:
   var clip=AudioStreamWAV.load_from_file(ProjectSettings.globalize_path("res://sfx/%s%d.wav"%[k,n]))
   assert(clip!=null,k)
   bank[k].append(clip)
 bank["knell"]=[AudioStreamWAV.load_from_file(ProjectSettings.globalize_path("res://sfx/knell.wav"))]
 for i in 10:
  var player=AudioStreamPlayer.new()
  add_child(player)
  player.set_meta("base",0.)
  voices.append(player)

func cue(key,volume=-10):
 if not sfx_on or test or voices.is_empty():return
 var player=voices[voice]
 voice=(voice+1)%voices.size()
 var clips=bank[key]
 var index=cue_rng.randi_range(0,clips.size()-1)
 if clips.size()>1 and previous_clip.get(key,-1)==index:
  index=(index+cue_rng.randi_range(1,clips.size()-1))%clips.size()
 previous_clip[key]=index
 player.stream=clips[index]
 player.set_meta("base",float(volume))
 player.volume_linear=db_to_linear(volume)*prefs_ui.values[2]*.01
 player.pitch_scale=cue_rng.randf_range(.94,1.05)
 player.play()

func step(cmd):
 if failure!="":return
 var next=bridge(cmd)
 if next.is_empty():return
 var previous_hunt=hunt.stage(self)
 atlas.advance(s,next,cmd)
 var had_tale=not s.get("tale",{}).is_empty()
 var previous_site=s.get("site",{}).get("kind","")
 var previous_stage=s.get("vigil",{}).get("stage","")
 if cmd.begins_with("new"):
  city_ui.archive.clear()
  city_ui.travel=-1
  city_ui.opened=false
  hide_hat=false
  looks=Appearance.DEFAULTS.duplicate(true)
  if cmd!="new42":
   for i in 5:looks[i]=Appearance.roll(hash([cmd,i]))
 if next.get("crossing") and next.crossing.choice and not next.manual and (s.is_empty() or s.get("town",false) or s.get("floor",0)!=next.floor or s.get("manual",false)):
  route_wait=4.0
 else:route_wait=0.
 rest_transition(next,cmd)
 if not s.is_empty() and not cmd.begins_with("new"):
  if district and s.get("visit",false):district.rooms.observe(district,s,next,cmd)
  if next.town and s.town:
   var delta_pos=street(next)-street(s)
   if delta_pos.length()>0:
    if s.manual and not next.visit and not s.visit and delta_pos.length()<=1.05 and t>=step_after:
     cue(paving(street(next)),-17)
     step_after=t+.16
    look_y=signf(delta_pos.y)
    town_offset=-delta_pos
    town_stride=town_offset.length()/maxf(.016,(.245 if s.manual else .17)/speed)
    if delta_pos.x!=0:facing=signf(delta_pos.x)
   if next.visit and not s.visit:cue("door")
  if not next.combat:action={}
  if next.combat and s.combat and (cmd in ["tick","a","enter","d","cover","rescue","partner"] or (s.has("beltTarget") and cmd.is_valid_int() and not next.has("beltTarget"))):
   choreograph(next,cmd)
  slide=Vector2(next.x-s.x,next.y-s.y).limit_length(1)*Vector2(82,65)
  if slide!=Vector2.ZERO:
   look_y=signf(slide.y)
   map_stride=slide.length()*speed/(.135 if next.manual else .28)
  if slide.x!=0:facing=signf(slide.x)
  if s.combat and next.combat:add_numbers(next)
  else:damage.clear()
  if next.combat and not s.combat:cue("drums")
  if next.floor!=s.floor or next.town!=s.town:slide=Vector2.ZERO
 if cmd.begins_with("new") or next.town!=s.get("town",false):
  town_offset=Vector2.ZERO
  action={}
  look_y=0
  trail.clear()
 if next.town and next.visit!=s.get("visit",false):
  town_offset=Vector2.ZERO
  trail.clear()
 if next.town and (s.is_empty() or next.tx!=s.tx or next.ty!=s.ty or trail.is_empty()):
  if trail.is_empty():
   for cell in next.get("formation",[]):trail.append(Vector2(cell.X,cell.Y))
  else:trail.push_front(street(next))
  if trail.size()>26:trail.pop_back()
 if next.visit:street_until=0.0
 if not next.visit or next.phase!=s.get("phase",-1) or not s.get("visit",false):
  trading=false
  orders_open=false
  if t>=street_until:chat=""
 var boundary=next.town!=s.get("town",false) or next.floor!=s.get("floor",0) or next.combat!=s.get("combat",false) or next.visit!=s.get("visit",false) or next.rest!=s.get("rest",0) or next.gold!=s.get("gold",0) or next.done!=s.get("done",false)
 if not s.is_empty() and not cmd.begins_with("new"):
  if next.warehouse>s.get("warehouse",0):
   note="На склад отправлено вещей    +%d     ·     U   Рюкзак"%(next.warehouse-s.get("warehouse",0))
   note_until=Time.get_ticks_msec()+3000
  elif next.town and not s.town and next.reports:
   note="Отряд вернулся    ·    O   Итоги похода"
   note_until=Time.get_ticks_msec()+3000
 if not cmd.begins_with("new") and not cmd.begins_with("edit "):city_ui.remember(self,s,next)
 var won=not s.is_empty() and s.get("combat",false) and not next.combat and not next.dead and not next.town and not cmd.begins_with("new")
 if won and next.city.cargo.Wins>s.city.cargo.Wins:
  note="+2 "+next.city.material+"    ·    F1   Добыча"
  var gained=next.city.cargo.Relics-s.city.cargo.Relics
  if gained>0:note+="    ·    Трофеи +%d"%gained
  note_until=Time.get_ticks_msec()+2100
 if won and next.memory!="" and (next.memory!=s.get("memory","") or s.get("promise","")!=""):
  note=next.memory
  note_until=Time.get_ticks_msec()+5100
  cue("ward",-11)
 if next.combat and next.danger.get("safe",false):
  if returning or withdrawal!=next.danger.main:
   withdrawal=int(next.danger.main)
   shift_time=t
   returning=false
 elif not next.combat:
  withdrawal=-1
 elif withdrawal>=0 and not returning:
  shift_time=t+.45/speed
  returning=true
 s=next
 hunt.after_step(self,previous_hunt,cmd)
 city_ui.after_step(self,cmd)
 var site_changed=previous_site!=s.site.get("kind","") or had_tale!=at_tale()
 if (at_bell() and previous_stage!=s.vigil.stage) or ((at_tale() or at_site()) and site_changed):vigil.open(self)
 if previous_stage=="oath" and s.vigil.stage=="":
  note="Клятва исполнена    ·    +12 пепла    +2 сердца" if not s.town and not s.dead else "Клятва нарушена    ·    Ставка сгорела"
  note_until=Time.get_ticks_msec()+3600
  cue("knell")
 if (cmd.begins_with("bell ") and not s.combat) or ((previous_site!="" or had_tale) and site_changed):
  note=s.result
  note_until=Time.get_ticks_msec()+3200
 if persistent and active_run and edit_backup.is_empty() and not cmd.begins_with("new"):
  pending_ticks+=1
  if boundary or site_changed or previous_hunt!=hunt.stage(self) or previous_stage!=s.vigil.stage or cmd!="tick" or s.dead or s.visit or s.combat or pending_ticks>=12:save_progress()
 change_score()
 if camping():
  cooldown=.72
  return
 cooldown=(0.86 if s.combat else ((1.65 if s.visit else (.245 if s.manual else .17)) if s.town else 0.29))/speed
 if s.get("voice") and s.voice.age==0 and cmd=="tick":
  cooldown+=(.44 if s.combat else .23)/speed


const IMPACT=.47
const KINDS={"calm":"Спокойствие","mana_potion":"Мана","ascend":"Пробуждение","sunder":"Срыв волны","trust":"Поддержка","rift":"Разлад","wave":"Волна","evade":"Отвод","rescue":"В укрытие","shield":"Щит","drain":"Потеря маны","blast":"Взрыв","shatter":"Раскол","breath":"Дыхание","candle":"Свеча поглотила удар","windup":"Подготовка приёма","escape":"Побег","strike":"Удар","crit":"Крит","poison":"Яд","enchant":"Чары","skill":"Навык","heal":"Лечение","leech":"Вампиризм","sacrifice":"Жертва","retaliate":"Ответный огонь","potion":"Зелье","level":"Уровень","stress":"Стресс","revive":"Подъём","guarded":"Прикрытие","block":"Блок","dodge":"Уклонение","miss":"Промах","guard":"Защита","fall":"Падение","chill":"Заморозка","fear":"Страх","hit":"Урон"}
var journal=false
var journal_paused=false
var journal_scroll=0

func handle_journal(e):
 var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else KEY_NONE
 var mouse=e.button_index if e is InputEventMouseButton and e.pressed else 0
 if journal:
  if key in [KEY_L,KEY_ESCAPE] or mouse==2:
   journal=false
   paused=journal_paused
  elif s.get("history"):
   var shift=int(key==KEY_UP or mouse==4)-int(key==KEY_DOWN or mouse==5)
   journal_scroll=clampi(journal_scroll+shift,0,maxi(0,s.history.size()-11))
  queue_redraw()
  return true
 if menu or start or inspected>=0 or book>=0 or preview>=0 or s.is_empty():return false
 if key==KEY_L:
  journal_paused=paused
  paused=true
  journal=true
  journal_scroll=0
  queue_redraw()
  return true
 return false

func draw_journal():
 draw_rect(Rect2(0,0,1280,720),Color("050715bb"))
 box(Rect2(164,66,952,588),GOLD,Color("10101cfb"))
 txt("Хроника боя",196,116,29,GOLD)
 txt("ПАУЗА    /    Последние 64 события",737,112,16,JADE,358)
 var history=s.get("history")
 if not history:
  center("Боевых событий пока нет",640,360,22,IVORY,700)
 else:
  var end=history.size()-journal_scroll
  var first=maxi(0,end-11)
  for n in range(first,end):
   var ev=history[n]
   var y=166+(n-first)*41
   var accent=event_color(ev)
   if int(ev.Action)%2:draw_rect(Rect2(181,y-26,916,38),Color("211f30"))
   txt("Р%d  ·  %d"%[ev.Round,ev.Action],196,y,15,Color("ada6bf"),118)
   txt(ev.From,320,y,17,IVORY,205)
   center(KINDS.get(ev.Kind,ev.Kind),623,y,17,accent,190)
   txt(ev.To,736,y,17,IVORY,212)
   if ev.Amount!=0:txt("%+d %s"%[ev.Amount,{"calm":"стресс","mana_potion":"MP"}.get(ev.Kind,"HP")],960,y,17,accent,124,HORIZONTAL_ALIGNMENT_RIGHT)
  txt("%d–%d / %d"%[first+1,end,history.size()],941,625,15,IVORY,144)
 txt("↑ ↓   Листать        L / Esc   Вернуться",196,625,16,JADE)
func event_color(ev):
 if ev.Kind=="calm":return icons.BOTTLES.stress
 if ev.Kind=="mana_potion":return icons.BOTTLES.mp
 if signs.TONES.has(ev.Kind):return signs.TONES[ev.Kind]
 if not KINDS.has(ev.Kind):return JADE if ev.Amount>=0 else GOLD
 if ev.Kind=="rift":return RED
 if ev.Kind=="crit":return GOLD
 if ev.Kind=="poison":return TINT.poison
 if ev.Kind=="enchant":return Color("d49aff")
 if ev.Kind=="fall":return RED
 return RED if ev.Amount<0 else JADE

func add_numbers(next):
 var lanes={}
 for ev in next.get("events",[]):
  if ev.Amount==0 and ev.Kind not in ["trust","rift"]:continue
  var key=int(ev.Target)
  var pt=Vector2.ZERO
  if key<0:pt=hero_pos(-1-key)
  elif s.enemies:
   for j in s.enemies.size():
    if s.enemies[j].id==key:pt=foe_pos(j)
  if pt==Vector2.ZERO:continue
  var lane=lanes.get(key,0)
  lanes[key]=lane+1
  var at=t+action.get("duration",.79/speed)*IMPACT
  if ev.Kind in ["poison","potion","escape"]:at=t+.06/speed
  var label=KINDS[ev.Kind] if ev.Kind in ["trust","rift"] else "%+d"%ev.Amount
  if not KINDS.has(ev.Kind):label=ev.Kind+" "+label
  if ev.Kind in ["calm","mana_potion","crit","poison","potion","leech","enchant","revive","retaliate","blast","shatter","breath"]:label=KINDS[ev.Kind]+" "+label
  damage.append([pt-Vector2(0,lane*24),label,at,event_color(ev),ev.Kind=="crit" or signs.TONES.has(ev.Kind),.65/sqrt(float(speed)),ev.Kind])

func draw_numbers():
 for d in damage:
  var age=(t-d[2])/d[5]
  if age<0 or age>=1:continue
  if d.size()>6:signs.burst(self,d[0]-Vector2(0,39),d[6],age)
  var c=Color(d[3],1.-smoothstep(.72,1.,age))
  var size=roundi((24 if d[4] else 19)+5*(1.-smoothstep(0.,.28,age)))
  center(d[1],d[0].x,d[0].y-63-55*age,size,c,189)

func _process(delta):
 if district:mix_frame(delta)
 if atlas.opened:return
 if district and hunt.showing(self):
  t+=delta
  district.update_world(0.)
  queue_redraw()
  return
 if hud.opened:
  hud.chronicle.advance(self,delta)
  queue_redraw()
  return
 if city_ui.opened:
  city_ui.frame(self,delta)
  return
 if signs.opened:return
 if prefs_ui.opened or paths_ui.opened:
  queue_redraw()
  return
 if deciding():
  vigil.frame(self,delta)
  return
 if cycle_panel():
  queue_redraw()
  return
 if not district or inspected>=0 or pack_open or pilot_open:return
 district.update_world(0.0 if paused else delta)
 update_portraits()
 press.material.set_shader_parameter("pitch",1.0 if district.fine_pixels else maxf(2.,roundf(get_viewport().get_texture().get_size().y/480.)))
 press.material.set_shader_parameter("strength",.46 if district.scene_id=="map" else .62)
 if not paused:
  var was_camping=camping()
  t+=delta
  if was_camping and not camping():change_score()
 if not paused and action.has("impact") and progress()>=IMPACT:
  cue(action.impact)
  if action.wounds.values().has("blast"):cue("knell",-9)
  elif action.wounds.values().has("shatter"):cue("ward",-8)
  elif action.a.get("critical",false):cue("crush",-8)
  action.erase("impact")
 if not paused:town_offset=town_offset.move_toward(Vector2.ZERO,delta*town_stride)
 if not paused: slide=slide.move_toward(Vector2.ZERO,delta*map_stride)
 while damage and t-damage[0][2]>damage[0][5]:damage.pop_front()
 if not test and not menu and failure=="" and not start and not paused and not s.dead:
  if route_wait>0.:
   route_wait-=delta
   queue_redraw()
   return
  if camping():
   if camp_auto:
    cooldown-=delta
    if cooldown<=0:step("tick")
   queue_redraw()
   return
  cooldown-=delta
  if cooldown<=0 and atlas.following:atlas.walk(self)
  if cooldown<=0 and s.town and not s.visit and s.manual and s.goal<0:
   for direction in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN]:
    if prefs_ui.held(direction):
     command({KEY_LEFT:"left",KEY_RIGHT:"right",KEY_UP:"up",KEY_DOWN:"down"}[direction])
     break
  if cooldown<=0 and (action.is_empty() or progress()>=1) and (s.goal>=0 or not s.manual or (s.combat and not s.waiting)):step("tick")
 queue_redraw()

func command(cmd):
 if failure!="":return
 if cmd=="music":
  muted=not muted
  apply_levels()
  return
 if cmd=="reset" and persistent:
  if not save_progress():return
  menu_paused=paused
  paused=not start
  menu=true
  seed_entry=true
  seed_text=""
  confirm_new=false
  return
 if cmd=="reset":
  start=true
  menu=false
  edit_mode=false
  paused=false
  damage.clear()
  step("new"+str(randi_range(1,999999)))
  return
 if s.dead:return
 if start:
  if cmd in ["go","city"]:
   active_run=true
   start=false
   menu=false
   cue("door")
   step(cmd)
  return
 if not test and s.combat and not action.is_empty() and progress()<1 and (cmd in ["a","enter","d","left","right","cover","rescue","partner","p","1","2","3","4","5","6"] or cmd.begins_with("focus ")):return
 if cmd=="pause":paused=not paused
 elif paused:return
 elif camping():
  if cmd=="enter" and not camp_auto:
   rest_until=-1.0
   change_score()
  return
 elif s.town and s.manual and cmd=="speed" and s.visit and s.phase==0:step("tab")
 elif cmd=="speed":speed=3 if speed==1 else 1
 elif s.town:
  if cmd in ["left","right","up","down"] and not s.visit and town_offset.length()>.02:return
  if cmd=="m" or s.manual:
   var north=s.manual and not s.visit and cmd=="up" and s.ty==2 and absf(s.tx-district.daily.NORTH_X)<=1
   step(cmd)
   if north and s.town and not s.visit and s.ty==2:
    var guard=district.daily.WATCH+int(s.tx>district.daily.NORTH_X)
    if greeter!=guard or t>=street_until:street_greeting(guard)
 elif not paused and not s.town and (cmd=="m" or s.manual):
  step(cmd)

const TRADE_OFFER=Rect2(829,78,430,45)
const FORGE_OFFER=Rect2(755,508,507,37)
func can_brand():
 return s.manual and s.vigil.hearts>0 and s.vigil.ash>=3

func ask_for_service():
 district.meet(5)
 orders_open=true
 order_cursor=0
 if s.phase==3 and s.orders:
  var candle=s.orders.find_custom(func(o):return o.name.begins_with("Чёрная свеча"))
  if candle>=0:order_cursor=candle
 s.result=""

var trading=false
var orders_open=false
var order_cursor=0
const SPECIAL=["Дорожная корзина","Городская ведомость","Травмы и купель","Отдых, свеча и чай","Наставничество","Починка и усиление","Усиление комплекта","Зелья на заказ","Проверка снаряжения"]
const UNAVAILABLE=["Для корзины нужны три свободных места","","У бойцов достаточно здоровья и маны","Отряд спокоен","Обучение доступно бойцам ниже уровня лидера","Нет подходящих предметов","Нет подходящих предметов","Нет свободных ячеек для зелий",""]
func order_key(e):
 if not e is InputEventKey or not e.pressed:return false
 if e.keycode==KEY_Q:
  if not e.echo:
   if s.phase==4:bridge("pilot cancel")
   orders_open=not orders_open
   order_cursor=0
   s.result=""
  return true
 if not orders_open:return false
 match e.keycode:
  KEY_UP,KEY_DOWN:
   order_cursor=posmod(order_cursor+(1 if e.keycode==KEY_DOWN else -1),maxi(1,s.orders.size()))
  KEY_ENTER,KEY_SPACE:
   if not e.echo and s.orders and not s.orders[order_cursor].info:
    command("order:"+str(order_cursor))
    order_cursor=mini(order_cursor,maxi(0,s.orders.size()-1))
  KEY_ESCAPE:orders_open=false
  KEY_LEFT,KEY_RIGHT,KEY_TAB,KEY_R:pass
  _:return false
 return true
var chat=""
var street_until=0.0
var greeter=-1

func street_greeting(i):
 greeter=i
 street_until=t+4
 chat=district.daily.line(i,district.actors[i].activity)
 cue("rustle",-22)

func talk(n,j):
 var rumors=["У Лейлы можно продать старое оружие. Нажми Tab.","Загляни в гильдию перед походом. Там платят за контракты.","Для привала купи в таверне провизию.","У Марты есть чёрная свеча. Она отводит удар Палача. Спроси про услуги (Q).","Мы из Серебряной роты. Без припасов в гроты не идём.","Бранн укрепляет сталь. За кожей иди к Руне.","Сюда приносят лёгкую броню и сумки.","Перед боем проверь запас зелий.","Гектор откроет обратный путь на уже пройденные этажи."]
 if n==3 and j==5:chat="Менестрель   ·   Следующая песня о тех, кто вернулся из Бездны."
 elif n==3 and j==6:chat="Барабанщик   ·   Слышишь шаги за дверью? Даже стража идёт в такт."
 elif n==3 and j==7:chat="Флейтист   ·   «Перевозчика» я выучил у лодочника на набережной."
 elif n==4 and district.indoor_count==4:chat="Ночной караул   ·   Тренировки начнутся в шесть утра."
 elif n==4 and j%2:chat="Отряд «Медные совы»   ·   Мы за сундуками. А вы за какой наградой?"
 elif n==3 and j%2:chat="Постоялец   ·   Марта берёт десять золотых за ночлег на сеновале."
 else:chat=rumors[n]
 cue("rustle",-22)

func _input(e):
 if hunt.handle(self,e):return
 if atlas.handle(self,e):return
 if hud.handle(self,e):return
 if district and city_ui.handle(self,e):return
 if district and not prefs_ui.opened and not paths_ui.opened and signs.handle(self,prefs_ui.translate(e) if signs.opened else e):
  queue_redraw()
  return
 if district and not seed_entry and prefs_ui.handle(self,e):
  queue_redraw()
  return
 if not seed_entry:e=prefs_ui.translate(e)
 if deciding():
  vigil.handle(self,e)
  return
 if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F10:
  impacts=not impacts
  note="Движение камеры при крите   ·   "+("Вкл" if impacts else "Выкл")
  note_until=Time.get_ticks_msec()+2200
  store_preferences()
  return
 if district and paths_ui.handle(self,e):
  queue_redraw()
  return
 if cycle_panel():
  if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER,KEY_SPACE]:
   step("continue")
   route_wait=4.0 if s.get("crossing") and s.crossing.choice and not s.manual else 0.
   queue_redraw()
  return
 if pilot_input(e):return
 if pack_input(e):return
 if handle_journal(e):return
 if not (menu or start or paused or inspected>=0 or book>=0 or preview>=0 or camping()) and s.get("crossing") and s.crossing.choice and not s.manual:
  if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_1,KEY_2]:
   step("route1" if e.keycode==KEY_1 else "route2")
   return
  if e is InputEventMouseButton and e.pressed and e.button_index==1 and Rect2(18,161,374,76).has_point(e.position):
   step("route1" if e.position.y<199 else "route2")
   return
 if seed_entry:
  seed_event(e)
  return
 if persistent and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F5 and not landing and not s.get("dead",false):
  active_run=true
  if not edit_backup.is_empty():finish_editor(true);return
  if save_progress():
   note="Сохранено   ·   "+saved.stamp
   note_until=Time.get_ticks_msec()+2000
  return
 if inspected>=0:
  look_input(e)
  return
 if not menu and book<0 and preview<0 and not s.is_empty():
  if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_RIGHT and Rect2(18,610,1242,94).has_point(e.position):
   orientation=0
   inspect_hero(int((e.position.x-18)/250))
   return
  if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_I:
   orientation=0
   inspect_hero(Formation.next_slot(s.party,slot,1))
   return
 if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F8:
  district.switch_art()
  return
 if book>=0:
  if e is InputEventKey and e.pressed:
   match e.keycode:
    KEY_ESCAPE,KEY_F7:book=-1
    KEY_LEFT:book=posmod(book-1,SPECIES.size())
    KEY_RIGHT:book=posmod(book+1,SPECIES.size())
    KEY_SPACE:demo=(demo+1)%5
    KEY_A:turn-=PI/8;return
    KEY_D:turn+=PI/8;return
   demo_start=t
  return
 if menu and preview<0:
  menu_event(e)
  return
 var open_book=e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F7
 if start and preview<0 and e is InputEventMouseButton and e.pressed and e.button_index==1:
  if hud.RANDOM_PARTY.has_point(e.position):roll_party();return
  if edit_mode:
   if hud.EDIT_CANCEL.has_point(e.position):finish_editor(false);return
   if hud.EDIT_DONE.has_point(e.position):finish_editor(true);return
 if start and preview<0 and not edit_mode and e is InputEventMouseButton and e.pressed and e.button_index==1:
  if not edit_backup.is_empty():
   if hud.ACCEPT_PARTY.has_point(e.position):finish_editor(true);return
   if hud.CANCEL_PARTY.has_point(e.position):finish_editor(false);return
   if e.position.y<610:return
  if hud.BESTIARY.has_point(e.position):open_book=true
  if hud.ATLAS.has_point(e.position):
   preview=0
   show_arena=false
   return
  if hud.BACK.has_point(e.position):
   menu=true
   menu_index=0
   return
 if start and preview<0 and not edit_mode and open_book:
  book=0
  demo_start=t
  return
 if not start and s.get("visit",false) and s.town and s.manual and not paused:
  if trading and order_key(e):return
  if trading and e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
   if s.phase==4:bridge("pilot cancel")
   trading=false
   return
  if not trading:
   if int(s.phase) in [3,5]:
    if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_Q:
     ask_for_service()
     return
    if e is InputEventMouseButton and e.pressed and e.button_index==1 and TRADE_OFFER.has_point(e.position):
     ask_for_service()
     return
   if e is InputEventKey and e.pressed:
    if e.keycode in [KEY_E,KEY_ENTER,KEY_SPACE]:
     if not e.echo:
      orders_open=false
      district.meet(5)
     return
    if e.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_R]:return
   if e is InputEventMouseButton and e.pressed and e.button_index==1 and e.position.y>68 and e.position.y<550:
    orders_open=false
    district.room_click(e.position)
    return
 if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_V:
  sfx_on=not sfx_on
  if sfx_on:cue("ward")
  else:
   for player in voices:player.stop()
   for player in district.rooms.sound.players:player.stop()
  return
 if not start and s.get("town",false) and s.visit and s.manual and s.phase==3 and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_R:
  command("stock")
  return
 if district and s.get("town",false) and not start and not s.visit and not paused:
  if e is InputEventKey and e.pressed and e.echo and e.keycode in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN]:return
  if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_N:
   district.next_light()
   return
  if s.manual and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_J:
   command("walk9")
   return
  if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F:
   district.overview=not district.overview
   return
  if e is InputEventMouseButton and e.pressed and e.button_index in [4,5]:
   district.overview=false
   district.zoom=clampf(district.zoom+(2 if e.button_index==5 else -2),8,38)
   return
 if preview>=0:
  if e is InputEventKey and e.pressed and not e.echo:
   match e.keycode:
    KEY_ESCAPE,KEY_F6:preview=-1;camp_preview=false
    KEY_LEFT:preview=posmod(preview-1,11)
    KEY_RIGHT:preview=(preview+1)%11
    KEY_SPACE:camp_preview=false;show_arena=not show_arena
    KEY_C:camp_preview=not camp_preview
  return
 if start and e is InputEventKey and e.pressed and not e.echo:
  if e.keycode==KEY_R:roll_party();return
  if not edit_mode and not edit_backup.is_empty() and e.keycode not in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5]:
   if e.keycode in [KEY_ENTER,KEY_ESCAPE]:finish_editor(e.keycode==KEY_ENTER)
   return
 if start and not edit_mode and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F2:
  command("go")
  return
 if start and not edit_mode and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F6:
  preview=0
  show_arena=false
  return
 if e is InputEventKey and e.pressed:
  if start and not e.echo:
   if e.keycode>=KEY_1 and e.keycode<=KEY_5:
    open_editor(e.keycode-KEY_1)
    return
   if edit_mode:
    if e.keycode in [KEY_A,KEY_D]:hero_angle+=(PI/8)*(1 if e.keycode==KEY_D else -1);return
    if e.keycode in [KEY_ENTER,KEY_ESCAPE]:finish_editor(e.keycode==KEY_ENTER);return
    if e.keycode==KEY_TAB:details_page=not details_page;return
    if details_page:
     if e.keycode==KEY_U:preview_linen=not preview_linen;return
     if e.keycode==KEY_G:next_details();return
     if e.keycode in [KEY_UP,KEY_DOWN]:
      for i in 10:
       detail_row=posmod(detail_row+(1 if e.keycode==KEY_DOWN else -1),10)
       if detail_label(s.party[slot],detail_row+detail_offset)!="":break
      return
     if e.keycode==KEY_SPACE:change_detail(detail_row,-1 if e.shift_pressed else 1);return
    if e.keycode in [KEY_LEFT,KEY_RIGHT]:slot=posmod(slot+(1 if e.keycode==KEY_RIGHT else -1),5);return
    if e.keycode==KEY_T:hide_hat=not hide_hat;return
    var trait_index=[KEY_J,KEY_N,KEY_F].find(e.keycode)
    if trait_index>=0:
     Appearance.cycle(looks[slot],trait_index,-1 if e.shift_pressed else 1)
     return
    var channel=[KEY_K,KEY_H,KEY_E].find(e.keycode)
    if channel>=0:
     var count=Appearance.choices(s.party[slot].race)[channel].size()
     looks[slot][channel]=posmod(looks[slot][channel]+(-1 if e.shift_pressed else 1),count)
     return
    var field={KEY_Z:"race",KEY_X:"gender",KEY_C:"class"}.get(e.keycode,"")
    if field!="":step("edit %d %s"%[slot,field])
    return
  if e.keycode==KEY_ESCAPE:
   if active_run:save_progress()
   if not paused and s.get("town",false) and s.visit and s.manual:command("back")
   else:
    menu=true
    menu_paused=paused
    if not start:paused=true
    menu_index=0
    confirm_new=false
   return
  if e.echo and e.keycode not in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN]:return
  if e.keycode==KEY_B:command("music");return
  if e.keycode==KEY_G and start:command("city");return
  if s.get("town",false) and not start and s.manual and not s.visit and e.keycode>=KEY_1 and e.keycode<=KEY_9:
   command("walk"+str(e.keycode-KEY_1))
   return
  if e.echo and (s.get("combat",false) or not e.keycode in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN]):return
  if e.keycode==KEY_Y and s.has("partner"):
   command("partner")
   return
  if e.keycode==KEY_Q and s.get("waiting",false) and hud.can_order(self):
   command("cover")
   return
  var key={KEY_ENTER:"go" if start else "enter",KEY_SPACE:"go" if start else "enter",KEY_M:"m",KEY_P:"pause",KEY_TAB:"speed",KEY_LEFT:"left",KEY_RIGHT:"right",KEY_UP:"up",KEY_DOWN:"down",KEY_A:"a",KEY_D:"d",KEY_C:"c",KEY_X:"x",KEY_R:"reset" if paused or s.get("dead",false) or start else ""}.get(e.keycode,"")
  if key!="":command(key)
 if e is InputEventMouseButton and e.pressed and e.button_index==1:
  var p=e.position
  if s.get("waiting",false) and not paused and p.y>175:
   if battle_click(p):return
  if start and p.y>=610:
   open_editor(clampi(int((p.x-18)/250),0,4))
   return
  if start and edit_mode:
   if DETAIL_BUTTON.has_point(p):details_page=not details_page;return
   if details_page:
    if LINEN_BUTTON.has_point(p):preview_linen=not preview_linen;return
    if BODY_BUTTON.has_point(p):next_details();return
    for i in 10:
     if detail_rect(i).has_point(p):change_detail(i,-1 if e.shift_pressed else 1);return
    return
   for i in 3:
    if trait_rect(i).has_point(p):
     Appearance.cycle(looks[slot],i,-1 if e.shift_pressed else 1)
     return
   if Rect2(813,445,219,38).has_point(p):hide_hat=not hide_hat;return
   for row in 3:
    if Rect2(572,166+row*48,456,41).has_point(p):
     step("edit %d %s"%[slot,["race","gender","class"][row]])
     return
    var colors=Appearance.choices(s.party[slot].race)[row]
    for col in colors.size():
     if swatch(row,col).grow(2).has_point(p):
      looks[slot][row]=col
      return
   return
  if start and Rect2(310,540,315,55).has_point(p):command("city")
  elif start and Rect2(650,540,320,55).has_point(p):command("go")
  elif not start and s.town and s.manual and not s.visit and p.y>=70 and p.y<550:
   if can_brand() and FORGE_OFFER.has_point(p):
    command("walk5")
    return
   if district:
    for n in 9:
     if sign_rect(n).has_point(p):
      command("walk"+str(n))
      return
    if not district.overview:
     for i in range(5,district.actors.size()):
      if not district.actors[i].root.visible:continue
      var pos=district.camera.unproject_position(district.actors[i].root.position+Vector3.UP*.85)
      if p.distance_to(pos)<32:
       street_greeting(i)
       return

func box(rect,edge=Color("69523f"),bg=INK):
 var panel=StyleBoxFlat.new()
 panel.bg_color=bg
 panel.border_color=edge
 panel.set_border_width_all(1)
 panel.set_corner_radius_all(2)
 panel.shadow_size=5
 panel.shadow_color=Color("05051288")
 panel.shadow_offset=Vector2(0,3)
 draw_style_box(panel,rect)
 if rect.size.x>80 and rect.size.y>=32:
  draw_line(rect.position+Vector2(4,3),Vector2(rect.end.x-4,rect.position.y+3),Color(edge,.19))
  draw_line(Vector2(rect.position.x+4,rect.end.y-3),rect.end-Vector2(4,3),Color(edge,.13))
  if rect.size.y>=65:vigil.corners(self,rect.grow(-3),Color(edge,.78))

func fitted_size(st,x,size,width):
 if size>24:return size
 var limit=width if width>0 else maxf(1,1276-x)
 var target=roundi(size*prefs_ui.values[0]*.01)
 if width>0 or target>size:
  while target>maxi(11,size-3) and font.get_string_size(st,HORIZONTAL_ALIGNMENT_LEFT,-1,target).x>limit:target-=1
 return target

func txt(st,x,y,size,color=IVORY,width=-1,align=HORIZONTAL_ALIGNMENT_LEFT):
 st=str(st)
 if not prefs_ui.opened:
  st=prefs_ui.describe(st)
  if st.contains("← →"):st=st.replace("← →",prefs_ui.keyname(prefs_ui.mapping[KEY_LEFT])+" "+prefs_ui.keyname(prefs_ui.mapping[KEY_RIGHT]))
  if st.contains("↑ ↓"):st=st.replace("↑ ↓",prefs_ui.keyname(prefs_ui.mapping[KEY_UP])+" "+prefs_ui.keyname(prefs_ui.mapping[KEY_DOWN]))
 if width>0 or prefs_ui.values[0]!=100 or prefs_ui.opened or not prefs_ui.labels.is_empty():
  size=fitted_size(st,x,size,width)
 draw_string(font,Vector2(x+1,y+2),str(st),align,width,size,Color("080914"))
 draw_string(font,Vector2(x,y),str(st),align,width,size,color)

func center(st,x,y,sz,c,w):
 txt(st,x-w/2.0,y,sz,c,w,HORIZONTAL_ALIGNMENT_CENTER)

const SPECIES=["rat","goblin","skeleton","slime","drowned","lizard","imp","orc","salamander","gargoyle","golem","phantom","sprout_skeleton","dryad","blight_ent","sporling","tentacle","toxic_basil","tome_book","scroll_mimic","archive_keeper","obsidian_beetle","miner_ghoul","deep_troll","blood_cultist","shadow_inquisitor","fallen_crusader","astral_weaver","chrono_phantom","essence_devourer","void_demon","death_knight","dragon","mini_boneblight","mini_executioner","mini_colossus","mini_reaver","mini_stalker"]
const TINT={"fire":Color("ff893a"),"frost":Color("7eefff"),"stone":Color("dfbd83"),"poison":Color("99ed54"),"vampiric":Color("ff467a")}
const ASPECT={"fire":"Огонь","frost":"Лёд","stone":"Камень","poison":"Яд","vampiric":"Вампир"}
const AMBIENT=["87b3c9","52d4d7","ff7844","be98ff","87c87e","a6e871","e9be87","f89256","e17d91","8694ff","fb603b"]
func biome():
 return (int(s.floor)-1)%11
var withdrawal=-1
var shift_time=-8.
var returning=false
func hero_pos(i):
 var pos=seat(i)
 if i!=withdrawal:return pos
 var u=smoothstep(.0,.37,(t-shift_time)*speed)
 if returning:u=1.-u
 var vector=[Vector2(-67,-110),Vector2(-91,-92),Vector2(-48,-127),Vector2(90,-49),Vector2(108,-13)][i]
 return pos+vector*u-Vector2(0,12*sin(PI*u))

func seat(i):
 return [Vector2(161,378),Vector2(357,378),Vector2(495,435),Vector2(119,502),Vector2(299,514)][i%5]
func foe_pos(i,total=0):
 var count=total if total>0 else (s.enemies.size() if s.enemies else 1)
 if count==1:return Vector2(935,443)
 if count==2:return [Vector2(1050,390),Vector2(790,480)][i%2]
 if count==3:return [Vector2(795,431),Vector2(1068,376),Vector2(1089,526)][i%3]
 if count<=6:return Vector2(756+197*(i%3)+17*int(i/3),366+156*int(i/3))
 return Vector2(752+194*(i%3)+12*int(i/3),302+111*int(i/3))

func enemy_label(h,p,count):
 if h.get("lord",0)>0:return Rect2(p.x-147,p.y-214,294,43)
 var w=53 if count>6 else (92 if count>3 else 112)
 if count<3 and (h.type=="dragon" or h.type.begins_with("mini_")):w=160
 var width=170 if count>3 else 216
 return Rect2(p.x-width/2,p.y-w-24,width,25)

func battle_buttons():
 var buttons=[["a","A   Удар"],["enter","Пробел   Навык"],["d","D   Защита"]]
 buttons.append(["p","K   Зелья ×%d"%hud.belt(self).size()])
 if hud.can_order(self):buttons.append(["cover","Q   Прикрыть"])
 if s.has("partner"):buttons.append(["partner","Y   Защита"])
 return buttons

func command_area(i,count):
 var w=914./count
 return Rect2(343+i*w,562,w-6,47)

func battle_click(p):
 var buttons=battle_buttons()
 for i in buttons.size():
  if command_area(i,buttons.size()).has_point(p):
   command(buttons[i][0])
   return true
 var n=s.enemies.size()
 for i in n:
  var h=s.enemies[i]
  var at=foe_pos(i,n)
  var plate=enemy_label(h,at,n)
  if plate.has_point(p) or Rect2(at.x-57,plate.end.y,114,at.y-plate.end.y+12).has_point(p):
   command("focus "+str(int(h.id)))
   return true
 return false

func draw_commands():
 if s.has("beltTarget"):
  hud.draw_belt(self)
  return
 var target="Выберите цель"
 for enemy in s.enemies:
  if enemy.target:target="Цель   ·   "+enemy.name
 hud.inset(self,Rect2(18,562,308,47),hud.LINE)
 center(target,172,590,16,GOLD,293)
 var buttons=battle_buttons()
 for i in buttons.size():
  var r=command_area(i,buttons.size())
  var active=r.has_point(get_local_mouse_position())
  var cover=buttons[i][0]=="cover"
  var col=Color("ff956f") if cover else (GOLD if active else JADE)
  hud.inset(self,r,col if active or cover else hud.LINE,active)
  var text=buttons[i][1]
  if i==1 and s.queue and s.queue[0].key<0:
   center("Пробел   Навык",r.get_center().x,582,15,col,r.size.x-12)
   center(s.queue[0].intent,r.get_center().x,601,13,IVORY,r.size.x-9)
   continue
  if buttons[i][0]=="partner":
   center("Y   Защита · 3 MP",r.get_center().x,582,14,JADE,r.size.x-10)
   center(s.partner,r.get_center().x,601,14,IVORY,r.size.x-10)
   continue
  if buttons[i][0]=="p":
   var items=hud.belt(self)
   if items:icons.paint(self,r.position+Vector2(21,23),items[0].kind,col,24)
   else:col=hud.SOFT
  center(text,r.get_center().x,591,16,col,r.size.x-14)

# The front arc stays below the feet even when a weapon crosses the marker.
func battle_marker(at,tint):
 var radius=39.+1.8*sin(t*4.)
 draw_set_transform(at,0.,Vector2(1.,.43))
 draw_arc(Vector2.ZERO,radius,.06,PI-.06,32,hud.INK,6.,true)
 draw_arc(Vector2.ZERO,radius,.06,PI-.06,32,tint,3.,true)
 draw_set_transform(Vector2.ZERO)
 var tip=at+Vector2.DOWN*radius*.43
 vigil.lozenge(self,tip,9,hud.INK)
 vigil.lozenge(self,tip,6,tint)

func draw_turn_marker():
 for i in s.party.size():
  if is_attacker(true,i):
   battle_marker(attack_pos(hero_pos(i)),JADE)
   return
  if action.is_empty() and s.party[i].active:
   battle_marker(hero_pos(i),JADE)
   return

func draw_pack(lineup):
 var count=lineup.size()
 for i in count:
  var h=lineup[i]
  var p=foe_pos(i,count)
  var at=attack_pos(p) if is_attacker(false,h.id) else p
  var plate=enemy_label(h,p,count)
  if h.get("lord",0)>0:
   if action.is_empty() and h.target:battle_marker(at,GOLD)
   hud.lord_plate(self,h,p,plate,at)
   continue
  if h.aspect in TINT:glow(at-Vector2(0,40),63,Color(TINT[h.aspect],.41))
  var color=hunt.tint(self) if h.get("hunter",0)>0 and s.hunt else TINT.get(h.aspect,IVORY)
  var title=h.name.replace(" (ЭЛИТА)"," ✦")
  var label=str(int(h.id))+"  "+title
  var width=plate.size.x
  var y=plate.position.y
  var hover=Rect2(plate.position,Vector2(width,p.y-y+16)).has_point(get_local_mouse_position())
  if h.target or hover or count<=3 or not h.get("combo","").is_empty():
   hud.inset(self,plate,hud.LINE if h.target else Color("605244aa"))
   var pad=20 if h.aspect in ASPECT else 0
   if pad:icons.paint(self,Vector2(plate.end.x-13,y+11),h.aspect,color,18)
   center(label,p.x-pad*.5,y+17,clampi(int((width-8-pad)*1.6/label.length()),11,15),color,width-6-pad)
  else:
   draw_circle(Vector2(p.x,y+12),12,hud.INK)
   center(str(int(h.id)),p.x,y+17,14,hud.EMBER,23)
  var health=h.hp
  var tag=h.get("state","")
  if not action.is_empty() and progress()>=IMPACT and progress()<.82:
   health=0
   if s.enemies:
    for live in s.enemies:
     if live.id==h.id:health=live.hp;tag=live.get("state","")
  if h.target and action.is_empty():
   draw_rect(Rect2(p.x-51,p.y+3,102,9),GOLD)
   for side in [-1,1]:
    var point=p+Vector2(side*59,7)
    vigil.lozenge(self,point,9,hud.INK)
    vigil.lozenge(self,point,6,GOLD)
  bar(p.x-49,p.y+5,98,5,health/h.max,RED)
  if hover and s.combat:center("%d / %d"%[maxi(health,0),h.max],p.x,p.y+25,14,IVORY,109)
  var combo=h.get("combo","")
  if signs.COMBO.has(combo) and s.waiting:
   draw_arc(at,46,0,TAU,48,signs.TONES[combo],2.,true)
   center(signs.COMBO[combo]+"  ·  "+tag,p.x,y-4,15,signs.TONES[combo],width+25)
  elif tag!="":center(tag,p.x,y-4,13,JADE,width)

func bar(x,y,w,h,frac,c):
 draw_rect(Rect2(x-1,y-1,w+2,h+2),Color("060606"))
 draw_rect(Rect2(x,y,w,h),Color("393231"))
 var used=w*clampf(frac,0,1)
 draw_rect(Rect2(x,y,used,h),c.darkened(.2))
 if h>=5:draw_rect(Rect2(x,y,used,2),c.lightened(.14))

var faces={}
func update_portraits():
 for i in 6:
  var actor=district.actors[i]
  if i==5 and not district.scene_id.begins_with("hall"):continue
  var key=actor.signature
  if faces.has(i) and faces[i].key==key:continue
  if faces.has(i):faces[i].view.queue_free()
  var view=SubViewport.new()
  view.size=Vector2i(128,128)
  view.transparent_bg=true
  view.own_world_3d=true
  view.render_target_update_mode=SubViewport.UPDATE_ONCE
  add_child(view)
  var cam=Camera3D.new()
  view.add_child(cam)
  cam.projection=Camera3D.PROJECTION_ORTHOGONAL
  cam.size=1.34 if actor.drake or "elf" in actor.headgear or "demonkin" in actor.headgear else 1.18
  cam.position=Vector3(0,.248,4)
  if actor.Hat.visible and actor.headgear.begins_with("mill_"):
   var tall=actor.Hat.mesh.get_aabb().end.y>.72
   cam.size=1.6 if tall else 1.39
   cam.position.y=.36 if tall else .29
  var variant=null if actor.get("anatomy",false) else actor.Head.get_active_material(0).get_shader_parameter("features")
  if variant!=null and variant.z!=0:cam.size=maxf(cam.size,1.63 if absf(variant.x)>=5 else 1.52)
  cam.current=true
  var head=actor.Head.duplicate()
  view.add_child(head)
  if actor.get("anatomy",false):
   # Frame in head units instead of inheriting the race-specific torso scale.
   head.scale=Vector3.ONE*.76
   cam.position.y=.38
   cam.size=1.58 if actor.Hat.visible else 1.28
  head.position=Vector3.ZERO
  head.rotation=Vector3(.09,.23,0)
  head.visible=true
  faces[i]={"key":key,"view":view}

func draw_face(i,rect,fallen=false):
 draw_rect(rect,Color("1c1c34"))
 draw_texture_rect(art.halo,rect,false,Color("4e587a"))
 draw_texture_rect(faces[i].view.get_texture(),rect,false,Color("787285") if fallen else Color.WHITE)
 draw_rect(rect,Color("73604d"),false,1)
func party():
 hud.party(self)

func glow(p,r,c):
 draw_texture_rect(art.halo,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2),false,Color(c,c.a*.52))
const LAMPS=["ffaf4f","4feeff","ff6123","cf94ff","a4ff78","fc71ff","ffcb76","ff963d","ff336b","7f9eff","ff480d"]
var book=-1
var demo=1
var turn=-.54
var demo_start=0.0
func demo_time():
 return clampf((fmod(t-demo_start,2.1)-.37)/1.14,0,1)
const MONSTER_NAMES=["Чумная крыса", "Гоблин", "Скелет", "Болотный слизень", "Утопленник", "Болотный ящер", "Пепельный бес", "Орк-берсерк", "Саламандра", "Гаргулья", "Кристальный голем", "Фантом", "Проросший скелет", "Оскверненная дриада", "Древоточец глубин", "Споровик", "Болотный тентаклюкс", "Токсичный василиск", "Оживший фолиант", "Мимик свитков", "Хранитель архивов", "Обсидиановый жук", "Подземный землекоп", "Тролль глубин", "Культист крови", "Инквизитор тени", "Падший крестоносец", "Астральный ткач", "Хроно-фантом", "Пожиратель сущности", "Демон Бездны", "Рыцарь Смерти", "Пепельный Дракон", "Древень Скверны (ЭЛИТА)", "Чумной Палач (ЭЛИТА)", "Эфирный Колосс (ЭЛИТА)", "Пепельный Истязатель (ЭЛИТА)", "Теневой Ловчий (ЭЛИТА)"]
const STYLES=["bite", "knives", "blade", "claw", "claw", "bite", "spell", "axe", "bite", "claw", "hammer", "spell", "blade", "spell", "hammer", "claw", "claw", "bite", "spell", "bite", "spell", "claw", "axe", "hammer", "spell", "spell", "blade", "spell", "spell", "bite", "spell", "blade", "spell", "spell", "axe", "hammer", "axe", "knives"]
var preview=-1
var show_arena=false
var camp_preview=false

func atmosphere(b,lamps):
 var c=Color(LAMPS[b])
 for p in lamps:glow(p,116+9*sin(t*4+p.x),c)
 for i in 48:
  var f=fposmod(i*.618+t*(.07+i%5*.016),1)
  var x=fposmod(i*193.45+sin(i+f*6)*17,1280)
  var p=Vector2(x,550-480*f)
  var ink=Color(c,sin(f*PI)*.69)
  match b:
   1:
    p.y=80+465*f
    draw_line(p,p+Vector2(0,7),Color(ink,ink.a*.6),1,true)
   2,7,10:draw_line(p,p+Vector2(2,3+i%6),ink,1.65,true)
   4,6:
    p.y=80+465*f
    draw_set_transform(p,i+f*6,Vector2(1,.44))
    draw_circle(Vector2.ZERO,4,ink)
    draw_set_transform(Vector2.ZERO)
   5,9:
    glow(p,10,ink)
    draw_circle(p,1.7,ink)
   8:draw_line(p,p+Vector2(0,10),ink,1,true)
   _:draw_circle(p,1+i%2,ink)

func showcase():
 var b=preview
 atmosphere(b,[])
 box(Rect2(296,28,688,63),GOLD)
 center("%02d / 11    %s"%[b+1,NAMES[b]],640,68,26,IVORY,660)
 if not signs.data.is_empty():
  var region=signs.data.regions[b]
  box(Rect2(228,98,824,62),Color(region.Tint))
  center("F3   ·   "+region.Name,640,123,18,Color(region.Tint),786)
  center(region.Rule,640,147,16,IVORY,792)
 box(Rect2(160,615,960,65),JADE)
 center("← →   Биом       Пробел   "+("Карта" if show_arena else "Арена")+"       C   "+("Назад" if camp_preview else "Привал")+"       Esc   Выход",640,656,20,JADE,910)


func dungeon():
 atmosphere(biome(),[])
 var branch=s.get("crossing")
 if s.get("camp","")!="" and not camping():
  box(Rect2(18,122,390,40),Color("795940"))
  txt(("C   " if s.manual else "")+s.camp,30,148,15,GOLD,368)
 elif branch and not camping():
  var side="↑" if branch.side<0 else "↓"
  if branch.choice:
   box(Rect2(18,122,374,115),GOLD)
   txt(branch.name,32,149,18,GOLD,266)
   if route_wait>0:txt("Авто %d"%ceili(route_wait),311,149,15,JADE,76)
   var direct="→" if s.manual else "1"
   var bypass=side if s.manual else "2"
   txt(direct+"   Напрямую · 16   /   "+branch.status,32,185,16,IVORY if branch.safe or s.manual else JADE,351)
   txt(bypass+"   Обход · %d   /   Костёр · тайник +6"%branch.length,32,220,16,JADE if branch.safe and not s.manual else IVORY,351)
  else:
   box(Rect2(18,122,348,40),Color("795940"))
   txt(branch.name+"   ·   "+branch.status,30,148,15,GOLD,326)
 for mark in district.marks:
  draw_circle(mark[0],13,INK)
  if mark[1].is_valid_int():center(mark[1],mark[0].x,mark[0].y+6,18,mark[2],27)
  else:icons.paint(self,mark[0],mark[1],mark[2],22)
 hunt.teaser(self)
 atlas.mini(self)

func cycle_panel():
 return not menu and not start and s.get("journey",{}).get("summary",false)

func _draw():
 if district and hunt.showing(self):
  hunt.draw(self)
  return
 if city_ui.opened:
  city_ui.draw(self)
  return
 if prefs_ui.opened:
  prefs_ui.draw(self)
  return
 if paths_ui.opened:
  paths_ui.draw(self)
  return
 if signs.opened:
  signs.draw(self)
  return
 if deciding():
  vigil.draw(self)
  if writing_error!="":center(writing_error,640,35,16,RED,1200)
  return
 if district and district.rooms.farewell!="" and not menu and not paused:
  party()
  return
 draw_scene()
 if atlas.opened:
  atlas.draw(self)
  return
 if cycle_panel():
  var j=s.journey
  draw_rect(Rect2(0,0,1280,720),Color("060719ce"))
  box(Rect2(292,161,696,398),GOLD)
  center("ВРАТА БЕЗДНЫ    /    I",640,213,18,JADE,580)
  center("Одиннадцать биомов пройдены",640,272,32,GOLD,646)
  center("Врагов повержено   %d      ·      Заработано   %d зол."%[j.kills,j.earned],640,326,19,IVORY,630)
  center("Заданий сдано   %d      ·      Из них поручений Корвина   %d"%[j.quests,j.paid],640,365,18,IVORY,654)
  center("Вложения в столицу   %d зол.     ·     %s"%[j.investment,j.rank],640,404,17,GOLD,640)
  box(Rect2(414,458,452,61),JADE)
  center("Enter    Продолжить на 12-м этаже",640,496,21,JADE,430)
  return
 if journal:draw_journal()
 if pilot_open:
  draw_pilot()
 elif pack_open:draw_inventory()
 if writing_error!="" and (start or menu or s.combat or paused):
  center(writing_error,640,103,16,RED,886)

func draw_scene():
 if failure!="":center(failure,640,360,22,GOLD,1200);return
 if s.is_empty():return
 draw_texture_rect(art.shade,Rect2(0,0,1280,720),false,Color(1,1,1,.62 if s.town and preview<0 else 1))
 if inspected>=0:inspection();return
 if book>=0:
  box(Rect2(264,30,752,66),GOLD)
  center("%02d / 38    %s"%[book+1,MONSTER_NAMES[book]],640,73,25,GOLD,742)
  box(Rect2(116,594,1048,92),JADE)
  center(["Покой","Атака","Ранение","Падение","Движение"][demo],640,627,21,GOLD,880)
  center("← →   Выбрать     Пробел   Режим     A / D   Поворот     Esc   Назад",640,662,19,IVORY,1020)
  return
 if preview>=0:showcase();return
 if menu:title_screen();return
 if camping():
  draw_camp()
  party()
  return
 if s.town and not start:
  town_view()
 elif s.town or s.combat:
  if s.combat:atmosphere(biome(),[])
  var lineup=s.enemies
  if not action.is_empty() and progress()<.82:lineup=action.lineup
  if s.combat:draw_turn_marker()
  if lineup:draw_pack(lineup)
  if s.combat:
   draw_action()
   draw_numbers()
 else:dungeon()
 if not start:
  city_ui.hud(self)
  hud.draw(self)
  if s.combat and not hud.opened and not hud.chronicle.opened:hunt.battle(self)
  if (paused or s.dead) and not journal and not hud.chronicle.opened:draw_pause()
  return
 hud.muster(self)

func draw_pause():
  draw_rect(Rect2(0,0,1280,720),Color("060916aa"))
  box(Rect2(350,265,580,164),GOLD)
  center("Отряд пал" if s.dead else "Пауза",640,324,34,GOLD,560)
  center("F11   Мемориал     R   Новый забег     Esc   Меню" if s.dead else "P   Продолжить      R   Новый забег      Esc   Меню",640,386,18,IVORY,560)

var tracks={}
var now=""
var muted=false
var gains={}
var score_fade=preload("res://score_fade.gd").new()
var room_fade=preload("res://score_fade.gd").new()
var room_gain=.125
var stem_levels={}
var danger=0.
var ambience=""
const STEM={"deep":"pursuit","fight":"peril"}
var street_gain=.125
const ROOMS=["river","embers","cavern","streets","fountain"]
const SETLIST=["minstrel","ferryman","copper_reel"]
const TEMPOS=[112.,84.,128.]
const SONGS=["Песнь о Бездне","Перевозчик","Медная пляска"]
var song_index=-1

func next_song():
 song_index=(song_index+1)%SETLIST.size()

func song_beat():
 if now in SETLIST and tracks[now].playing:
  return tracks[now].get_playback_position()*TAU*TEMPOS[song_index]/60.
 return t*TAU*112./60.

func init_score():
 for k in ["town","market","forge","inn","deep","fight","nightwatch","pursuit","peril"]+SETLIST+ROOMS:
  var pl=AudioStreamPlayer.new()
  add_child(pl)
  var song=AudioStreamOggVorbis.load_from_file(ProjectSettings.globalize_path("res://music/"+k+".ogg"))
  song.loop=true
  pl.stream=song
  pl.volume_linear=0.
  gains[k]=0.
  tracks[k]=pl

func change_score():
 var k="fight" if s.combat else ("town" if s.town else "deep")
 if s.town and s.visit:
  k={0:"market",3:"inn",5:"forge",6:"forge",7:"market"}.get(int(s.phase),"town")
  if s.phase==3 and district.daily.performing:k=SETLIST[song_index]
 if camping():k="inn"
 now=k
 ambience="embers" if camping() or k in ["inn","forge"] or k in SETLIST else ("streets" if s.town else "cavern")
 if s.town and not s.visit and not s.combat:street_sound(street(s))
 danger=threat(s) if k in STEM else 0.

func street_sound(pos:Vector2):
 now="nightwatch" if district and district.is_night() else "town"
 var bank_distance=absf(pos.y-50.5)
 if bank_distance<6.:
  ambience="river"
  street_gain=lerpf(.14,.064,smoothstep(2.,6.,bank_distance))
  return
 for f in preload("res://capital_layout.gd").plan.fountains:
  var distance=pos.distance_to(Vector2(f[0],f[1]))
  if distance<4.5:
   ambience="fountain"
   street_gain=lerpf(.085,.04,smoothstep(1.,4.5,distance))
   return
 ambience="streets"
 street_gain=.12

func threat(state):
 # The last hit can clear the lineup one tick before combat ends.
 if state.combat and not state.get("enemies"):return 0.
 if state.combat:
  var hp=0.
  var total=0.
  for h in state.party:
   hp+=maxf(h.hp,0)
   total+=h.max
  var wounded=1.-hp/maxf(total,1.)
  var elite=state.enemies.any(func(m):return m.type=="dragon" or m.type.begins_with("mini_"))
  return clampf(.23+.82*wounded+(.48 if elite else .04*state.enemies.size()),0.,1.)
 var level=0.
 if not state.get("sightings"):return level
 for pack in state.get("sightings",{}).values():
  level=maxf(level,.92 if pack.get("chasing",false) else .32)
 return level

func apply_levels():
 if district:district.rooms.sound.levels(self)
 for pl in voices:
  pl.volume_linear=db_to_linear(pl.get_meta("base"))*prefs_ui.values[2]*.01 if sfx_on else 0.
 for k in tracks:
  var vol=prefs_ui.values[3] if k in ROOMS else (0 if muted else prefs_ui.values[1])
  tracks[k].volume_linear=gains[k]*vol*.01

func mix_frame(dt):
 if now=="" or (DisplayServer.get_name()=="headless" and not audio_probe):return
 # Wall time keeps the crossfade independent of expedition speed. A load
 # stall should not spend the whole transition before the first audible frame.
 dt=clampf(dt,0.,.12)
 var outside=s.town and not s.visit and not s.combat
 if outside and now in ["town","nightwatch"]:
  now="nightwatch" if district.is_night() else "town"
 if now in SETLIST and tracks[now].playing and district.daily.performing:
  if tracks[now].get_playback_position()>=tracks[now].stream.get_length()-3.:
   next_song()
   change_score()
 var seconds=2.4
 if score_fade.target=="":seconds=1.15
 elif now=="fight":seconds=.85
 elif score_fade.target=="fight":seconds=1.65
 elif now in SETLIST or score_fade.target in SETLIST:seconds=3.
 score_fade.advance(now,dt,seconds)
 room_fade.advance(ambience,dt,1.8)
 var target=.125
 if outside:
  target=.026 if ambience=="streets" and now=="nightwatch" else street_gain
 elif district.rooms.root:
  target=.065+.048*district.rooms.day+.009*district.indoor_count
  if ambience=="streets" and s.phase!=0:target*=.25
 room_gain=lerpf(room_gain,target,1.-exp(-dt*2.))
 for k in tracks:gains[k]=0.
 for k in room_fade.weights:
  if not tracks[k].playing:tracks[k].play()
  gains[k]=room_gain*room_fade.weights[k]
 for k in score_fade.weights:
  # Keep the percussion running in sync, even when threat drops to zero.
  if not tracks[k].playing:
   tracks[k].play()
   if STEM.has(k):
    tracks[STEM[k]].play()
    stem_levels[k]=0.
  var weight=score_fade.weights[k]
  gains[k]=.28*weight
  if STEM.has(k):
   if k==now:stem_levels[k]=lerpf(stem_levels[k],danger,1.-exp(-dt*3.4))
   gains[STEM[k]]=.22*weight*stem_levels[k]
 for k in tracks:
  if not tracks[k].playing or gains[k]>0.:continue
  if k in score_fade.weights or k in room_fade.weights:continue
  if STEM.find_key(k) in score_fade.weights:continue
  tracks[k].stop()
 apply_levels()

var audio_probe=false

var action={}
var trail=[]
var town_offset=Vector2.ZERO
var facing=1.0
var look_y=0.0
const LABELS=["Рынок","Магистрат","Храм","Таверна","Гильдия","Кузница","Дубильня","Алхимик","Врата"]
func street(st):
 return Vector2(st.tx,st.ty)
const HOSTS=[["Лейла","Торговка"],["Освальд","Магистрат"],["Элианна","Жрица"],["Марта","Хозяйка таверны"],["Корвин","Глава гильдии"],["Бранн","Кузнец"],["Руна","Кожевница"],["Веспера","Алхимик"],["Гектор","Капитан стражи"]]
func sign_rect(n):
 return Rect2(district.pin(n)-Vector2(70,16),Vector2(140,32))

func town_view():
 if not district:return
 if not s.visit:
  for n in 9:
   var rect=sign_rect(n)
   if rect.position.y<65 or rect.end.y>550:continue
   var c=JADE if s.goal==n or (not s.manual and n==s.phase) or rect.has_point(get_local_mouse_position()) else GOLD
   box(rect,c,Color("111325e6"))
   center(str(n+1)+"  "+LABELS[n],rect.get_center().x,rect.position.y+22,16,c,136)
 if not s.visit:return
 if not s.manual:service_panel()
 if not s.manual and s.phase==8:return
 if not trading:
  var n=int(s.phase)
  var host=district.actors[5]
  var pt=district.camera.unproject_position(host.Head.global_position)
  for node in [host.Head,host.Hat]:
   if not node.visible:continue
   var bounds=node.mesh.get_aabb()
   for corner in 8:
    var top=district.camera.unproject_position(node.to_global(bounds.get_endpoint(corner)))
    pt.y=minf(pt.y,top.y-10.)
  box(Rect2(pt.x-129,pt.y-27,258,32),GOLD)
  center(HOSTS[n][0]+"  ·  "+HOSTS[n][1],pt.x,pt.y-5,16,GOLD,250)
  if n in [3,5] and s.manual:
   box(TRADE_OFFER,GOLD,Color("422a20f5"))
   var offer="Клеймо Палача   ·   Сердце и 3 пепла"
   if n==3:offer="Чёрная свеча   ·   "+("2 пепла" if s.vigil.ash>=2 else "15 золотых")
   if n==3 and s.vigil.candle:offer="Чёрная свеча уже в сумке"
   center("Q    "+offer,1044,107,16,GOLD,411)
  if n in [3,4] and chat=="":
   var label=("Вечер музыки" if district.indoor_count==8 else "Обеденный зал") if n==3 else ("Тренировка отрядов" if district.indoor_count==10 else "Ночной караул")
   if n==3 and now in SETLIST:label=SONGS[song_index]
   box(Rect2(18,129,290,38),GOLD)
   center(label+"   ·   "+district.clock_text(),163,154,16,GOLD,276)
  if chat!="":
   box(Rect2(210,486,860,48),JADE)
   center(chat,640,516,17,IVORY,840)
  return
 draw_rect(Rect2(0,66,1280,485),Color("0c0715aa"))
 var n=int(s.phase)
 box(Rect2(91,82,290,453),GOLD)
 center(LABELS[n],236,125,23,GOLD,278)
 draw_face(5,Rect2(118,150,236,236))
 center(HOSTS[n][0],236,432,25,IVORY,276)
 center(HOSTS[n][1],236,463,17,JADE,276)
 var title=s.venue if s.venue!="" else ["Торговые ряды","Городской совет","","","","","","","Дозор Врат"][n]
 center(title,236,509,clampi(int(410.0/maxi(1,title.length())),12,17),GOLD,278)
 draw_set_transform(Vector2(150,0))
 box(Rect2(245,82,790,453),GOLD)
 center(SPECIAL[n] if orders_open else s.shop.title,640,127,28,GOLD,750)
 var rows=s.orders if orders_open else s.shop.rows
 var sel=order_cursor if orders_open else int(s.shop.sel)
 var first=clampi(sel-3,0,maxi(0,rows.size()-7))
 if rows.is_empty():center(UNAVAILABLE[n] if orders_open else "Сейчас отряду здесь ничего не требуется",640,324,20,IVORY,735)
 for j in range(first,mini(rows.size(),first+7)):
  var y=151+(j-first)*46
  var r=rows[j]
  if sel==j:box(Rect2(270,y,740,42),JADE,Color("193038"))
  var pad=28 if r.get("kind","") in icons.BOTTLES else 0
  if pad:icons.paint(self,Vector2(295,y+21),r.kind,GOLD,24)
  icons.item(self,r.name,284+pad,y+28,17,IVORY,592-pad)
  var value=int(r.cost)
  var price=("%+d"%(-value) if value<0 else str(value))+" зол."
  if s.phase!=8 and not r.get("info",false) and (value!=0 or not orders_open):txt(price,880,y+28,17,RED if value>s.gold else GOLD,112,HORIZONTAL_ALIGNMENT_RIGHT)
 if rows.size()>7:center("%d / %d"%[sel+1,rows.size()],640,509,15,JADE,680)
 elif orders_open:
  if n==0:center("Провизия %d/8"%s.food,640,505,17,GOLD,690)
  elif n==5:center("Клеймо стоит 1 сердце и 3 пепла. В запасе  %d  /  %d"%[s.vigil.hearts,s.vigil.ash],640,505,16,JADE,710)
  elif n==6:center("Каждый подходящий предмет улучшится на один уровень",640,505,16,JADE,710)
  elif n==3:center("Свеча уже в сумке" if s.vigil.candle else "Свеча спасает от казни в Катакомбах",640,505,16,JADE,710)
 elif s.phase==7:center("Выберите предложение стрелками перед каждой покупкой",640,509,15,JADE,710)
 elif s.phase==3 and s.manual:center("R   Купить провизию за 10 золота   ·   В запасе %d/8"%s.food,640,505,17,GOLD,696)
 elif s.phase==4 and s.manual:center("Поручение Корвина выполняется вместе с обычным контрактом",640,505,15,JADE,720)
 elif not s.manual:center("Автопилот",640,505,16,JADE,680)

 draw_set_transform(Vector2.ZERO)

func choreograph(next,cmd):
 action={}
 var a=next.actor
 var wave=s.danger.has("main") and not next.danger.has("main") and next.get("events",[]).any(func(ev):return ev.Kind in ["evade","wave","shield","drain"])
 if wave and not a:a={"hero":false,"id":s.danger.attacker,"style":"hammer","outcome":"dodge"}
 var origin=Vector2.ZERO
 var targets=[]
 var wounds={}
 var allies=[]
 for ev in next.get("events",[]):
  if ev.Target>=0 and ev.Amount<0:wounds[int(ev.Target)]=ev.Kind
  if ev.Target<0 and (ev.Kind in ["calm","mana_potion"] or (ev.Amount>0 and ev.Kind in ["heal","revive","potion"])):allies.append(hero_pos(-1-int(ev.Target))-Vector2(0,48))
 if a and a.hero:
  origin=hero_pos(int(a.id))
  if s.enemies:
   for j in s.enemies.size():
    var old=s.enemies[j]
    if wounds.has(int(old.id)) or a.get("enemy",-1)==old.id:targets.append(foe_pos(j)-Vector2(0,45))
  if targets.is_empty():
   if not allies.is_empty():a.style="heal";targets=allies
   elif cmd in ["d","cover","rescue"] or next.get("events",[]).any(func(ev):return ev.Kind in ["guard","rescue"]):
    a.style="guard"
    targets.append(origin-Vector2(0,48))
 elif a and s.enemies:
  for j in s.enemies.size():
   if s.enemies[j].id==a.id:origin=foe_pos(j)
  if a.has("victim"):targets.append(hero_pos(int(a.victim))-Vector2(0,48))
  if wave:
   if not a.has("victim"):targets.append(seat(int(s.danger.main))-Vector2(0,48))
   for i in 5:
    if int(s.danger.flanks)&(1<<i):targets.append(seat(i)-Vector2(0,43))
 if targets.is_empty() or origin==Vector2.ZERO:
  if wounds.is_empty():return
  # Poison can end a turn before an attack starts.
  a={"hero":false,"id":-99,"style":"status"}
  targets=[]
 var kind=a.style
 if kind!="status":cue({"bow":"arrow","spell":"spell","heal":"heal","song":"heal","guard":"ward"}.get(kind,"sweep"),-12)
 var impact={"bite":"bite","hammer":"crush","spell":"crush","fist":"crush","heal":"heal","song":"heal","bow":"bite","guard":"ward","claw":"bite","status":"spell"}.get(kind,"steel")
 if a.get("outcome","") in ["dodge","miss"]:impact="sweep"
 if a.get("outcome","") in ["block","guarded"]:impact="ward"
 var ending=not next.enemies and not wounds.is_empty() and not targets.is_empty()
 var duration=(1.08 if ending and speed==1 else .79)/speed
 var ascended=next.get("events",[]).any(func(ev):return ev.Kind=="ascend")
 var broken=next.get("events",[]).any(func(ev):return ev.Kind=="sunder")
 var slain=s.enemies and s.enemies[0].get("lord",0)>0 and next.get("events",[]).any(func(ev):return ev.Kind=="fall" and ev.Target==1)
 if broken:impact="ward"
 if ending or ascended or slain:impact="knell"
 if ascended or broken:duration=1.36/speed
 if slain:duration=1.84/speed
 action={"ascended":ascended,"sunder":broken,"slain":slain,"finish":ending,"wave":wave,"impact":impact,"lineup":s.enemies,"src":origin,"targets":targets,"a":a,"at":t,"duration":duration,"wounds":wounds,"before":s.party,"order":s.get("queue",[])}

func progress():
 if action.is_empty():return 0.0
 return clampf((t-action.at)/action.duration,0,1)
func is_attacker(hero,id):
 return not action.is_empty() and progress()<1 and action.a.hero==hero and action.a.id==id
func attack_pos(p):
 var u=progress()
 var dir=1 if action.a.hero else -1
 if action.a.style in ["bow","spell","heal","song","guard"]:return p-Vector2(dir*13,8)*sin(PI*u)
 var dest=action.targets[0]+Vector2(-dir*78,46)
 var f=smoothstep(.03,.45,u)*(1-smoothstep(.56,.99,u))
 var height={"hammer":52,"bite":42,"claw":19,"thrust":3,"knives":9}.get(action.a.style,24)
 var wind=sin(PI*clampf(u/.27,0,1))
 if action.a.get("critical",false):
  wind*=1.35
  height*=1.22
 if action.a.get("outcome","")=="miss":dest+=Vector2(dir*34,-25)
 return p.lerp(dest,f)-Vector2(dir*24*wind,height*sin(f*PI))
func spell_tone(act):
 var a=act.a
 if act.get("sunder",false):return JADE
 if act.get("ascended",false) or act.get("slain",false) or (s.vigil.stage=="hunt" and act.get("wave",false)):return Color(signs.data.lords[biome()].hue)
 if act.get("wave",false):return Color("ff5322")
 if act.wounds.values().has("blast"):return Color("ff6223")
 if act.wounds.values().has("shatter"):return Color("81eaff")
 if a.hero and a.style not in ["heal","guard","song"]:
  var source=s.party[int(a.id)].wardrobe[0]
  var element=source.get("enchant",source.get("prefix",""))
  if district.Wardrobe.EFFECT.has(element):return Color(district.Wardrobe.EFFECT[element])
 if not a.hero:
  for enemy in act.lineup:
   if enemy.id==a.id and enemy.aspect in TINT:return TINT[enemy.aspect]
 return {"spell":Color("d59aff"),"heal":JADE,"song":GOLD,"guard":Color("84d8ff")}.get(a.style,Color("ffb260"))

func draw_action():
 var u=progress()
 if u<=0 or u>=1 or action.a.style=="status":return
 var style=action.a.style
 var origin=action.src-Vector2(0,49)
 var dir=1 if action.a.hero else -1
 var accent=Color("ff9765")
 var element=""
 if action.a.hero:
  var source=s.party[int(action.a.id)].wardrobe[0]
  element=source.get("enchant",source.get("prefix",""))
  accent=Color(district.Wardrobe.EFFECT.get(element,"fff2d6"))
 if not action.a.hero:
  for enemy in action.lineup:
   if enemy.id==action.a.id:accent=TINT.get(enemy.aspect,accent)
 var contact=IMPACT if style=="bow" else .41
 for anchor in action.targets:
  var dst=anchor
  if style=="bow" and u>=IMPACT and u<.82:
   dst=district.camera.unproject_position(district.shot_target(anchor))
  if style in ["spell","song","heal","guard"]:
   var v=smoothstep(.09,IMPACT,u)
   var p=origin.lerp(dst,v)
   var axis=(dst-origin).normalized()
   var c=spell_tone(action)
   p.y-=sin(PI*v)*46.
   if v<1.:
    for i in 10:
     var frac=maxf(0.,v-.027*i)
     var tail=origin.lerp(dst,frac)-Vector2(0,sin(PI*frac)*46)
     var amt=1.-i*.095
     for side in [-1,1]:
      var twist=sin(frac*15.+u*4.)*side*15.
      draw_circle(tail+axis.orthogonal()*twist,amt*4.,Color(c,amt*.82),true,-1.,true)
    glow(p,71,c)
    draw_circle(p,8,c)
    draw_circle(p,4,IVORY)
   var power=sin(PI*u)
   for ring in 3:
    var angle=ring*TAU/3.+u*TAU
    draw_arc(p,16+24*power,angle,angle+1.78,22,Color(c,power),2.5,true)
    vigil.lozenge(self,p+Vector2.from_angle(angle)*(16+24*power),5*power,c)
  elif style!="bow" and u>.29 and u<.74:
   var theta=remap(u,.29,.74,-2.1,2.3)+(PI if dir<0 else 0)
   var shade=accent
   if style=="bite":
    var gap=32*absf(cos((u-.29)*PI/.45))
    for sign_y in [-1,1]:
     for tooth in range(-2,3):
      var tip=dst+Vector2(tooth*13,sign_y*gap)
      draw_colored_polygon(PackedVector2Array([tip,tip+Vector2(-6,sign_y*14),tip+Vector2(6,sign_y*14)]),IVORY)
   elif style in ["claw","knives"]:
    for n in range(-1,2):
     draw_line(dst+Vector2(-30*dir,-23+n*12),dst+Vector2(29*dir,23+n*12),shade,4)
   elif style in ["hammer","axe","fist"]:
    draw_arc(dst,10+85*(u-.29),0,TAU,16,accent,6)
   else:draw_arc(dst,49,theta-1.6,theta,28,shade,7)
  if action.get("finish",false) and u>=.36:
   var beat=sin(PI*clampf((u-.36)/.56,0.,1.))
   var ray=Vector2(1,-.74)
   glow(dst,148*beat,Color(GOLD,beat*.74))
   for side in [-1,1]:
    draw_colored_polygon(PackedVector2Array([dst+ray*side*(28+beat*113),dst+Vector2.UP*5*beat,dst+Vector2.DOWN*5*beat]),Color(IVORY,beat))
  if u>contact and u<.82 and action.a.hero and style not in ["heal","guard"] and action.a.get("outcome","") not in ["miss","dodge","block","guarded"]:
   impact_mark(dst,element,accent,(u-contact)/(.82-contact))
   var innate=s.party[int(action.a.id)].wardrobe[0].get("prefix","")
   if innate!=element and district.Wardrobe.EFFECT.has(innate):
    impact_mark(dst,innate,Color(district.Wardrobe.EFFECT[innate]),(u-contact)/(.98-contact))
  if u>.39 and action.a.get("outcome","") in ["block","dodge","guarded"]:
   var blocked=action.a.outcome in ["block","guarded"]
   if blocked:draw_arc(dst,39,-1.2,1.2,28,JADE,5)
   center("ПРИКРЫТИЕ" if action.a.outcome=="guarded" else ("БЛОК" if blocked else ("ПРОМАХ" if action.a.outcome=="miss" else "УКЛОНЕНИЕ")),dst.x,dst.y-54-u*19,15,JADE,158)
   continue
  if action.a.get("critical",false) and u>=IMPACT:
   var wave=(u-IMPACT)/(1.-IMPACT)
   draw_arc(dst,17+64*wave,0,TAU,40,Color(GOLD,1.-wave),4.)
   for i in 8:
    var ray=Vector2.from_angle(i*PI/4.+.16)
    draw_line(dst+ray*22*wave,dst+ray*95*wave,Color(IVORY,1.-wave),3)
  if u>IMPACT and u<.86:
   for i in 10:
    var d=Vector2.from_angle(i*2.4)
    draw_line(dst+d*(u-.47)*150,dst+d*(u-.47)*204,GOLD,3)

func impact_mark(dst,element,color,q):
 color.a=1.-q
 for n in 6:
  var d=Vector2.from_angle(n*PI/3.)
  var p=dst+d*(13+34*q)
  match element:
   "fire":draw_line(p,p+Vector2(5,-16-16*q),color,6)
   "poison":draw_arc(p+Vector2.UP*q*30,3+n%3,0,TAU,10,color,2)
   "frost":
    draw_line(dst,p,color,2)
    for sign_x in [-1,1]:draw_line(p-d*9,p+d.orthogonal()*sign_x*7,color,2)
   "lightning":draw_polyline(PackedVector2Array([dst,p-d*12,p-d*17+d.orthogonal()*11,p+d*14]),color,3)
   "piercing":draw_line(p,p+d*25,color,3)

func swatch(row,col):
 return Rect2(716+col*31,323+row*43,25,26)

func trait_rect(i):
 return Rect2(558+i*164,492,156,56)

func creator_panel():
 var h=s.party[slot]
 signs.gift_hint(self,h)
 box(Rect2(534,91,532,501),GOLD)
 center("%d / 5   ·   "%(slot+1)+h.name,681,134,22,GOLD,274)
 box(DETAIL_BUTTON,JADE)
 center("Tab   Основное" if details_page else "Tab   Детали",939,132,17,JADE,211)
 if details_page:draw_details(h);return
 var names=[h.lineage,"Женский" if h.sex==1 else "Мужской",h.role]
 for j in 3:
  var y=166+48*j
  box(Rect2(572,y,456,41),Color("766143"))
  txt(["Z   Раса","X   Пол","C   Класс"][j],586,y+27,17,IVORY)
  txt(names[j]+"  ›",751,y+27,18,JADE,261,HORIZONTAL_ALIGNMENT_RIGHT)
 var palette=Appearance.choices(h.race)
 if h.race=="olongr":palette[0]=Design.STONE
 var skin={"beastman":"Шерсть","dragonkin":"Чешуя","olongr":"Камень"}.get(h.race,"Кожа")
 var hair={"beastman":"Грива","dragonkin":"Рога","olongr":"Кристаллы"}.get(h.race,"Волосы")
 for row in 3:
  txt(["K   "+skin,"H   "+hair,"E   Глаза"][row],579,343+row*43,17,IVORY)
  for col in palette[row].size():
   var rect=swatch(row,col)
   draw_rect(rect,Color(palette[row][col]))
   if col==looks[slot][row]:draw_rect(rect.grow(2),GOLD,false,2)
 center(h.weapon,687,471,16,GOLD,230)
 box(Rect2(813,445,219,38),Color("766143"))
 center("T   Показать шлем" if hide_hat else "T   Скрыть шлем",923,470,16,JADE,214)
 var options=Appearance.traits(h.race)
 for i in 3:
  var rect=trait_rect(i)
  var chosen=Appearance.option(looks[slot],i)
  box(rect,JADE if rect.has_point(get_local_mouse_position()) else Color("766143"))
  center(["J","N","F"][i]+"   "+options[i][0],rect.get_center().x,513,15,GOLD,148)
  center(options[i][chosen+1]+"  ›",rect.get_center().x,537,16,JADE,148)
 center("← → Герой    A / D Поворот    Shift Назад    Enter Готово",800,575,15,IVORY,516)
func tour():
 assert(menu)
 demo_key(KEY_ENTER)
 assert(edit_mode and not menu)
 demo_key(KEY_D)
 var original=looks.duplicate(true)
 for key in [KEY_K,KEY_H,KEY_E]:demo_key(key)
 for channel in 3:assert(looks[slot][channel]!=original[slot][channel])
 var click=InputEventMouseButton.new()
 click.pressed=true
 click.button_index=MOUSE_BUTTON_LEFT
 click.position=swatch(1,7).get_center()
 _input(click)
 assert(looks[slot][1]==7)
 var configured=looks.duplicate(true)
 var gear_before=s.party[slot].gear.duplicate()
 var hat_before=district.actors[slot].Hat.visible
 demo_key(KEY_T)
 district.update_world(0.)
 assert(not district.actors[slot].Hat.visible and s.party[slot].gear==gear_before)
 demo_key(KEY_T)
 district.update_world(0.)
 assert(district.actors[slot].Hat.visible==hat_before and s.party[slot].gear==gear_before)
 demo_key(KEY_ENTER)
 demo_key(KEY_ESCAPE)
 assert(menu)
 demo_key(KEY_DOWN)
 assert(menu_index==1)
 menu=false
 edit_mode=true
 for field in ["gender","race","class"]:
  step("edit 0 "+field)
  await get_tree().process_frame
 edit_mode=false
 command("city")
 await get_tree().process_frame
 await get_tree().process_frame
 assert(looks==configured)
 assert(district.actors.size()==district.daily.ACTOR_COUNT)
 demo_key(KEY_F)
 await get_tree().process_frame
 await get_tree().process_frame
 for i in 9:
  var r=sign_rect(i)
  assert(r.position.x>0 and r.position.y>=65 and r.end.x<1280 and r.end.y<=550,str(r))
 demo_key(KEY_F)
 demo_key(KEY_J)
 for j in 100:
  if s.goal<0:break
  step("tick")
  town_offset=Vector2.ZERO
  if j%8==0:await get_tree().process_frame
 assert(s.tx==45 and s.ty==54 and s.goal<0 and not s.visit)
 print("River promenade PASS")
 for n in [3,0,1,2,4,5,6,7,8]:
  command("walk"+str(n))
  for j in 100:
   if s.visit:break
   step("tick")
   if j==2:await get_tree().process_frame
   town_offset=Vector2.ZERO
  assert(s.visit and s.phase==n)
  if n<9:
   await get_tree().process_frame
   await get_tree().process_frame
   assert(district.hall.visible and not district.capital.visible)
   if n in [3,4]:
    district.room_click(district.camera.unproject_position(district.actors[6].root.position+Vector3.UP*.94))
    district.update_world(2.0)
    assert(chat!="")
   demo_key(KEY_E)
   district.update_world(2.0)
   assert(trading)
   assert(district.rooms.fire.sprites.size()>0)
   var moving=district.rooms.fire.sprites.filter(func(e):return e[5].visible)[0][0]
   var previous=moving.get_shader_parameter("clock")
   t+=.36
   district.update_world(.36)
   assert(previous!=moving.get_shader_parameter("clock"))
   demo_key(KEY_Q)
   assert(orders_open)
   await get_tree().process_frame
   if n==0:
    var money=s.gold
    var meals=s.food
    demo_key(KEY_ENTER)
    assert(s.gold==money-27 and s.food==meals+3)
   demo_key(KEY_ESCAPE)
   assert(trading and not orders_open)
  if n==0:command("speed")
  if n==3:
   assert(now=="inn")
   command("down")
   command("enter")
   assert(s.gold==40)
  await get_tree().process_frame
  await get_tree().process_frame
  if n==8:command("enter")
  else:
   demo_key(KEY_ESCAPE)
   assert(not trading and s.visit)
   demo_key(KEY_ESCAPE)
   assert(not s.visit)
   district.update_world(.01)
   assert(district.capital.visible and not district.hall.visible)
 print("9 interiors + interaction PASS")
 assert(not s.town)
 command("m")
 var outcomes={}
 var styles={}
 for i in 2100:
  if i>=550 and outcomes.has("hit") and outcomes.has("block") and outcomes.has("dodge"):break
  step("tick")
  if s.actor and not s.actor.hero:
   assert(not action.is_empty() and action.a.id==s.actor.id and action.a.hero==false)
   outcomes[s.actor.outcome]=outcomes.get(s.actor.outcome,0)+1
  if not action.is_empty():
   styles[action.a.style]=true
   t=action.at+action.duration*.49
   await get_tree().process_frame
   await get_tree().process_frame
  if s.dead:break
 print("Enemy animations ",outcomes)
 assert(outcomes.has("block") and outcomes.has("hit"))
 command("reset")
 step("new42")
 command("go")
 var checked=false
 for i in 2500:
  step("tick")
  if s.service and s.service.rows:
   district.update_world(.05)
   queue_redraw()
   await get_tree().process_frame
   await get_tree().process_frame
   checked=true
   break
 assert(checked)
 print("TOUR PASS ",styles)
 get_tree().quit()


func demo_key(code):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=code
 _input(e)

func palette_test(actor):
 var untouched=district.actors[1].Head
 var original=untouched.get_active_material(0)
 for race in district.RACES:
  for sex in 2:
   for hat in [-1,0]:
    var seen=[{}, {}, {}]
    var id=race+str(sex)
    var palette=Appearance.choices(race)
    for n in 10:
     var picks=[n%6,n,n%8]
     district.dress(actor,race,sex,"paladin","blade",[0,hat,0,0],0,picks)
     var ramps=district.pigments.ramps[id]
     for i in actor.Head.mesh.get_surface_count():
      var key=actor.Head.mesh.surface_get_material(i).resource_name.trim_prefix("gaze_").left(6)
      if not ramps.has(key):continue
      var band=ramps[key]
      var channel=int(band[0])
      var value=actor.Head.get_active_material(i).get_shader_parameter("dye")
      var ref=Color(palette[channel][picks[channel]])*band[1]
      ref.a=1.
      if band.size()==2:assert(value.is_equal_approx(ref.clamp()),str([id,key,value,ref]))
      seen[channel][picks[channel]]=true
    for channel in 3:assert(seen[channel].size()==palette[channel].size(),str([id,channel]))
 assert(untouched.get_active_material(0)==original)
 print("Palette PASS · 280 variants, 7 races")

func check_wardrobe():
 var a=district.actors[0]
 var weapons={}
 var mats={}
 for job in district.COMPANY:
  for n in range(1,5):
   for j in 4:
    var sample_set=district.Wardrobe.sample(job,n,j,(n+j)%6,n)
    var race=district.RACES[(n+j)%7]
    district.dress(a,race,j%2,job,sample_set.skin,sample_set.kit,0,looks[0],sample_set.parts)
    assert(a.main.mesh==district.kit["item_"+job+str(n)])
    var custom=a.anatomy and district.ArmorFit.HeadFit.bespoke(race,district.millinery[job][n-1])
    assert(a.diadem.visible==(a.Hat.visible and not a.soft_hood and not custom))
    assert(a.bib.visible and a.plateR.visible and a.shinL.visible)
    assert(a.badge.visible and a.badge.mesh==district.kit["badge_"+sample_set.parts[2].suffix])
    weapons[a.main.mesh]=true
    for part in sample_set.parts:mats[part.material]=true
    if job in ["tank","paladin"]:assert(a.off.mesh==district.kit["item_guard_"+job+str(n)])
 assert(weapons.size()==40 and mats.size()==16)
 district.update_world(0.)
 var original=a.signature
 var snapshot=s.party.duplicate(true)
 inspect_hero(0)
 for k in [KEY_F,KEY_M,KEY_E,KEY_B,KEY_F,KEY_ESCAPE]:demo_key(k)
 assert(s.party==snapshot and a.signature==original and inspected<0 and fitting==0)
 print("Wardrobe PASS · 40 weapons, 16 materials, 160 sets, preview isolated")

func gallery():
 check_wardrobe()
 assert(district.find_children("*","Sprite3D",true,false).is_empty())
 var candidate=district.actors[0]
 palette_test(candidate)
 for race in district.RACES:
  for sex in 2:
   for j in 10:
    district.dress(candidate,race,sex,district.COMPANY[j],district.LOADOUT[j],[1,1,1,1],0)
    assert(candidate.Hat.mesh==district.kit[candidate.headgear])
    for side in ["L","R"]:
     assert(candidate["wrist"+side].mesh==district.kit["grip_"+race+side])
     assert(candidate["Knee"+side].mesh==district.kit["boot_"+district.COMPANY[j] if race=="human" else "shoe_"+race])
    assert(candidate.stone.visible==(race=="olongr") and candidate.guardL.visible==candidate.stone.visible and candidate.guardR.visible==candidate.stone.visible)
    for node in candidate.solids:
     if not node.visible:continue
     for index in node.mesh.get_surface_count():
      var shader=node.get_active_material(index)
      assert(shader is ShaderMaterial and shader.shader==preload("res://enamel.gdshader"))
 district.update_world(0.)
 print("All 140 outfits share enamel PASS")
 demo_key(KEY_F8)
 assert(not district.fine_pixels)
 demo_key(KEY_F8)
 assert(district.fine_pixels)
 print("F8 PASS")
 menu=false
 var snapshot=s.duplicate(true)
 demo_key(KEY_I)
 for i in 5:
  for d in 8:
   assert(orientation==d and inspected==i)
   await get_tree().process_frame
   demo_key(KEY_D)
  demo_key(KEY_RIGHT)
 demo_key(KEY_ESCAPE)
 assert(inspected==-1 and snapshot==s)
 menu=true
 print("Inspection PASS 5 x 8")
 for race in ["beastman","dragonkin"]:
  for sex in 2:
   for job in ["tank","warrior","rogue","mage","cleric","paladin","ranger","monk","bard","warlock"]:
    var model=district.actors[0]
    district.dress(model,race,sex,job,"blade",[0,0,0,0],0)
    assert(model.tail.visible and model.cape.visible and model.tail.get_parent()==model.cape.get_parent())
    assert(model.Spine.mesh==district.kit["vent_"+job])
    var highest=model.tail.mesh.get_aabb().end.y
    for slot in model.cape.mesh.get_surface_count():
     for pt in model.cape.mesh.surface_get_arrays(slot)[Mesh.ARRAY_VERTEX]:
      assert(pt.y>highest or absf(pt.x)>.246)
 print("Cloak clearance PASS · 40")
 for sex in 2:
  var actor=district.actors[0]
  var wolf=district.kit["face_beastman"+str(sex)].get_aabb()
  for hat in [-1,0]:
   district.dress(actor,"dragonkin",sex,"rogue","knives",[0,hat,0,0],0)
   assert(actor.Head.mesh==district.kit[("face_dragonkin" if hat<0 else "helmed_dragonkin")+str(sex)])
   assert(actor.Head.mesh.get_aabb().end.z>wolf.end.z+.07)
   assert(actor.tail.mesh==district.kit["tail_dragonkin"+str(sex)])
 print("Dragonkin PASS · 2 variants, bare and hooded")
 var original=s.duplicate(true)
 demo_key(KEY_F7)
 var total=0
 for n in 38:
  assert(book==n)
  for state in 5:
   demo=state
   t=demo_start+.37
   district.update_world(0)
   var body=district.beasts[0]
   assert(body.visible and body.kind==SPECIES[n] and body.joints.size()>=2)
   var before=body.joints.core.transform
   t+=.49
   district.update_world(0)
   assert(body.joints.core.transform!=before)
   for joint in body.joints.values():
    assert(joint.global_transform.is_finite() and joint.get_active_material(0).shader==preload("res://enamel.gdshader"))
   total+=1
  demo_key(KEY_RIGHT)
 demo_key(KEY_ESCAPE)
 assert(book==-1 and s==original)
 print("BESTIARY PASS · ",total," states · 38 articulated models")

 demo_key(KEY_F6)
 for i in 11:
  assert(preview==i)
  for mode in 2:
   assert(show_arena==(mode==1))
   await get_tree().process_frame
   await get_tree().process_frame
   demo_key(KEY_SPACE)
  demo_key(KEY_RIGHT)
 assert(preview==0)
 demo_key(KEY_LEFT)
 assert(preview==10)
 demo_key(KEY_ESCAPE)
 assert(preview==-1 and s==original)
 print("PREVIEW PASS 11 maps and arenas")
 command("go")
 for i in 11:
  s.floor=i+1
  await get_tree().process_frame
  await get_tree().process_frame
 s.floor=1
 for y in [-1,1]:
  look_y=y
  slide=Vector2(0,y*58)
  await get_tree().process_frame
  await get_tree().process_frame
 for i in 100:
  if s.combat:break
  step("tick")
 assert(s.combat)
 var sample=s.enemies[0].duplicate()
 var skins=["knives","blade","claw","spell","bow","axe","book","hammer","song","fist","mace","dagger","thrust"]
 var seen={}
 var frame=0
 for n in [1,2,3,4,5,6,7,8,9,3,2]:
  frame+=1
  s.floor=frame
  s.enemies=[]
  for j in n:
   var mob=sample.duplicate()
   mob.id=j
   mob.type=SPECIES[seen.size()%SPECIES.size()]
   seen[mob.type]=true
   mob.aspect=ASPECT.keys()[j%5]
   mob.name=mob.type
   mob.target=j==0
   s.enemies.append(mob)
  for j in s.party.size():s.party[j].skin=skins[((frame-1)*5+j)%skins.size()]
  await get_tree().process_frame
  await get_tree().process_frame
 assert(seen.size()==38)
 print("GALLERY PASS ",seen.size()," types, ",frame," floors")
 get_tree().quit()

var menu=true
var menu_index=0
var hero_angle=0.0
var confirm_new=false
var menu_paused=false
const OPTIONS=["Настроить отряд","Войти в столицу","Начать поход","Бестиарий","Атлас биомов","Задать зерно","Выйти из игры"]
# The bridge owns simulation state. Only UI preferences live in ConfigFile.
var persistent=false
var campaign_path=""
var saved={}
var landing=false
var writing_error=""
var note=""
var note_until=0
var active_run=false
var seed_entry=false
var seed_text=""
var pending_ticks=0

func open_profile():
 persistent=DisplayServer.get_name()!="headless"
 for flag in ["--tour","--check","--gallery","--rest-test","--city-walk"]:
  if flag in OS.get_cmdline_user_args():persistent=false
 campaign_path=ProjectSettings.globalize_path("user://expedition.slot")
 if DisplayServer.get_name()=="headless" and "--profile-test" in OS.get_cmdline_user_args():
  persistent=true
  campaign_path=OS.get_environment("DCCAG_TEST_PATH")
  assert(campaign_path.begins_with("/tmp/"))
 if not persistent:return
 get_tree().auto_accept_quit=false
 var cfg=ConfigFile.new()
 if cfg.load(campaign_path+".ini")==OK:
  prefs_ui.read_config(cfg)
  muted=cfg.get_value("audio","muted",false)
  sfx_on=cfg.get_value("audio","effects",true)
  impacts=cfg.get_value("video","impacts",true)

func bridge(cmd):
 core.stdio.store_line(cmd)
 core.stdio.flush()
 var reply=JSON.parse_string(core.stdio.get_line())
 if not reply is Dictionary:
  failure="Связь с ядром прервана"
  return {}
 return reply

func save_progress():
 if not persistent or not active_run:return true
 if failure!="" or not district:return false
 var view={"reserve":city_ui.archive,"looks":looks,"hour":district.hour,"speed":speed,"slot":slot,"trading":trading,"camp":maxf(0.,rest_until-t),"hp":rest_hp,"mp":rest_mp,"count":rest_count,"auto":camp_auto}
 var reply=bridge("save "+JSON.stringify(view))
 if not reply.get("ok",false):
  writing_error="Ошибка записи. F5 — повторить. Закрытие из меню — без записи."
  printerr(reply.get("error",failure))
  return false
 pending_ticks=0
 saved=reply
 writing_error=""
 if s.dead:active_run=false
 return true

func store_preferences():
 if persistent and district:
  var cfg=ConfigFile.new()
  prefs_ui.save_config(cfg)
  cfg.set_value("audio","muted",muted)
  cfg.set_value("audio","effects",sfx_on)
  cfg.set_value("video","fine",district.fine_pixels)
  cfg.set_value("video","impacts",impacts)
  return cfg.save(campaign_path+".ini")==OK
 return true

var quitting=false
func exit_game():
 if quitting:return
 if not edit_backup.is_empty():finish_editor(false)
 if not store_preferences():printerr("Не удалось записать настройки")
 if save_progress():
  quitting=true
  set_process_input(false)
  set_process(false)
  for player in voices:player.stop()
  for player in tracks.values():player.stop()
  if district:
   for player in district.rooms.sound.players:player.stop()
  if DisplayServer.get_name()!="headless":
   # Give the audio mixer time to release the music and ambient streams.
   await get_tree().create_timer(.12).timeout
  get_tree().quit()
 else:
  menu=true
  paused=true
  menu_index=0

func _notification(what):
 if what==NOTIFICATION_WM_CLOSE_REQUEST and persistent:
  if failure!="" or (menu and writing_error!="" and active_run):get_tree().quit()
  else:exit_game()

func apply_saved_looks(v):
 looks=v.looks
 for row in looks:
  for i in row.size():row[i]=int(row[i])

func resume_game():
 var next=bridge("resume")
 if not next.has("view"):
  writing_error="Не удалось загрузить поход. Файл оставлен без изменений."
  return
 var v=next.view
 city_ui.archive=v.get("reserve",{})
 apply_saved_looks(v)
 slot=int(v.slot)
 speed=int(v.speed)
 district.hour=float(v.hour)
 start=next.draft
 menu=false
 landing=false
 active_run=true
 edit_mode=false
 paused=false
 s=next
 hunt.after_step(self,"","resume")
 withdrawal=int(s.danger.main) if s.danger.get("safe",false) else -1
 returning=false
 shift_time=-8.
 action={}
 damage.clear()
 slide=Vector2.ZERO
 trail.clear()
 town_offset=Vector2.ZERO
 if s.town:
  for cell in s.get("formation",[]):trail.append(Vector2(cell.X,cell.Y))
 trading=v.trading
 rest_until=t+v.camp if v.camp>0 else -1.
 rest_start=t
 rest_hp=int(v.hp)
 rest_mp=int(v.mp)
 rest_count=int(v.count)
 camp_auto=v.auto
 cooldown=1.2
 writing_error=""
 if deciding():vigil.open(self)
 note="Загружена резервная копия" if saved.backup else "Поход восстановлен"
 note_until=Time.get_ticks_msec()+3000
 change_score()
 district.update_world(0.)
 update_portraits()

func new_expedition(seed):
 confirm_new=false
 landing=false
 seed_entry=false
 menu=false
 menu_index=0
 start=true
 active_run=true
 edit_mode=false
 paused=false
 slot=0
 rest_until=-1.
 step("new"+str(seed))
 save_progress()

func seed_event(e):
 if not e is InputEventKey or not e.pressed:return
 if e.keycode==KEY_ESCAPE:
  seed_entry=false
  confirm_new=false
 elif e.keycode==KEY_BACKSPACE:
  seed_text=seed_text.left(maxi(0,seed_text.length()-1))
  confirm_new=false
 elif e.keycode==KEY_ENTER or e.keycode==KEY_KP_ENTER:
  if e.echo:return
  if (saved.get("available",false) or active_run or not saved.get("ok",true)) and not confirm_new:
   confirm_new=true
   return
  new_expedition(int(seed_text) if int(seed_text)>0 else randi_range(1,999999999))
 elif e.unicode>=48 and e.unicode<=57 and seed_text.length()<9:
  seed_text+=char(e.unicode)
  confirm_new=false

func menu_options():
 if landing:return ["Продолжить","Новая экспедиция","Бестиарий","Атлас биомов","Выйти из игры"]
 if start:return OPTIONS
 return ["Вернуться в игру","Новая экспедиция","Выйти из игры" if s.dead else "Сохранить и выйти"]

func menu_action(n):
 if landing:
  match n:
   0:resume_game()
   1:seed_entry=true;seed_text=""
   2:book=0;demo_start=t
   3:preview=0;show_arena=false
   4:exit_game()
 elif start:
  match n:
   0:menu=false;open_editor(slot);hero_angle=0.0
   1:command("city")
   2:command("go")
   3:book=0;demo_start=t
   4:preview=0;show_arena=false
   5:seed_entry=true;seed_text=""
   6:exit_game()
 else:
  match n:
   0:menu=false;paused=menu_paused
   1:seed_entry=true;seed_text=""
   2:exit_game()
 confirm_new=false

const QUICK_PARTY=Rect2(580,442,559,54)
const QUICK_START=Rect2(580,510,559,88)
func menu_event(e):
 var options=menu_options()
 if start and not landing:
  if (e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_R) or (e is InputEventMouseButton and e.pressed and e.button_index==1 and QUICK_PARTY.has_point(e.position)):
   menu=false
   roll_party()
   return
  if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F2:
   command("go")
   return
  if e is InputEventMouseButton and e.pressed and e.button_index==1 and QUICK_START.has_point(e.position):
   command("go")
   return
 if e is InputEventMouseMotion or e is InputEventMouseButton:
  for i in options.size():
   if Rect2(66,222+i*54,384,50).has_point(e.position):
    if menu_index!=i:confirm_new=false
    menu_index=i
    if e is InputEventMouseButton and e.pressed and e.button_index==1:menu_action(i)
    return
 if not e is InputEventKey or not e.pressed or e.echo:return
 match e.keycode:
  KEY_UP,KEY_DOWN:
   menu_index=posmod(menu_index+(1 if e.keycode==KEY_DOWN else -1),options.size())
   confirm_new=false
  KEY_ENTER,KEY_SPACE:menu_action(menu_index)
  KEY_ESCAPE:
   if not start:menu_action(0)
  KEY_F7:
   if start:menu_action(2 if landing else 3)
  KEY_F6:
   if start:menu_action(3 if landing else 4)
  KEY_G:
   if start and not landing:menu_action(1)
  KEY_B:command("music")
  KEY_V:sfx_on=not sfx_on;apply_levels()
  KEY_R:
   if start:seed_entry=true;seed_text=""
  KEY_1,KEY_2,KEY_3,KEY_4,KEY_5:
   if start and not landing:slot=e.keycode-KEY_1;menu_action(0)

func title_screen():
 if start:
  var fire=district.camera.unproject_position(Vector3(0,1.02,0))
  glow(fire,169+12*sin(t*8),Color("ff74284d"))
  vigil.embers(self,fire+Vector2(0,38),t,1.35)
 else:draw_rect(Rect2(0,0,1280,720),Color("05071599"))
 for i in 96:
  draw_rect(Rect2(i*7,0,7,720),Color(.029,.044,.05,.97*(1-smoothstep(47,96,i))))
  draw_rect(Rect2(0,720-3*(i+1),1280,3),Color(.018,.021,.027,.88*(1-smoothstep(0,96,i))))
 draw_line(Vector2(43,81),Vector2(43,621),Color("836645"),1.4)
 for y in [81,621]:
  var pos=Vector2(43,y)
  draw_colored_polygon(PackedVector2Array([pos+Vector2(0,-7),pos+Vector2(5,0),pos+Vector2(0,7),pos-Vector2(5,0)]),GOLD)
 vigil.crest(self,Vector2(97,77),23,GOLD)
 txt("D  C  C  A  G",143,86,20,GOLD)
 vigil.rule(self,291,78,157,vigil.COPPER)
 vigil.label(self,"Врата Бездны",67,159,50,vigil.PALE,450)
 txt("Лагерь у столицы" if start else "Поход приостановлен",70,198,17,JADE)
 if seed_entry:
  box(Rect2(67,238,440,217),GOLD)
  txt("Новая экспедиция",87,276,24,GOLD)
  txt("Зерно   "+(seed_text+"_" if seed_text else "случайное"),87,323,21,IVORY)
  txt("1–9 цифр    ·    Backspace — стереть",87,355,16,JADE)
  txt("Заменить сохранённый поход?" if confirm_new else "Enter — создать отряд",87,395,18,GOLD)
  txt("Enter — подтвердить     Esc — отмена",87,429,16,IVORY)
  return
 if landing:
  box(Rect2(66,501,435,96),Color("836645"))
  var place="Подготовка" if saved.draft else ("Столица" if saved.town else ("Бой" if saved.combat else "Этаж")+" "+str(int(saved.floor)))
  txt("%s    ·    %s    ·    %d зол."%[saved.leader,place,saved.gold],82,537,19,GOLD,400)
  txt(("Резервная копия   " if saved.backup else "Зерно %d   "%saved.seed)+saved.stamp,82,574,16,JADE,400)
 elif start:
  hud.inset(self,QUICK_PARTY,JADE,QUICK_PARTY.has_point(get_local_mouse_position()))
  hud.key_label(self,QUICK_PARTY,"R    Случайный отряд",JADE)
  var hover=QUICK_START.has_point(get_local_mouse_position())
  var edge=vigil.PALE if hover else GOLD
  box(QUICK_START,edge,Color("392520f2" if hover else "151818f2"))
  vigil.corners(self,QUICK_START.grow(-5),edge)
  vigil.crest(self,Vector2(643,554),23,edge)
  vigil.label(self,"Пепельный звон",697,550,27,edge,407)
  txt("F2    Начать вылазку в Гнилые Катакомбы",698,577,16,IVORY,410)
  center("Зерно  %d"%s.seed,859,623,14,JADE,380)
 else:txt("F5   Быстрое сохранение     ·     Зерно %d"%s.seed,68,445,16,JADE)
 var options=menu_options()
 for i in options.size():
  var y=222+i*54
  var active=menu_index==i
  if active:
   box(Rect2(66,y,384,50),GOLD,Color("422a27eb"))
   vigil.corners(self,Rect2(69,y+3,378,44),GOLD)
   vigil.lozenge(self,Vector2(88,y+25),6,GOLD)
  var label=options[i]
  txt(label,106,y+33,21,GOLD if active else IVORY,317)
  if start and not landing and i in [1,3,4]:txt({1:"G",3:"F7",4:"F6"}[i],401,y+32,15,JADE)
 txt("↑ ↓    Выбор       Enter    Подтвердить",70,636,15,IVORY)
 txt("F3   Полевой справочник",70,670,16,GOLD)
 box(prefs_ui.BUTTON,JADE if prefs_ui.BUTTON.has_point(get_local_mouse_position()) else GOLD)
 center("F9    Настройки",1093,668,19,IVORY,240)
 txt(ProjectSettings.get_setting("application/config/version"),1090,709,16,GOLD,155,HORIZONTAL_ALIGNMENT_RIGHT)

func service_panel():
 var receipt=s.service
 if not receipt:return
 var n=int(s.phase)
 box(Rect2(902,84,359,449),Color("aa8650"),Color("0c0d1bf5"))
 txt("А В Т О П И Л О Т",924,117,14,JADE)
 txt(LABELS[n],924,154,24,GOLD,318)
 txt(HOSTS[n][0]+"  ·  "+HOSTS[n][1],924,180,15,IVORY,316)
 draw_line(Vector2(924,194),Vector2(1239,194),Color("755534"))
 var rows=receipt.rows if receipt.rows else []
 var status="Завершаем визит" if receipt.leaving else ("Получаем услуги" if rows else "Изучаем предложения")
 if n==8:status="Подготовка к спуску"
 txt(status,924,222,16,JADE)
 if rows.is_empty():
  var info=receipt.summary if n==8 else ("Услуги не потребовались" if receipt.leaving else "Выбираем, что нужно отряду")
  draw_multiline_string(font,Vector2(924,263),info,HORIZONTAL_ALIGNMENT_LEFT,310,16,5,IVORY)
 else:
  for j in mini(3,rows.size()):
   var row=rows[rows.size()-1-j]
   var y=251+j*71
   var label=row.title
   var cost_start=label.rfind(" (")
   if cost_start>=0 and label.ends_with("G)"):label=label.left(cost_start)
   draw_multiline_string(font,Vector2(924,y),label,HORIZONTAL_ALIGNMENT_LEFT,241,14,2,IVORY if j==0 else Color("aba6b7"))
   txt(row.get("why",""),924,y+39,13,GOLD if row.get("skip",false) else JADE,316)
   txt("%+d"%row.delta if row.delta else "0",1169,y,16,JADE if row.delta>=0 else GOLD,70,HORIZONTAL_ALIGNMENT_RIGHT)
 draw_line(Vector2(924,454),Vector2(1239,454),Color("755534"))
 txt("Золото   %d  →  %d"%[receipt.before,s.gold],924,486,19,GOLD)
 center("T   История решений   ·   Тактика",1080,513,15,JADE,314)

var inspected=-1
var fitting=0
var sample_material=0
var sample_trim=0
var sample_spell=0
var sample_mark=0
var orientation=0
var studio
func inspect_hero(index,trial=null):
 if index<0 or index>=s.party.size() or not Formation.walking(s.party[index]):return
 inspected=index
 if studio:studio.free()
 studio=SubViewport.new()
 studio.size=Vector2i(832,416)
 studio.transparent_bg=true
 studio.own_world_3d=true
 studio.render_target_update_mode=SubViewport.UPDATE_ONCE
 add_child(studio)
 var cam=Camera3D.new()
 studio.add_child(cam)
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.size=6.2
 cam.position.z=10
 cam.current=true
 var original=district.actors[inspected]
 var h=s.party[inspected]
 if trial!=null:
  district.dress_hero(original,h.race,h.sex,h["class"],trial.skin,trial.gear+trial.forms,inspected,looks[inspected],trial.wardrobe)
 elif fitting:
  var preview_kit=district.Wardrobe.sample(h["class"],fitting,sample_material,sample_spell,sample_mark)
  preview_kit.parts[1].trim=sample_trim
  district.dress_hero(original,h.race,h.sex,h["class"],preview_kit.skin,preview_kit.kit,inspected,looks[inspected],preview_kit.parts)
 for i in 8:
  var doll=original.root.duplicate()
  studio.add_child(doll)
  doll.visible=true
  doll.position=Vector3((i%4-1.5)*3.1,-1.16+(1-2*int(i/4))*1.55,0.)
  doll.rotation=Vector3(0,PI*i/4,0)
  doll.scale=Vector3(original.width,1,1)*1.07*original.size
  for side in ["L","R"]:
   doll.find_child("Thigh"+side,true,false).rotation=Vector3.ZERO
   doll.find_child("Knee"+side,true,false).rotation=Vector3.ZERO
  district.Wardrobe.pose(doll,original.weapon)
  doll.find_child("Spine",true,false).rotation=Vector3.ZERO
  doll.find_child("Head",true,false).rotation=Vector3.ZERO
 if fitting or trial!=null:
  var actual=h.gear+h.forms
  if start and edit_mode and hide_hat and slot==inspected:actual[1]=-1
  district.dress_hero(original,h.race,h.sex,h["class"],h.skin,actual,inspected,looks[inspected],h.wardrobe)
 queue_redraw()

func look_input(e):
 if e is InputEventKey and e.pressed:
  if not e.echo and (e.keycode==KEY_F or (fitting and e.keycode in [KEY_M,KEY_E,KEY_B,KEY_H])):
   match e.keycode:
    KEY_F:fitting=posmod(fitting+(-1 if e.shift_pressed else 1),5)
    KEY_H:sample_trim=(sample_trim+1)%district.Wardrobe.TRIMS.size()
    KEY_M:sample_material=(sample_material+1)%4
    KEY_B:sample_mark=(sample_mark+1)%5
    KEY_E:sample_spell=(sample_spell+1)%6
   inspect_hero(inspected)
   return
  match e.keycode:
   KEY_A:orientation=posmod(orientation-1,8)
   KEY_D:orientation=(orientation+1)%8
   KEY_LEFT:inspect_hero(Formation.next_slot(s.party,inspected-1,-1))
   KEY_RIGHT:inspect_hero(Formation.next_slot(s.party,inspected+1,1))
   KEY_ESCAPE,KEY_ENTER,KEY_I:inspected=-1
 elif e is InputEventMouseButton and e.pressed:
  if e.button_index==MOUSE_BUTTON_RIGHT or Rect2(1115,70,72,72).has_point(e.position):inspected=-1
  elif e.button_index==MOUSE_BUTTON_WHEEL_UP:orientation=(orientation+7)%8
  elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN:orientation=(orientation+1)%8
  elif e.position.y>=610:inspect_hero(clampi(int((e.position.x-18)/250),0,4))
  elif e.position.y>=438 and e.position.y<=554 and e.position.x>=140 and e.position.x<1140:orientation=int((e.position.x-140)/125)
 if inspected<0:
  fitting=0
  studio.queue_free()
  studio=null
 queue_redraw()

func angle_image(d,at,scale_by):
 var width=128.*scale_by
 var region=Rect2(d%4*208,int(d/4)*208,208,208)
 draw_texture_rect_region(studio.get_texture(),Rect2(at-Vector2.ONE*width*.5,Vector2.ONE*width),region)

func inspection():
 var h=s.party[inspected]
 draw_rect(Rect2(0,0,1280,720),Color("050512c3"))
 box(Rect2(104,67,1072,533),GOLD,Color("141225"))
 center("×",1148,110,30,GOLD,52)
 draw_texture_rect(art.halo,Rect2(125,77,470,349),false,Color("364565"))
 angle_image(orientation,Vector2(360,250),2.85)
 txt(h.name,595,133,34,GOLD,486)
 txt("%s   ·   %s   ·   Ур. %d"%[h.lineage,h.role,h.level],596,167,19,JADE,487)
 if fitting:
  var display=district.Wardrobe.sample(h["class"],fitting,sample_material,sample_spell,sample_mark)
  txt("ПРИМЕРКА    ·    Без изменения вещей",596,211,18,GOLD,536)
  var rows=[["F   Форма","Комплект %d / 4"%fitting],["M   Материал",district.Wardrobe.LABELS[display.parts[2].material]],["Оружие",district.Wardrobe.LABELS[display.parts[0].material]],["H   Отделка головы",district.Wardrobe.TRIMS[sample_trim]],["E   Чары",district.Wardrobe.TITLES[sample_spell]],["B   Знак брони",district.Wardrobe.SIGIL_NAMES[sample_mark]]]
  for n in rows.size():
   txt(rows[n][0],596,248+n*32,17,IVORY,212)
   txt(rows[n][1],820,248+n*32,18,JADE,304)
 else:
  for i in 4:
   var y=222+i*53
   draw_line(Vector2(595,y-31),Vector2(1138,y-31),Color("393448"))
   txt(["Оружие","Голова","Доспех","Ноги"][i],596,y,15,Color("c2abc0"))
   var condition=h.get("durability",[-1,-1,-1,-1])[i]
   if condition>=0:
    txt("%d%%"%condition,596,y+17,13,Color("f28b73") if condition<=50 else JADE,70)
   var item=h.items[i]
   var piece=h.wardrobe[i]
   if piece.has("enchant"):item=item.left(item.rfind(" ")) if " " in item else item
   var labels=[]
   for channel in ["enchant","prefix","suffix"]:
    var token=piece.get(channel,"")
    if token in ["","none"] or (channel=="prefix" and token==piece.get("enchant","")):continue
    var tag={"fire":"Огонь","poison":"Яд","frost":"Лёд","lightning":"Молния","piercing":"Бронебой","fury":"Ярость","mana":"Мана","titan":"Титан","vampirism":"Вампиризм"}.get(token,token)
    if channel=="enchant":tag+=" "+str(int(piece.level))
    labels.append(tag)
   var effect=piece.get("enchant",piece.get("prefix",""))
   var tint=district.Wardrobe.EFFECT.get(effect,district.Wardrobe.SUFFIX.get(piece.get("suffix",""),"eecc93"))
   if effect in icons.GLYPHS or effect in icons.ALIAS:icons.paint(self,Vector2(679,y-6),effect,Color(tint),21)
   else:draw_circle(Vector2(679,y-6),5,Color(tint))
   if labels:txt("   ·   ".join(labels),695,y+18,13,Color(tint),438)
   var pts=18
   while pts>12 and font.get_string_size(item,HORIZONTAL_ALIGNMENT_LEFT,-1,pts).x>433:pts-=1
   txt(item,695,y,pts,IVORY,438)
 if not fitting and h.get("injuryText","")!="":
  txt(h.injuryText,596,416,15,Color("ffad87"),548)
 if h.persona!="":
  box(Rect2(119,393,465,37),Color("8c6b4d"))
  center(h.persona,351,417,15,JADE,452)
 for i in 8:
  var region=Rect2(140+125*i,438,122,116)
  draw_rect(region,Color("323048") if i==orientation else Color("1d1b32"))
  angle_image(i,region.get_center(),.96)
  if i==orientation:draw_rect(region,GOLD,false,2)
 center("F4   Пути     F   Примерка     A / D   Поворот      ← / →   Герой      Esc   Назад",640,583,16,IVORY,970)
 party()

func draw_camp():
 var fire=district.camera.unproject_position(Vector3(0,.92,0))
 glow(fire,148+12*sin(t*7),Color("ff863d58"))
 for i in 26:
  var f=fposmod(i*.618+t*(.4+i%4*.048),1.)
  var p=fire+Vector2(23*sin(i*3.+t*2+f*2),-f*(71+i%5*11))
  draw_circle(p,1.9-f,Color(1,.58+.23*f,.23,1.-f))
 box(Rect2(26,24,414,73),GOLD)
 center("Привал    ·    "+NAMES[biome()],233,54,20,GOLD,394)
 center("Этаж %d    ·    Провизия ×%d"%[s.floor,s.food],233,80,15,IVORY,394)
 box(Rect2(304,526,672,72),GOLD)
 var note="Привал · −1 провизия" if s.result=="" else s.result
 center("%s    ·    +%d здоровья    +%d маны"%[note,rest_stats(s,"hp")-rest_hp,rest_stats(s,"mp")-rest_mp],640,551,16,GOLD,652)
 center("Пауза  ·  P" if paused else ("Отдых   %d / %d    ·    Автопилот"%[rest_count-int(s.rest),rest_count] if camp_auto else "Собираем лагерь    ·    Enter   В путь"),640,576,16,JADE,650)
 bar(331,586,618,3,(1.-s.rest/maxf(1,rest_count)) if camp_auto else (t-rest_start)/maxf(.1,rest_until-rest_start),JADE)

func rest_test():
 step("new5")
 command("go")
 command("m")
 command("c")
 assert(not camping() and s.food==1)
 var side="down" if s.crossing.side>0 else "up"
 for i in int((s.crossing.length-16)/2):step(side)
 for i in 10:
  if s.crossing.atFire:break
  step("right")
 assert(s.crossing.atFire)
 command("c")
 assert(camping() and s.manualRest and s.food==0)
 var tile=Vector2(s.x,s.y)
 district.update_world(0.)
 assert(district.scene_id=="rest")
 var original_floor=s.floor
 var camps={}
 for j in 22:
  s.floor=j+1
  district.update_world(0.)
  var room=district.hall.mesh
  assert(room==district.kit["rest_"+str(j%11)] and room!=district.kit.camp)
  assert(room.get_aabb().size.x>12 and room.get_surface_count()>5)
  assert(not district.field.visible and district.hall.visible)
  camps[room]=true
 assert(camps.size()==11)
 s.floor=original_floor
 district.update_world(0.)
 print("Bivouacs PASS · 11 meshes, 22 floors")
 var seen={}
 for i in 5:
  seen[district.actors[i].Head]=true
  assert(district.actors[i].Head.get_active_material(0).shader==preload("res://enamel.gdshader"))
 assert(seen.size()==5)
 await get_tree().process_frame
 command("enter")
 assert(not camping() and tile==Vector2(s.x,s.y))
 district.update_world(.01)
 assert(district.scene_id=="map")
 step("left")
 step("right")
 command("c")
 assert(not camping() and not s.manualRest)
 print("Camp PASS · manual, five sprites, return, spent hearth")
 get_tree().quit()

# A modal pauses both simulation and travel without changing the player's pause setting.
var pack_open=false
var pack_data={}
var pack_rows=[]
var pack_trial={}
var pack_buttons=[]
var pack_page=0
var pack_pos=0
var pack_hero=0
var pack_confirm=0
var pack_msg=""
var pack_filters=[]
var pack_choices=[]
const PACK_PROPS=["Свойства","Чары","Аспекты","Улучшено","Защита"]

func pack_available():
 return district!=null and not (menu or start or journal or seed_entry or book>=0 or preview>=0 or inspected>=0 or s.is_empty() or s.combat or camping())

func pack_load(reset=false):
 pack_data=bridge("bag list")
 if pack_data.is_empty():
  pack_open=false
  return
 pack_choices=[["Профессия"],["Материал"],PACK_PROPS]
 for row in pack_data.rows:
  if not row.role in pack_choices[0]:pack_choices[0].append(row.role)
  if not row.mat in pack_choices[1]:pack_choices[1].append(row.mat)
 if reset:
  pack_filters=[0,0,0]
  pack_pos=0
 for i in 2:
  var old=pack_filters[i]
  if old is String:pack_filters[i]=maxi(0,pack_choices[i].find(old))
 pack_select()

func pack_select():
 pack_rows=[]
 pack_confirm=0
 pack_trial={}
 if pack_page==3:
  var last=pack_data.last
  pack_rows=last.Loot if last and last.Loot else []
  pack_pos=clampi(pack_pos,0,maxi(0,pack_rows.size()-9))
  queue_redraw()
  return
 for row in pack_data.rows:
  if (0 if row.owner==-1 else (1 if row.owner>=0 else 2))!=pack_page:continue
  if pack_filters[0] and row.role!=pack_choices[0][pack_filters[0]]:continue
  if pack_filters[1] and row.mat!=pack_choices[1][pack_filters[1]]:continue
  if not [true,row.magic!="",row.rare,row.plus,row.lock][pack_filters[2]]:continue
  pack_rows.append(row)
 pack_pos=clampi(pack_pos,0,maxi(0,pack_rows.size()-1))
 if pack_rows:
  pack_trial=bridge("bag try %d %d"%[pack_hero,pack_rows[pack_pos].id])
  if pack_trial:
   inspect_hero(pack_hero,pack_trial.hero)
   inspected=-1
 queue_redraw()

func pack_action(op):
 pack_msg=""
 if op=="close":
  pack_open=false
  if studio:studio.queue_free();studio=null
  queue_redraw()
  return
 if op.begins_with("page"):
  pack_page=int(op.right(1))
  pack_load(true)
  return
 if op=="left" or op=="right":
  orientation=posmod(orientation+(1 if op=="right" else -1),8)
  queue_redraw()
  return
 if op in ["up","down"]:
  pack_pos+=1 if op=="down" else -1
 elif pack_page==3:return
 elif op.begins_with("hero"):
  var choice=int(op.right(1))
  if not Formation.walking(s.party[choice]):
   pack_msg="Герой недоступен для примерки"
   queue_redraw()
   return
  pack_hero=choice
 elif op.begins_with("row"):pack_pos=int(op.substr(3))
 elif op.begins_with("filter"):
  var i=int(op.right(1))
  pack_filters[i]=(pack_filters[i]+1)%pack_choices[i].size()
  pack_pos=0
 elif op in ["lock","equip","sell","move","salvage"] and pack_trial:
  var row=pack_rows[pack_pos]
  if op=="salvage":
   if row.lock or row.owner!=-1 or s.visit:return
   if pack_confirm!=-row.id:
    pack_confirm=-row.id
    pack_msg="Разобрать #%d навсегда за 1 пепел? Повторите Q."%row.id
    queue_redraw()
    return
  if op=="sell" and not row.lock and row.owner<0 and s.town and not s.visit and pack_confirm!=row.id:
   pack_confirm=row.id
   pack_msg="Продать #%d за %d зол.? Повторите S или нажмите ещё раз."%[row.id,row.value]
   queue_redraw()
   return
  if s.dead:return
  for i in 2:pack_filters[i]=pack_choices[i][pack_filters[i]]
  step("bag %s %d %d"%[op,pack_hero,row.id])
  pack_msg=s.result
  pack_load()
  return
 pack_select()

func pack_input(e):
 if not pack_open and not pack_available():return false
 var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else KEY_NONE
 var click=e is InputEventMouseButton and e.pressed
 if not pack_open:
  if key not in [KEY_U,KEY_O]:return false
  pack_hero=Formation.next_slot(s.party,slot,1)
  if pack_hero<0:return true
  pack_msg=""
  pack_open=true
  orientation=0
  fitting=0
  pack_page=3 if key==KEY_O or s.dead else 0
  pack_load(true)
  if pack_page==0 and not pack_rows and pack_open:
   pack_action("page1")
   for i in pack_rows.size():
    if pack_rows[i].owner==pack_hero:
     if i:pack_action("row"+str(i))
     break
  return true
 if click:
  if e.button_index in [4,5]:pack_action("up" if e.button_index==4 else "down")
  elif e.button_index==1:
   for b in pack_buttons:
    if b[0].has_point(e.position):pack_action(b[1]);break
 if key>=KEY_1 and key<=KEY_5:pack_action("hero"+str(key-KEY_1))
 elif key==KEY_TAB:pack_action("page"+str((pack_page+1)%4))
 else:
  var op={KEY_ESCAPE:"close",KEY_U:"close",KEY_O:"page3",KEY_LEFT:"left",KEY_RIGHT:"right",KEY_UP:"up",KEY_DOWN:"down",KEY_ENTER:"equip",KEY_S:"sell",KEY_Q:"salvage",KEY_Z:"lock",KEY_X:"move",KEY_F:"filter0",KEY_M:"filter1",KEY_T:"filter2"}.get(key,"")
  if op!="":pack_action(op)
 return true

func pack_button(rect,label,op,active=false):
 pack_buttons.append([rect,op])
 box(rect,JADE if active else Color("69523f"),Color("17323e") if active else Color("18182a"))
 center(label,rect.get_center().x,rect.get_center().y+6,16,JADE if active else IVORY,rect.size.x-8)

func draw_inventory():
 pack_buttons.clear()
 draw_rect(Rect2(0,0,1280,720),Color("050512d9"))
 box(Rect2(22,18,1236,684),GOLD)
 var tabs=["Рюкзак  %d / %d"%[pack_data.used,pack_data.cap],"Экипировка","Склад  ·  %d"%s.warehouse,"Итоги похода"]
 for i in 4:pack_button(Rect2(43+i*194,37,184,42),tabs[i],"page"+str(i),pack_page==i)
 txt("%d зол."%s.gold,842,52,16,GOLD,161)
 txt("Пепел %d  ·  Сердца %d"%[s.vigil.ash,s.vigil.hearts],842,73,14,JADE,167)
 pack_button(Rect2(1014,37,219,42),"Оставить   ·   Esc","close")
 if pack_page==3:
  draw_outing()
  return
 for i in 5:
  var member=s.party[i]
  var role=member.role if Formation.walking(member) else ("Погиб" if member.get("dead",false) else "Без сознания")
  pack_button(Rect2(43+i*240,94,230,41),str(i+1)+"   "+member.name+" · "+role,"hero"+str(i),i==pack_hero)
 for i in 3:pack_button(Rect2(43+i*175,151,168,36),["F  ","M  ","T  "][i]+pack_choices[i][pack_filters[i]],"filter"+str(i),pack_filters[i]!=0)
 var first=clampi(pack_pos-3,0,maxi(0,pack_rows.size()-7))
 for i in range(first,mini(pack_rows.size(),first+7)):
  var row=pack_rows[i]
  var y=201+(i-first)*56
  var r=Rect2(43,y,518,52)
  pack_buttons.append([r,"row"+str(i)])
  box(r,JADE if i==pack_pos else Color("39344a"),Color("16303d") if i==pack_pos else INK)
  icons.item(self,row.title,56,y+21,16,GOLD if row.lock else IVORY,495)
  var source=s.party[int(row.owner)].name if row.owner>=0 else row.role
  txt(("Защита   ·   " if row.lock else "")+source+"   /   "+row.slot+"   ·   %d%%   "%row.get("durability",100)+row.magic,56,y+43,14,JADE,488)
 if not pack_rows:
  center("Нет вещей по этому выбору",300,340,19,GOLD,500)
 else:txt("↑ ↓   %d из %d      ·      Tab   Разделы"%[pack_pos+1,pack_rows.size()],50,622,16,JADE)
 if pack_trial:
  var row=pack_rows[pack_pos]
  txt("НАДЕТО",590,171,14,JADE)
  var condition=row.get("durability",100)
  txt("Прочность %d%%   ·   Починка в кузнице [Q]"%condition,849,171,14,Color("f28b73") if condition<=50 else JADE,392)
  txt(pack_trial.wear,590,197,17,IVORY,636)
  txt("ЛЕГЕНДА    "+row.legend if row.get("legend","") else "ВЫБРАНО     "+row.magic,590,229,14,GOLD,641)
  icons.item(self,row.title,590,255,17,IVORY,636)
  angle_image(orientation,Vector2(748,409),2.16)
  pack_button(Rect2(605,549,56,36),"←","left")
  center("Ракурс  %d / 8"%(orientation+1),744,573,16,IVORY,154)
  pack_button(Rect2(827,549,56,36),"→","right")
  for i in 8:
   var y=297+32*i
   var v=pack_trial.before[i]
   var w=pack_trial.after[i]
   txt(["Атака","Защита","Скорость","Макс. HP","Макс. MP","Крит. вещи","Блок вещей","Стойкость вещей"][i],908,y,15,IVORY,151)
   txt("%d → %d"%[v,w],1060,y,16,IVORY,105)
   txt("%+d"%(w-v),1173,y,16,JADE if w>v else (RED if w<v else Color("988a98")))
  center(pack_trial.why if pack_trial.why else "Примерка   ·   "+s.party[pack_hero].name,1063,569,16,GOLD,345)
  if not s.dead:
   if not pack_trial.why and not s.visit:pack_button(Rect2(582,604,185,42),"Enter  "+("Передать" if row.owner>=0 else "Надеть"),"equip")
   if row.owner!=-2 or s.town:pack_button(Rect2(775,604,155,42),"Z  Снять защиту" if row.lock else "Z  Защитить","lock",row.lock)
   if row.owner==-1 and not row.lock and not s.visit:
    pack_button(Rect2(326,604,231,42),"Q   Подтвердить" if pack_confirm==-row.id else "Q   Разобрать за 1 пепел","salvage",pack_confirm==-row.id)
   if row.owner<0 and s.town and not s.visit:
    pack_button(Rect2(938,604,136,42),"X  На склад" if row.owner==-1 else "X  В рюкзак","move")
    if not row.lock:pack_button(Rect2(1082,604,153,42),"S  Точно?" if pack_confirm==row.id else "S  Продать %d"%row.value,"sell",pack_confirm==row.id)
 center(pack_msg if pack_msg else ("Для обмена и продажи выйдите из здания" if s.visit else "Защита исключает автозамену и продажу. При обмене надетые вещи меняются местами."),640,678,16,GOLD,1180)

func draw_outing():
 var o=pack_data.last
 if not o:
  center("Здесь появятся итоги первой вылазки",640,360,24,GOLD,1160)
  return
 txt(("Поражение" if o.Lost else "Возвращение")+"   /   Этаж %d"%o.Floor+("   ·   с загрузки" if o.Partial else ""),52,143,26,GOLD)
 txt("Золото до городских покупок и продажи трофеев",52,182,17,IVORY)
 for i in 4:
  var x=52+i*298
  box(Rect2(x,210,280,86))
  txt(["Доход","Расходы","Чистая прибыль","Опыт отряда"][i],x+16,240,16,IVORY)
  txt(["+%d"%o.Income,"−%d"%o.Cost,"%+d"%o.Net,"+%d"%o.XP][i],x+16,278,25,JADE if i!=1 else GOLD)
 txt("Пепел  +%d      Сердца  +%d      Разобрано  %d      Потеряно пепла  %d"%[o.Ash,o.Hearts,o.Salvaged,o.LostAsh],52,322,16,JADE,1100)
 txt("Состояние при возвращении",52,357,20,GOLD)
 for i in o.Health.size():txt(o.Health[i],52,396+i*39,17,IVORY,470)
 if o.get("March",0)+o.get("Battle",0)+o.get("Rest",0)>0:
  txt("Ходы    ·    путь %d    бой %d    отдых %d"%[o.March,o.Battle,o.Rest],637,143,17,JADE,590)
  txt("После похода    ·    храм %d    ночлег %d зол."%[o.Church,o.Lodging],637,182,17,IVORY,590)
  txt("Навыки %d  ·  Затраты %d MP  ·  Погибло %d"%[o.Skills,o.SkillMP,o.Deaths],52,584,16,GOLD,475)
  txt("Зелья    HP %d    MP %d    Стресс %d    Из резерва %d"%[o.Healing,o.Mana,o.Calming,o.Shared],52,611,15,IVORY,480)
 txt("Потрачено провизии   ·   %d"%o.Used,52,638,16,JADE)
 txt("Находки   ·   %d     ↑ ↓"%pack_rows.size(),555,352,20,GOLD)
 for i in range(pack_pos,mini(pack_rows.size(),pack_pos+9)):txt(pack_rows[i],555,396+31*(i-pack_pos),16,IVORY,660)
 center("Tab   Разделы       ·       Esc   Вернуться в игру",640,679,16,JADE,1000)

var pilot_open=false
var pilot_data={}
var pilot_index=0
var pilot_scroll=0
var field_notes=true
var pilot_hits=[]
const PROFILES=["Осторожный","Обычный","Рискованный"]

func pilot_request(cmd):
 pilot_data=bridge("pilot "+cmd)
 if pilot_data.is_empty():
  pilot_open=false
  return
 if cmd!="show":
  s.crossing=pilot_data.crossing
  s.voice=pilot_data.voice
  save_progress()
 queue_redraw()

func pilot_entries():
 var entries=pilot_data.notes if field_notes else pilot_data.history
 return entries if entries else []

func pilot_press(op):
 match op:
  "close":
   pilot_open=false
   pilot_hits.clear()
  "field","town":
   field_notes=op=="field"
   pilot_scroll=0
  "instinct":
   pilot_request("instinct "+("0" if pilot_data.instinct else "1"))
  "older","newer":
   var count=pilot_entries().size()
   pilot_scroll=clampi(pilot_scroll+(1 if op=="older" else -1),0,maxi(count-6,0))
  "up","down":pilot_index=posmod(pilot_index+(1 if op=="down" else -1),12)
  _:
   if op.begins_with("adjust"):pilot_index=int(op.split(" ")[1])
   pilot_request(op)
 queue_redraw()

func pilot_input(e):
 var key=e.keycode if e is InputEventKey and e.pressed else KEY_NONE
 var click=e is InputEventMouseButton and e.pressed
 if not pilot_open:
  if pack_open or menu or start or seed_entry or journal or book>=0 or preview>=0 or inspected>=0 or s.is_empty() or s.dead or not district:return false
  var service_click=click and s.town and s.visit and not s.manual and Rect2(902,489,359,43).has_point(e.position)
  if (key!=KEY_T or e.echo) and not (service_click and e.button_index==1):return false
  pilot_open=true
  field_notes=not s.town
  pilot_scroll=0
  pilot_request("show")
  return true
 if click:
  if e.button_index in [4,5]:
   if e.position.x>654:pilot_press("older" if e.button_index==5 else "newer")
   else:pilot_press("down" if e.button_index==5 else "up")
  elif e.button_index==1:
   for hit in pilot_hits:
    if hit[0].has_point(e.position):pilot_press(hit[1]);break
 if key==KEY_NONE:return true
 if e.echo and not key in [KEY_UP,KEY_DOWN,KEY_PAGEUP,KEY_PAGEDOWN] and not (pilot_index in [9,10] and key in [KEY_LEFT,KEY_RIGHT]):return true
 match key:
  KEY_T,KEY_ESCAPE:pilot_press("close")
  KEY_TAB:pilot_press("town" if field_notes else "field")
  KEY_I:pilot_press("instinct")
  KEY_1,KEY_2,KEY_3:pilot_press("profile "+str(key-KEY_1))
  KEY_UP,KEY_DOWN:pilot_press("up" if key==KEY_UP else "down")
  KEY_LEFT,KEY_RIGHT:pilot_press("adjust %d %d"%[pilot_index,1 if key==KEY_RIGHT else -1])
  KEY_PAGEUP,KEY_PAGEDOWN:pilot_press("newer" if key==KEY_PAGEUP else "older")
 return true

func pilot_button(rect,label,op,on=false):
 pilot_hits.append([rect,op])
 box(rect,JADE if on else Color("665341"),Color("17323e") if on else Color("19182b"))
 center(label,rect.get_center().x,rect.get_center().y+5,15,JADE if on else IVORY,rect.size.x-4)

func draw_pilot():
 pilot_hits.clear()
 draw_rect(Rect2(0,0,1280,720),Color("050512d9"))
 box(Rect2(20,16,1240,688),GOLD)
 txt("Тактика отряда",44,62,27,GOLD)
 var mode=int(pilot_data.profile)
 pilot_button(Rect2(355,32,277,38),"I   "+("Живой отряд" if pilot_data.instinct else "Классический автопилот"),"instinct",pilot_data.instinct)
 pilot_button(Rect2(1086,32,151,38),"Esc   Закрыть","close")
 for i in 3:pilot_button(Rect2(44+199*i,84,190,37),str(i+1)+"   "+PROFILES[i],"profile "+str(i),mode==i)
 for i in 12:
  var y=136+37*i+(12 if i>=9 else 0)
  var row=pilot_data.rows[i]
  var focus=i==pilot_index
  if i==9:draw_line(Vector2(44,y-9),Vector2(633,y-9),Color("81644c"))
  if focus:box(Rect2(43,y,592,33),JADE,Color("193038"))
  txt(row.label,53,y+22,16,GOLD if i>=9 else IVORY,380)
  pilot_button(Rect2(438,y+1,36,31),"−","adjust %d -1"%i,focus)
  center(row.value,535,y+22,15,JADE if focus else IVORY,116)
  pilot_button(Rect2(595,y+1,36,31),"+","adjust %d 1"%i,focus)
 draw_multiline_string(font,Vector2(48,620),pilot_data.rows[pilot_index].hint,HORIZONTAL_ALIGNMENT_LEFT,579,16,3,JADE)
 txt("↑ ↓   Строка      ← →   Изменить      ·      Игра на паузе",48,681,15,IVORY,580)
 draw_line(Vector2(653,40),Vector2(653,682),Color("645038"))
 pilot_button(Rect2(678,32,191,38),"Вылазка","field",field_notes)
 pilot_button(Rect2(879,32,191,38),"Город","town",not field_notes)
 if field_notes:
  var stance=PROFILES[mode] if mode>=0 else "Своя тактика"
  txt(stance+"   ·   "+("Решения отряда" if pilot_data.instinct else "Записи приостановлены"),678,108,16,JADE,390)
 else:
  txt("Казна  %d    ·    Резерв  %d    ·    Покупок  %d"%[s.gold,int(pilot_data.rows[9].value),pilot_data.spent],678,108,16,JADE,390)
 txt("Tab   Раздел",1070,108,15,IVORY,160,HORIZONTAL_ALIGNMENT_RIGHT)
 var entries=pilot_entries()
 if not entries:
  center("Здесь появятся решения отряда" if field_notes else "Здесь появятся решения в городе",956,348,18,IVORY,552)
  if field_notes:
   center("В бою герои могут отвести раненого, передать зелье",956,392,16,JADE,552)
   center("или вместе сорвать удар владыки.",956,417,16,JADE,552)
   center("I   Сменить поведение автопилота",956,482,16,GOLD,552)
 for j in mini(6,entries.size()-pilot_scroll):
  var row=entries[entries.size()-1-pilot_scroll-j]
  var y=132+84*j
  draw_line(Vector2(677,y),Vector2(1237,y),Color("40384b"))
  if field_notes:
   var moment="Раунд %d"%row.Round if row.Round>0 else "Шаг %d"%row.Step
   txt(row.Name+"   /   "+row.Kind,680,y+23,16,GOLD,337)
   txt("Этаж %d   ·   "%row.Floor+moment,1019,y+23,14,IVORY,212,HORIZONTAL_ALIGNMENT_RIGHT)
   txt("«"+row.Line+"»",680,y+47,17,IVORY,550)
   txt(row.Why,680,y+70,15,JADE,550)
   continue
  var title=LABELS[int(row.Phase)] if row.Phase<9 else "Странствующий торговец"
  txt(title,680,y+22,15,GOLD,300)
  txt("%+d   ·   Остаток %d"%[row.Delta,row.Balance],971,y+22,15,IVORY,260,HORIZONTAL_ALIGNMENT_RIGHT)
  txt(row.Title,680,y+46,16,IVORY,550)
  txt(row.Reason,680,y+69,15,GOLD if row.Skipped else JADE,550)
 pilot_button(Rect2(678,651,185,34),"PgUp   Новее","newer")
 center("%d / %d"%[mini(entries.size(),pilot_scroll+6),entries.size()],952,674,15,IVORY,163)
 pilot_button(Rect2(1045,651,185,34),"PgDn   Старее","older")

func preview_company(reverse):
 var hats="--headwear-preview" in OS.get_cmdline_user_args()
 step("edit begin")
 for i in 5:
  var race=["human","elf","dwarf","human","elf"][i]
  var job=["rogue","warrior","warrior","cleric","ranger"][i]
  if hats:
   race=["demonkin","dragonkin","olongr","demonkin","olongr"][i]
   job=["ranger","tank","ranger","mage","warrior"][i]
  var sex=(i+int(reverse))%2
  for n in 7:
   if s.party[i].race==race:break
   step("edit %d race"%i)
  for n in 10:
   if s.party[i]["class"]==job:break
   step("edit %d class"%i)
  if s.party[i].sex!=sex:step("edit %d gender"%i)
  looks[i]=Design.sample(Design.RACES.find(race),sex)
  if hats:looks[i][14]=2
 step("edit accept")
 update_portraits()
