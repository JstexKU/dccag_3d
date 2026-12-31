extends RefCounted

# The same indexed cage and ankle pivot on both sides. Fit the heel and
# metatarsal widths independently, keeping the plantar contacts at y=-.236.
const Cage=preload("res://anatomy/human_foot_data.gd")

# Studio Foot - Stylized: five contiguous distal regions and four web
# strips. Indices refer to the cage, before reflection and nail projection.
const TOES=[Vector2i(194,235),Vector2i(235,276),Vector2i(279,320),Vector2i(320,361),Vector2i(361,402)]
const WEB_X=[-.045,.039,.106,.164]

# A soft limit on each side avoids flattening the toe walls against
# the dividing plane. The three shared vertices stay on the web itself.
static func separate_toes(index,x):
 if index>=420 and index<432:return WEB_X[(index-420)/3]
 if index<194 or index>=402:return x
 const GAP=.004
 const SOFTNESS=.009
 for digit in TOES.size():
  if index<TOES[digit].x or index>=TOES[digit].y:continue
  if digit>0:
   var lower=WEB_X[digit-1]+GAP
   x=.5*(x+lower+Vector2(x-lower,SOFTNESS).length())
  if digit<4:
   var upper=WEB_X[digit]-GAP
   x=.5*(x+upper-Vector2(x-upper,SOFTNESS).length())
  break
 return x

# Length, toe spread, dorsal pad height and claw reach in coat order.
const PAW=[[.935,1.15,.048,1.05],[.874,1.105,.038,.72],
 [.957,1.063,.033,.94],[.898,1.205,.054,.88]]

static func build(g,s):
 var p=g.p
 var length=1.008 if p.female else 1.024
 var width=p.foot/.4176
 var heel=.88 if p.female else .84
 var heel_z=-.252
 if p.elf:
  # Preserve the old elf footprint around the ankle, in head units.
  length=1.098
  heel_z=-.273
  width*=1.022 if p.female else 1.018
  heel=.855 if p.female else .827
 var beast=p.race=="beastman"
 var paw=PAW[p.ear] if beast else []
 var clawed=p.race=="demonkin" or beast
 if clawed:
  # Leave room for the free claw past the toe pad.
  length=.963 if p.female else .978
  heel_z=-.246
  heel=.89 if p.female else .861
 if beast:
  length=paw[0]*(.986 if p.female else 1.)
  heel_z=-.228
  heel=.91 if p.female else .895
 var dwarf=p.race=="dwarf"
 if dwarf:
  # Short forefoot and broad calcaneus around the existing ankle pivot.
  length=.927 if p.female else .949
  heel_z=-.246
  heel=.954 if p.female else .938
 var soft=clampf((p.mass-.89)/.35,0.,1.)
 var sole=p.skin.lerp(Color("cf7b69").srgb_to_linear(),.11)
 for i in range(0,Cage.POINTS.size(),3):
  var x=Cage.POINTS[i]*.00001
  x=separate_toes(i/3,x)
  var h=Cage.POINTS[i+1]*.00001
  var t=Cage.POINTS[i+2]*.00001
  var front=smoothstep(.22,.69,t)
  var ankle=smoothstep(.248,.447,h)
  var lateral=lerpf(heel,1.,front)+.036*soft
  # The first metatarsal follows the medial arch. Align the toe fan
  # under the shin without straightening the asymmetric heel.
  var medial=1.-smoothstep(-.123,.059,x)
  var arch=exp(-pow((t-.404)/.159,2.))*medial
  var lift=arch*(.043-.019*soft)*(1.-smoothstep(.056,.263,h))
  if p.elf or clawed:
   lift+=arch*.012*(1.-smoothstep(.085,.29,h))
   lateral*=1.-.048*exp(-pow((t-.404)/.146,2.))
  var pad=lerpf(.01555,.0058,smoothstep(.19,.62,t))
  var y=(h-pad)*(.925 if p.female else .973)+lift
  y+=.012*front*smoothstep(.06,.206,h)*(1.-smoothstep(.58,.8,t))
  if p.elf or clawed:
   # Carry the instep up to the front of the ankle without lifting
   # the ball or widening the tip of the buried socket.
   var rise=exp(-pow((t-.388)/.131,2.))*smoothstep(.078,.204,h)
   y+=.024*rise*(1.-ankle)
  if dwarf:
   # Reinforce the heel pad and lateral border, leaving the medial arch free.
   var mid=exp(-pow((t-.404)/.154,2.))
   lateral*=1.+.041*mid*(1.-medial)+.068*ankle
   y+=.014*mid*medial*(1.-smoothstep(.064,.208,h))
   var dorsum=smoothstep(.04,.177,h)*(1.-ankle)
   y+=dorsum*(.021+.019*mid)
  if beast:
   var fan=smoothstep(.42,.79,t)
   lateral*=lerpf(1.,paw[1],fan)
   y+=paw[2]*smoothstep(.024,.102,h)*smoothstep(.34,.71,t)
   y+=.014*arch*(1.-smoothstep(.05,.18,h))
  var z=t*length+heel_z+.042*ankle
  var dx=(x-.033*front+.012*ankle)*width*lateral
  # Hide the cut plane inside the ankle throughout plantar flexion.
  # The blend starts above the calcaneus and leaves the instep intact.
  y-=.085*ankle
  dx*=1.-.39*ankle
  z=lerpf(z,-.018,.53*ankle)
  if clawed:
   # Blend the heel into the Achilles tendon and round the buried
   # socket about the ankle pivot without moving the plantar pads.
   var rise=smoothstep(.096,.224,h)*(1.-smoothstep(.247,.382,h))
   z+=.032*rise*(1.-smoothstep(.0,.194,t))
   var cuff=smoothstep(.17,.316,h)*(1.-smoothstep(.318,.46,h))
   var axis=Vector2(dx,z+.022)
   var radial=axis.normalized()*p.foot*.318
   var contact=axis.lerp(radial,.49*cuff)
   dx=contact.x
   z=contact.y-.022
  var v=Vector3(s*dx,maxf(.0,y)-.236,z)
  g.vertices.append(v)
  g.normals.append(Vector3.ZERO)
  var tone=sole.lerp(p.skin,smoothstep(.023,.096,h))
  if beast:
   var pads=(1.-smoothstep(.019,.059,h))*maxf(front,1.-smoothstep(.17,.34,t))
   tone=tone.lerp(p.shade,.72*pads)
  g.colours.append(tone)
  g.uv.append(Vector2.ZERO)
 var triangles=claws(g,s) if clawed else Cage.TRIANGLES
 preload("res://anatomy/indexed_surface.gd").build_faces(g,triangles,s<0)
 for i in g.vertices.size():
  var v=g.vertices[i]
  var n=g.normals[i].normalized()
  var radial=Vector3(v.x,.0,v.z+.024).normalized()
  var blend=smoothstep(-.123,.013,v.y)*smoothstep(.2,.8,n.dot(radial))
  g.normals[i]=n.lerp(radial,.84*blend).normalized()
 if clawed:return g.finish()
 # Project each nail to the dorsal surface of its own distal phalanx.
 for nail in 5:
  var prev=[]
  for j in 4:
   var row=[]
   for k in 5:
    var i=((nail*4+j)*5+k)*5
    var a=g.vertices[Cage.NAILS[i]]
    var b=g.vertices[Cage.NAILS[i+1]]
    var c=g.vertices[Cage.NAILS[i+2]]
    var point=a+(b-a)*Cage.NAILS[i+3]*.00001+(c-a)*Cage.NAILS[i+4]*.00001
    point.y+=.003-.000325*(k-2)*(k-2)
    row.append(point)
   if j:g.ribbon(prev,row,p.skin.lerp(p.light,.42 if j<3 else .65),Vector3.UP)
   prev=row
 return g.finish()

# Extrude the existing distal fans. Each directed edge opposite the tip
# keeps its winding and shares its new corner with the next triangle.
const TIPS=[232,273,317,358,399]
const REACH=[.057,.052,.045,.04,.033]
const DRIFT=[-.014,-.001,-.003,-.002,0.]
static func claws(g,s):
 var reach_scale=PAW[g.p.ear][3] if g.p.race=="beastman" else 1.
 var faces=[]
 var corners={}
 var horn=g.p.shade.darkened(.46)
 for i in range(0,Cage.TRIANGLES.size(),3):
  var tri=[Cage.TRIANGLES[i],Cage.TRIANGLES[i+1],Cage.TRIANGLES[i+2]]
  var j=0
  while j<3 and not tri[j] in TIPS:j+=1
  if j==3:
   faces.append_array(tri)
   continue
  var tip=tri[j]
  var a=tri[(j+1)%3]
  var b=tri[(j+2)%3]
  var digit=TIPS.find(tip)
  var center=g.vertices[tip]
  center.x+=s*DRIFT[digit]
  for k in [a,b]:
   if corners.has(k):continue
   corners[k]=g.vertices.size()
   var base=center.lerp(g.vertices[k],.73)
   base.z=center.z+.004
   # A low arched ridge keeps the hooked tip above the plantar envelope.
   var ridge=center.lerp(base,.56)+Vector3(0.,.004,REACH[digit]*reach_scale*.48)
   for point in [base,ridge]:
    g.vertices.append(point)
    g.colours.append(horn)
    g.uv.append(Vector2.ZERO)
    g.normals.append(Vector3.ZERO)
  var x=corners[a]
  var y=corners[b]
  faces.append_array([a,b,y,a,y,x,x,y,y+1,x,y+1,x+1,x+1,y+1,tip])
 for digit in 5:
  var tip=TIPS[digit]
  var reach=REACH[digit]*reach_scale
  g.vertices[tip]+=Vector3(s*DRIFT[digit],-.235*reach,reach)
  g.colours[tip]=horn.lightened(.064)
 return faces
