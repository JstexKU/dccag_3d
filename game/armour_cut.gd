extends RefCounted

const Surface=preload("res://gear_surface.gd")
const Robes=preload("res://robe_cut.gd")
const Plates=preload("res://plate_cut.gd")
const Leather=preload("res://leather_cut.gd")
const Form=preload("res://anatomy/facets.gd")
const Relief=preload("res://relief.gd")
const Cloth=preload("res://civilian_clothes.gd")
const Wardrobe=preload("res://wardrobe.gd")
const LINENS=["d2b88e","52647a","763f47","365b56"]
const BREECHES=["403038","293548","49312a","273c3b"]
const LEATHER=Color("4b2b24")
const BRASS=Color("c19655")

static func clear(a):
 if a.has("lower_mounts"):
  for mount in a.lower_mounts:a["tasset"+mount.side].position=Vector3.ZERO
  a.erase("lower_mounts")
 for key in ["dropL","dropR","poleynL","poleynR","tassetL","tassetR","breechesL","breechesR","rig"]:
  if a.has(key):a[key].hide()
 a.badge.transform=Transform3D.IDENTITY
 a.erase("belt_ring")
 a.erase("hem_seam")
 a.erase("belt_anchor")
 a.erase("back_anchor")
 a.erase("shoulder_loops")

# All measurements are taken in spine coordinates. The open front of a
# cloth bodice and its under-shirt use the same neckline.
static func fit(a,part,cut,measure,job,leg_cut):
 var family=part.get("category","medium")
 var tailored=family=="medium" and Leather.applies(a,job)
 var heavy=family=="heavy"
 var suit=Plates.new() if heavy and Plates.applies(a,job) else null
 var light=family=="light"
 var flowing=(light or (family=="medium" and job in ["bard","cleric"])) and Robes.applies(a,job)
 var open=a.design.female and not heavy and cut in [1,3]
 var palette=Wardrobe.MATERIALS.get(part.get("material",""),Wardrobe.MATERIALS.iron)
 var shirt=Color(LINENS[cut-1])
 var robe=job in ["mage","warlock","cleric","monk"]
 var accent={"mage":"324577","warlock":"4d274f","cleric":"c8b288","monk":"995235",
  "tank":"465061","paladin":"f5daa3","warrior":"863d32","rogue":"393444",
  "bard":"95365a","ranger":"476042"}.get(job,LINENS[cut-1])
 shirt=shirt.lerp(Color(accent),.55)
 if flowing:shirt=Robes.dye(job,cut,palette[0])
 if suit:shirt=Color(Plates.CLOTH[job]).lerp(shirt,.19)
 var lining=a.Spine.material_overlay
 lining.set_shader_parameter("fabric",shirt.srgb_to_linear() if flowing else shirt)
 lining.set_shader_parameter("neck",.104 if open else 0.)
 var width=absf(a.SleeveL.position.x)
 lining.set_shader_parameter("span",width)
 var rows=[]
 for y in [.012,.062,.117,.18,.245,.31,.367,.411,.455,.484]:
  var b=measure.call(a.Spine,y-.048,y+.048)
  var pad=.020 if heavy else (.010 if light else .014)
  var w=minf(width,b.size.x*.53+pad)
  if y==.484:w*=.69
  rows.append([y,w,b.size.z*.54+pad,b.get_center().z])
 if a.design.race=="olongr":
  # The lining follows each facet. Keep the jacket outside the oblique
  # edges of the ribs as well as the front and back of the torso.
  var ribs=rows.slice(3,9)
  for r in ribs:r.append(0.)
  preload("res://scale_fit.gd").enclose(a.Spine,ribs,24,"")
 # The tops of the femurs extend above their pivots. Include the cap in
 # the lower jacket pattern before taking the belt and skirt measurements.
 for side_name in ["L","R"]:
  var leg=a["Thigh"+side_name]
  var ratio=leg.scale/a.Spine.scale
  var cap=measure.call(leg,.002/ratio.y,.08/ratio.y)
  var x=absf(leg.position.x/a.Spine.scale.x+cap.get_center().x*ratio.x)
  var breadth=x+cap.size.x*.5*ratio.x+.009
  for i in 2:
   rows[i][1]=maxf(rows[i][1],breadth*(1. if i==0 else .93))
   var depth=cap.size.z*.5*ratio.z
   var front=cap.get_center().z*ratio.z+depth+.012
   var rear=cap.get_center().z*ratio.z-depth-.012
   var bias=rows[i][3]
   # A prominent seat only pushes out the rear half of the jacket.
   var blend=.98 if i==0 else .90
   var high=maxf(bias+rows[i][2],lerpf(bias,front,blend))
   var low=minf(bias-rows[i][2],lerpf(bias,rear,blend))
   rows[i][2]=(high-low)*.5
   rows[i][3]=(high+low)*.5
 var m=Form.new()
 var prev=[]
 var rim=[]
 var shell=[]
 for i in rows.size():
  var r=rows[i]
  var ring=[]
  for j in 24:
   var angle=TAU*j/24.
   var x=sin(angle)
   var z=cos(angle)
   var dip=0.
   if z>0.:
    var slope=maxf(0.,1.-absf(x)*1.58)
    var depth=.15 if open else [.068,.043,.095,.023][cut-1]
    if tailored or suit or flowing:
     # A deep neckline must never fold the last two rows back on themselves.
     dip=depth*slope*clampf((r[0]-.245)/(.484-.245),0.,1.)
    else:dip=depth*slope*smoothstep(.31,.484,r[0])
   var flare=1.
   if heavy and not suit and i in [3,5]:flare=1.049
   var p=Vector3(x*r[1]*flare,r[0]-dip,z*r[2]*flare+r[3])
   if i<3 and z>0.:
    # Paired thigh roots flatten the front near the inguinal crease.
    p.z+=z*x*x*r[2]*[.56,.42,.12][i]
   if (tailored or suit or flowing) and dip>0.:
    # Fit to the chest section at the lowered seam, not at collar height.
    var lo=i-1
    while lo>0 and rows[lo][0]>p.y:lo-=1
    var u=inverse_lerp(rows[lo][0],rows[lo+1][0],p.y)
    var front=lerpf(rows[lo][3]+z*rows[lo][2],rows[lo+1][3]+z*rows[lo+1][2],u)
    p.z=maxf(p.z,front+.004)
   if z>0. and heavy:p.z+=.023*pow(z,8.)
   ring.append(p)
  shell.append(ring)
  if i>0:
   for j in 24:
    var mid=Vector3(0.,r[0],r[3])
    var tone=Color.RED
    if i==1 or (i==2 and not light):tone=Color.BLACK
    if heavy and i in [3,5,7]:tone=Color(.62,.27,0.)
    if cut==2 and j in [0,1,2,23]:tone=Color(.47,.08,0.)
    if cut==3 and j in [3,4,21,22]:tone=Color(.5,0.,0.)
    if cut==4 and i%2==1:tone=Color(.7,.14,0.)
    if job=="tank" and i in [3,5,7]:tone=Color(.32,.23,0.)
    if job=="paladin" and j in [0,1]:tone=Color(.31,.53,0.)
    if job=="ranger" and (i+j)%2==0:tone=Color(.53,.04,0.)
    if job=="rogue" and j in [2,3,22,23]:tone=Color.BLACK
    if job=="bard" and j%3==0:tone=Color(.56,.24,0.)
    if robe and abs(j-12)>=10-(i/3):tone=Color(.38,.09,0.)
    if flowing:tone=Color(.42,0.,0.) if j in [0,23] else Color.RED
    if tailored and i>2:tone=Color(.37,0,0) if job=="rogue" and j in [2,3,22,23] else Color.RED
    if suit:
     tone=Color.RED if i>2 else Plates.BLUE
     if cut==1 and i<=7:tone=Plates.RECESS
     if job=="warrior" and cut==3:tone=Plates.BLUE
     if job=="paladin" and i>2 and j in [0,1]:tone=Plates.BLUE
    m.face(prev[j-1],prev[j],ring[j],tone,ring[j]-mid,ring[j-1])
  if i==9:rim=ring
  prev=ring
 rim.append(rim[0])
 var radii=[]
 for v in rim:radii.append(.009 if heavy else .006)
 if not suit:m.sweep(rim,radii,Color.GREEN)
 if flowing:Robes.lapels(m,rows,job,cut)
 elif tailored:Leather.bib(m,rows,cut,job)
 elif suit:
  suit.breast(m,job,cut,shell)
  suit.collar(m,a,job,cut)
 else:standard_trim(m,rows,cut,heavy)
 # Retain the equipment socket and child transforms used by previews.
 var inv=a.bib.transform.affine_inverse()
 m.vertices=inv*m.vertices
 for i in m.normals.size():m.normals[i]=(a.bib.basis.transposed()*m.normals[i]).normalized()
 a.bib.mesh=m.finish()
 var paint=Relief.paint([palette[0],palette[2],palette[1],palette[3]]).duplicate()
 if flowing:
  paint.set_shader_parameter("dye",shirt)
  if job=="cleric":paint.set_shader_parameter("stone",Color("3d506b"))
  paint.set_shader_parameter("edging",Color(Robes.BORDER[job]))
  paint.set_shader_parameter("finish",17. if job=="warlock" else 18.)
 if tailored:
  var dye=Color(palette[0]).lerp(Color("775033" if job=="ranger" else "272437"),.49)
  paint.set_shader_parameter("dye",dye)
  paint.set_shader_parameter("edging",Color(palette[2]).lerp(Color("a78458"),.62))
 if suit:
  var steel=Color(palette[0]).lerp(Color(Plates.CLOTH[job]),.17 if job!="tank" else .29)
  if job=="tank" and cut==1:steel=steel.lerp(Color("82482e"),.66)
  if job=="paladin" and cut>=2:steel=steel.lightened(.14)
  paint.set_shader_parameter("dye",steel)
  paint.set_shader_parameter("edging",Color(palette[2]).lerp(Color("ac854a"),.43))
 var effect=part.get("enchant",part.get("prefix",""))
 if Wardrobe.EFFECT.has(effect):
  paint.set_shader_parameter("enchanted",true)
  paint.set_shader_parameter("dye",Color(palette[0]).lerp(Color(Wardrobe.EFFECT[effect]),.32))
 paint.set_shader_parameter("shine",minf(.72,part.get("upgrade",0)*.08+(.44 if Wardrobe.EFFECT.has(effect) else 0.)))
 a.bib.set_surface_override_material(0,paint)
 a.gorget.hide()
 if a.has("reliefs"):a.reliefs.bib.hide()
 if a.badge.visible:
  a.badge.scale=Vector3.ONE*.39
  var pin=suit.point(-2.12,6.65,.042) if suit else Cloth.point(rows[5],0.,.032)
  a.badge.position=inv*pin-a.badge.mesh.get_aabb().get_center()*.39
 harness(a,rows,shirt,measure,shell,tailored or suit!=null,suit,job,cut,flowing)
 # Build the independent leg layer first so a robe can measure it.
 for side in ["L","R"]:breeches(a,side,leg_cut,measure,flowing and job!="monk")
 if flowing:Robes.dress(a,job,cut,measure,paint)
 for side in ["L","R"]:
  var sleeve=a["Sleeve"+side]
  if flowing and job=="monk":continue
  var sleeve_tone=shirt.lerp(Color(palette[0]),.41) if tailored else shirt
  sleeve.material_overlay.set_shader_parameter("fabric",sleeve_tone.darkened(.24))
  if flowing:
   var under=shirt.darkened(.16).srgb_to_linear()
   sleeve.material_overlay.set_shader_parameter("fabric",under)
   sleeve.material_overlay.set_shader_parameter("piping",under)
  if job!="monk" and (light or heavy or cut in [1,3]) and not (suit and job=="warrior" and side=="R"):
   var cloth=shirt.darkened(.23) if flowing else Color(palette[0])
   var trim=Color(Robes.BORDER[job]) if flowing else Color(palette[2])
   var puff=Cloth.sleeve(a,side,shirt.srgb_to_linear(),cloth.srgb_to_linear(),trim.srgb_to_linear(),measure)
   puff.set_meta("armor_sleeve",job)
   Cloth.attach(a,"puff"+side,sleeve,puff)
  if tailored:Leather.shoulder(a,side,cut,job,measure,paint)
  if suit:
   Plates.shoulder(a,side,job,cut,measure,paint)
   Plates.skirt(a,side,job,cut,measure,paint)
  elif not flowing and (heavy or robe or cut in [2,4]):tasset(a,side,cut,paint,measure,robe)
 if a.has("lower_mounts"):Plates.adjust_straps(a)
 if a.tail.visible:tail_cape(a,rows,cut,palette)

static func tasset(a,side,cut,paint,measure,robe):
 var leg=a["Thigh"+side]
 var m=Form.new()
 var length=-a["Knee"+side].position.y
 var drop=[.26,.31,.29,.325][cut-1] if robe else [.16,.22,.19,.26][cut-1]
 drop=minf(drop,length*.73)
 var prev=[]
 for h in [0.,.39,.45,.86,.93,1.]:
  var y=-drop*h-length*.07*(1.-h)
  var b=measure.call(leg,y-.06,y+.06)
  var ring=[]
  for j in range(-4,5):
   var u=j/4.
   var angle=u*(1.42 if robe else 1.02)+(-.22 if side=="L" else .22)
   var tip=(.02 if robe else .056)*h*h*(1.-absf(u)) if cut%2==0 else 0.
   ring.append(Vector3(b.get_center().x+sin(angle)*(b.size.x*.57+.025),y-tip,b.get_center().z+cos(angle)*(b.size.z*.57+.037)))
  if h==0.:Plates.suspend(a,side,ring[4],m,Color.GREEN)
  if not prev.is_empty():
   for j in range(1,ring.size()):
    var tone=Color.GREEN if h in [.45,1.] or j in [1,8] else Color.RED
    m.face(prev[j-1],prev[j],ring[j],tone,Vector3.BACK,ring[j-1])
  prev=ring
 var panel=Cloth.attach(a,"tasset"+side,leg,m.finish())
 panel.set_surface_override_material(0,paint)

static func harness(a,rows,shirt,measure,shell=[],tailored=false,suit=null,job="",cut=1,flowing=false):
 var surface=Surface.new(a,rows,shell)
 var m=Form.new()
 var hide=LEATHER.srgb_to_linear()
 var brass=BRASS.srgb_to_linear()
 var cloth=shirt.darkened(.37 if suit else .59).srgb_to_linear()
 if flowing:
  Robes.sash(a,surface,m,job,cut,shirt,Color(Robes.BORDER[job]))
 elif job=="tank":
  surface.belt(a,m,[.034,.046,.064,.112,.121,.134],[brass,hide,hide.lightened(.06),hide,brass])
 else:
  surface.belt(a,m,[.053,.064,.112,.120],[hide,hide.lightened(.06),hide])
 if not flowing or job in ["mage","warlock","cleric","bard"]:
  surface.straps(a,m,hide,brass,flowing)
 if not flowing or job=="monk":
  # Continue the layer under the belt down to the jacket edge. These are
  # fabric panels, not another solid belt superimposed on the first one.
  var top=a.hem_seam
  var trousers=not a.bib.visible and a.shinR.visible
  var bottom=-.029
  if trousers:
   cloth=Color(BREECHES[cut-1]).srgb_to_linear()
   bottom=-maxf(.091,absf(a.ThighR.position.x/a.Spine.scale.x)*.89)
  if tailored and not suit:bottom=-clampf(a.ThighR.position.x/a.Spine.scale.x*.53,.04,.08)
  var depth=top[0].y-bottom
  var hip=absf(a.ThighR.position.x)/a.Spine.scale.x
  var prev=top
  var breadth=hip*2.08
  var front=0.
  var back=0.
  for side_name in ["L","R"]:
   var leg=a["Thigh"+side_name]
   var ratio=leg.scale/a.Spine.scale
   var box=measure.call(leg,-.09/ratio.y,.022/ratio.y)
   breadth=maxf(breadth,hip+box.size.x*.54*ratio.x+.012)
   front=maxf(front,box.end.z*ratio.z+.019)
   back=maxf(back,-box.position.z*ratio.z+.019)
  for h in ([.16,.33,.62,.87,1.] if trousers else [.45,.87,1.]):
   var ring=[]
   for j in top.size():
    var p=top[j]
    var angle=j*TAU/top.size()
    var side=sin(angle)
    var face=cos(angle)
    var u=absf(side)
    var y=p.y-depth*h
    if trousers:y+=h*h*u*.031
    var t=h*(1.64-.64*h)
    if trousers:t=1.-pow(1.-minf(1.,h/.67),2.6)
    var x=lerpf(p.x,side*breadth*(1.+.18*face*face),t)
    var radius=front if face>0. else back
    var z=lerpf(p.z,face*radius*(1.+.53*side*side),t)
    if trousers:
     # At the seat the torso and thighs overlap. Trace the torso in
     # the direction of this trouser panel before joining the two legs.
     var normal=Vector3(x,0,z).normalized()
     var skin=surface.project(Vector3(0,y,0),normal,false)
     var radial=maxf(Vector2(x,z).length(),skin+.005*surface.unit)
     x=normal.x*radial
     z=normal.z*radial
    if tailored and not suit:y-=.023*h*h*maxf(0.,1.-u)*maxf(0.,1.-u)
    ring.append(Vector3(x,y,z))
   var edge=cloth if trousers else (brass if job=="paladin" else hide)
   Surface.join(m,ring,prev,edge if h==1. else cloth)
   prev=ring
 if suit:
  suit.straps(m,job,cut,hide,brass)
 if not flowing:
  var pouch=Surface.sample(a.belt_ring,.74)+Vector3(.013,-.035,.014)
  m.oval(pouch,Vector3(.047,.06,.029),hide)
  m.oval(pouch+Vector3(0,.021,.014),Vector3(.052,.031,.023),hide.lightened(.06))
  m.oval(pouch+Vector3(0,.012,.036),Vector3.ONE*.008,brass)
  var buckle=a.belt_ring[0]+Vector3.BACK*.004
  m.oval(buckle,Vector3(.041,.032,.011),brass)
  m.oval(buckle+Vector3.BACK*.009,Vector3(.025,.018,.008),hide)
 Cloth.attach(a,"rig",a.Spine,m.finish())

static func tail_cape(a,rows,cut,palette):
 var m=Form.new()
 Cloth.mantle(m,rows,Color.RED,Color.GREEN,true,cut)
 a.cape.transform=Transform3D.IDENTITY
 a.cape.mesh=m.finish()
 var fabric=Relief.paint([Color(palette[0]).darkened(.39).to_html(false),palette[2],palette[1],9]).duplicate()
 fabric.set_shader_parameter("motion_kind",2)
 a.cape.set_surface_override_material(0,fabric)
 a.fabric.append(fabric)

# A weapon can be equipped even when the chest slot is empty.
static func unarmoured(a,measure,leg_cut):
 var rows=[]
 for y in [.012,.062,.117,.18,.245,.31,.367,.411,.455]:
  var b=measure.call(a.Spine,y-.048,y+.048)
  rows.append([y,b.size.x*.53,b.size.z*.55,b.get_center().z])
 harness(a,rows,Color(LINENS[1]),measure,[],false,null,"",leg_cut)

# Leg pieces follow the femur and stop above the knee hinge.
static func breeches(a,side,cut,measure,under_hem=false):
 var leg=a["Thigh"+side]
 var m=Form.new()
 var tone=Color(BREECHES[cut-1]).srgb_to_linear()
 var seam=Color(["694538","755644","896040","95774e"][cut-1]).srgb_to_linear()
 var rows=[]
 var colors=[]
 var length=-a["Knee"+side].position.y
 # The hip pivot sits inside the waistband. A full ring there rotates up
 # through the sash as the leg swings forward. End the outer layer below it.
 for t in [.99,.92,.87,.79,.63,.36,.15,0.]:
  if under_hem and t==0.:break
  var y=-length*t
  var b=measure.call(leg,y-.045,y+.045)
  var ease=.006+([.007,.003,.012,.005][cut-1] if t in [.63,.79] else 0.)
  var r=b.size.x*.53+ease
  var x=b.get_center().x
  # The top of the trousers follows the crease of the hip. The front
  # must stop lower than the seat to clear the belt on a high step.
  var z=b.get_center().z
  var depth=b.size.z*.54+ease
  rows.append([y,r,depth,z,x])
  colors.append(seam if t in [.92,.87] else tone)
 if a.drake:preload("res://scale_fit.gd").enclose(leg,rows,12,side)
 m.loft(rows,colors,12)
 if under_hem:
  for i in m.vertices.size():
   var p=m.vertices[i]
   var top=1.-smoothstep(.15,.35,-p.y/length)
   p.y-=top*clampf(p.z*.44,0.,length*.155)
   m.vertices[i]=p
 Cloth.attach(a,"breeches"+side,leg,m.finish())

static func standard_trim(m,rows,cut,heavy):
 # Raised ribs, cross lacing, overlapping scales and quilted bands.
 for side in [-1,1]:
  var rail=[]
  var sizes=[]
  for i in range(2,9):
   var u=side*([.22,.57,.44,.74][cut-1]+.14*(i-5)/6.)
   rail.append(Cloth.point(rows[i],u,.023 if heavy else .009))
   sizes.append(.011 if heavy else .006)
  m.sweep(rail,sizes,Color.GREEN)
  if cut==1:
   for j in range(3,6):
    m.sweep([Cloth.point(rows[j],side*.19,.027),Cloth.point(rows[j+1],-side*.19,.027)],[.005,.005],Color.GREEN)
  elif cut==2:
   for j in range(3,7):
    m.oval(Cloth.point(rows[j],side*.31,.027),Vector3.ONE*.011,Color.GREEN,6)
  elif cut==3:
   for j in range(3,7):
    var c=Cloth.point(rows[j],side*.25,.026)
    m.shield([c+Vector3(-.032,.023,0),c+Vector3(.032,.023,0),c+Vector3(0,-.041,0)],c+Vector3.BACK*.015,Color(.65,.25,0.))
  else:
   m.sweep([rail[3],Cloth.point(rows[4],0.,.04),rail[1]],[.012,.013,.012],Color.GREEN)
