extends SceneTree
var game
func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.test=true
 game.set_process(false)
 call_deferred("run")

func run():
 assert(game.persistent)
 if not game.landing:
  game.menu_action(5)
  game.seed_text="71"
  game.demo_key(KEY_ENTER)
  assert(game.s.seed==71 and not game.menu)
  game.looks[0]=[5,3,7]
  game.looks[1]=[4,6,2,3,1,2]
  game.step("edit 0 race")
  game.command("go")
  game.district.hour=23.75
  game.speed=3
  for i in 300:
   game.step("tick")
   if game.s.combat:break
  assert(game.s.combat and game.saved.combat and game.writing_error=="")
  game.demo_key(KEY_ESCAPE)
  assert(game.menu)
  game.muted=true
  print("Campaign write PASS")
  game.menu_action(2)
 else:
  assert(game.saved.seed==71 and game.saved.combat and game.muted)
  game.menu_action(1)
  game.seed_text="123"
  game.demo_key(KEY_ENTER)
  assert(game.confirm_new and game.saved.seed==71)
  game.demo_key(KEY_ESCAPE)
  game.menu_action(0)
  assert(not game.menu and not game.start and game.s.combat)
  assert(game.s.seed==71 and game.looks[0]==[5,3,7] and game.speed==3)
  assert(game.looks[1]==[4,6,2,3,1,2])
  assert(is_equal_approx(game.district.hour,23.75))
  for i in 20:game.step("tick")
  assert(game.writing_error=="")
  print("Campaign resume PASS")
  quit()
