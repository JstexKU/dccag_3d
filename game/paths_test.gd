extends SceneTree
var game
func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.set_process(false)
 call_deferred("run")

func press(key):
 game.demo_key(key)
 game.queue_redraw()

func run():
 game.test=true
 game.menu=false
 game.step("new42")
 game.command("go")
 var ui=game.paths_ui
 press(KEY_F4)
 assert(ui.opened)
 var clock=game.t
 game._process(.5)
 assert(game.t==clock)
 for i in 5:
  press(KEY_1+i)
  press(KEY_RIGHT)
  press(KEY_ENTER)
  assert(ui.armed)
  press(KEY_ESCAPE)
  assert(not ui.armed and ui.opened)
  press(KEY_ENTER)
  press(KEY_ENTER)
  assert(game.s.party[i].planned==2)
  await process_frame
 press(KEY_BACKSPACE)
 assert(game.s.party[4].planned==0)
 press(KEY_F4)
 assert(not ui.opened)
 var active=false
 var locked=false
 # Fast-forward only the simulation while keeping the five original plans.
 for i in 2500:
  var next=game.bridge("tick")
  if next.combat and not locked:
   game.s=next
   press(KEY_F4)
   press(KEY_ENTER)
   assert(ui.opened and not ui.armed)
   press(KEY_ESCAPE)
   locked=true
  if not next.combat and next.party.any(func(h):return h.path>0):
   game.s=next
   game.action={}
   game.district.update_world(0.)
   for j in 5:
    if not next.party[j].path:continue
    var a=game.district.actors[j]
    assert(a.specialty==2)
    if a.plateL.visible:assert(a.plateL.get_active_material(0).get_meta("branch",0)==2)
   active=true
   break
 assert(active and locked)
 press(KEY_F4)
 await process_frame
 press(KEY_F4)
 print("Paths PASS · five plans, cancellation, combat lock, automatic choice, armour")
 quit()
