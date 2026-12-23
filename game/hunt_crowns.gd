extends RefCounted

# A single sculpt is used by the hunter, the paper doll and every portrait.
const Relief=preload("res://relief.gd")
const LIGHT=["ff5664","68dffe","ffb648","ca92ff"]
const BASE=["59243b","395a73","53413a","46364f"]
const RIM=["ffc17b","d0f0ff","ffdf95","dea1d2"]
var floating
var nimbus
var light
var shards

static func band(m,y,r,w,tone):
 var before=Vector3(0,y,r)
 for i in range(1,29):
  var a=TAU*i/28.
  var p=Vector3(r*sin(a),y+.025*sin(a*2.)*sin(a),r*cos(a))
  m.bar(before,p,w,tone)
  before=p

static func sculpt(world,index,bound):
 var key="mill_regalia_%d_%d"%[index,int(bound)]
 if world.kit.has(key):return key
 var m=Relief.new()
 band(m,.4,.405,.055,0)
 band(m,.355,.412,.018,1)
 band(m,.45,.414,.022,1)
 for sign_x in [-1,1]:
  var s=float(sign_x)
  for i in 4:
   var a=s*(.47+i*.81)
   var q=Vector3(sin(a),0,cos(a))
   var p=q*.4+Vector3.UP*.43
   m.horn(p,p+Vector3.UP*.12,p+q*.087+Vector3.UP*(.24 if i%2==1 else .17),.068,.003,1)
   m.jewel(p.x,.401,p.z+.039,.042,.063)
  match index:
   1:
    m.horn(Vector3(.19*s,.41,.35),Vector3(.67*s,.63,.24),Vector3(.39*s,.94,.06),.104,.004,0,.62)
    m.horn(Vector3(.16*s,.42,.4),Vector3(.56*s,.58,.35),Vector3(.41*s,.89,.16),.042,.002,1)
    for i in 3:m.jewel(s*(.087+i*.08),.53+i*.043,.429-i*.025,.051,.115)
   2:
    for i in 4:
     var x=s*(.084+i*.099)
     m.panel([x-.056,.46,x+.056,.46,x*1.29,.89-.086*i],.4-.013*i*i,.09,2 if i%2==0 else 0,1,.26)
     m.jewel(x,.478,.459-.016*i*i,.048,.075,1,0)
   3:
    for i in 3:
     var x=s*(.072+.151*i)
     var y=.8-i*.076
     m.panel([x-.075,.41,x-.064,y,x+.064,y,x+.075,.41],.41-.053*i*i,.154,0,1,.23)
     m.jewel(x,y-.093,.481-.053*i*i,.056,.091)
   4:
    m.horn(Vector3(0,.37,.45),Vector3(.6*s,.55,.31),Vector3(.43*s,.86,-.05),.065,.003,1)
    for i in 4:
     var a=Vector3(s*(.08+i*.098),.445+i*.053,.414-i*.057)
     m.horn(a,a+Vector3(s*.056,.177,0),a+Vector3(s*(.082*i-.135),.263,.08),.058,.003,0)
     m.jewel(a.x,a.y+.07,a.z+.07,.04,.092)
  if bound:
   m.horn(Vector3(s*.349,.42,.23),Vector3(s*.66,.45,.16),Vector3(s*.731,.83,-.08),.089,.001,3)
   m.horn(Vector3(s*.35,.46,.24),Vector3(s*.66,.51,.22),Vector3(s*.7,.82,-.05),.028,.002,2)
 m.jewel(0,.48,.455,.153,.207,0,1)
 m.jewel(0,.49,.517,.089,.147,2,1)
 var mesh=m.finish()
 mesh.surface_set_material(0,Relief.paint(["261931" if bound else BASE[index-1],"e88563" if bound else RIM[index-1],LIGHT[index-1],5]))
 world.kit[key]=mesh
 return key

static func wear(world,a,race,hat):
 a.headgear=sculpt(world,int(hat.crown),hat.bound)
 a.Hat.mesh=world.kit[a.headgear]
 a.Hat.set_surface_override_material(0,null)
 a.Hat.scale*=1.08 if race in ["olongr","beastman","dragonkin"] else 1.02
 a.Hat.position.y+=.045 if race in ["dragonkin","olongr"] else .01
 a.temple.visible=false
 a.diadem.visible=false

func hide():
 if floating:
  floating.visible=false
  nimbus.visible=false
  light.visible=false
  shards.visible=false

func haunt(world,actor,mark,bound,preview):
 var key=sculpt(world,mark,bound)
 if not floating:
  floating=world.attach(world,key)
  nimbus=MeshInstance3D.new()
  nimbus.mesh=PlaneMesh.new()
  var seal=ShaderMaterial.new()
  seal.shader=preload("res://blood_seal.gdshader")
  nimbus.material_override=seal
  nimbus.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  world.add_child(nimbus)
  light=OmniLight3D.new()
  light.omni_range=3.54
  light.light_energy=2.9
  world.add_child(light)
  shards=MultiMeshInstance3D.new()
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_colors=true
  mm.instance_count=56
  var mat=StandardMaterial3D.new()
  mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  mat.vertex_color_use_as_albedo=true
  mm.mesh=BoxMesh.new()
  mm.mesh.material=mat
  shards.multimesh=mm
  shards.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  world.add_child(shards)
 var t=world.game.t
 var c=Color(LIGHT[mark-1])
 var at=actor.position
 var height=actor.height*actor.scale.y
 var scale_factor=.94 if preview else .76
 floating.visible=true
 floating.mesh=world.kit[key]
 floating.position=at+Vector3(0,height*.93+sin(t*2.7)*.038-.23*scale_factor,.05)
 floating.scale=Vector3.ONE*scale_factor
 floating.rotation=Vector3(.08,actor.rotation.y+.18*sin(t*1.21),.08*sin(t*2.))
 nimbus.visible=true
 nimbus.position=at+Vector3(0,.023,0)
 nimbus.scale=Vector3.ONE*(1.71 if preview else 1.29)
 var mat=nimbus.material_override
 mat.set_shader_parameter("tint",c)
 mat.set_shader_parameter("weight",.54)
 mat.set_shader_parameter("time",t*.38)
 mat.set_shader_parameter("opacity",.62)
 light.visible=true
 light.position=at+Vector3(-.72,height*.68,.98)
 light.light_color=c
 shards.visible=true
 for i in shards.multimesh.instance_count:
  var life=fposmod(i*.618+t*(.24+.04*(i%4)),1.)
  var a=i*2.39+t*.65
  var rad=.83+.5*life
  var p=at+Vector3(sin(a)*rad,height*life,cos(a)*rad)
  var size=.019*sin(life*PI)
  var spin=Basis(Vector3.UP,a).scaled(Vector3(size,size*3.,size))
  shards.multimesh.set_instance_transform(i,Transform3D(spin,p))
  shards.multimesh.set_instance_color(i,c.lerp(Color.WHITE,(i%7)*.11))

func tableau(world,g,b):
 var h=g.s.hunt
 var stage=h.stage
 var key="court"+str(b)+str(h.mark)
 if world.stage!=key:
  world.stage=key
  world.build(b,"court",[],Vector2.ZERO)
  world.shine(Vector3(.4,3.8,1.7),Color(LIGHT[int(h.mark)-1]),5.4)
 world.vault.pulse(world,g.t)
 var reward=stage=="reward"
 for i in 5:world.actors[i].root.visible=reward and i==g.hunt.wearer
 var yaw=.27+.21*sin(g.t*.82)
 var height=1.64
 if reward:
  var a=world.actors[g.hunt.wearer]
  a.root.position=Vector3(0,.076,0)
  a.root.rotation=Vector3(0,yaw,0)
  a.Spine.rotation=Vector3.ZERO
  a.Head.rotation=Vector3.ZERO
  a.main.visible=false
  a.off.visible=false
  height=a.Head.global_position.y*.78
 else:
  world.creature(0,{"type":h.form,"aspect":"none"},Vector3(0,.075,0),yaw,1.1)
  var actor=world.beasts[0]
  height=actor.height*actor.scale.y*.53+.31
  haunt(world,actor,int(h.mark),h.bound,true)
 world.camera.environment.ambient_light_energy=.39
 world.sun.light_color=Color("f7e1cd")
 world.sun.light_energy=1.02
 world.camera.size=maxf(3.62,height*2.88) if not reward else 3.45
 var target=Vector3(world.camera.size*.427,height-.205,.0)
 world.camera.position=target+Vector3(0,3.4,13)
 world.camera.look_at(target)
