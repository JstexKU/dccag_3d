extends Node3D
# Ground sigils share the arena's camera, so feet obscure the paint.
const SEAL=preload("res://blood_seal.gdshader")
const PRIMARY=Color("ff0e09")
const WAVE=Color("ff7715")
const SAFE=Color("53d7bd")
var plates=[]
var lights=[]
var sparks=MultiMeshInstance3D.new()
var flare=OmniLight3D.new()

func setup():
 var plane=PlaneMesh.new()
 for i in 5:
  var mark=MeshInstance3D.new()
  mark.mesh=plane
  mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  mark.material_override=ShaderMaterial.new()
  mark.material_override.shader=SEAL
  add_child(mark)
  plates.append(mark)
 var shards=MultiMesh.new()
 shards.transform_format=MultiMesh.TRANSFORM_3D
 shards.use_colors=true
 shards.mesh=PrismMesh.new()
 shards.mesh.size=Vector3(.048,.12,.038)
 var glow=StandardMaterial3D.new()
 glow.vertex_color_use_as_albedo=true
 glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 shards.mesh.material=glow
 shards.instance_count=64
 sparks.multimesh=shards
 sparks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(sparks)
 for i in 2:
  var lamp=OmniLight3D.new()
  lamp.omni_range=3.35
  lamp.omni_attenuation=1.83
  lamp.light_color=Color("ff5d21")
  add_child(lamp)
  lights.append(lamp)
 add_child(flare)
 flare.omni_range=4.65
 flare.omni_attenuation=1.65

func frame(world):
 var g=world.game
 visible=world.scene_id=="arena" and g.preview<0
 if not visible:return
 var d=g.hud.danger(g)
 var c=0
 var now=g.t
 for i in 5:
  var plate=plates[i]
  var boss=d.has("main")
  var main=d.get("main",-1)==i
  var side=bool(int(d.get("flanks",0))&(1<<i))
  var protected=boss and (g.s.vigil.candle or (d.safe and main) or (side and (g.s.party[i].get("guard",false) or g.hud.warded(g,d))))
  plate.visible=(main or side or d.get("aim",-1)==i) and g.s.party[i].hp>0
  if not plate.visible:continue
  var tone=SAFE if protected else (PRIMARY if main else WAVE)
  var radius=1.16 if main else (.99 if side else .83)
  plate.position=world.ground(g.seat(i))+Vector3.UP*.052
  plate.scale=Vector3.ONE*radius
  var mat=plate.material_override
  mat.set_shader_parameter("tint",tone)
  mat.set_shader_parameter("time",now)
  mat.set_shader_parameter("opacity",1. if boss else .76)
  mat.set_shader_parameter("weight",1. if main else .66)
  if main or (side and (c&2)==0):
   var idx=0 if main else 1
   lights[idx].position=plate.position+Vector3.UP*.78
   lights[idx].light_color=tone
   lights[idx].light_energy=1.88+.53*sin(now*4.)
   c|=1<<idx
 for i in 2:lights[i].visible=bool(c&(1<<i))
 sparks.visible=false
 flare.visible=false
 var a=g.action
 if a.is_empty() or g.progress()>=1. or not a.targets:return
 var u=g.progress()
 var magic=a.a.style in ["spell","guard","song","heal"]
 var finish=a.get("finish",false)
 var heavy=finish or a.get("ascended",false) or a.get("slain",false) or a.get("sunder",false) or a.a.get("critical",false) or a.wounds.values().has("blast") or a.wounds.values().has("shatter")
 if not (magic or heavy or a.get("wave",false)):return
 if a.a.get("outcome","") in ["miss","dodge","block"]:return
 var color=g.spell_tone(a)
 var q=clampf((u-g.IMPACT)/(1.-g.IMPACT),0.,1.)
 var center=world.ground(a.targets[0]+Vector2(0,45))
 var pos=center+Vector3.UP*.88
 if magic and u<g.IMPACT:
  var f=smoothstep(.09,g.IMPACT,u)
  pos=(world.ground(a.src)+Vector3.UP*.87).lerp(pos,f)+Vector3.UP*sin(f*PI)*.76
 flare.visible=true
 flare.position=pos
 flare.light_color=color
 flare.light_energy=(4.8 if heavy else 3.2)*sin(PI*smoothstep(.03,1.,u))
 if q<=0.:return
 sparks.visible=true
 var count=64 if heavy else 36
 sparks.multimesh.visible_instance_count=count
 for i in count:
  var phase=2.39996*i
  var dtime=clampf(q*(1.+.04*(i%6)),0.,1.)
  var seconds=dtime*.61
  var speed=(1.68 if heavy else .92)+.24*(i%8)
  var v=Vector3(cos(phase)*speed,1.3+.38*(i%11),sin(phase)*speed)
  var start=center+Vector3.UP*(.83 if finish else .28)
  if a.targets.size()>1:start=world.ground(a.targets[i%a.targets.size()]+Vector2(0,45))+Vector3.UP*.33
  var p=start+v*seconds+Vector3.DOWN*5.9*seconds*seconds
  var basis=Basis.from_euler(Vector3(phase,12.*seconds,i*.63))
  var amount=(1.-dtime*dtime)*(.79+.16*(i%4))
  basis=basis.scaled(Vector3.ONE*maxf(.001,amount if p.y>.08 else .001))
  sparks.multimesh.set_instance_transform(i,Transform3D(basis,p))
  sparks.multimesh.set_instance_color(i,color.lerp(Color("fff3c1"),(i%5)*.2))
