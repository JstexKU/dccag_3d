extends RefCounted

const Surface=preload("res://gear_surface.gd")
const Form=preload("res://anatomy/facets.gd")
# Outer cloth, shirt, woven edging and breeches.
const DYES=[
 ["894039","e3c697","d99757","493535"],
 ["365273","ddd4b5","91a8b2","303341"],
 ["477777","efe1c1","d6ae6e","3c4143"],
 ["714158","e2be97","c78576","41303b"],
 ["536340","d3bc8e","bda369","463a31"],
 ["48515c","bbad92","9c7351","343034"],
 ["996135","d9c29b","643e35","48342c"],
 ["326563","c3cdb3","87ac8b","313a41"],
 ["586480","dbcbab","aa7661","383144"]
]
const TRADES=["vendor","clerk","stole","host","courier","smith","tanner","herbalist","vest"]
const CASUAL=["vest","sash","courier","clerk","vest","herbalist"]

static func outfit(index,scene):
 var style=CASUAL[index%CASUAL.size()]
 var dye=(index*5+2)%DYES.size()
 if scene=="town":
  if index in range(5,41):
   var site=(index-5)%9
   var shift=floori((index-5)/9.)
   if site!=0 or shift<2:
    style=TRADES[site]
    dye=(site+shift*4)%DYES.size()
  elif index==51:
   style="sash"
   dye=1
  elif index==52:style="vendor"
  elif index==55:style="courier"
 elif scene=="hall3" and index==3:
  style="host"
  dye=3
 # Long hems are reserved for walking routes, away from benches and docks.
 var length=0.
 if scene=="town" and index<41 and (index%2==1 or style=="stole"):
  if style in ["host","stole"] or index==23:length=.78
  elif style in ["herbalist","vendor"] or index==32:length=.56
 var cloak=scene=="town" and style=="courier" and index%4!=0 and (index<45 or index==55)
 var hat=0
 if style in ["clerk","courier","vest"]:hat=1
 if style in ["vendor","herbalist","sash","host"]:hat=2
 return [style,dye,length,cloak,hat,scene!="town" or index in range(45,51)]

static func clear(a):
 for part in ["garment","puffL","puffR","bonnet","skirt"]:
  if a.has(part):a[part].hide()

static func attach(a,name,parent,mesh):
 if not a.has(name):
  var node=MeshInstance3D.new()
  node.name="Street_"+name
  parent.add_child(node)
  a[name]=node
 var part=a[name]
 part.mesh=mesh
 part.set_surface_override_material(0,a.Spine.get_active_material(0))
 part.show()
 return part

static func wear(a,look,measure):
 var patterns=a.Spine.mesh.get_meta("street_patterns",{})
 if not patterns.has(look):
  var palette=DYES[look[1]]
  var cloth=Color(palette[0]).srgb_to_linear()
  var linen=Color(palette[1]).srgb_to_linear()
  var trim=Color(palette[2]).srgb_to_linear()
  var parts={"garment":tailor(a,look[0],palette,measure,look[3],look[5],look[2]>0.)}
  if look[2]>0:
   parts.skirt=pleats(a,look[2],cloth,trim,measure,parts.garment.get_meta("seam"),linen if look[0] in ["vendor","host"] else null)
  if look[4] and a.design.race in ["human","elf","dwarf"]:
   var hat=cap(a,look[4],cloth,trim,measure)
   if hat:parts.bonnet=hat
  if look[0] not in ["smith","tanner","sash"]:
   for side in ["L","R"]:
    parts["puff"+side]=sleeve(a,side,linen,cloth,trim,measure)
  patterns[look]=parts
  a.Spine.mesh.set_meta("street_patterns",patterns)
 var parts=patterns[look]
 attach(a,"garment",a.Spine,parts.garment)
 if parts.has("bonnet"):attach(a,"bonnet",a.Head,parts.bonnet)
 for side in ["L","R"]:
  var name="puff"+side
  if parts.has(name):attach(a,name,a["Sleeve"+side],parts[name])
 if parts.has("skirt"):
  mount_hem(a,parts.skirt)

static func mount_hem(a,mesh):
 var skirt=attach(a,"skirt",a.ThighL.get_parent(),mesh)
 skirt.transform=Transform3D(Basis.from_scale(a.Spine.scale),a.Spine.position)
 skirt.extra_cull_margin=.55
 # Several residents may share a pattern. Their pose parameters must stay local.
 var material=ShaderMaterial.new()
 material.shader=preload("res://robe_hem.gdshader")
 material.set_shader_parameter("seam_height",mesh.get_meta("seam_height"))
 material.set_shader_parameter("span",absf(a.ThighL.position.x)/skirt.scale.x)
 skirt.set_surface_override_material(0,material)
 drape(a)

static func drape(a):
 if not a.has("skirt") or not a.skirt.visible:return
 var material=a.skirt.get_surface_override_material(0)
 var local=a.skirt.transform.affine_inverse()
 material.set_shader_parameter("waist",(local*a.Spine.transform).basis)
 for side in ["L","R"]:
  var shin=local*a["Thigh"+side].transform*a["Knee"+side].transform
  var length=a.ankles[side].length if a.has("ankles") and a.ankles.has(side) else .33
  material.set_shader_parameter("knee_l" if side=="L" else "knee_r",shin.origin)
  material.set_shader_parameter("ankle_l" if side=="L" else "ankle_r",shin*Vector3(0.,-length,0.))

# The seam follows the last ring of the coat in spine space.
static func pleats(a,length,cloth,trim,measure,seam,apron,job="",cut=1):
 var m=Form.new()
 # Measure in the neutral hip frame. The thigh and Spine have independent
 # joint scales, and may already be posed when the player changes clothes.
 var height=a.Spine.position.y/a.Spine.scale.y
 var rise=clampf(height*.18,.117,.164)
 var half=0.
 var front_depth=0.
 var rear_depth=0.
 for side_name in ["L","R"]:
  var joint=a["Thigh"+side_name]
  var ratio=joint.scale/a.Spine.scale
  var b=measure.call(joint,-rise/ratio.y,.016)
  if a.drake and job!="":
   # The outer seams of the fitted breeches can extend past the scutes.
   # Measure both layers in thigh space before transforming to the waist.
   var trousers=a["breeches"+side_name]
   var extent=measure.call(trousers,-rise/ratio.y,.016)
   b=b.merge(extent)
  var center=joint.position/a.Spine.scale+ratio*b.get_center()
  half=maxf(half,absf(center.x)+b.size.x*ratio.x*.5)
  front_depth=maxf(front_depth,center.z+b.size.z*ratio.z*.5)
  rear_depth=maxf(rear_depth,-center.z+b.size.z*ratio.z*.5)
 var drop=height*length+seam[0].y-.009
 var fabric=cloth if length>.6 else cloth.darkened(.19)
 var flare={"bard":.17,"cleric":.13,"mage":.17,"warlock":.14}.get(job,.16)
 var prev=[]
 var top=seam[0].y
 var center_z=(seam[0].z+seam[seam.size()/2].z)*.5
 var unit=1./(a.size*a.Spine.scale.x)
 var ease=.024*unit
 # The upper arc meets the hip tangentially. Leave flare to the hanging
 # length, with a shallower front and more room behind the seat.
 var width=maxf(half+ease,absf(seam[seam.size()/4].x))
 var belly=maxf(front_depth+ease*1.35,seam[0].z)
 var seat=maxf(rear_depth+ease*1.35,-seam[seam.size()/2].z)
 var levels=[0.,.021/drop,.052/drop,.091/drop]
 for h in [.14,.24,.36,.5,.64,.76,.85,.88,.95,.975,1.]:
  if h>levels[-1]+.005:levels.append(h)
 for h in levels:
  var ring=[]
  var down=h*drop
  var t=minf(1.,down/rise)
  var hip=1.-pow(1.-t,2.25)
  var pelvis=1.-pow(1.-minf(1.,down/(rise*.75)),2.35)
  var hang=down*down/(down+rise)
  for j in 32:
   var angle=TAU*j/32.
   var front=cos(angle)
   var side=sin(angle)
   var start=Surface.sample(seam,angle)
   var crease=cos(angle*8.+.35*sin(angle*3.)+h*.46)
   var fold=1.+(.035*crease+.010*cos(angle*4.))*smoothstep(.15,.83,h)
   var x=lerpf(start.x,side*width,hip)+side*hang*flare
   x+=side*front*front*width*.16*pelvis*(1.-h)
   var z=lerpf(start.z,front*(belly if front>0. else seat),pelvis)
   # Two thighs side by side make a flatter oval at hip height.
   z+=front*side*side*minf(belly,seat)*.62*pelvis*(1.-.6*h)
   z+=front*hang*(.115 if front>0. else .135)
   x*=fold
   z=center_z+(z-center_z)*fold
   var lift=.012*crease
   match job:
    "bard":lift+=drop*(.28*maxf(0.,front)+.06*absf(side))
    "warlock":lift+=drop*(.039+.039*cos(angle*8.+PI))
    "mage":lift+=drop*(.035 if cut<3 else .095)*side*side
    "cleric":lift+=drop*.04*side*side
   ring.append(Vector3(x,top-down+lift*h*h,z))
  if not prev.is_empty():
   for j in 32:
    var k=(j+1)%32
    var panel=mini(j,31-j)
    var color=fabric
    if job!="":
     if panel==0:color=fabric.darkened(.35)
     if panel==1 and cut>=2:color=fabric.lerp(trim,.24)
     if job=="warlock" and j%4==0:color=color.darkened(.23)
     if job=="cleric" and panel==1:color=trim
     if job=="mage" and panel==2:color=fabric.lightened(.045)
    if apron!=null and panel<4:color=apron if h<.85 else apron.darkened(.24)
    if h==.88:color=color.lerp(trim,.6)
    if h==.975:color=trim
    if h==1.:color=fabric.darkened(.25)
    m.face(prev[j],prev[k],ring[k],color,Vector3(ring[j].x,0.,ring[j].z),ring[j])
  prev=ring
 var mesh=m.finish()
 mesh.set_meta("seam_height",top)
 mesh.set_meta("articulated_hem",true)
 return mesh

static func sleeve(a,side,linen,cloth,trim,measure):
 var m=Form.new()
 var arm=a["Sleeve"+side]
 var length=-a["Elbow"+side].position.y
 var b=measure.call(arm,-length*.96,.01)
 var r=maxf(b.size.x,b.size.z)*.48
 var rows=[]
 for t in [.9,.84,.76,.7,.39,.14,0.,-.12]:
  var radius=r*[.91,.96,.96,1.22,1.32,1.18,1.,.51][rows.size()]
  rows.append([-length*t,radius,radius,b.get_center().z,b.get_center().x])
 if a.drake or a.design.race=="olongr":
  # The head of the humerus slopes towards the neck. Follow that shift
  # before fitting the scales, so the outside stays below the pauldron.
  var top=arm.mesh.get_aabb().end.y
  for i in [6,7]:
   var y=top*(.42 if i==6 else .87)
   var section=measure.call(arm,y-top*.18,top)
   var size=section.size*.55
   var center=section.get_center()
   rows[i]=[y,size.x+.003,size.z+.003,center.z,center.x]
  rows[7][0]=top+.005
  preload("res://scale_fit.gd").enclose(arm,rows,10,side)
 m.loft(rows,[cloth,trim,cloth,linen,linen,linen,linen,linen],10)
 return m.finish()

static func cap(a,kind,cloth,trim,measure):
 var m=Form.new()
 var b=measure.call(a.Head,.68,.88)
 var r=a.design.skull*1.31
 var z=b.get_center().z
 # Leave high buns uncovered. Size the band around the actual fringe,
 # excluding long locks falling behind the neck.
 if a.Head.mesh.get_surface_count()>1:
  var hair=a.Head.mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
  for v in hair:
   if v.y>1.24:return null
   if v.y>.79 and v.z>z-.36:
    r=maxf(r,Vector2(v.x,v.z-z).length()+.026)
 if r>a.design.skull*1.86:return null
 if kind==1:
  m.loft([[.79,r,r,z],[.86,r,r,z],[.91,r*1.23,r*1.12,z,.04],
   [1.12,r*1.16,r*1.09,z,.08],[1.25,r*.65,r*.67,z,.11]],[cloth,trim,cloth,cloth,cloth],14)
  m.oval(Vector3(.11,1.26,z),Vector3(.06,.04,.06),trim)
 else:
  var straw=Color("c29658").srgb_to_linear()
  m.loft([[.75,r*1.56,r*1.56,z],[.79,r*1.56,r*1.56,z],[.84,r,r,z],
   [.94,r,r,z],[1.16,r*.98,r*.98,z],[1.24,r*.72,r*.72,z]],[straw,trim,straw,cloth,straw,straw],16)
 return m.finish()

static func mantle(m,rows,cloth,trim,short_back,cut=1):
 var width=rows[7][1]
 var back=rows[7][3]-rows[7][2]
 var prev=[]
 for h in [0.,.16,.5,.94,1.]:
  var ring=[]
  for j in range(-6,7):
   var u=j/6.
   var x=u*width*(.58+minf(1.,h*6.)*.73+h*.24)
   var z=back-.036-h*.19+.16*u*u*(1.-h)+.019*cos(u*PI*5.)*h
   var drop=.69
   if short_back:
    drop=[.41,.36+.31*absf(u),.42+.26*maxf(0.,u),.34+.23*sin(PI*absf(u))][cut-1]
   ring.append(Vector3(x,.49-drop*h+.065*h*u*u,z))
  if not prev.is_empty():
   for j in range(1,ring.size()):
    var tone=trim if h==1. or j in [1,12] else cloth
    m.face(prev[j-1],prev[j],ring[j],tone,Vector3.FORWARD,ring[j-1])
  prev=ring
 for side in [-1,1]:
  m.sweep([Vector3(side*width*.58,.49,back),Vector3(side*width*.76,.49,0.),point(rows[7],side*.69,.019)],[.044,.045,.029],cloth)
  m.oval(point(rows[7],side*.69,.046),Vector3.ONE*.021,trim,6)

# Front panels follow the same cross sections as the tunic, even on broad chests.
static func point(row,x,lift=.008):
 return Vector3(row[1]*x,row[0],row[3]+row[2]*sqrt(1.-x*x)+lift)

static func panel(m,rows,widths,tint):
 for i in range(1,rows.size()):
  for j in range(-4,4):
   var a=point(rows[i-1],widths[i-1]*j/4.)
   var b=point(rows[i-1],widths[i-1]*(j+1)/4.)
   var c=point(rows[i],widths[i]*(j+1)/4.)
   var d=point(rows[i],widths[i]*j/4.)
   m.face(a,b,c,tint,Vector3.BACK,d)

# The shirt overlay follows the shoulder blades. A plain ellipse cuts
# across them on broad backs. Ease only the two rear quarter panels.
static func back_panel(p,x,z,r):
 if z<0.:
  var yoke=smoothstep(.15,.295,p.y)*(1.-smoothstep(.42,.497,p.y))
  p.z+=z*x*x*r*.25*yoke
 return p

static func tailor(actor,style,palette,measure,cloak,seated,long_hem):
 var spine=actor.Spine
 var m=Form.new()
 var cloth=Color(palette[0]).srgb_to_linear()
 var linen=Color(palette[1]).srgb_to_linear()
 var trim=Color(palette[2]).srgb_to_linear()
 var hide=Color("563327").srgb_to_linear()
 var brass=Color("cb9956").srgb_to_linear()
 var apron=style in ["host","vendor","tanner","smith"]
 var hem=-.17 if style in ["clerk","stole","herbalist","host"] else -.09
 if seated or style in ["vest","sash"]:hem=-.032
 var rows=[]
 for y in [hem,hem+.023,0.,.057,.115,.22,.33,.396,.455]:
  var h=maxf(0.,y)
  var box=measure.call(spine,h-.048,h+.048)
  var ease=.018+maxf(-y,0.)*.29
  rows.append([y,box.size.x*.52+ease,box.size.z*.53+ease,box.get_center().z])
 # The hip joint and the torso use different local scales. Leave room
 # for both trouser legs under the skirt of the coat.
 var leg=actor.ThighL
 var ratio=leg.scale.x/spine.scale.x
 var hip=absf(leg.position.x)/spine.scale.x
 var thigh=measure.call(leg,-.16/ratio,.016)
 var radius=thigh.size.x*.54*ratio
 var depth_z=thigh.size.z*.57*ratio
 for i in 3:
  var r=rows[i]
  var flare=-r[0]*.32
  r[1]=maxf(r[1],hip+radius+.012+flare)
  r[2]=maxf(r[2],depth_z*1.27+.012+flare*1.68)
  r[3]=thigh.get_center().z*ratio
 var neck=[.497,rows[-1][1]*.54,.088,0.]
 rows.append(neck)
 if cloak:mantle(m,rows,cloth.darkened(.32),trim,actor.tail.visible,1+posmod(DYES.find(palette),4))
 var belt=trim if style=="sash" else hide
 var tints=[cloth,trim,cloth,cloth,belt,cloth,cloth,cloth,cloth,cloth]
 var start=3 if long_hem else 0
 m.loft(rows.slice(start),tints.slice(start),16,1.,back_panel)
 var collar=neck[1]*.92
 m.loft([[.476,collar+.026,.108],[.501,collar,.095],[.516,collar,.095]],[linen,linen,trim],12)
 if apron:
  var fabric=linen
  if style=="smith":fabric=hide
  if style=="tanner":fabric=Color("a35b33").srgb_to_linear()
  if not long_hem:panel(m,rows.slice(0,4),[.78,.78,.76,.72],fabric)
  panel(m,rows.slice(4,8),[.69,.55,.49,.42],fabric)
  for side in [-1,1]:
   m.sweep([point(rows[7],side*.37),point(rows[8],side*.44),point(neck,side*.8)],[.012,.013,.012],fabric)
   m.oval(point(rows[7],side*.36,.018),Vector3.ONE*.009,brass,5)
  if not long_hem:panel(m,rows.slice(0,2),[.79,.79],fabric.darkened(.32))
 else:
  var depth=7 if style=="herbalist" else (6 if style in ["vest","clerk"] else 5)
  var lapel=[.02,.18,.32,.4,.68].slice(depth-5)
  lapel[0]=.02
  panel(m,rows.slice(depth),lapel,linen)
  for side in [-1,1]:
   var path=[]
   var widths=[]
   for i in range(depth,10):
    path.append(point(rows[i],side*lapel[i-depth],.015))
    widths.append(.024 if style=="stole" else .01)
   m.sweep(path,widths,linen if style=="stole" else trim)
  if style=="courier":
   var path=[]
   for i in range(2,10):path.append(point(rows[i],clampf(.66-rows[i][0]*2.95,-.84,.66),.027))
   m.sweep(path,[.02,.02,.02,.02,.02,.02,.02,.02],hide)
  else:
   for i in range(4,depth+1):
    m.oval(point(rows[i],0.,.022),Vector3.ONE*.011,brass,6)
 var buckle=point(rows[3],0.,.016)+Vector3.UP*.028
 m.oval(buckle,Vector3(.034,.024,.012),brass)
 m.oval(buckle+Vector3.BACK*.008,Vector3(.021,.012,.008),hide)
 if style in ["vendor","courier","herbalist","tanner"]:
  var bag=point(rows[3],.81,.048) if long_hem else point(rows[2],.76,.025)
  m.oval(bag,Vector3(.063,.071,.036),hide)
  m.oval(bag+Vector3(0,.026,.014),Vector3(.067,.041,.032),hide.lightened(.07))
  m.oval(bag+Vector3.BACK*.047,Vector3.ONE*.009,brass,5)
 if low_collar(actor,style):
  var span=absf(actor.SleeveL.position.x)
  for i in m.vertices.size():
   var v=m.vertices[i]
   if v.y<=.31 or v.z<=0.:continue
   var taper=maxf(0.,1.-1.65*absf(v.x)/span)
   v.y-=.14*taper*clampf((v.y-.31)/.20,0.,1.)
   m.vertices[i]=v
 var mesh=m.finish()
 if long_hem:
  var seam=[]
  for j in 16:
   var angle=TAU*j/16.
   seam.append(Vector3(rows[3][1]*sin(angle),rows[3][0],rows[3][3]+rows[3][2]*cos(angle)))
  mesh.set_meta("seam",seam)
 return mesh

static func low_collar(actor,style):
 return actor.design.female and style in ["vest","sash","host"]
