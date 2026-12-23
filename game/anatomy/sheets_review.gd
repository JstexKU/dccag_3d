extends SceneTree
# Contact sheets use the exact same meshes as the workshop and GLB export.
const Export=preload("res://anatomy/export_review.gd")
const Figure=Export.Figure
const Design=Figure.Design
const ANGLES=[0.,-PI/4,-PI/2,PI]
var lens=Camera3D.new()
var stage=SubViewport.new()
var folder=OS.get_environment("DCCAG_SHEETS")
var count=0

func _initialize():
 if folder.is_empty() or DisplayServer.get_name()=="headless":
  printerr("DCCAG_SHEETS and a rendering device are required")
  quit(1)
  return
 DirAccess.make_dir_recursive_absolute(folder)
 root.disable_3d=true
 stage.transparent_bg=true
 stage.msaa_3d=Viewport.MSAA_4X
 stage.render_target_update_mode=SubViewport.UPDATE_DISABLED
 root.add_child(stage)
 stage.add_child(lens)
 lens.current=true
 lens.projection=Camera3D.PROJECTION_ORTHOGONAL
 call_deferred("run")

func shot(at,span,yaw,out,tilt=0.):
 lens.position=at+Vector3(sin(yaw),tilt,cos(yaw))*13.
 lens.look_at(at)
 lens.size=span
 stage.render_target_update_mode=SubViewport.UPDATE_ONCE
 await RenderingServer.frame_post_draw
 var img=stage.get_texture().get_image()
 var rect=img.get_used_rect()
 if not rect.has_area() or rect.position.x<2 or rect.position.y<2 or rect.end.x>=stage.size.x-1 or rect.end.y>=stage.size.y-1:
  print("Check framing ",out," ",rect)
 if img.save_png(folder.path_join(out+".png"))!=OK:
  push_error(out)
  quit(1)
 count+=1

func show_head(p):
 var portrait=Figure.Portrait.new(p)
 var model=Node3D.new()
 stage.add_child(model)
 Figure.joint(model,"Face",Vector3.ZERO,portrait.head())
 var hair=portrait.crown()
 if hair:Figure.joint(model,"Crown",Vector3.ZERO,hair)
 Figure.illuminate(model)
 return model

func details(i,sex,tag):
 var p=Export.study(i,sex)
 var sculpt=Figure.new(p)
 stage.size=Vector2i(528,528)
 var face=show_head(p)
 var focus=.294 if p.shared_anatomy else (.319 if i==2 else .428)
 for k in 4:
  await shot(Vector3(0,focus,0),2.526,ANGLES[k],tag+"head"+str(k))
 face.free()
 var palm=Figure.joint(stage,"Palm",Vector3.ZERO,sculpt.hand(1))
 palm.material_override=ShaderMaterial.new()
 palm.material_override.shader=Figure.Studio
 for k in 4:
  if k==2:palm.mesh=sculpt.hand(1,true)
  await shot(Vector3(0,-.339,.086),1.134,[0.,PI,-.801,2.214][k],tag+"hand"+str(k),-.066)
 palm.free()
 var ankle=Figure.joint(stage,"Ankle",Vector3.ZERO,sculpt.foot(1))
 ankle.material_override=ShaderMaterial.new()
 ankle.material_override.shader=Figure.Studio
 for k in 4:await shot(Vector3(0,-.055,.268 if p.elf else .245),1.192 if p.elf else 1.156,ANGLES[k],tag+"foot"+str(k),.548 if k<2 else .16)
 ankle.free()
 stage.size=Vector2i(320,624)
 var leg=Node3D.new()
 stage.add_child(leg)
 Figure.joint(leg,"Thigh",Vector3.UP*sculpt.hip,sculpt.leg(1))
 Figure.joint(leg,"Calf",Vector3.UP*sculpt.knee,sculpt.shinbone(1))
 Figure.joint(leg,"Foot",Vector3.UP*.236,sculpt.foot(1))
 Figure.illuminate(leg)
 var center=sculpt.hip*.5+(.116 if p.shared_anatomy else 0.)
 for k in 4:await shot(Vector3(0,center,.087),sculpt.hip+.47,ANGLES[k],tag+"leg"+str(k))
 leg.free()

func modules(i):
 var p=Export.study(i,1)
 stage.size=Vector2i(376,376)
 for label in ["style","tone","type"]:
  var total={"style":16,"type":4,"tone":6}[label]
  for k in total:
   var picks=p.v.duplicate()
   picks[{"style":13,"type":4,"tone":0}[label]]=k
   var male=i==2 and label=="type"
   if male:picks[13]=0
   var q=Design.new(p.race,0 if male else 1,picks)
   var m=show_head(q)
   var focus=.294 if q.shared_anatomy else (.51 if i==3 else .42)
   await shot(Vector3(0,focus,0),2.861 if i==3 else 2.681,-.78 if label=="style" else -.406,"%d%s%02d"%[i,label,k],.038)
   m.free()

func run():
 for i in Design.RACES.size():
  if OS.has_environment("PARTS") and not str(i) in OS.get_environment("PARTS"):continue
  for sex in 2:
   var tag=str(i)+str(sex)
   var p=Export.study(i,sex)
   var model=Figure.new(p).model()
   Figure.illuminate(model)
   stage.add_child(model)
   stage.size=Vector2i(616,800)
   for k in 4:await shot(Vector3(0,1.176,0),2.535,ANGLES[k],tag+"body"+str(k))
   model.free()
   await details(i,sex,tag)
  await modules(i)
  print(Design.RACES[i]," · ",count)
 quit()
