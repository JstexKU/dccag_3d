extends SceneTree
const Design=preload("res://anatomy/design.gd")
const Portrait=preload("res://anatomy/portrait.gd")
var game

func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.test=true
 game.set_process(false)
 call_deferred("run")

func click(rect):
 var e=InputEventMouseButton.new()
 e.button_index=1
 e.pressed=true
 e.position=rect.get_center()
 game._input(e)

func run():
 var original=game.looks.duplicate(true)
 var party=game.s.party.duplicate(true)
 click(game.QUICK_PARTY)
 assert(not game.menu and game.s.party!=party)
 game.demo_key(KEY_ESCAPE)
 game.demo_key(KEY_1)
 assert(game.edit_mode)
 var s=game.district
 var a=s.actors[game.slot]
 game.looks[game.slot]=[1,2,3]
 for code in [KEY_J,KEY_N,KEY_F]:
  game.demo_key(code)
 assert(game.looks[game.slot]==[1,2,3,1,1,1])
 for i in 3:click(game.trait_rect(i))
 assert(game.looks[game.slot]==[1,2,3,2,2,2])
 game.demo_key(KEY_TAB)
 assert(game.details_page)
 click(game.detail_rect(0))
 game.demo_key(KEY_DOWN)
 game.demo_key(KEY_SPACE)
 s.update_world(0.)
 game.update_portraits()
 var portrait=game.faces[game.slot].view.get_child(1)
 assert(a.anatomy and portrait.mesh==a.Head.mesh)
 assert(a.design.v.slice(0,8)==[1,2,3,2,2,2,1,1])
 for key in [KEY_Z,KEY_X,KEY_C,KEY_2,KEY_K,KEY_ESCAPE]:game.demo_key(key)
 assert(not game.edit_mode and game.looks==original and game.s.party==party)
 click(game.hud.RANDOM_PARTY)
 var rolled=game.s.party.duplicate(true)
 var colors=game.looks.duplicate(true)
 assert(rolled!=party and not game.edit_backup.is_empty())
 var jobs=[]
 for h in rolled:
  assert(not jobs.has(h["class"]))
  jobs.append(h["class"])
 game.demo_key(KEY_R)
 assert(rolled!=game.s.party)
 click(game.hud.CANCEL_PARTY)
 assert(game.s.party==party and game.looks==original)
 game.demo_key(KEY_R)
 assert(game.s.party==rolled and game.looks==colors)
 game.demo_key(KEY_ENTER)
 assert(game.start and game.edit_backup.is_empty() and game.s.party==rolled)
 s.update_world(0.)
 for i in 5:assert(s.actors[i].anatomy and s.actors[i].design.v==colors[i])
 var count=0
 for race in Design.RACES:
  for sex in 2:
   for key in [3,4,5]:
    var seen=[]
    for value in 4:
     var picks=[1,2,3,0,0,0]
     picks[key]=value
     var face=Portrait.new(Design.new(race,sex,picks))
     var parts=[]
     for mesh in [face.head(),face.crown(false)]:
      if mesh:parts.append(mesh.surface_get_arrays(0))
     var id=hash(parts)
     assert(not seen.has(id),str([race,sex,key,value]))
     seen.append(id)
     count+=1
 print("Identity PASS ",count," options, portraits, draft undo, party rolls")
 quit()
