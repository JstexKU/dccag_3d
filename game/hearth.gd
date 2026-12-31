extends RefCounted

# Width, hue, brightness, speed, flicker, sparks, smoke, light radius, wind.
const FIRE={
 "candle":[.65,"ffac49",.93,1.3,.77,0,.0,2.,.035],
 "oil":[.83,"ffc169",.94,.83,.8,1,.02,4.,.02],
 "torch":[.9,"ff8835",1.,1.64,1.2,5,.06,4.8,.26],
 "hearth":[1.29,"ff7823",1.,1.17,.92,9,.095,6.,.08],
 "brazier":[1.06,"ff923d",1.,1.39,1.15,7,.13,5.,.13],
 "forge":[1.37,"ff641e",1.,1.78,1.22,12,.14,6.6,.18],
 "magic":[.74,"5aebd8",.86,.75,.66,4,.03,4.,-.13]
}
const MODE={"portal":1,"window":2,"steam":3,"strike":4,"ritual":5,"bubble":5,
 "pane":9,"spill":10,"votive":11}
const PRIORITY={"hearth":10.,"forge":10.,"portal":10.,"brazier":8.,"magic":7.,
 "oil":6.,"votive":6.,"torch":5.}
var sprites=[]
var sources=[]
var quality=1

func requested(world):
 var setting=OS.get_environment("DCCAG_INTERIOR_FX")
 return {"low":0,"medium":1,"high":2}.get(setting,world.game.prefs_ui.values[5])

func install(world,parent,entries):
 quality=requested(world)
 world.sun.shadow_enabled=quality!=0
 world.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if quality==2 else DirectionalLight3D.SHADOW_ORTHOGONAL
 var candidates=[]
 var quad=QuadMesh.new()
 quad.material=StandardMaterial3D.new()
 for e in entries:
  var kind=e[0]
  var p=e[1]
  var s=e[2]
  var spec=FIRE.get(kind,[1.,e[3],1.,1.,1.,7,0.,5.,0.])
  var mesh=MeshInstance3D.new()
  mesh.mesh=quad
  mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  parent.add_child(mesh)
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://hearth.gdshader")
  mesh.material_override=mat
  var mode=MODE.get(kind,0)
  mesh.position=p
  mesh.scale=Vector3(s,s,1.)
  if mode in [9,10]:
   mesh.rotation.x=-PI*.5
  elif mode==11:
   mesh.rotation.x=-.58
  elif mode not in [1,2]:
   mesh.rotation.x=-.44
   mesh.position+=Vector3(0,.29,-.13)*s
  mat.set_shader_parameter("tint",Color(spec[1]))
  mat.set_shader_parameter("mode",mode)
  mat.set_shader_parameter("width",spec[0])
  mat.set_shader_parameter("wind",spec[8])
  mat.set_shader_parameter("flicker",spec[4])
  mat.set_shader_parameter("smoke",spec[6] if quality else 0.)
  mat.set_shader_parameter("particles",roundi(spec[5]*[.28,1.,1.48][quality]) if mode in [0,1,4,5] else 0)
  var phase=fposmod(p.x*3.19+p.z*1.71+p.y,6.28)
  sprites.append([mat,kind,phase,spec[3],spec[2],mesh])
  if PRIORITY.has(kind):
   var radius=3.45 if kind=="votive" else spec[7]
   candidates.append([p,Color(spec[1]),radius,kind,phase])
 # Reserve scarce lights for actual flames and the portal. Glass uses its
 # own transmission and floor projection. Spread equal sources across the room.
 while not candidates.is_empty() and sources.size()<[2,5,7][quality]:
  var best=-INF
  var index=0
  for i in candidates.size():
   var entry=candidates[i]
   var score=PRIORITY[entry[3]]-.09*absf(entry[0].x)
   for chosen in sources:
    score-=maxf(0.,3.8-entry[0].distance_to(chosen[0]))
   if score>best:
    best=score
    index=i
  var light=candidates.pop_at(index)
  sources.append(light)
  world.shine(light[0]+Vector3(0,.35,.55),light[1],light[2])

func rite(age,kind,tint,cup):
 for e in sprites:
  if e[1]!="ritual":continue
  var strength=smoothstep(.04,.31,age)*(1.-smoothstep(.64,1.31,age))
  e[5].visible=strength>.001
  if e[5].visible:
   e[5].global_position=cup+Vector3(0,.16,.04)+Vector3(0,.29,-.13)*e[5].scale.x
   e[0].set_shader_parameter("tint",tint)
   e[0].set_shader_parameter("power",strength)
   e[0].set_shader_parameter("clock",age)
   e[0].set_shader_parameter("mode",6+kind)
  break

func frame(world,t,day,pulse,hit,gate):
 for e in sprites:
  var power=e[4]
  match e[1]:
   "pane":
    power=day
    if day>0.:e[5].rotation.y=.62*sin((world.hour-12.)*PI/12.)
   "window":power=.16+.84*day
   "votive":power=burn(t,e[2])*(1.-.73*day)
   "spill":power=(1.-.54*day)*(.95+.05*sin(t*5.2+e[2]))
   "oil":power=burn(t,e[2])*(1.-.86*day)
   "hearth","torch","brazier","candle":power*=burn(t,e[2])
   "forge":power=.86+.19*sin(t*2.7)+pulse
   "portal":power=gate
   "magic","bubble":power=.82+.17*sin(t*2.7+e[2])+pulse
   "strike":
    e[0].set_shader_parameter("burst",hit)
    power=1.-smoothstep(.12,.37,hit)
   "ritual":continue
  e[5].visible=power>.003
  if e[5].visible:
   e[0].set_shader_parameter("power",power)
   e[0].set_shader_parameter("clock",t*e[3]+e[2])
 for i in sources.size():
  var src=sources[i]
  var power=burn(t,src[4])
  match src[3]:
   "votive":power*=.78-.57*day
   "portal":power=gate*1.35
   "oil":power*=1.23-.99*day
   "brazier","torch":power*=1.37-.49*day
   "forge","hearth":power+=.74+.23*sin(t*2.7)+pulse
   "magic":power=.84+pulse
  world.lamps[i].light_energy=power


func burn(t,phase):
 return 1.+.077*sin(t*7.7+phase)+.049*cos(t*13.93-phase)+.061*sin(t*3.13+phase*2.)
