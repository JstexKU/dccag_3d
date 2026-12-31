extends RefCounted

# Saved v[15] remains standard / long / short / absent. Arc length is in head units.
const PROFILES=[
 {"length":4.72,"courses":10,"girth":.438,"taper":1.16,"keel":.38,"drop":.92,"lift":.86,"turn":.91},
 {"length":5.83,"courses":13,"girth":.372,"taper":1.235,"keel":.20,"drop":1.07,"lift":1.26,"turn":1.29},
 {"length":3.55,"courses":8,"girth":.461,"taper":.90,"keel":.73,"drop":.73,"lift":.46,"turn":.52}]
const Surface=preload("res://anatomy/indexed_surface.gd")
# Dorsal ridge, shoulder of each shield, lateral fold, flank and ventral plates.
const ARC=[0.,.19,.47,.81,1.21,1.61,1.98,2.24,2.40,2.79,PI]
const COUNT=20
const RIDGE=[1.,.42,.09,.0,.0,.0,.0,.0,.0,.0,.0]
const FOLD=[.0,.058,.094,-.046,.147,.124,.063,-.043,.038,.057,.086]
const SHIFT=[.22,.101,-.12,-.236,.05,.185,.0,-.212,-.17,.02,.122]
const PHASE=[0.,.36,.74,.91]
const RELIEF=[0.,.28,1.,.39]

static func direction(t,profile,posed):
 var pitch=-.182-profile.drop*smoothstep(.04,.40,t)
 pitch+=(profile.drop+profile.lift)*smoothstep(.41,.99,t)
 var yaw=-.135*smoothstep(.07,.38,t)+profile.turn*smoothstep(.29,.98,t)
 if posed:yaw-=1.12*smoothstep(maxf(.16,.86/profile.length),.88,t)
 return Vector3(sin(yaw)*cos(pitch),sin(pitch),-cos(yaw)*cos(pitch))

# Each transverse row runs through the keel and both flanks, down to the
# underside. Chevron and crest are part of the skin even at full flexion.
static func section(g,frame,profile,t,phase,spacing,mass):
 var reach=t*profile.length
 var base=1.-smoothstep(-.087,.736,reach)
 var relief=RELIEF[phase]
 var fade=smoothstep(.22,.71,reach)*(1.-smoothstep(.83,.993,t))
 var r=(.013+profile.girth*pow(1.-t,profile.taper))*lerpf(mass,1.,t)
 r=lerpf(.286*mass,r,smoothstep(.22,.80,reach))
 var ink=g.skin.lerp(g.shade,.53)
 var horn=g.skin.lerp(g.p.hair,.74)
 var scale=g.skin.lerp(g.light,.63)
 for j in COUNT:
  var k=mini(j,COUNT-j)
  var angle=ARC[k]*(1. if j<=COUNT/2 else -1.)
  var x=sin(angle)
  var y=cos(angle)
  var ridge=RIDGE[k]
  var fold=FOLD[k]
  var shift=SHIFT[k]
  var width=1.+.055*y-.33*base
  var height=.966+(.11 if y>0. else -.84)*base
  var emboss=relief*fade
  var local=Vector3(x*width,y*height,0.)*(1.+fold*emboss)
  # Flatten the underside over the swinging femurs. The upper seat
  # falls away earlier to carry the line of the lumbar spine.
  local.y+=.112*(1.-smoothstep(.0,.48,reach))
  local.y-=maxf(y,0.)*.223*exp(-pow((reach-.393)/.238,2.))
  local.y-=.162*smoothstep(.45,.97,reach)
  local.y+=ridge*profile.keel*emboss
  local.y*=lerpf(.58,1.,smoothstep(.0,.68,reach))
  var along=spacing*fade*(shift+.081*ridge*relief)
  var tone=g.skin
  if k<=2:
   tone=ink.lerp(horn if k<2 else scale,.08+.9*relief)
  elif k<=6:
   tone=g.shade.lerp(scale,.18+.69*relief) if k!=3 else ink
  elif k>=8:
   tone=g.skin.lerp(g.light,.48+.49*relief)
  else:
   tone=ink
  Surface.vertex(g,frame*(local*r+Vector3.BACK*along),g.skin.lerp(tone,lerpf(.18,1.,fade)))

# Split only the shading of the short return bevel. Its two edge loops
# coincide with the adjoining skin in both morph targets.
static func bevels(g,rows):
 for row in rows.size():
  if rows[row].y!=2.:continue # The crest of each plate.
  var weight=.80*(1.-smoothstep(.72,.98,rows[row].x))
  var offset=g.vertices.size()
  var band=PackedInt32Array()
  for i in range(COUNT*2):
   var original=row*COUNT+i
   var tint=g.colours[original].darkened(.159*weight)
   Surface.vertex(g,g.vertices[original],tint)
   g.uv[-1]=g.uv[original]
  for i in range(row*COUNT*6,(row+1)*COUNT*6):
   band.append(g.indices[i]-row*COUNT)
  # Recompute the bevel normals without neighbouring faces.
  var old_size=g.indices.size()
  Surface.build_faces(g,band,false,offset)
  for i in band.size():
   g.indices[row*COUNT*6+i]=g.indices[old_size+i]
  g.indices.resize(old_size)
  for i in range(COUNT*2):
   var n=g.normals[row*COUNT+i]
   g.normals[offset+i]=n.lerp(g.normals[offset+i],weight).normalized()

static func build(g,posed=false):
 if not g.p.is_tail:return null
 var profile=PROFILES[g.p.v[15]]
 var mass=lerpf(.94,1.10,clampf((g.p.mass-.89)/.35,0.,1.))*(.946 if g.p.female else 1.)
 # The game fits the second pelvic ring to the active body shape.
 # Keep the first three cross sections shared under the belt.
 var depth=g.torso_depth()*(.967 if g.p.female else .953)
 var seat=g.p.Shape.trunk(g.p,Vector3(0,.044,-.052-depth),0.,-1.,g.length)
 var root=seat+Vector3.BACK*.04
 # Reserve space below the waist for the dorsal ridge on heavy frames.
 root.y=seat.y+.115
 var point=root
 var rows=[Vector3.ZERO,Vector3(.172/profile.length,0,0),Vector3(.346/profile.length,0,0)]
 var start=.522/profile.length
 for i in profile.courses:
  var a=1.-(1.-start)*pow(1.-float(i)/profile.courses,1.18)
  var b=1.-(1.-start)*pow(1.-float(i+1)/profile.courses,1.18)
  for phase in PHASE.size():
   rows.append(Vector3(lerpf(a,b,PHASE[phase]),phase,(b-a)*profile.length))
 var last=0.
 var triangles=PackedInt32Array()
 for i in rows.size():
  var t=rows[i].x
  var fixed=i<3
  var shape=PROFILES[0] if fixed else profile
  var u=t*profile.length/shape.length
  # The same link lengths and section order feed both poses of Sweep.
  point+=direction((last+t)*.5*profile.length/shape.length,shape,posed)*(t-last)*profile.length
  last=t
  var tangent=direction(u,shape,posed)
  var side=tangent.cross(Vector3.UP).normalized()
  var frame=Transform3D(Basis(side,side.cross(tangent),tangent),point)
  section(g,frame,shape,u,int(rows[i].y),rows[i].z,mass)
  # Studio reads the sway weight from UV.y. Use arc length, since
  # the flexible tip can curl back towards the pelvis in Z.
  var weight=0. if fixed else smoothstep(.346,profile.length,t*profile.length)
  for j in COUNT:g.uv[i*COUNT+j]=Vector2(-1.,weight)
  if i==0:continue
  for j in COUNT:
   var a=(i-1)*COUNT+j
   var b=(i-1)*COUNT+(j+1)%COUNT
   triangles.append_array([a,a+COUNT,b,b,a+COUNT,b+COUNT])
 var end=g.vertices.size()
 Surface.vertex(g,root+Vector3.UP*.044,g.skin)
 Surface.vertex(g,point+direction(1.,profile,posed)*.047,g.skin)
 g.uv[end]=Vector2(-1.,0.)
 g.uv[end+1]=Vector2(-1.,1.)
 for j in COUNT:
  var k=(j+1)%COUNT
  triangles.append_array([end,j,k,end+1,end-COUNT+k,end-COUNT+j])
 Surface.build_faces(g,triangles,false)
 bevels(g,rows)
 return g.finish()
