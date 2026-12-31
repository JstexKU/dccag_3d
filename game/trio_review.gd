extends "res://halls_review.gd"

var scene
var folder
const VIEWS=[Vector3(0,0,1),Vector3(-1,.18,0),Vector3(0,0,-1),Vector3(.74,.32,1)]
func frame_at(a,side,name_key,size,angle=0):
 var camera=scene.camera
 var h=a["wrist"+side]
 var target=h.global_position
 var eye=a.root.global_basis.orthonormalized()*VIEWS[angle].normalized()
 camera.size=size
 camera.position=target+eye*1.35
 camera.look_at(target)
 await RenderingServer.frame_post_draw
 assert(root.get_texture().get_image().save_jpg(folder.path_join(name_key+".jpg"),.97)==OK)

func run():
 game.menu=false
 game.step("new42")
 game.command("city")
 scene=game.district
 folder=OS.get_environment("SHOTS")
 if not folder.is_empty():DirAccess.make_dir_recursive_absolute(folder)
 game.visible=false
 var n=3
 game.command("walk"+str(n))
 for j in 160:
  if game.s.visit:break
  game.step("tick")
 assert(game.s.visit and game.s.phase==n)
 scene.hour=19.
 game.t=3.285
 scene.update_world(.016)
 for j in 40:scene.update_world(.1)
 var trio=scene.daily.trio
 for beat in [0.,PI*.5,PI,PI*1.5,TAU]:
  for k in 3:
   var a=scene.actors[11+k]
   trio.play(a,k,beat,1.)
   scene.ArmorFit.shoulders(a)
   for side in ["L","R"]:
    var w=a["wrist"+side]
    var tr=trio.props[k].global_transform.affine_inverse()*w.global_transform
    var gap=1.
    var touch=0
    for v in w.mesh.surface_get_arrays(0)[0]:
     var q=tr*v
     var d=Vector2(q.x,q.y).length()-.0225
     if k==1:d=q.y-.231
     if k==0:
      if side=="L":d=maxf(absf((q.y-.337)*.949+(q.x+.252)*.315)-.0355,absf(q.z-.322)-.0305)
      else:d=q.z-(.383+(q.x-.206)*.038)
     gap=minf(gap,d)
     if absf(d)<.003:touch+=1
    # Distance to ideal surfaces, excluding flute bands and individual strings.
    var strike=(side=="L" and beat==0.) or (side=="R" and beat==TAU)
    assert(gap>=-.002 and (gap<.002 or (k==1 and not strike)))
    print(k,side," ",beat," ",tr.origin," ",gap," ",touch)
    if beat==0. and not folder.is_empty():await frame_at(a,side,str(k)+side,.46,3)
 print("Trio PASS")
 quit()
