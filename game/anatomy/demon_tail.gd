extends RefCounted

# Longitudinal position, half breadth and half thickness in head units.
# The same sections loft a spade, lancet, broad barb or chipped blade.
const TIPS=[
 [[.033,.046,.039],[.071,.103,.047],[.106,.163,.051],[.151,.155,.056],[.225,.115,.047],[.31,.064,.03],[.413,.012,.008]],
 [[.037,.041,.037],[.077,.058,.042],[.111,.079,.046],[.154,.083,.045],[.212,.062,.032],[.264,.038,.023],[.333,.009,.007]],
 [[.035,.059,.041],[.078,.155,.051],[.112,.206,.061],[.171,.184,.068],[.243,.13,.052],[.343,.08,.037],[.482,.014,.009]],
 [[.033,.046,.039],[.071,.11,.047],[.106,.158,.051],[.151,.149,.055],[.213,.118,.049],[.265,.085,.043],[.298,.066,.032]]]

static func build(g,swept=false):
 var p=g.p
 if not p.is_tail:return null
 var length=[1.,1.16,.711][p.v[15]]
 var kind=p.v[14]
 var depth=(.429 if p.female else .485)*.943*lerpf(1.,p.mass,.824)
 var base=Vector3(0,.286,-depth+.101)
 var path=[]
 # Exit behind the pelvis before descending. The return curve lifts the
 # blade away from the legs even on the short preset.
 var bend=Vector3(.32,-1.69,-1.08)
 for i in 17:
  path.append(base+length*Vector3.ZERO.bezier_interpolate(
   Vector3(0,-.016,-.722),Vector3(.26,-1.65,-.498),bend,i/16.))
 for i in range(1,17):
  path.append(base+length*bend.bezier_interpolate(
   Vector3(.38,-1.73,-1.662),Vector3(-.263,-1.097,-1.91),Vector3(-.58,-.06,-2.047),i/16.))
 # Bend each link at its parent instead of stretching vertices based on
 # depth. Leave the first four intervals embedded in the pelvis unchanged.
 if swept:
  var rest=path.duplicate()
  for i in range(5,path.size()):
   var bend_weight=smoothstep(4.,24.,i)
   var link=rest[i]-rest[i-1]
   path[i]=path[i-1]+link.rotated(Vector3.UP,.64*bend_weight).rotated(Vector3.RIGHT,.16*bend_weight)
 var old=[]
 var across=Vector3.RIGHT
 var forward=Vector3.ZERO
 var first=g.vertices.size()
 for i in path.size():
  var u=i/32.
  var center=path[i]
  var prev=path[maxi(0,i-1)]
  forward=(path[mini(32,i+1)]-prev).normalized()
  across=across.slide(forward).normalized()
  if i>24:across=across.rotated(forward,-.073)
  var radius=.038+.052*pow(1.-u,1.12)+.047*exp(-pow(u/.121,2.))
  radius*=1.+(p.mass-1.)*.37*(1.-u)
  var ring=[]
  for k in 12:
   var a=TAU*k/12.
   ring.append(center+radius*(across*cos(a)+forward.cross(across)*sin(a)))
  var tone=g.skin.lerp(g.shade,.24*smoothstep(.72,1.,u))
  if not i:g.cap(ring,center,tone,-forward)
  else:g.link(old,ring,(center+prev)*.5,tone)
  old=ring
 g.soften(first,.86)
 # Continue the last shaft ring without an internal cap or separate spike.
 var tip=path[-1]
 var prev=tip
 var normal=forward.cross(across)
 for i in TIPS[kind].size():
  var section=TIPS[kind][i]
  var center=tip+forward*section[0]
  var ring=[]
  for k in 12:
   var a=TAU*k/12.
   var x=cos(a)
   var z=sin(a)
   var barb=[.068,.009,.095,.064][kind]*[.14,.66,1.,.51,.18,0.,0.][i]
   var offset=-barb*pow(absf(x),4.)
   if kind==3:offset+=.032*x*smoothstep(3.,6.,i)
   ring.append(center+forward*offset+across*x*section[1]+normal*signf(z)*pow(absf(z),1.6)*section[2])
  var tone=g.skin.lerp(g.shade,.28+.41*i/6.)
  g.link(old,ring,(prev+center)*.5,tone)
  old=ring
  prev=center
 g.cap(old,prev+forward*(.006 if kind==3 else .018),g.shade,forward)
 return g.finish()
