extends "res://anatomy/facets.gd"
# The origin is at the chin. Hair, ears and horns share the same cranial landmarks.
var p
var dragon
var beast
var stone
var dwarf
var demon
var skin
var light
var shade
var ink
var hair
var w
var snout

func _init(design):
 p=design
 dragon=p.race=="dragonkin"
 beast=p.race=="beastman"
 stone=p.race=="olongr"
 dwarf=p.race=="dwarf"
 demon=p.race=="demonkin"
 skin=p.skin
 light=p.light
 shade=p.shade
 ink=p.ink
 hair=p.hair
 w=p.skull
 snout=(.927 if dragon else [.704,.524,.726,.548][p.ear])*[1.,.945,1.043,1.07][p.v[11]]

func head():
 if p.shared_anatomy:
  var face=preload("res://anatomy/elf_face.gd") if p.elf else preload("res://anatomy/human_face.gd")
  face.new(self,p).build()
  return finish()
 if dwarf or demon or stone:
  preload("res://anatomy/kin_face.gd").new(self,p).build()
  return finish()
 preload("res://anatomy/wild_face.gd").new(self,p).build()
 return finish()

func marks(s):
 var mark=p.v[5]
 for i in 3:
  var a=Vector3(s*(.16+.053*i),.723,.369-.026*i)
  lock(a,a+Vector3(s*.057,.058,-.025),a+Vector3(s*.107,.075,-.094),.031 if mark!=2 else .017,hair if stone else shade)

# At tight bends a strand can turn faster than the width of its bevel.
# Give each face of a folded quad its own normal before smoothing.
func face(a:Vector3,b:Vector3,c:Vector3,tint:Color,out:Vector3,d=null):
 if centered_quads and d!=null:
  var left=(b-a).cross(c-a)
  var right=(c-a).cross(d-a)
  if left.dot(right)<.45*left.length()*right.length():
   var alt1=(b-a).cross(d-a)
   var alt2=(c-b).cross(d-b)
   if alt1.normalized().dot(alt2.normalized())>left.normalized().dot(right.normalized()):
    super.face(a,b,d,tint,out)
    super.face(b,c,d,tint,out)
   else:
    super.face(a,b,c,tint,out)
    super.face(a,c,d,tint,out)
   return
 super.face(a,b,c,tint,out,d)

func covered_style(style,covered,mode):
 if not covered:
  style.build()
 elif mode in ["band","hat","helm"]:
  var first=vertices.size()
  style.build()
  preload("res://head_fit.gd").tuck(self,first,mode)

# Paired xyz/radius samples in the same coordinates as the head.
var passages=PackedVector4Array()

func opening(a,b,r0,r1):
 passages.append(Vector4(a.x,a.y,a.z,r0))
 passages.append(Vector4(b.x,b.y,b.z,r1))

func crown(covered=false,armored=false,mode=""):
 centered_quads=true
 if p.shared_anatomy:
  var hair_type=preload("res://anatomy/elf_hair.gd") if p.elf else preload("res://anatomy/human_hair.gd")
  var style=hair_type.new(self,p)
  if p.elf:style.armored=armored
  covered_style(style,covered,mode)
  if p.beard in [2,3] or (p.beard==0 and p.age>0 and not p.elf):style.beard()
  return null if vertices.is_empty() else finish()
 if dragon or demon:horns(covered and mode=="",mode!="")
 var hair_start=vertices.size()
 if dragon or stone:
  var first=vertices.size()
  spires(covered,mode!="")
  if mode=="hood" and not stone:preload("res://head_fit.gd").under_hood(self,first)
 else:
  var style=preload("res://anatomy/kin_hair.gd").new(self,p)
  covered_style(style,covered,mode)
  if dwarf and p.beard!=1:style.beard()
 if beast and not vertices.is_empty():
  var fit=preload("res://anatomy/ear_clearance.gd")
  var ears=[]
  for side in [-1,1]:
   var probe=preload("res://anatomy/facets.gd").new()
   var f=preload("res://anatomy/wild_face.gd").new(probe,p)
   f.cat=p.feline
   f.undercoat=skin
   f.pinna(side)
   ears.append(fit.bounds(Transform3D(Basis.from_scale(Vector3(side,1,1)),Vector3.ZERO)*probe.vertices))
  fit.trim(self,ears)
 if demon:preload("res://anatomy/demon_features.gd").comb(self,hair_start)
 if vertices.is_empty():return null
 return finish()

func horns(covered,allow_ports):
 var style=p.ear
 var base=hair if dragon else Color("42303a").srgb_to_linear()
 var end=base.lerp(Color("e5c597").srgb_to_linear(),.683 if dragon else .461)
 var scale=[1.,.71,1.18,1.][p.v[14]]*(.79 if covered else 1.)
 for s in [-1,1]:
  var origin=Vector3(s*w*.741,.792,.205 if demon else .044)
  var path=[origin]
  var radii=[.131]
  var colors=[skin]
  # Dragon horns follow the occipital crest. Demon horns turn out
  # from the temples and leave negative space beside the ears.
  var points
  if dragon:
   points=[
    [[.11,.056,-.105],[.197,.088,-.281],[.267,.128,-.477],[.328,.218,-.688],[.356,.316,-.842],[.337,.449,-.942]],
    [[.132,.058,-.068],[.273,.109,-.177],[.442,.151,-.295],[.59,.231,-.366],[.683,.338,-.427],[.737,.482,-.53]],
    [[.097,.099,-.078],[.149,.222,-.192],[.193,.347,-.336],[.203,.426,-.501],[.165,.529,-.638],[.113,.675,-.724]],
    [[.086,.041,-.133],[.142,.092,-.304],[.19,.114,-.513],[.163,.091,-.748],[.114,.137,-.941],[.058,.214,-1.136]]][style]
  else:
   points=[
    [[.133,.096,-.059],[.284,.146,-.197],[.404,.06,-.322],[.478,-.13,-.338],[.471,-.267,-.192],[.433,-.239,.012]],
    [[.129,.071,-.042],[.243,.163,-.139],[.417,.209,-.197],[.559,.267,-.177],[.674,.377,-.119],[.727,.518,-.068]],
    [[.066,.118,-.031],[.109,.261,-.124],[.097,.39,-.149],[.019,.499,-.123],[-.018,.608,-.04],[.027,.69,.048]],
    [[.106,.084,-.082],[.224,.139,-.223],[.298,.119,-.424],[.333,.122,-.617],[.324,.215,-.796],[.266,.343,-.927]]][style]
  for i in points.size():
   var a=points[i]
   if p.v[14]==3 and s==1 and i==3:break
   path.append(origin+Vector3(s*a[0],a[1],a[2])*scale)
   var radius=[.148,.123,.092,.057,.024,.002][i] if dragon else [.129,.107,.081,.061,.033,.002][i]
   radii.append(radius*sqrt(scale))
   colors.append(base.lerp(end,(i/5.)**2))
  if demon:
   preload("res://anatomy/demon_features.gd").horn(self,path,radii,colors,allow_ports)
   continue
  # Cross sections follow the tangent of the horn. Slightly wider
  # collars interrupt the lower third without separate floating rings.
  var curve=[origin]
  var widths=[.146]
  var tones=[skin]
  for i in range(1,path.size()):
   for u in [.183,.31,.53,.69,.832,1.]:
    var a=path[maxi(i-2,0)]
    var b=path[mini(i+1,path.size()-1)]
    curve.append(path[i-1].cubic_interpolate(path[i],a,b,u))
    var band=(.063 if dragon else .119)*maxf(0.,1.22-.246*i)
    var relief=1.+band*sin(TAU*(u-.21))
    widths.append(lerpf(radii[i-1],radii[i],u)*relief)
    var tone=colors[i].darkened(.173 if u==.31 and i<4 else 0.)
    tones.append(tone.lerp(skin,.336) if i==1 and u<.6 else tone)
  if allow_ports:
   var ratio=.94 if dragon else 1.03
   for j in range(6,curve.size(),6):
    opening(curve[j-6],curve[j],widths[j-6]*ratio,widths[j]*ratio)
  sweep(curve,widths,tones,.742 if dragon else .946,12 if dragon else 16,Vector3.BACK)

# Unequal, bevelled prisms. The cross section is perpendicular to the
# growth axis and the termination has a single offset apex.
func crystal(root,tip,radius,tint,twist,allow_ports):
 var axis=(tip-root).normalized()
 var x=axis.cross(Vector3.RIGHT).normalized()
 var z=x.cross(axis)
 var old=[]
 var prev=root
 for i in 3:
  var ring=[]
  var q=root.lerp(tip,[0.,.383,.749][i])
  for j in 6:
   var a=j*TAU/6.+twist
   var scale=radius*[.829,1.,.743][i]*(1.+.136*sin(j*3.76+twist))
   ring.append(q+scale*(x*sin(a)+z*cos(a)))
  # A narrow bevel catches light without rounding the crystal facets.
  var bevel=[]
  for j in ring.size():
   bevel.append(ring[j].lerp(ring[j-1],.103))
   bevel.append(ring[j].lerp(ring[(j+1)%ring.size()],.103))
  ring=bevel
  if old:link(old,ring,q.lerp(prev,.5),tint.darkened(.243 if i==1 else .043))
  else:cap(ring,q,shade,-axis)
  prev=q
  old=ring
 cap(old,tip,tint.lerp(p.light,.176),axis)
 if allow_ports:
  # For a prism the final component holds its facet orientation.
  opening(root,tip,radius,twist)

func spires(covered,allow_ports):
 var cut=p.cut
 if cut==15:return
 var tall=[.234,.09,.401,.26][p.ear]*(.389 if covered and not (stone and allow_ports) else 1.)*[1.,.616,1.34,.901][p.v[14]]
 var count=5+2*(cut%4)
 var tint=hair.lerp(skin,.43 if dragon else .213)
 if stone:
  # Crystalline crown: grow out of the forehead plane, then turn the
  # lateral shards back towards the nape in progressively darker tiers.
  for i in count:
   var u=2.*i/(count-1)-1.
   var root=Vector3(w*.892*u,.823-.207*u*u,.204-.174*u*u)
   var h=(.211+tall+.064*(cut/4))*(.811+.27*cos(4.54*i+cut))*(1.-.361*absf(u))
   var drift=u*(.161+.046*(cut%4))+.09*int(p.ear==3)
   if p.v[14]==3 and i==1:h*=.54
   var tip=root+Vector3(drift,h,-.153-.17*absf(u))
   crystal(root,tip,.151-.038*absf(u),tint.lerp(skin,.32*absf(u)),u,allow_ports)
   var back=root-Vector3.BACK*.227
   crystal(back,back+Vector3(drift*.816,h*.806,-.473),.185,tint.lerp(skin,.672),u+.44,allow_ports)
  for s in [-1,1]:
   for i in 4:
    var root=Vector3(s*w*.839,.675-.088*i,-.064)
    crystal(root,root+Vector3(s*(.19-.018*i),.164-.086*i,-.459),.135,
     tint.lerp(skin,.362+.123*i),.18*i,allow_ports)
  return
 # Broad axial crest with shorter flank scutes. Each root follows the
 # cranial dome. The blades progressively lean back along the neck.
 sweep([Vector3(0,.945,-.102),Vector3(0,.859,-.361),
  Vector3(0,.626,-.489),Vector3(0,.388,-.477),Vector3(0,.208,-.33)],
  [.087,.139,.116,.094,.038],skin.lerp(tint,.312),.933,7,Vector3.RIGHT)
 for i in count:
  var u=float(i)/(count-1)
  var root=Vector3(0,.852+.049*sin(PI*u)-.39*pow(u,3.),.284-.734*u)
  var h=(.207+tall+.057*(cut/4))*(1.-.491*u)*(.878+.169*cos(4.*i+cut))
  var end=root+Vector3(.034*sin(i*2.7),h-.207*u,-.262-.25*u-.061*(cut%3))
  if p.v[14]==3 and i==1:end=root.lerp(end,.564)
  sweep([root,root.lerp(end,.406)+Vector3.UP*.054,root.lerp(end,.748),end],
   [.141,.129,.077,.001],[shade,skin.lerp(tint,.507),tint,hair],.589,6,Vector3.RIGHT)
 for s in [-1,1]:
  for i in 5:
   var root=Vector3(s*(.158+i*.042),.829-.056*i,.165-.104*i)
   var tip=root+Vector3(s*(.161+.041*i),.214-.057*i,-.591+.068*sin(i+cut))
   sweep([root,root.lerp(tip,.432)+Vector3.UP*.064,tip],[.124,.111,.002],
    [skin,skin.lerp(tint,.561),tint],.741,6,Vector3.RIGHT)

func braid(start,delta,radius):
 for i in 7:
  var a=start+delta*i/7.
  var b=start+delta*(i+1)/7.
  var x=Vector3.RIGHT*(1. if i%2 else -1.)*radius*.54
  var r=radius*(1.-.051*i)
  sweep([a-x,a.lerp(b,.453),b+x],[r*.71,r,r*.65],hair.lerp(ink,.133*(i%2)),.742,6)
 var tip=start+delta
 sweep([tip,tip+Vector3.DOWN*.06],[radius*.76,radius*.665],p.seam,.855,7)
 lock(tip+Vector3.DOWN*.039,tip+Vector3.DOWN*.134,tip+Vector3(.028,-.243,.01),radius*.835,hair)
