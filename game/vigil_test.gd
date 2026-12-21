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

func run():
 assert(not game.persistent)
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
 var before=game.s.party[0].gear[0]
 game.demo_key(KEY_ENTER)
 assert(game.s.party[0].gear[0]==before+1 and game.s.vigil.ash==3 and game.s.vigil.hearts==0)
 print("Vigil PASS · shortcut, timer, click, guard, oath, evacuation, candle, forge")
 quit()
