extends Node3D
# Joints use the Blender rest pose. +Z points from the creature towards its target.
var kind=""
var joints={}
var rest={}
var height=1.0
var tint=null

func build(species,layout,kit):
 if kind==species:return
 for old in get_children():old.free()
 kind=species
 joints.clear()
 rest.clear()
 tint=null
 var bounds=AABB()
 for key in layout:
  var link=MeshInstance3D.new()
  var name_key="mob_"+kind+("" if key=="core" else "__"+key)
  assert(kit.has(name_key),str(name_key))
  link.mesh=kit[name_key]
  joints[key]=link
  var p=layout[key][0]
  rest[key]=Vector3(p[0],p[2],p[1])
  var box=link.mesh.get_aabb()
  box.position+=rest[key]
  bounds=bounds.merge(box)
 height=maxf(.1,bounds.size.y)
 for key in layout:
  var link=joints[key]
  if key=="core":add_child(link)
  else:
   var parent=layout[key][1]
   joints[parent].add_child(link)
   link.position=rest[key]-rest[parent]
 for key in joints:rest[key]=joints[key].position

func coat(material):
 if material==tint:return
 tint=material
 for link in joints.values():link.material_overlay=tint

func animate(clock,phase,style,hurt,fall):
 var wind=sin(PI*clampf(phase/.37,0,1))
 var strike=smoothstep(.26,.48,phase)*(1-smoothstep(.55,.94,phase))
 var stride=sin(TAU*phase*2)*sin(phase*PI)
 var idle=sin(clock*2.7)
 var heavy=style in ["hammer","axe"]
 var casting=style=="spell"
 var step_size=0.0 if casting else stride
 var chest=joints.core
 chest.rotation=Vector3(.048*idle+.12*strike-.1*wind-.16*hurt,.032*sin(clock*1.72),fall*1.38)
 chest.position=Vector3(0,.026*absf(step_size)+.18*fall,0)
 chest.scale=Vector3(1,1+.012*idle,1)
 if kind=="slime":
  var swell=.12*idle-.32*wind+.37*strike-.23*hurt
  chest.scale=Vector3(1-.48*swell,1+swell,1-.48*swell)
  chest.position.y+=.21*strike
 for key in joints:
  if key=="core":continue
  var limb=joints[key]
  var side=-1.0 if key.ends_with("L") else 1.0
  var r=Vector3.ZERO
  var dp=Vector3.ZERO
  match key:
   "head":
    r.x=.069*idle-.32*wind+.31*strike-.42*hurt
    r.y=.15*sin(clock*1.55)*(1-strike)
    r.z=.08*hurt
   "jaw":r.x=.075+.055*idle+.78*wind+.18*strike
   "tail":
    r.y=.29*sin(clock*3.1)+.41*stride-.27*wind+.36*strike
    r.x=.048*cos(clock*2.7)-.14*strike
   "wingL","wingR":
    r.z=side*(.28*sin(clock*4.8)+.46*wind-.6*strike-.44*fall)
    r.y=side*(.23+.14*idle+.42*strike)
   "armL","armR":
    var main=side<0 or casting or heavy or kind in ["mini_stalker","mini_reaver"]
    r.x=-.17+.083*idle*side+.38*step_size*side+.43*hurt
    if main:
     r.x-=(2.18 if heavy else (1.45 if casting else 1.16))*wind+.68*strike
     r.y=side*(.14*wind-.35*strike)
     r.z=side*(.09+.22*wind)
    else:r.x-=.55*strike
    r.z+=side*fall*.54
   "handL","handR":
    r.x=-.068*idle+.67*wind+(1.08 if heavy else .84)*strike
    if side>0 and not heavy:r.x=-.23*wind-.32*hurt
    r.y=side*.51*strike
   "legL","legR":r.x=side*step_size*.55
   "fangL","fangR":r.z=side*(.16*idle+.39*wind-.21*strike)
   "branchL","branchR":
    r.z=side*(.09*idle+.31*wind)
    r.x=-.53*wind+.97*strike-.3*hurt
   "pageL","pageR":r.y=side*(.25+.17*idle+1.02*strike)
   "rollerL","rollerR":dp.y=side*(.049*idle+.13*wind-.14*strike)
   "teeth":
    r.x=-.48*strike+.15*wind-.07*idle
    dp.z=.021*strike+.009*idle
   "maw":r.z=clock*.48+strike
   "face":dp.y=.038*idle
   "budL","budR":dp.y=.046*sin(clock*3+side)+.17*wind
   "cap":r.z=.14*sin(clock*2)+.32*hurt;dp.y=.09*wind
   _:
    if key.begins_with("foot"):
     var rear=key.to_int()<10
     r.x=(1 if rear else -1)*side*(.63*step_size+.09*idle)-.24*wind
     dp.y=.07*maxf(0,r.x)
    elif key.begins_with("tendril"):
     var a=key.to_int()*PI/3
     var wave=.22*sin(clock*3.3+a)+.34*wind-.44*strike
     r=Vector3(wave*sin(a)+.47*strike,.19*cos(clock*2+a),-wave*cos(a))
  limb.position=rest[key]+dp
  limb.rotation=r

# Locomotion is layered on the freshly evaluated idle pose, never accumulated.
const FLOATING=["phantom","imp","chrono_phantom","tome_book","scroll_mimic","archive_keeper"]
const MASSIVE=["golem","deep_troll","mini_colossus","dragon","mini_executioner","orc"]
func travel(cycle,weight,chasing):
 if weight<=0:return
 var a=cycle*TAU
 var beat=sin(a)
 var bob=cos(2*a)
 var heavy=kind in MASSIVE
 var chest=joints.core
 var flying=kind in FLOATING
 var run=1.16 if chasing else 1.
 var lean=.12 if chasing else .054
 if flying:
  chest.position.y+=.084*beat*weight
  chest.rotation.x+=weight*(lean+.058*cos(a))
  chest.rotation.z+=.072*beat*weight
 elif kind in ["slime","sporling"]:
  var hop=pow(maxf(0.,sin(a)),1.3)
  var stretch=(.19*hop+.115*minf(beat,0.))*weight
  chest.scale*=Vector3(1.-stretch*.58,1.+stretch,1.-stretch*.58)
  chest.position.y+=.28*hop*weight
  chest.rotation.x+=.125*cos(a)*weight
 elif kind in ["tentacle","essence_devourer","blight_ent","mini_boneblight"]:
  chest.rotation.x+=.057*cos(a)*weight
  chest.rotation.z+=.083*beat*weight
  chest.position.y+=.046*(1.-bob)*weight
  chest.scale.y*=1.+.041*beat*weight
 elif joints.has("kneeL"):
  # Shorten the stride of bulky creatures and keep the stance foot near the floor.
  chest.rotation.x=lerpf(chest.rotation.x,lean*.41,weight)
  chest.rotation.y+=beat*weight*(.145 if heavy else .098)
  chest.position.x+=cos(a)*(.068 if heavy else .034)*weight
  chest.position.y-=weight*(.021-.012*bob)
 else:
  chest.rotation.x+=lean*.31*weight
  chest.position.y+=.019*(1.-bob)*weight
  chest.rotation.y+=.073*beat*weight
  chest.rotation.z+=.039*cos(a)*weight
 for key in joints:
  var link=joints[key]
  var side=-1. if key.ends_with("L") else 1.
  var swing=side*beat
  var lift=maxf(0.,side*cos(a))
  match key:
   "legL","legR":
    link.rotation.x+=weight*run*((.33 if heavy else .43)*swing-.36*lift)
    link.position.y+=weight*(.066*maxf(0.,swing)+.028*lift)
   "kneeL","kneeR":
    link.rotation.x+=weight*run*.83*lift
   "armL","armR":
    link.rotation.x-=weight*(.29*swing*run+.09)
    link.rotation.z+=side*.091*weight
   "handL","handR":
    link.rotation.x+=weight*(.233*swing*run+.054*bob)
   "head":
    link.rotation.x-=weight*(.046*bob+.032)
    link.rotation.y-=weight*.085*beat
   "wingL","wingR":
    link.rotation.z+=side*weight*(.61 if flying else .17)*sin(a+.44)
   "tail":
    link.rotation.y+=weight*.35*sin(a-.73)
    link.rotation.x-=weight*.063*(1.+bob)
   "branchL","branchR":
    link.rotation.x+=.24*swing*weight
   "pageL","pageR":link.rotation.y+=.41*swing*weight
   "rollerL","rollerR":link.rotation.x+=.38*swing*weight
   "cap":link.rotation.z+=.18*weight*cos(a)
   "budL","budR":link.position.z+=.102*weight*swing
   _:
    if key.begins_with("foot"):
     var row=key.to_int()
     var bug=kind in ["obsidian_beetle","astral_weaver"]
     var group=(row in [5,12] if kind=="astral_weaver" else row==10 if bug else row<10)
     var phase=a+(PI if group else 0.)+(PI if side<0 else 0.)
     if kind=="astral_weaver":phase+=.19*row
     var up=maxf(0.,cos(phase))
     var reach=sin(phase)*run*weight
     if bug:
      link.rotation.y+=side*.26*reach
      link.rotation.z+=side*.18*up*weight
     else:
      link.rotation.x+=.43*reach
      link.position.y+=weight*(.094*up+.106*sin(phase)-.036*sin(phase)*sin(phase))
    elif key.begins_with("tendril"):
     var offset=key.to_int()*TAU/6.
     link.rotation.x+=weight*.32*sin(a+offset)
     link.rotation.z+=weight*.18*cos(a+offset)
