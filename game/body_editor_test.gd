extends "res://halls_review.gd"

func run():
 if DisplayServer.get_name()!="headless" or not game.campaign_path.begins_with("/tmp/") or not "--profile-test" in OS.get_cmdline_user_args():
  printerr("Use --headless and -- --profile-test with DCCAG_TEST_PATH in a fresh temporary directory.")
  quit(2)
  return
 game.menu=false
 game.step("new42")
 game.open_editor(0)
 game.demo_key(KEY_TAB)
 game.demo_key(KEY_G)
 assert(game.detail_offset==16)
 game.demo_key(KEY_SPACE)
 assert(game.looks[0][16]==1)
 game.change_detail(3,1)
 var gear=game.s.party[0].gear.duplicate()
 var a=game.district.actors[0]
 for n in 2:
  game.demo_key(KEY_U)
  game.district.update_world(.016)
  assert(game.preview_linen==(n==0) and a.bib.visible==(n==1))
  assert(game.s.party[0].gear==gear)
 game.demo_key(KEY_G)
 game.change_detail(2,1)
 assert(game.looks[0][28]==1)
 game.demo_key(KEY_ENTER)
 game.persistent=true
 for length in [29,16,6]:
  game.looks[0]=game.looks[0].slice(0,length)
  var keep=game.looks.duplicate(true)
  assert(game.active_run and game.save_progress())
  var saved=game.bridge("resume")
  assert(saved.has("view"))
  game.apply_saved_looks(saved.view)
  assert(keep==game.looks)
  game.district.update_world(.016)
  assert(a.design.v==game.Design.values(game.s.party[0].race,keep[0]))
 print("BODY EDITOR PASS 29, 16, 6")
 quit()
