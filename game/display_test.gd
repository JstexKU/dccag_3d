extends SceneTree
var game
func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 call_deferred("run")
func shot(label):
 game.queue_redraw()
 await process_frame
 if DisplayServer.get_name()=="headless":
  await process_frame
  return
 await RenderingServer.frame_post_draw
 var im=root.get_texture().get_image()
 assert(im.get_size()==root.size)
 im.save_png("/tmp/dccag42_"+label+".png")
 print(label,im.get_size())
func run():
 game.test=true
 game.set_process(false)
 game.menu=true
 game.prefs_ui.values[0]=125
 var options=game.prefs_ui
 for width in [1280,1920,2560]:
  root.size=Vector2i(width,width*9/16)
  await process_frame
  await shot("title"+str(width))
  options.opened=true
  options.change(0)
  await shot("ui"+str(width))
  options.change(1)
  await shot("keys"+str(width))
  var scale_factor=width/1280.
  for page in 3:
   options.change(page)
   for i in options.rows():
    var r=options.cell(i)
    var virtual=Rect2(r.position*scale_factor,r.size*scale_factor)
    assert(Rect2(Vector2.ZERO,Vector2(width,width*9/16)).encloses(virtual))
    if i>0:assert(not r.intersects(options.cell(i-1)))
    var label=options.LABELS[i] if page==0 else options.ACTIONS.values()[(page-1)*15+i]
    var space=271 if page==0 else 279
    for percent in [85,100,125]:
     options.values[0]=percent
     var sz=game.fitted_size(label,r.position.x,20 if page==0 else 17,space)
     assert(game.font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x<=space)
  print("Layout ",width," × ",width*9/16," PASS")
  options.opened=false
 print("Display PASS")
 quit()
