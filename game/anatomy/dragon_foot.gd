extends RefCounted

const Surface=preload("res://anatomy/indexed_surface.gd")
# Longitudinal stations: heel to webs. Units follow the unchanged ankle joint.
# Z, half breadth, dorsal height, plantar height, height of the arch medially.
const SOLE=[
 [-.247,.073,-.089,-.178,0.],[-.211,.131,-.009,-.211,0.],
 [-.162,.163,.077,-.236,0.],[-.091,.179,.116,-.236,0.],
 [-.017,.189,.132,-.229,.007],[.069,.197,.112,-.205,.031],
 [.147,.212,.081,-.193,.046],[.226,.233,.038,-.213,.031],
 [.299,.262,.015,-.230,.012],[.356,.283,.003,-.236,0.],
 [.414,.295,-.016,-.234,0.]]
# Medial, central and lateral rays. Absolute reach, splay, thickness.
const RAYS=[Vector3(.801,-.253,.954),Vector3(.879,.012,1.05),Vector3(.762,.267,.913)]
# Fraction of the ray, axis height, breadth and depth of pad or claw.
const DIGIT=[
 [.102,-.119,.097,.112],[.234,-.113,.098,.125],
 [.346,-.126,.091,.101],[.454,-.126,.09,.11],
 [.566,-.132,.083,.101],[.628,-.127,.074,.078],
 [.663,-.109,.064,.06],[.72,-.105,.056,.052],
 [.838,-.129,.039,.037],[.943,-.178,.018,.02]]
const CLAW_START=6

static func band(faces,a,b):
 for j in a.size():
  var k=(j+1)%a.size()
  faces.append_array([a[j],a[k],b[j],a[k],b[k],b[j]])

static func station(g,row,scale,arch):
 var upper=[]
 var lower=[]
 var split=smoothstep(.22,.416,row[0])
 for j in 13:
  var x=(j-6)/6.
  var edge=absf(x)
  var inner=maxf(-x,0.)
  var curve=pow(edge,2.4)
  var crest=pow(sin(j*PI*.25),2.)*split
  var roof=row[2]-(row[2]-row[3])*.297*curve
  # Carry the three extensor ridges over the metatarsal fan.
  roof+=split*(.049*crest-.021)
  roof+=.017*exp(-pow((row[0]-.274)/.071,2.))*cos(PI*x)*cos(PI*x)
  var sole=row[3]+.042*curve+row[4]*inner*arch
  sole+=split*(.023*(1.-crest)-.012*crest*curve)
  var z=row[0]-.028*edge*edge*smoothstep(.189,.4,row[0])
  var across=row[1]*x*lerpf(.939,.964,split)
  var shade=g.skin.lerp(g.light,.27*crest)
  upper.append(Surface.vertex(g,Vector3(across,roof,z)*scale,shade))
  lower.append(Surface.vertex(g,Vector3(across*.97,sole,z)*scale,g.skin.lerp(g.shade,.24)))
 var sides=[]
 for j in [0,12]:
  var point=g.vertices[upper[j]].lerp(g.vertices[lower[j]],.51)
  point.x=signf(point.x)*row[1]*absf(scale.x)
  sides.append(Surface.vertex(g,point,g.skin))
 lower.reverse()
 return upper+[sides[1]]+lower+[sides[0]]

# Two adjacent digits share the vertical edge in their web. Knuckles, pads
# and keratin use the same loops, so no claw shells cut into the toes.
static func digit(g,faces,index,web,scale):
 var ray=RAYS[index]
 var start=g.vertices[web[2]].z/scale.z
 var x0=(index-1)*.201
 var previous=web
 for i in DIGIT.size():
  var row=DIGIT[i]
  var t=row[0]
  var z=lerpf(start,ray.x,t)
  var x=lerpf(x0,ray.y,t)
  var ring=[]
  for j in 12:
   var a=TAU*(j-2)/12.
   var u=sin(a)
   var v=cos(a)
   var width=row[2]*ray.z
   var height=row[3]*ray.z
   var y=row[1]+height*v
   var shade=g.skin.lerp(g.light,.18*maxf(0.,v))
   if i>=CLAW_START:
    # Narrow dorsal keel, wider cutting edges, point descending to the floor.
    width*=1.-.33*v
    y+=.008*maxf(0.,v)*(1.-absf(u))
    shade=g.ink_colour().lerp(g.light,.073+.11*maxf(0.,v))
   else:
    # All three pads share the ground, including the shorter outside ray.
    var pad=smoothstep(.28,.92,-v)
    var plantar=[-.215,-.236,-.222,-.236,-.232,-.205][i]
    y=lerpf(y,plantar+.036*u*u,pad)
    var plate=[.10,.47,.03,.35,.15,.035][i]*maxf(v,0.)
    y+=plate*.021
    shade=g.skin.lerp(g.light,plate).lerp(g.shade,.47*pad)
   var p=Vector3(x+width*u,y,z-u*width*(ray.y-x0)*1.32)
   ring.append(Surface.vertex(g,p*scale,shade))
  band(faces,previous,ring)
  previous=ring
 var tip=Surface.vertex(g,Vector3(ray.y,-.219,ray.x)*scale,g.ink_colour())
 for j in 12:faces.append_array([tip,previous[j],previous[(j+1)%12]])

static func build(g,s):
 var p=g.p
 var weight=lerpf(1.,p.mass,.25)
 var scale=Vector3(s*p.foot/.495*weight,1.,p.foot/.495)
 var faces=PackedInt32Array()
 var last=[]
 for row in SOLE:
  var ring=station(g,row,scale,1.12 if p.female else 1.)
  if last.is_empty():
   var heel=Surface.vertex(g,Vector3(0,-.139,-.262)*scale,g.skin)
   for j in ring.size():faces.append_array([heel,ring[(j+1)%ring.size()],ring[j]])
  else:band(faces,last,ring)
  last=ring
 var joins=[last[27]]
 for j in [4,8]:
  var point=g.vertices[last[j]].lerp(g.vertices[last[26-j]],.55)
  point.z-=.022*scale.z
  joins.append(Surface.vertex(g,point,g.skin.lerp(g.shade,.33)))
 joins.append(last[13])
 for i in 3:
  var k=4*i
  var web=last.slice(k,k+5)+[joins[i+1]]+last.slice(22-k,27-k)+[joins[i]]
  digit(g,faces,i,web,scale)
 Surface.build_faces(g,faces,s<0)
 # Match the malleoli on the exposed part of the ankle collar.
 for i in g.vertices.size():
  var v=g.vertices[i]
  var contact=smoothstep(-.109,.035,v.y)*(1.-smoothstep(.119,.27,v.z))
  if contact<=0.:continue
  var radial=Vector3(v.x,0,v.z+.024).normalized()
  var n=g.normals[i]
  g.normals[i]=n.lerp(radial,contact*.87*smoothstep(.22,.74,n.dot(radial))).normalized()
 return g.finish()
