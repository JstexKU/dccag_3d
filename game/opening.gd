extends Node2D
# Draw before assembling the GLB scenery and all party variants.
var ornament=preload("res://vigil.gd").new()

func _ready():
 if DisplayServer.get_name()!="headless":
  get_window().title=ProjectSettings.get_setting("application/config/name")+" "+ProjectSettings.get_setting("application/config/version")
  await RenderingServer.frame_post_draw
 get_tree().change_scene_to_file.call_deferred("res://main.tscn")

func _draw():
 draw_rect(Rect2(0,0,1280,720),Color("0a1013"))
 var c=ornament.HONEY
 ornament.corners(self,Rect2(44,40,1192,640),ornament.COPPER)
 ornament.crest(self,Vector2(640,203),52,c)
 ornament.label(self,"Врата Бездны",140,347,60,ornament.PALE,1000,HORIZONTAL_ALIGNMENT_CENTER)
 ornament.rule(self,359,385,562,ornament.COPPER)
 ornament.label(self,"Пепельный звон",240,436,26,c,800,HORIZONTAL_ALIGNMENT_CENTER)
 draw_string(ThemeDB.fallback_font,Vector2(90,556),"Загружаем столицу и подземелья…",HORIZONTAL_ALIGNMENT_CENTER,1100,18,ornament.FOG)
 draw_string(ThemeDB.fallback_font,Vector2(90,627),"В таверне можно купить чёрную свечу. Пока она горит, Палач не заберёт отмеченного.",HORIZONTAL_ALIGNMENT_CENTER,1100,16,ornament.SAGE)
