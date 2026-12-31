extends RefCounted

const Halls=preload("res://halls.gd")
const Hearth=preload("res://hearth.gd")
const FALLBACK=[0,0,0,0,0,0,0,0,0]
const LIGHT=["fff1d2","e1e3ee","d4ecff","ebd8cf","ffd8bb","c1cde3","ffe0b6","bfc7f2","bed5ed"]
var root
var previous_shadow=true
var previous_mode
var farewell=""
var last_hit=0.
var sound=preload("res://hall_sounds.gd").new()
var hand_props=[]
var service=preload("res://table_service.gd").new()
var tool
var art
var fire
var last_order=-10.
var ritual=Color("70ffcc")
var rite_at=-10.
var rite_kind=0
var day=1.
var pulse=0.
var hit=0.

func clear():
 sound.clear()
 farewell=""
 if root:root.free()
 root=null
 for prop in hand_props:prop.free()
 hand_props.clear()
 service.props.clear()
 tool=null
 art=null
 fire=null

func enter(world,n):
 if not root:
  previous_shadow=world.sun.shadow_enabled
  previous_mode=world.sun.directional_shadow_mode
 clear()
 root=Node3D.new()
 world.hall.add_child(root)
 art=Halls.new()
 art.build(root,n,world.game.s.get("hallRanks",FALLBACK))
 world.light_count=0
 for lamp in world.lamps:lamp.visible=false
 fire=Hearth.new()
 fire.install(world,root,art.effects)
 world.game.press.material.set_shader_parameter("heat",Vector3.ZERO)
 if n in [0,2,3,4,8]:service.setup(world,n,art,hand_props)
 if n in [1,5,6,7]:
  tool=Node3D.new()
  world.actors[5].wristR.add_child(tool)
  art.hand_tool(n,tool)
  hand_props.append(tool)
 last_order=-10.
 rite_at=-10.
 last_hit=fposmod(world.game.t*.82,1.)
 sound.enter(world,root,n)

func gate_ready(game):
 return game.s.get("gateReady",false) and (game.trading or not game.s.manual)

func tint(world,n):
 var h=world.hour
 day=smoothstep(5.,9.,h)*(1.-smoothstep(16.,21.,h))
 var amber=maxf(1.-smoothstep(0.,2.2,absf(h-18.)),.62*(1.-smoothstep(0.,2.,absf(h-7.))))
 var env=world.camera.environment
 env.ambient_light_color=Color("9aaedb").lerp(Color(LIGHT[n]),.27+.73*day)
 env.ambient_light_energy=.52+.09*day
 if art.glazing:
  art.glazing.albedo_color=Color("657ca6").lerp(Color.WHITE,day).lerp(Color("ffd8ab"),.32*amber)
 env.background_color=Color("101729").lerp(Color("35384a"),day)
 world.sun.rotation_degrees=Vector3(-28.-33.*day,-62.*cos((h-6.)*PI/12.),0)
 world.sun.light_color=Color("879dd9").lerp(Color("fff3db"),day).lerp(Color("ffb272"),amber*.42)
 world.sun.light_energy=.29+day*(.51 if n==0 else .48)+.21*amber
 if n in [1,2]:world.sun.light_energy*=.53
 world.sun.directional_shadow_max_distance=36.
 var gate=.84 if gate_ready(world.game) else .32

 if n in [3,5,8] and fire.quality==2:
  var pos=Vector3(0,2.4,-3.8) if n==8 else Vector3(-5.3,1.66,-2.36)
  var uv=world.camera.unproject_position(pos)/world.get_viewport().get_visible_rect().size
  world.game.press.material.set_shader_parameter("heat",Vector3(uv.x,uv.y,gate if n==8 else 1.))
 if n==2:fire.rite(world.game.t-rite_at,rite_kind,ritual,service.props[-1].global_position)
 fire.frame(world,world.game.t,day,pulse,hit,gate)

func frame(world,n,t):
 var ranks=world.game.s.get("hallRanks",FALLBACK)
 if art.levels!=ranks or fire.quality!=fire.requested(world):
  var order=last_order
  var ceremony=rite_at
  enter(world,n)
  rite_at=ceremony
  last_order=order
 pulse=exp(-2.2*maxf(0.,t-last_order))
 hit=fposmod((t-maxf(last_order,0.))*.82,1.)
 sound.frame(world,self,t,n==5 and hit<last_hit and t-last_order>.3)
 last_hit=hit
 for entry in art.moving:
  var node=entry[1]
  var p=entry[2]
  match entry[0]:
   "billet":
    var mm=node.get_child(0).multimesh
    mm.set_instance_color(0,Color("ffb73b").lerp(Color("ac4028"),hit))
   "wind":node.rotation.z=.044*sin(t*2.7+p.x)+.024*cos(t*4.12)
   "cloth":node.rotation.x=.062*sin(t*1.83+p.x)
   "bellows":node.scale.y=.8+.23*cos(t*5.15)
   "orbit":node.rotation=Vector3(.34*sin(t),t*.72,t*.44)
   "runes":node.rotation.z=t*.18
   "crystal":
    node.position.y=p.y+.14*sin(t*1.82)+pulse*.29
    node.rotation.y=t*.83
   "drop":node.position=p+Vector3(1.,-.39,0.)*fposmod(t*.74,1.)
   "cover":node.visible=world.hour<6. or world.hour>=21.


func observe(world,before,after,command):
 if not before.get("visit",false):return
 var game=world.game
 var n=int(before.phase)
 var event=after.get("hallEvent","")
 # A free contract or a reserve swap can succeed without changing gold.
 if command.begins_with("deal "):
  if before.city.revision==after.city.revision:return
  event="deal"
 if event in ["room","hayloft"]:
  # Lodging advances the shared presentation clock, never simulation ticks.
  world.hour=fposmod(world.hour+(8. if event=="room" else 3.),24.)
 var inside=after.visit and after.phase==before.phase
 if not inside and event not in ["departure","contract"]:return
 if n==2 and event not in ["stabilize","cleanse"]:
  var healed=false
  for i in before.party.size():
   var old=before.party[i]
   var hero=after.party[i]
   if hero.hp>old.hp or hero.mp>old.mp or (old.injury!="" and hero.injury==""):healed=true
  if not healed:return
  event="heal"
 if event=="" and before.gold==after.gold and before.vigil.ash==after.vigil.ash and before.get("hallRanks")==after.get("hallRanks"):
  if not command.begins_with("order:"):return
  if before.party.size()!=after.party.size():return
  var treated=false
  for i in before.party.size():
   if before.party[i].injury!="" and after.party[i].injury=="":treated=true
  if not treated:return
 if event in ["departure","contract"] and root:farewell=event
 last_order=game.t
 if n==2:
  rite_at=game.t
  rite_kind={"stabilize":2,"cleanse":1}.get(event,0)
  ritual=Color({"stabilize":"ffda77","cleanse":"ba9cff"}.get(event,"70ffcc"))
 var effect=["coins","seal","heal","mug","seal","anvil","shears","vial","spell"][n]
 if n==3 and event=="deal":
  effect="seal" if before.gold==after.gold else "coins"
 elif n==3 and event in ["room","hayloft"]:
  effect="door"
 elif n==4 and after.gold>before.gold:
  effect="coins"
 elif n==8 and event=="deal":
  effect="ward"
 game.cue(effect,-19 if effect in ["coins","anvil","vial"] else -16)

# A short visual tail only. The command has already completed in the core.
func leaving(world,dt):
 if farewell=="" or not root:return false
 var elapsed=world.game.t-last_order
 if elapsed>=.26 or elapsed<0 or dt<=0 or world.game.s.visit or world.game.s.combat:
  farewell=""
  return false
 if farewell=="departure":
  fire.frame(world,world.game.t,day,1.,1.,1.4)
  for j in 2:service.guard(world.actors[6+j],j,world.game.t,1.)
  for e in art.moving:
   if e[0]=="runes":e[1].rotation.z+=dt*3.1
 else:
  service.contract(world.actors[5],last_order,smoothstep(0.,.23,elapsed))
 return true


# Reuse the archery arm solver, whose target is in the shoulder parent's space.
# Remove inherited nonuniform scale from the rigid implement only.
func work_pose(world,a,n):
 var t=world.game.t
 a.root.position.z=-1.96
 a.root.rotation.y=0.
 a.Spine.rotation.y=0.
 a.Spine.rotation.x=.24
 a.Head.rotation.x=.27
 # Ease the repetitive tasks while the craftsperson looks up. Hammer strikes
 # stay on the original timeline shared with the sparks and sound.
 var cycle=TAU*t/(8.+n*.47)+n
 var glance=pow(.5+.5*cos(cycle),4.)*(1.-pulse)
 var tempo=t-.86*sin(cycle)*(8.+n*.47)/TAU
 if n==5:
  glance*=smoothstep(.11,.47,hit)*(1.-smoothstep(.69,.94,hit))
  tempo=t
 a.Head.rotation.x-=.31*glance
 a.Head.rotation.y=lerp_angle(a.Head.rotation.y,atan2(world.walk.x,2.+world.walk.y),glance)
 a.Spine.rotation.y=.095*sin(cycle)*glance
 var grip=Vector3.ZERO
 var angle=0.
 a.SleeveL.rotation.x-=.67*pulse
 match n:
  5:
   a.root.position+=Vector3(-.23,.32,0.)
   var lift=smoothstep(.08,.72,hit)*(1.-smoothstep(.76,1.,hit))
   a.Spine.rotation.x=.36-.29*lift
   angle=PI*.5-1.63*lift
   grip=Halls.STRIKE+Vector3(0,.2+.19*lift,-.48-.12*lift)
  1:
   var pen=fposmod(tempo*.52,1.)
   var write=smoothstep(0.,.78,pen)-smoothstep(.78,1.,pen)
   var up=smoothstep(.74,.82,pen)*(1.-smoothstep(.94,1.,pen))
   var pos=Halls.INK_POINT+Vector3(.33*(write-.5),.09*up,.028*sin(TAU*7.*pen))
   angle=-.78
   grip=pos+Basis(Vector3.RIGHT,angle)*Vector3.UP*.39
  6:
   var raised=.5+.5*cos(tempo*5.7)
   var pos=Halls.SEAM+Vector3(.14*sin(tempo*1.1),raised*.11,0)
   angle=-.72
   grip=pos+Basis(Vector3.RIGHT,angle)*Vector3.UP*.36
  7:
   angle=-.7+.12*cos(tempo*3.)
   var pos=Halls.MORTAR+Vector3(.085*cos(tempo*3.),.04,.064*sin(tempo*3.))
   grip=pos+Basis(Vector3.RIGHT,angle)*Vector3.UP*.36
 var frame=Basis(Vector3.RIGHT,angle)
 if n==5:
  # Bend the elbow out of the plane swept by the handle.
  world.HeroMotion.touch(a,"R",grip,frame.y,"forge",1.,frame.z-frame.x*.12,Vector3(1.,.84,0.))
 else:
  world.HeroMotion.touch(a,"R",grip,frame.y,{1:"quill",6:"awl",7:"pestle"}[n])
 tool.global_transform=Transform3D(Basis(Vector3.RIGHT,angle),a.wristR.global_position)
