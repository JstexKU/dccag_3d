extends SceneTree
var game

func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.test=true
 game.set_process(false)
 call_deferred("run")

func begin():
 game.start=true
 game.menu=true
 game.landing=false
 game.step("new42")
 game.demo_key(KEY_F2)
 assert(not game.start and not game.menu and not game.s.town)
 for i in 200:
  game.step("tick")
  if game.at_bell():break
 assert(game.s.vigil.stage=="bell" and not game.vigil.held)

func click(p):
 var e=InputEventMouseButton.new()
 e.pressed=true
 e.button_index=MOUSE_BUTTON_LEFT
 e.position=p
 game._input(e)

func test_hunt():
 game.start=true
 game.landing=false
 game.menu=true
 game.step("new42")
 game.demo_key(KEY_F2)
 game._process(.01)
 assert(game.hunt.available(game))
 click(game.hunt.BUTTON.get_center())
 var steps=game.s.steps
 game._process(6.)
 assert(game.hunt.showing(game) and game.s.steps==steps)
 game.demo_key(KEY_ESCAPE)
 assert(not game.hunt.reading)
 game.demo_key(KEY_3)
 game.demo_key(KEY_ENTER)
 assert(game.hunt.stage(game)=="trail")
 for i in 310:
  game.t+=1.25
  game.step("tick")
  if game.hunt.stage(game)=="prison":break
 assert(game.hunt.stage(game)=="prison")
 click(game.hunt.rect(game,1).get_center())
 game.t+=1.4
 game.step("tick")
 game._process(.01)
 assert(game.district.crowns.floating.visible and game.s.enemies[0].hunter==2)
 for i in 150:
  game.t+=1.25
  game.step("tick")
  if game.hunt.stage(game)=="reward":break
 assert(game.hunt.stage(game)=="reward" and game.hunt.showing(game))
 game.demo_key(KEY_RIGHT)
 game._process(.03)
 var i=game.hunt.wearer
 assert(i==1 and game.district.actors[i].headgear.begins_with("mill_regalia_"))
 assert(not game.s.party[i].wardrobe[1].get("crown",0))
 game.demo_key(KEY_ENTER)
 game._process(.03)
 var hat=game.s.party[i].wardrobe[1]
 assert(not game.s.hunt and hat.crown==2 and hat.bound)
 assert(game.bridge("bag list").rows.any(func(row):return row.legend and row.lock))
 await process_frame
 print("Hunt PASS")

func test_pilot():
 begin()
 game.step("bell black")
 for i in 30:
  game.t+=1.3
  game.step("tick")
  if game.s.danger.get("safe",false):break
 assert(game.s.danger.safe and game.s.voice.kind=="Отвод")
 assert(game.action.a.style=="guard")
 var n=game.s.sequence
 game.demo_key(KEY_T)
 assert(game.pilot_open and game.pilot_data.instinct and game.field_notes)
 var log_size=game.pilot_entries().size()
 assert(log_size>0 and game.pilot_entries().back().Kind=="Отвод")
 game._process(9.)
 assert(game.s.sequence==n)
 game.demo_key(KEY_TAB)
 assert(not game.field_notes)
 await process_frame
 click(Vector2(753,50))
 assert(game.field_notes)
 game.demo_key(KEY_I)
 assert(not game.pilot_data.instinct and not game.s.voice)
 click(Vector2(430,55))
 assert(game.pilot_data.instinct and game.pilot_entries().size()==log_size)
 game.demo_key(KEY_ESCAPE)
 game.demo_key(KEY_M)
 assert(game.s.manual and not game.s.voice)
 game.demo_key(KEY_M)
 assert(game.s.sequence==n)
 print("Squad PASS · rescue, journal, classic mode and handover")

func run():
 assert(not game.persistent)
 test_signs()
 await test_chronicle()
 await test_city()
 await test_hud()
 await test_lords()
 await test_gates()
 await test_hunt()
 await test_pilot()
 begin()
 game.demo_key(KEY_M)
 game._process(18.)
 assert(game.at_bell() and game.s.manual and game.vigil.held)
 for i in 5:assert(game.faces[i].key==game.district.actors[i].signature)
 game.demo_key(KEY_M)
 assert(not game.s.manual and not game.vigil.held)
 game.demo_key(KEY_P)
 game._process(18.)
 assert(game.at_bell() and game.vigil.held and game.district.scene_id=="chapel")
 game.demo_key(KEY_P)
 game._process(18.)
 assert(not game.at_bell() and game.s.vigil.ash==2)
 begin()
 game.demo_key(KEY_DOWN)
 assert(game.vigil.held)
 game.demo_key(KEY_ENTER)
 assert(game.s.vigil.stage=="hunt" and game.s.combat)
 for i in 40:
  game.step("tick")
  if game.s.journey.warning!="":break
 assert(game.s.journey.warning!="")
 game.demo_key(KEY_M)
 for i in 10:
  if game.s.waiting:break
  game.step("tick")
 assert(game.s.manual and game.s.waiting)
 var actor=game.s.party.find_custom(func(h):return h.active)
 assert(actor>=0 and actor!=game.s.journey.marked)
 var key=game.s.sequence
 click(game.foe_pos(0)-Vector2(0,49))
 assert(game.s.enemies[0].target and game.s.sequence==key)
 game.t+=1.3
 game._process(0.)
 await process_frame
 click(game.command_area(3,4).get_center())
 assert(game.s.journey.marked==actor and game.s.sequence>key)
 game.demo_key(KEY_M)
 for i in 90:
  game.step("tick")
  if game.at_bell():break
 assert(game.s.vigil.stage=="spoils")
 click(game.vigil.option_rect(1).get_center())
 assert(game.s.vigil.remaining==2)
 for i in 500:
  game.step("tick")
  if game.s.vigil.stage=="":break
 assert(game.s.vigil.ash==12 and game.s.vigil.hearts==2)
 begin()
 game.demo_key(KEY_3)
 assert(game.s.town and game.s.manual and game.s.reports and game.s.vigil.ash==2)
 game.demo_key(KEY_4)
 for i in 200:
  if game.s.visit:break
  game.step("tick")
 assert(game.s.visit and game.s.phase==3)
 game._process(.01)
 game.demo_key(KEY_Q)
 for i in 50:
  game._process(.04)
  if game.trading:break
 assert(game.trading and game.orders_open)
 game.demo_key(KEY_ENTER)
 assert(game.s.vigil.candle and game.s.vigil.ash==0)
 begin()
 game.demo_key(KEY_2)
 for i in 100:
  game.step("tick")
  if game.at_bell():break
 game.demo_key(KEY_3)
 assert(game.can_brand())
 click(game.FORGE_OFFER.get_center())
 for i in 200:
  if game.s.visit:break
  game.step("tick")
 assert(game.s.visit and game.s.phase==5)
 game._process(.01)
 click(game.TRADE_OFFER.get_center())
 for i in 50:
  game._process(.04)
  if game.trading:break
 assert(game.trading and game.orders_open)
 var owner=game.s.party.find_custom(func(h):return h.hp>0 and h.gear[0]>=0)
 assert(owner>=0 and game.s.orders[0].name.contains(game.s.party[owner].name))
 var before=game.s.party[owner].gear[0]
 game.demo_key(KEY_ENTER)
 assert(game.s.party[owner].gear[0]==before+1 and game.s.vigil.ash==3 and game.s.vigil.hearts==0)
 print("Vigil PASS · shortcut, timer, click, guard, oath, evacuation, candle, forge")
 quit()

func test_signs():
 assert(game.signs.data.regions.size()==11 and game.signs.data.races.size()==7)
 game.start=true
 game.landing=false
 game.menu=true
 game.menu_action(5)
 game.seed_text="42"
 game.demo_key(KEY_ENTER)
 assert(game.start and not game.menu and game.s.seed==42)
 game.demo_key(KEY_F2)
 assert(not game.start and not game.s.town)
 game.demo_key(KEY_2)
 for i in 100:
  game.step("tick")
  if game.at_site():break
 assert(game.s.site.kind=="cache")
 game._process(.01)
 var remaining=game.vigil.remaining
 game.demo_key(KEY_F3)
 game._process(20.)
 assert(game.signs.opened and game.vigil.remaining==remaining)
 game.demo_key(KEY_UP)
 assert(game.signs.index==10)
 game.demo_key(KEY_RIGHT)
 assert(game.signs.page==1)
 game.demo_key(KEY_ESCAPE)
 assert(not game.signs.opened)
 click(game.vigil.option_rect(1).get_center())
 assert(game.s.vigil.ash==2)
 for i in 100:
  game.step("tick")
  if game.at_site():break
 assert(game.s.site.kind=="altar")
 var original=game.s.site.slot
 game.demo_key(KEY_RIGHT)
 assert(game.vigil.held and game.s.site.slot!=original)
 click(Vector2(66,641))
 assert(game.s.site.slot==0 and game.s.site.name==game.s.party[0].name)
 game._process(22.)
 assert(game.at_site())
 game.demo_key(KEY_3)
 assert(game.s.shroud==3 and game.s.vigil.ash==0 and not game.at_site())
 game.step("new42")
 game.step("go")
 for i in 155:
  game.step("tick")
  if game.s.site.get("kind")=="trap":break
 assert(game.s.site.kind=="trap" and game.s.site.chance==60)
 game.demo_key(KEY_3)
 assert(game.at_site() and game.vigil.held and game.s.result!="")
 game.demo_key(KEY_1)
 assert(not game.at_site() and game.s.vigil.ash==0)
 print("Signs PASS · guide, pause, cache, altar, trap")

func test_city():
 begin()
 game.demo_key(KEY_3)
 game._process(.01)
 var ui=game.city_ui
 click(ui.button(game).get_center())
 assert(ui.opened and ui.tab==0 and game.district.scene_id=="exhibit")
 assert(ui.board.stock[0].Ore==2 and ui.board.stock[0].Relics==1)
 var previous=game.s.party[1]
 var old_colors=game.looks[1].duplicate()
 var before=game.s.gold
 var hour=game.district.hour
 game._process(50.)
 assert(game.district.hour==hour and game.s.gold==before)
 game.demo_key(KEY_ENTER)
 for i in 200:
  if ui.opened:break
  game.step("tick")
 assert(ui.opened and ui.here(game))
 game.demo_key(KEY_ESCAPE)
 game._process(.01)
 assert(ui.guests.size()==2)
 var candidate=ui.guests[1]
 click(ui.seat(game,1).get_center())
 for i in 43:game._process(.04)
 await process_frame
 assert(ui.opened and ui.pick==1 and ui.displayed.name==candidate.name)
 var price=ui.board.rows[1].Cost
 game.demo_key(KEY_N)
 game.demo_key(KEY_N)
 assert(ui.board.rows[1].Cost==price-8)
 game.demo_key(KEY_ENTER)
 assert(ui.confirm and game.s.gold==before)
 game.demo_key(KEY_ESCAPE)
 assert(ui.opened and not ui.confirm)
 for i in 2:click(ui.GO.get_center())
 assert(game.s.gold==before-price+8 and game.s.party[1].name==candidate.name)
 assert(game.s.party[1].persona!="")
 game.demo_key(KEY_UP)
 assert(ui.displayed.roster==previous.roster)
 for i in 2:game.demo_key(KEY_ENTER)
 assert(game.s.party[1].roster==previous.roster and game.looks[1]==old_colors)
 game.demo_key(KEY_TAB)
 for i in 2:game.demo_key(KEY_ENTER)
 assert(game.s.city.bounty.Land==1)
 game.demo_key(KEY_TAB)
 game.demo_key(KEY_1)
 game.demo_key(KEY_ENTER)
 for i in 200:
  if ui.opened:break
  game.step("tick")
 assert(ui.opened and ui.here(game) and game.s.phase==5)
 var preview=ui.displayed.items[0]
 for i in 2:game.demo_key(KEY_ENTER)
 assert(game.s.party[0].items[0]==preview and ui.board.stock[0].Ore==0)
 for n in range(3,7):
  game.demo_key(KEY_TAB)
  game._process(.01)
  assert(ui.tab==n and ui.board.rows.size()>0)
 game.demo_key(KEY_ENTER)
 for i in 200:
  if ui.opened:break
  game.step("tick")
 assert(ui.here(game) and game.s.phase==8)
 for i in 2:game.demo_key(KEY_ENTER)
 assert(game.s.city.omen==2 and game.s.shroud==3)
 game.demo_key(KEY_F1)
 assert(not ui.opened and game.district.scene_id=="hall8")
 print("City PASS · table, route, dusk, recruit, reserve, contract, forge and gate")

func test_hud():
 begin()
 game.demo_key(KEY_2)
 for i in 50:
  game.step("tick")
  if game.s.danger.has("main"):break
 game.demo_key(KEY_M)
 for i in 20:
  if game.s.waiting:break
  game.step("tick")
 var before=game.s.sequence
 var target=int(game.s.danger.main)
 var shape=int(game.s.danger.flanks)
 assert(game.s.waiting and game.s.danger.canMove and shape>0)
 game.t+=1.3
 game._process(.01)
 var fx=game.district.ritual
 assert(fx.visible and fx.plates[target].visible)
 assert(fx.plates.filter(func(p):return p.visible).size()==2)
 click(game.hud.HELP.get_center())
 var now=game.t
 game._process(18.)
 assert(game.hud.opened and game.t==now)
 game.demo_key(KEY_A)
 assert(game.s.sequence==before and game.hud.opened)
 click(game.hud.row(3).get_center())
 assert(game.journal and not game.hud.opened)
 game.demo_key(KEY_ESCAPE)
 game.demo_key(KEY_H)
 game.demo_key(KEY_ESCAPE)
 assert(not game.hud.opened and not game.paused)
 click(game.hud.MOVE.get_center())
 assert(game.s.sequence>before and game.s.danger.safe)
 game.t+=.7
 game._process(0.)
 assert(game.hero_pos(target).distance_to(game.seat(target))>65)
 assert(game.s.danger.flanks==shape and not game.hud.can_order(game))
 game.demo_key(KEY_M)
 var found=false
 for i in 50:
  game.t+=1.6
  game.step("tick")
  if game.s.get("events",[]).any(func(ev):return ev.Kind=="evade"):
   found=true
   break
 assert(found)
 game.t+=1.3
 assert(game.hero_pos(target)==game.seat(target))
 begin()
 game.demo_key(KEY_3)
 game._process(.01)
 click(game.hud.GOALS.get_center())
 assert(game.hud.opened and not fx.visible)
 click(game.hud.row(1).get_center())
 assert(game.pack_open)
 game.demo_key(KEY_ESCAPE)
 game.demo_key(KEY_H)
 game.demo_key(KEY_F4)
 assert(game.paths_ui.opened and not game.hud.opened)
 game.demo_key(KEY_ESCAPE)
 print("HUD PASS · threat, ward, pause, journal, rescue, return, bag and paths")


func meet(seed):
 game.start=true
 game.landing=false
 game.menu=true
 game.step("new"+str(seed))
 game.demo_key(KEY_F2)
 for i in 200:
  game.step("tick")
  if game.at_tale():break
 assert(game.at_tale())
 game._process(.01)
 assert(game.district.scene_id=="observatory")

func test_chronicle():
 meet(42)
 var story=game.s.tale
 var scene=game.district.observatory
 assert(story.name=="Последний караул" and story.prize==0)
 assert(scene.exhibits[0].visible and game.vigil.selection==1)
 assert(game.district.actors.filter(func(a):return a.root.visible).size()==2)
 var partner=story.partner
 game.demo_key(KEY_RIGHT)
 assert(game.s.tale.partner!=partner and game.vigil.held)
 click(game.vigil.tale.PREV.get_center())
 assert(game.s.tale.partner==partner)
 var steps=game.s.steps
 game._process(26.)
 assert(game.at_tale() and game.s.steps==steps)
 click(game.vigil.tale.option(0).get_center())
 assert(not game.at_tale() and game.s.promise!="")
 for i in 180:
  game.step("tick")
  if game.at_bell():break
 assert(game.at_bell() and game.s.memory.contains("Венец") and game.s.promise=="")
 game.demo_key(KEY_3)
 game._process(.01)
 game.demo_key(KEY_H)
 click(game.hud.row(game.hud.entries(game).size()-1).get_center())
 var ui=game.hud.chronicle
 assert(ui.opened and ui.info.worn==1 and ui.info.items.size()==11)
 steps=game.s.steps
 game._process(12.)
 assert(game.s.steps==steps)
 click(ui.tab(1).get_center())
 assert(ui.page==1 and ui.info.bonds[ui.cursor].rank==-1)
 game.queue_redraw()
 await process_frame
 await process_frame
 game.demo_key(KEY_RIGHT)
 assert(ui.page==2 and ui.info.entries.size()==1)
 game.demo_key(KEY_ESCAPE)
 assert(game.hud.opened and not ui.opened)
 game.demo_key(KEY_H)
 game.demo_key(KEY_F11)
 assert(ui.opened and ui.page==0)
 game.demo_key(KEY_DOWN)
 game.demo_key(KEY_ENTER)
 assert(ui.info.worn==1)
 game.demo_key(KEY_F11)
 assert(not game.hud.opened and not ui.opened)
 meet(61)
 assert(game.s.tale.rare=="stars" and scene.exhibits[9].visible)
 game.demo_key(KEY_3)
 assert(not game.at_tale() and game.s.promise=="")
 meet(4)
 assert(game.s.tale.rare=="thread")
 game._process(18.)
 assert(not game.at_tale() and game.s.promise!="")
 print("Chronicle PASS · observatory, partner, timer, vow, collection, bonds, history and rare visitors")

func test_lords():
 begin()
 assert(game.signs.data.lords.size()==11)
 click(game.vigil.RISK.get_center())
 assert(game.vigil.black and game.vigil.held and game.vigil.selection==1)
 game.demo_key(KEY_P)
 assert(not game.vigil.black and not game.vigil.held)
 game.demo_key(KEY_LEFT)
 assert(game.vigil.black)
 game.demo_key(KEY_2)
 assert(game.s.enemies[0].lord==1 and game.s.enemies[0].black)
 for i in 12:
  game.step("tick")
  if game.s.danger.has("main"):break
 game.demo_key(KEY_M)
 for i in 10:
  if game.s.waiting:break
  game.step("tick")
 game.t+=1.3
 game.demo_key(KEY_E)
 assert(game.s.danger.safe)
 game.t+=1.3
 game.demo_key(KEY_M)
 var changed=false
 var fell=false
 for i in 150:
  game.t+=2.
  game.step("tick")
  if game.at_bell():break
  if game.action.get("ascended",false):
   changed=true
   assert(game.s.danger.need==3 and game.s.danger.rage)
   game.t+=game.action.duration*.69
   game._process(.01)
   assert(game.district.herald.visible)
   await process_frame
  if game.action.get("slain",false):
   fell=true
   game.t+=game.action.duration*.62
   game._process(.01)
   assert(game.district.beasts[0].burning)
   await process_frame
 assert(changed and fell and game.s.vigil.stage=="spoils" and game.s.vigil.etched)
 game.demo_key(KEY_3)
 game._process(.01)
 assert(game.s.town and not game.district.herald.visible and game.s.vigil.hearts==2)
 game.demo_key(KEY_F11)
 var ui=game.hud.chronicle
 click(ui.tab(3).get_center())
 assert(ui.page==3 and ui.info.seal==1 and ui.info.lords[0].black)
 for i in 11:
  game._process(.1)
  assert(ui.model.kind==ui.info.lords[i].form)
  if i==1:
   game.demo_key(KEY_ENTER)
   assert(ui.info.seal==1)
  game.demo_key(KEY_DOWN)
 game.demo_key(KEY_F11)
 assert(not ui.opened and ui.gallery.render_target_update_mode==SubViewport.UPDATE_DISABLED)
 print("Lords PASS · eleven models, black bell, rescue, ascension, fall, upgraded seal and gallery")

func test_gates():
 game.start=true
 game.landing=false
 game.menu=true
 game.step("new42")
 game.demo_key(KEY_F2)
 game.demo_key(KEY_M)
 game._process(.01)
 var atlas=game.atlas
 var start=atlas.position_of(game)
 click(atlas.MINI.get_center())
 var now=game.t
 game._process(30)
 assert(atlas.opened and game.t==now)
 var door=start+Vector2i.UP*3
 assert(atlas.cell(door)=="%" and atlas.cell(door+Vector2i.UP*2)==" ")
 click(atlas.point(door))
 assert(atlas.route.size()==2)
 var cell=atlas.point(door)
 atlas.zoom_at(cell,1)
 assert(atlas.point(door).distance_to(cell)<.01)
 game.demo_key(KEY_ENTER)
 assert(not atlas.opened and atlas.following and atlas.route.size()==1)
 atlas.walk(game)
 assert(game.s.near.kind=="wall" and not atlas.route and not atlas.following)
 game.demo_key(KEY_Q)
 assert(game.s.near.kind=="wall")
 click(atlas.choice(0).get_center())
 game._process(.1)
 assert(not game.s.near and game.district.sanctum.fragments.visible)
 game.demo_key(KEY_UP)
 game.demo_key(KEY_UP)
 game._process(.04)
 assert(game.s.near.kind=="votive")
 game.demo_key(KEY_Q)
 game._process(.04)
 assert(game.s.wards==1 and not game.s.near)
 game.demo_key(KEY_G)
 assert(atlas.opened and atlas.cell(door+Vector2i.UP*2)=="i")
 game.demo_key(KEY_G)
 game.preview=0
 game.show_arena=true
 for b in 11:
  game.preview=b
  game._process(.04)
  assert(game.district.kit.has("dominion"+str(b)))
 game.preview=-1
 game.show_arena=false
 game._process(.03)
 await process_frame
 print("Gates PASS · paused atlas, waypoint, breach, ward and eleven arenas")
