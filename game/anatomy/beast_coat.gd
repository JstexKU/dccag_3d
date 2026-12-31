extends RefCounted

# Fullness at the scruff, shoulder length, pale throat, dark dorsal stripe.
const COAT=[
 [1.,.51,.64,.56],
 [.31,.23,.36,.19],
 [.68,.34,.81,.41],
 [.87,.46,.54,.35]
]

static func tint(g,v,profile,neck):
 var front=smoothstep(.03,.24,v.z)
 var back=1.-smoothstep(-.32,.0,v.z)
 var width=absf(v.x)/g.breadth
 var center=1.-smoothstep(.08,.72,width)
 var bib=profile[2]*front*center
 var saddle=profile[3]*back*(.35+.65*center)
 if not neck:
  bib*=smoothstep(-.43+.4*width,.12,v.y)
  saddle*=smoothstep(-.71+.49*width,.12,v.y)
 var cream=Color("ecd8ba").srgb_to_linear()
 return g.skin.lerp(cream,.64*bib).lerp(g.p.hair,saddle)

static func torso(g,neck_start):
 var profile=COAT[g.p.ear]
 for i in g.vertices.size():
  if g.colours[i]!=g.skin:continue
  var v=g.vertices[i]-Vector3.UP*g.length
  if v.y<-.78:continue
  g.colours[i]=tint(g,v,profile,i>=neck_start)
 var hull=TriangleMesh.new()
 var faces=PackedVector3Array()
 for i in g.indices:
  faces.append(g.vertices[i])
 hull.create_from_faces(faces)
 var start=g.vertices.size()
 var old=[]
 var bulk=profile[0]
 var depth=lerpf(.449,.568,(g.p.mass-.89)/.35)*(.978 if g.p.female else 1.)
 var r=g.p.skull*(.571 if g.p.female else .677)
 for j in range(-12,13):
  var t=j/12.
  var u=absf(t)
  var arch=1.-u*u
  var wave=[1.,.55,.13,.47,.86,.39,.09,.48,.73,.32,.11,.44,.17][absi(j)]
  var x=t*g.breadth
  var z=-depth*(1.-.41*u*u)
  var y=g.length

  var drop=profile[1]*(.49+.59*wave)*(1.-.57*u)+.036
  if g.p.female:drop=minf(drop*.54,y*.084*(.7+.3*wave))
  var tip=y-drop
  var ring=[Vector3(t*r*.74,y+.248,-r*.55*arch)]
  var rim=.082*bulk*(.49+.51*wave)*(1.-.6*u)
  for row in [[t*r*.91,y+.322-.084*u,.51],[x*.636,y+.134-.056*u,1.],
   [x*.799,y+.018-.018*u,1.],[x*.855,tip,.06]]:
   var q=Vector3(row[0],row[1],0.)
   var hit=hull.intersect_segment(q+Vector3.FORWARD,q)
   var depth_at=hit.position.z if not hit.is_empty() else z*.49
   ring.append(q+Vector3.BACK*(depth_at-rim*row[2]))
  ring.append(Vector3(x*.66,y-.024,z*.38))
  var tone=g.skin.lerp(g.p.hair,profile[3]*(.54+.46*wave))
  var mid=ring[2].lerp(ring[5],.53)
  if old:
   for k in 6:
    var a=old[k-1]
    var b=old[k]
    var c=ring[k]
    var d=ring[k-1]
    g.face(a,b,c,tone,(c-a).cross(b-a),d)
  else:g.cap(ring,mid,tone,Vector3.LEFT)
  if j==12:g.cap(ring,mid,tone,Vector3.RIGHT)
  old=ring
 g.soften(start,.83)

static func arm(g,s,d):
 var profile=COAT[g.p.ear]
 for i in g.vertices.size():
  var v=g.vertices[i]
  var across=v.x*s/d
  var along=-v.y/d
  var back=-v.z/d
  var tuft=sin(8.*back+along*1.35)
  var area=smoothstep(-.27,.64,across)*smoothstep(-.93,-.29,along)
  var fall=1.-smoothstep(.12,1.31+profile[1]+tuft*.29,along)
  var weight=area*fall*profile[0]
  g.vertices[i]+=Vector3(s*.041,-.021,-.016)*weight*(1.+.27*tuft)
  g.colours[i]=g.colours[i].lerp(g.p.hair,weight*.42)

# Keep the dorsal crest in the same sections as the extensors.
static func forearm(g,s):
 var u=g.p.arm
 var f=g.forearm
 var w=g.p.palm*.329
 var bulk=COAT[g.p.ear][0]
 var profile=func(v,x,z,_radius):
  var t=-v.y/f
  var ridge=smoothstep(.15,.94,.52*x*s-.85*z)*smoothstep(-.04,.19,t)*(1.-smoothstep(.26,.79,t))
  return v+Vector3(s*.47,0.,-.88)*u*ridge*(.12+.32*bulk)
 g.limb([[-f-.056,w*.931,w*.793,.003],[-f*.99,w*.995,w*.872,.004],[-f*.925,w*1.032,w*.881],[-f*.78,u*.69,u*.623,.006],
  [-f*.52,u*.891,u*.803,.014,s*.012],[-f*.32,u*1.013,u*.955,.01,s*.022],
  [-f*.18,u*.984,u*1.012,-.006,s*.014],[-.059,u*.851,u*.939,-.019],
  [u*.39,u*.681,u*.719,-.012],[u*.719,u*.315,u*.346,-.006]],g.skin,20,.94,profile)
 for i in g.vertices.size():
  var v=g.vertices[i]
  var t=-v.y/f
  var ridge=smoothstep(.1,1.,(.52*v.x*s-.85*v.z)/u)
  var fade=smoothstep(-.07,.21,t)*(1.-smoothstep(.24,.91,t))
  g.colours[i]=g.skin.lerp(g.p.hair,ridge*fade*(.35+.32*bulk))
 g.soften(0,.82)
 preload("res://anatomy/human_form.gd").socket_end(g,f,false)
 return g.finish()

# Taper the rear coat into the Achilles without a separate lock.
static func shin(g,s):
 var u=g.p.foot*.556
 var l=g.knee-.236
 var bulk=COAT[g.p.ear][0]
 var profile=func(v,x,z,_radius):
  var t=-v.y/l
  var crest=smoothstep(.36,.95,-z)*smoothstep(.34,.67,t)*(1.-smoothstep(.69,.94,t))
  var patella=exp(-pow((v.y-.008)/(u*.57),2.))*smoothstep(.48,.97,z)
  v.z+=u*.27*patella
  v.z-=u*crest*(.08+.31*bulk)
  v.x+=u*x*.083*exp(-pow((t-.956)/.052,2.))
  return g.p.Shape.limb(v,x,z,u,g.p,l,2)
 g.limb([[-l-.066,u*.528,u*.51,-.022],[-l,u*.563,u*.56,-.022],
  [-l*.915,u*.59,u*.61,-.018],[-l*.816,u*.63,u*.669,-.016],
  [-l*.608,u*.926,u*.913,-.071,s*.012],[-l*.349,u*1.12,u*1.143,-.094,-s*.018],
  [-l*.184,u*.913,u*.991,-.037],[-.024,u*.899,u*.88],[u*.435,u*.791,u*.782],[u*.787,u*.416,u*.426]],g.skin,22,1.,profile)
 for i in g.vertices.size():
  var v=g.vertices[i]
  var t=-v.y/l
  var tint=smoothstep(.49,1.3,-v.z/u)*smoothstep(.32,.68,t)*(1.-smoothstep(.7,.93,t))
  g.colours[i]=g.skin.lerp(g.p.hair,tint*.52)
 g.soften(0,.719)
 preload("res://anatomy/human_form.gd").socket_end(g,l,true)
 return g.finish()

static func thigh_profile(g,side):
 var length=g.hip-g.knee
 return func(point,x,z,radius):
  var depth=-point.y/length
  var outer=x*side
  var lateral=exp(-pow((depth-.42)/.26,2.))*maxf(0.,outer)
  var medial=exp(-pow((depth-.77)/.14,2.))*maxf(0.,-outer)
  point.x+=radius*x*(.095*lateral+.078*medial)
  point.z+=radius*maxf(0.,z)*(.11*lateral+.09*medial)
  point.z-=radius*maxf(0.,-z)*exp(-pow((depth-.09)/.17,2.))*.10
  return point

# Preserve the sacral anchor and the centreline used by the Sweep morph.
static func tail(g,path,radii,colours):
 var kind=g.p.ear
 var fullness=[.09,.0,.16,.12][kind]
 for i in radii.size():
  var t=float(i)/(radii.size()-1)
  var brush=sin(PI*t)*smoothstep(.04,.31,t)
  radii[i]*=1.+fullness*brush+.19*(1.-smoothstep(.0,.18,t))
  if kind in [1,3]:
   radii[i]*=1.-.63*smoothstep(.90,1.,t)
 g.sweep(path,radii,colours,[1.09,1.,1.16,1.08][kind],16,Vector3.UP)
 g.soften(0,.774)
 return g.finish()
