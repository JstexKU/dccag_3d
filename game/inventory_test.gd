extends SceneTree
var game
func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.test=true
 game.set_process(false)
 call_deferred("run")

func run():
 game.menu=false
 game.start=true
 game.step("new2")
 game.command("city")
 game.step("walk0")
 for i in 100:
  if game.s.visit:break
  game.step("tick")
 assert(game.s.visit)
 game.step("tab")
 game.step("enter")
 game.step("back")
 assert(not game.s.visit)
 game.demo_key(KEY_U)
 assert(game.pack_open and game.pack_data.used==1)
 var time=game.t
 game._process(.5)
 assert(game.t==time)
 var bought=game.pack_rows[0].id
 var signature=game.district.actors[0].signature
 for i in 8:
  assert(game.orientation==i)
  await process_frame
  game.demo_key(KEY_RIGHT)
 assert(signature==game.district.actors[0].signature)
 game.demo_key(KEY_Z)
 assert(game.pack_rows[0].lock)
 game.demo_key(KEY_X)
 assert(game.s.warehouse==1 and game.pack_data.used==0)
 game.demo_key(KEY_TAB)
 assert(game.pack_rows.size()==20)
 game.demo_key(KEY_TAB)
 game.demo_key(KEY_X)
 game.demo_key(KEY_TAB)
 game.demo_key(KEY_TAB)
 assert(game.pack_rows[0].lock)
 game.demo_key(KEY_ENTER)
 assert(game.pack_data.rows.any(func(item):return item.id==bought and item.owner==0))
 var price=game.pack_rows[0].value
 var gold=game.s.gold
 game.demo_key(KEY_S)
 assert(game.s.gold==gold)
 game.demo_key(KEY_S)
 assert(game.s.gold==gold+price and game.pack_data.used==0)
 game.demo_key(KEY_ESCAPE)
 assert(not game.pack_open)
 game.start=true
 game.step("new42")
 game.command("go")
 for i in 1500:
  game.step("tick")
  if game.s.reports:break
 assert(game.s.reports)
 game.demo_key(KEY_O)
 assert(game.pack_open and game.pack_page==3)
 var report=game.pack_data.last
 assert(report.Income-report.Cost==report.Net and report.Health.size()==5)
 await process_frame
 await process_frame
 game.demo_key(KEY_ESCAPE)
 print("Inventory PASS · 8 angles, protection, warehouse, swap, sale, report ",report)
 quit()
