extends RefCounted

const Form=preload("res://anatomy/facets.gd")
const Wardrobe=preload("res://wardrobe.gd")
# Height of the top edge along the limb, from wrist/ankle to elbow/knee.
const WRAPS={"bard":[.54,.71,.41,.76],"cleric":[.38,.58,.72,.84],"mage":[.49,.33,.62,.78],"monk":[.61,.28,.69,.52],"warlock":[.56,.36,.66,.82]}
const CUTS={
 "tank":[.78,.86,.92,.97],
 "warrior":[.69,.84,.76,.93],
 "paladin":[.74,.81,.9,.95],
 "ranger":[.58,.69,.84,.9],
 "rogue":[.67,.78,.46,.74]}
static var gloves={}

static func colors(part,job):
 var p=Wardrobe.MATERIALS.get(part.get("material",""),Wardrobe.MATERIALS.iron)
 var base=Color(p[0])
 if job=="rogue":base=base.lerp(Color("261e31"),.62)
 var hide=Color("302337" if job=="rogue" else "543329")
 return [base.srgb_to_linear(),base.lerp(Color(p[1]),.49).srgb_to_linear(),
  Color(p[2]).darkened(.13).srgb_to_linear(),hide.srgb_to_linear()]

static func mount_piece(node,m,mat):
 node.transform=Transform3D.IDENTITY
 node.mesh=m.finish()
 node.set_surface_override_material(0,mat)

# Negative UV marks the shell for the existing forearm shader. Share
# the per-arm palm frame without creating a second animated material.
static func mount_cuff(a,side,m):
 m.uv.fill(Vector2(-1,0))
 mount_piece(a["cuff"+side],m,a["Elbow"+side].get_active_material(0))

static func wrist_y(a,side):
 var hand=a["wrist"+side]
 return hand.get_meta("joint",hand.position).y

static func ring(row,y,extra):
 return [y,row[1]+extra,row[2]+extra,row[3],row[4]]

# Measure a series of cross sections in the joint's own coordinate system.
# Sparse meshes may have no vertices at a requested height.
static func profile(node,low,high,limit,count=7):
 var points=node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var rows=[]
 for i in count:
  var y=lerpf(low,high,i/float(maxi(1,count-1)))
  var radius=.026
  var box=AABB()
  while true:
   var first=true
   for v in points:
    if absf(v.y-y)>radius:continue
    if first:box=AABB(v,Vector3.ZERO)
    else:box=box.expand(v)
    first=false
   if box.size.x>.01 and box.size.z>.01:break
   radius*=1.6
   if radius>.13:
    box=node.mesh.get_aabb()
    break
  var x=box.get_center().x
  rows.append([y,minf(limit-absf(x),box.size.x*.54+.0035),box.size.z*.54+.004,box.get_center().z,x])
 return rows

# Dragon scales and olongr plates project diagonally between the extrema
# of the section box. Fit the edges between rings too, before adding trim.
static func forearm(a,side,low,high):
 var elbow=a["Elbow"+side]
 var rows=profile(elbow,low,high,1.)
 if not a.drake and a.design.race!="olongr":return rows
 var wrist=elbow.get_active_material(0).get_shader_parameter("wrist_size")
 var length_arm=-wrist_y(a,side)
 var radius=maxf(wrist.x*1.065,wrist.y*1.05)
 # The palm can roll inside the cuff. Size the lip for the transported
 # wrist instead of extending the widest part of the forearm to the end.
 for r in rows:
  var blend=smoothstep(.72,1.,-r[0]/length_arm)
  r[1]=lerpf(r[1],radius+.006,blend)
  r[2]=lerpf(r[2],radius+.006,blend)
  r[3]*=1.-blend
  r[4]*=1.-blend
 var sleeve=elbow.material_overlay!=null
 var step=(high-low)/(rows.size()-1)
 for point in elbow.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
  var y=point.y+(.002 if sleeve else 0.)
  if y<low or y>high:continue
  var u=(y-low)/step
  var i=mini(int(u),rows.size()-2)
  var lo=rows[i]
  var hi=rows[i+1]
  var t=u-i
  var center=Vector2(lerpf(lo[4],hi[4],t),lerpf(lo[3],hi[3],t))
  var size=Vector2(lerpf(lo[1],hi[1],t),lerpf(lo[2],hi[2],t))
  var p=Vector2(point.x,point.z)
  var bend=smoothstep(.65,1.06,-point.y/length_arm)
  if bend>0.:p=p.normalized()*lerpf(p.length(),radius,bend)
  if sleeve:p*=1.045
  # Twelve facets inscribe the section. Allow their chord and a thin
  # lining, increasing only the two rings that straddle this scale.
  var fit=((p-center)/size).length()
  if fit>.951:
   var delta=size*(fit/.951-1.)
   for row in [lo,hi]:
    row[1]+=delta.x
    row[2]+=delta.y
 return rows

# Hollow cuffs. Both lips turn back toward the lining, leaving the wrist free.
static func band(m,rows,c):
 var previous=[]
 var path=rows.duplicate()
 for row in [rows[-1],rows[0]]:
  path.append(ring(row,row[0],-.007))
 path.append(rows[0])
 for r in path:
  var loop=[]
  for j in 12:
   var angle=j*TAU/12.
   var x=sin(angle)
   var z=cos(angle)
   loop.append(Vector3(r[4]+signf(x)*pow(absf(x),.84)*r[1],r[0],r[3]+signf(z)*pow(absf(z),.84)*r[2]))
  if not previous.is_empty():
   var mid=Vector3(r[4],r[0],r[3])
   if is_equal_approx(previous[0].y,r[0]):mid.y+=.10 if r[0]==rows[0][0] else -.10
   m.link(previous,loop,mid,c)
  previous=loop

static func strap(m,row,c,w,hollow=false):
 var profile_rows=[ring(row,row[0]-w,.002),ring(row,row[0]-w*.72,.006),
  ring(row,row[0]+w*.72,.006),ring(row,row[0]+w,.002)]
 if hollow:band(m,profile_rows,c)
 else:m.loft(profile_rows,c,12,.84)

static func front(r,x=0.):
 return Vector3(r[4]+x*r[1],r[0],r[3]+r[2]*(1.-.48*x*x)+.004)

static func panel(m,lo,hi,c,point):
 var mid=front(lo).lerp(front(hi),.55)+Vector3.BACK*.019
 m.shield([front(lo,-.7),front(lo)+Vector3.DOWN*point,front(lo,.7),
  front(hi,.82),front(hi)+Vector3.UP*point,front(hi,-.82)],mid,c)

static func shell(rows,job,cut,col,arm):
 var m=Form.new()
 var light=job in ["rogue","ranger"]
 var edge=col[2] if cut>=3 or job=="paladin" else col[1]
 var base=col[0] if not light else col[0].darkened(.19)
 if arm:
  band(m,rows,base)
  var r=rows[0]
  band(m,[ring(r,r[0]-.008,.001),ring(r,r[0]-.005,.004),ring(r,r[0]+.007,.004),ring(r,r[0]+.011,.001)],col[3])
 else:m.loft(rows,base,12,.84)
 strap(m,rows[6],edge,.008,arm)
 if light:
  var count=2 if cut in [1,3] else 3
  for i in count:
   var r=rows[1+i*2]
   strap(m,r,col[3],.011,arm)
   m.oval(front(r,.43)+Vector3.BACK*.005,Vector3(.009,.007,.004),edge,6)
  if job=="ranger" or cut==4:
   for s in [-.48,.48]:
    var path=[]
    var widths=[]
    for r in rows:
     path.append(front(r,s))
     widths.append(.0025)
    m.sweep(path,widths,col[1],1.,5)
 else:
  if job=="warrior":
   for i in range(1,6,2):panel(m,rows[i-1],rows[i+1],col[1 if i==3 else 0],.017)
  else:
   panel(m,rows[1],rows[4],col[1],.008)
   var crest=front(rows[3])+Vector3.BACK*.022
   m.shield([front(rows[1]),crest+Vector3.RIGHT*.012,front(rows[5]),crest+Vector3.LEFT*.012],
    crest+Vector3.BACK*.004,edge)
  if cut>=2:
   strap(m,rows[1],col[3],.009,arm)
   strap(m,rows[5],col[3],.009,arm)
 return m

static func dragon_glove(col,job,cut):
 var plated=job in ["paladin","warrior","tank"]
 var key=[col,job,cut]
 if not gloves.has(key):
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://dragon_glove.gdshader")
  mat.set_shader_parameter("leather",col[3].lerp(col[0],.18))
  mat.set_shader_parameter("facing",col[0].lerp(col[1],.27 if plated else .12))
  mat.set_shader_parameter("trim",col[2] if cut>=3 or job=="paladin" else col[1])
  mat.set_shader_parameter("plated",plated)
  mat.set_shader_parameter("opening",.68 if plated else (.31 if job=="rogue" else .45))
  gloves[key]=mat
 return gloves[key]

static func arms(a,part,cut,job):
 var col=colors(part,job)
 var dye=col[3].lerp(col[0],.34).linear_to_srgb()
 if not a.drake and not gloves.has(dye):
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://enamel.gdshader")
  mat.set_shader_parameter("dye",dye)
  mat.set_shader_parameter("finish",8.)
  gloves[dye]=mat
 for side in ["L","R"]:
  var hand=a["wrist"+side]
  hand.material_override=dragon_glove(col,job,cut) if a.drake else gloves[dye]
  var y=wrist_y(a,side)
  var rows=forearm(a,side,y+.025,y*(1.-CUTS[job][cut-1]*.88))
  mount_cuff(a,side,shell(rows,job,cut,col,true))

static func legs(a,side,part,cut,job,foot):
 var leg=a["Thigh"+side]
 var col=colors(part,job)
 var mat=a.Spine.get_active_material(0)
 var y=foot.end.y+.006
 var styles=WRAPS[job] if WRAPS.has(job) else CUTS[job]
 var limit=absf(leg.position.x)/leg.scale.x-.008
 var rows=profile(a["Knee"+side],y,y*(1.-styles[cut-1]),limit)
 if a.drake:preload("res://scale_fit.gd").enclose(a["Knee"+side],rows,12,side,limit)
 var shin=a["shin"+side]
 if WRAPS.has(job):
  var m=Form.new()
  var linen=Color({"bard":"553040","cleric":"40566a","mage":"37456c","monk":"916341","warlock":"362439"}[job]).srgb_to_linear().lerp(col[0],.17)
  m.loft(rows,linen)
  for i in range(0,7,2):
   if cut==2 and i<6:continue
   strap(m,rows[i],col[2] if cut>=3 and i==6 else linen.lightened(.11),.008)
  if cut==4:panel(m,rows[1],rows[5],linen.lightened(.07),.011)
  mount_piece(shin,m,mat)
 else:mount_piece(shin,shell(rows,job,cut,col,false),mat)
 if job in ["tank","warrior","paladin"] and (cut>=2 or job=="tank"):
  poleyn(a,side,rows,col,job,cut,mat)
 shin.mesh.set_meta("fitted_greave",job+str(cut))
 if a.has("reliefs"):a.reliefs["shin"+side].hide()
 var ankle_band=Form.new()
 var r=rows[0]
 strap(ankle_band,r,col[3],.019)
 ankle_band.oval(front(r)+Vector3.BACK*.006,Vector3(.014,.01,.004),col[2],6)
 mount_piece(a["instep"+side],ankle_band,mat)


# Fit a separate knee plate to the actual joint, independent of boot height.
static func poleyn(a,side,rows,col,job,cut,mat):
 var joint=a["Knee"+side]
 var thigh=a["Thigh"+side]
 var size=profile(joint,-.002,0.,absf(thigh.position.x)/thigh.scale.x-.008,1)[0]
 var center=Vector3(size[4],0,front(size).z+.015)
 var w=size[1]*.96
 var h=maxf(.045,-rows[6][0]+.013)
 var m=Form.new()
 var loop=[]
 for i in 8:
  var angle=i*TAU/8.
  var x=sin(angle)
  var y=cos(angle)
  var rise=y*(.047 if y>0. else h)
  var z=lerpf(center.z,front(rows[6]).z+.013,maxf(0.,-y))
  loop.append(Vector3(center.x+w*x,rise,z-.037*x*x))
 var edge=col[2] if cut>=3 else col[1]
 m.shield(loop,center+Vector3.BACK*.017,col[1])
 for s in [-1,1]:
  # Return the two bevels to the pivot on each side of the knee.
  var pivot=Vector3(center.x+s*w,0,size[3])
  var up=Vector3.UP*minf(.022,size[1]*.27)
  var j=2 if s>0 else 6
  var cheek=[loop[j-s],loop[j],loop[j+s],pivot-up,pivot+up]
  var ridge=pivot+Vector3(.007*s,0,size[2]*.49)
  m.shield(cheek,ridge,col[0],Vector3.RIGHT*s)
  m.oval(pivot+Vector3.RIGHT*s*.004,Vector3(.006,.011,.011),edge,6)
  m.oval(center+Vector3(s*w*.74,0,-.013),Vector3.ONE*.008,edge,6)
 if job=="paladin" or cut==4:
  m.oval(center+Vector3.BACK*.018,Vector3(.012,.021,.005),edge,6)
 var node=preload("res://civilian_clothes.gd").attach(a,"poleyn"+side,thigh,m.finish())
 node.set_surface_override_material(0,mat)
 node.position=joint.position
 node.quaternion=Quaternion.IDENTITY.slerp(joint.quaternion,.5)
