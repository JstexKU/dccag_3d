extends SceneTree
var game
func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.test=true
 game.set_process(false)
 call_deferred("run")

func click(pos):
 var e=InputEventMouseButton.new()
 e.pressed=true
 e.button_index=1
 e.position=pos
 game._input(e)

func run():
 game.test=true
 var ui=game.prefs_ui
 assert(game.persistent)
 if OS.has_environment("CHECK_RELOAD"):
  assert(ui.mapping[KEY_UP]==KEY_W and ui.mapping[KEY_LEFT]==KEY_A)
  assert(ui.values.slice(0,4)==[125,50,45,0])
  assert(not game.district.fine_pixels)
  print("Settings reload PASS")
  quit()
  return
 assert(game.muted and not game.sfx_on)
 click(ui.BUTTON.get_center())
 assert(ui.opened)
 var clock=game.t
 game._process(.5)
 assert(game.t==clock)
 for i in 5:game.demo_key(KEY_RIGHT)
 for i in 3:click(Vector2(744 if i==0 else (729 if i==1 else 591),ui.cell(i+1).get_center().y))
 click(ui.cell(4).get_center())
 assert(not game.muted and game.sfx_on and not game.district.fine_pixels)
 game.demo_key(KEY_TAB)
 game.demo_key(KEY_ENTER)
 game.demo_key(KEY_W)
 click(ui.cell(2).get_center())
 game.demo_key(KEY_A)
 assert(ui.mapping[KEY_A]==KEY_LEFT)
 assert(ui.describe("A   Удар    ·   B   Музыка")=="←   Удар    ·   B   Музыка")
 game.demo_key(KEY_ESCAPE)
 assert(not ui.opened)
 var e=InputEventKey.new()
 e.keycode=KEY_W
 assert(ui.translate(e).keycode==KEY_UP)
 e.keycode=KEY_UP
 assert(ui.translate(e).keycode==KEY_NONE)
 e.keycode=KEY_A
 assert(ui.translate(e).keycode==KEY_LEFT)
 game.audio_probe=true
 assert(game.threat({"combat":true,"enemies":null})==0.)
 assert(game.threat({"combat":false,"sightings":null})==0.)
 assert(game.threat({"combat":true,"party":[{"hp":1,"max":100}],"enemies":[{"type":"dragon"}]})==1.)
 game.load_bank()
 game.mix_frame(.7)
 assert(game.tracks.town.volume_linear>0 and game.tracks.river.volume_linear==0)
 var idx=game.voice
 game.test=false
 game.cue("steel",0)
 assert(is_equal_approx(game.voices[idx].volume_linear,.45))
 game.test=true
 game.command("go")
 game.mix_frame(.08)
 assert(game.tracks.town.volume_linear>0 and game.tracks.deep.volume_linear>0)
 assert(game.tracks.pursuit.playing)
 assert(game.threat({"combat":false,"sightings":{"1":{"chasing":true}}})>.9)
 for i in 400:
  if game.s.combat:break
  game.step("tick")
 assert(game.s.combat and game.danger>0)
 game.mix_frame(.5)
 assert(game.tracks.peril.volume_linear>0)
 game.command("music")
 assert(game.tracks.fight.volume_linear==0 and game.tracks.peril.volume_linear==0)
 assert(game.voices[idx].volume_linear>0)
 game.audio_probe=false
 game.set_process(false)
 await create_timer(.25).timeout
 for player in game.find_children("*","AudioStreamPlayer",true,false):player.stop()
 await create_timer(.24).timeout
 await create_timer(.24).timeout
 print("Controls, click, pause, independent sound, threat, crossfade PASS")
 quit()
