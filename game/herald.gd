extends Node3D
# Rigid goldwork and orbiting blades share a clock with the skeletal pose.
# Each burst follows a ballistic arc in world space, independently of the camera.
const Relief=preload("res://relief.gd")
const SEAL=preload("res://blood_seal.gdshader")
var wheel=Node3D.new()
var disk=MeshInstance3D.new()
var fire=OmniLight3D.new()
var blades=[]
var flecks=MultiMeshInstance3D.new()
var light=StandardMaterial3D.new()
var brass=StandardMaterial3D.new()
var selected=-1
var tint=Color.WHITE

func piece(parent,mesh,material):
 var node=MeshInstance3D.new()
 node.mesh=mesh
 node.material_override=material
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(node)
 return node

func _init():
 add_child(wheel)
 add_child(fire)
 add_child(disk)
 add_child(flecks)
 disk.mesh=PlaneMesh.new()
 disk.material_override=ShaderMaterial.new()
 disk.material_override.shader=SEAL
 disk.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 fire.omni_range=4.75
 fire.omni_attenuation=1.46
 brass.metallic=.67
 brass.roughness=.38
 brass.albedo_color=Color("da9252")
 brass.emission_enabled=true
 brass.emission=Color("682c14")
 light.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 light.emission_enabled=true
 for n in 3:
  var ring=TorusMesh.new()
  ring.outer_radius=1.02-n*.115
  ring.inner_radius=ring.outer_radius-(.032 if n==0 else .015)
  ring.rings=60
  ring.ring_segments=6
  var band=piece(wheel,ring,light if n==1 else brass)
  band.rotation.x=PI*.5
 var m=Relief.new()
 m.panel([-.071,0.,0.,.39,.071,0.,0.,-.18],0.,.088)
 m.jewel(0.,.02,.051,.041,.117)
 var mesh=m.finish()
 for n in 18:blades.append(piece(wheel,mesh,brass))
 var cloud=MultiMesh.new()
 cloud.transform_format=MultiMesh.TRANSFORM_3D
 cloud.use_colors=true
 cloud.mesh=PrismMesh.new()
 cloud.mesh.size=Vector3(.044,.144,.034)
 var enamel=StandardMaterial3D.new()
 enamel.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 enamel.vertex_color_use_as_albedo=true
 cloud.mesh.material=enamel
 cloud.instance_count=128
 flecks.multimesh=cloud
 flecks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func display(world,body,h,fall):
 var g=world.game
 var now=g.t
 var l=g.signs.data.lords[int(h.lord)-1]
 var key=int(h.lord)+(11 if h.black else 0)
 if selected!=key:
  selected=key
  tint=Color("fc407a") if h.black else Color(l.hue)
  light.albedo_color=tint
  light.emission=tint*.83
  disk.material_override.set_shader_parameter("tint",tint)
 var a=g.action
 var u=g.progress()
 var q=clampf((u-g.IMPACT)/(.82-g.IMPACT),0.,1.)
 var rising=a.get("ascended",false)
 var snap=a.get("sunder",false)
 var second=h.get("second",false) or (rising and u>g.IMPACT)
 var broken=g.s.danger.get("broken",false) and (not snap or u>g.IMPACT)
 var pulse=sin(q*PI) if rising or snap or fall>0 else 0.
 var amp=1. if second else .66
 if broken:amp=.53
 var center=body.position
 var up=Vector3.UP
 var depth=world.camera.global_basis.z
 var target=center+up*1.32
 wheel.position=target-depth*.91
 wheel.basis=world.camera.global_basis.rotated(depth,now*(.37 if second else .18))
 var spread=(1.03 if second else .81)+pulse*.29
 wheel.scale=Vector3.ONE*maxf(.001,spread*(1.-fall*.9))
 var count=8+selected%6*2
 for i in blades.size():
  var b=blades[i]
  b.visible=i<count and not broken
  if not b.visible:continue
  var angle=i*TAU/count
  var axis=Vector3(sin(angle),cos(angle),0)
  var major=i%2==0
  b.material_override=light if second and major else brass
  b.position=axis*(1.+.04*sin(3.*now+i)+pulse*.43+fall*1.5)
  b.rotation=Vector3(0,now+angle*2,-angle+fall*PI)
  b.scale=Vector3(1.,(1.37 if major else .63)*amp,1.)
 disk.position=Vector3(center.x,.114,center.z)
 disk.scale=Vector3.ONE*(1.35+.32*amp+pulse*.78)
 disk.material_override.set_shader_parameter("time",now)
 disk.material_override.set_shader_parameter("weight",.6)
 disk.material_override.set_shader_parameter("opacity",(.42+.24*amp)*(1.-fall))
 fire.position=target+depth*.75
 fire.light_color=tint
 fire.light_energy=(.98+sin(now*4.)*.24+amp*.62)*(1.-fall)+pulse*3.1
 var burst=rising or snap or a.get("slain",false)
 var total=128 if burst and q>0. and q<1. else 30
 var cloud=flecks.multimesh
 cloud.visible_instance_count=total
 for i in total:
  var angle=2.399963*i
  var axis=Vector3(cos(angle),0,sin(angle))
  var age=fposmod(i*.618+now*(.31+.07*(i%4)),1.)
  var pos=center+axis*(.89+.44*age)+up*age*2.35
  var size=sin(age*PI)*.49
  if i>=30:
   var sec=q*.81
   var v=axis*(1.05+(i%13)*.22)+up*(1.3+(i%8)*.55)
   pos=target+sec*v-4.905*sec*sec*up
   size=(1.-q*q)*(1.+.17*(i%6)) if pos.y>.1 else .001
  var basis=Basis.from_euler(Vector3(i*.17+q*7.,angle,i*.35+q*4.)).scaled(Vector3.ONE*maxf(.001,size))
  cloud.set_instance_transform(i,Transform3D(basis,pos))
  cloud.set_instance_color(i,(Color("65ffdb") if snap and i>=30 else tint).lerp(Color("fff1ba"),(i%6)*.16))
