extends RefCounted

const Form=preload("res://anatomy/facets.gd")
const Cloth=preload("res://civilian_clothes.gd")
const Leather=preload("res://leather_cut.gd")
const Limbs=preload("res://limb_gear.gd")
const Monk=preload("res://monk_cut.gd")
const LENGTH={"bard":[.21,.27,.54,.34],"cleric":[.74,.64,.48,.59],"mage":[.60,.79,.69,.85],"warlock":[.74,.81,.65,.84]}
const DYES={"bard":["942f47","26625e","583962","352e58"],
 "cleric":["ded2ae","394867","718090","c6bda5"],"mage":["45598b","38467d","396f83","322f64"],
 "warlock":["532941","3d2349","483e47","291d3b"],"monk":["866342","a7552e","72332a","355457"]}
const BORDER={"bard":"dea554","cleric":"ccaa65","mage":"dbc48a","warlock":"c47a66","monk":"ebb669"}

static func applies(_a,job):
 return LENGTH.has(job) or job=="monk"

static func dye(job,cut,material):
 return Color(DYES[job][cut-1]).lerp(Color(material),.22)

static func lapels(m,rows,job,cut):
 if job in ["bard","cleric"]:
  var stole=job=="cleric"
  for side in [-1,1]:
   var edge=[]
   for i in range(2,9):
    var x=side*(.35 if stole else .10+.012*(i-2)*(i-2))
    var p=Cloth.point(rows[i],x,.012)
    edge.append(p)
    if not stole and i<6:
     m.oval(p+Vector3.BACK*.01,Vector3.ONE*.007,Color.GREEN,6)
   Leather.cord(m,edge,.026 if stole else .009,Color.BLUE if stole else Color.GREEN)
   if stole:Leather.cord(m,edge.map(func(p):return p+Vector3.BACK*.022),.005,Color.GREEN)
  if not stole:return
  if cut>=3:
   for i in range(3,6):
    var band=[]
    for j in range(-4,5):band.append(Cloth.point(rows[i],j*.18,.023))
    Leather.cord(m,band,.021,Color(.65,0.,0.))

 for s in [-1,1]:
  var path=[]
  for i in range(2,9):
   var u=(i-2)/6.
   var x=s*(.12+.48*u)
   if job=="monk":x=lerpf(-.69,.55,u) if s==1 else lerpf(.14,-.59,(i-6)/2.)
   if job=="warlock":x=s*(.11+.53*pow(u,2.))
   if job=="monk" and s==-1 and i<6:continue
   path.append(Cloth.point(rows[i],x,.015))
  if job=="monk":
   # Return the two edges of the wrap over the shoulder to the back yoke.
   var shoulder=s*rows[8][1]*.6
   path.append(Vector3(shoulder,.502,rows[8][2]*.59))
   path.append(Vector3(shoulder,.512,0.))
   path.append(Vector3(shoulder,.491,-rows[8][2]*.63))
   path.append(Vector3(shoulder,.416,rows[7][3]-rows[7][2]*.85))
   var facing=path.slice(-6)
   m.sweep(facing,[.022,.028,.028,.028,.024,.009],Color.RED,.24,8,Vector3.RIGHT)
  Leather.cord(m,path,.019 if job=="monk" else .013,Color(.25,0.,0.))
  Leather.cord(m,path.map(func(p):return p+Vector3.BACK*.014),.004,Color.GREEN)
 if job=="monk":return
 var pin=Cloth.point(rows[5],0.,.024)
 var w=.026 if cut<3 else .039
 var tip=Vector3.UP*w*1.35
 var side=Vector3.RIGHT*w
 if job in ["mage","cleric"]:
  for i in 8:
   var angle=i*TAU/8.
   var v=Vector3(sin(angle),cos(angle),0)
   var cross=Vector3(v.y,-v.x,0)*.009
   m.shield([pin-cross,pin+v*w*(1.55 if i%2==0 else .97),pin+cross],pin+v*.011+Vector3.BACK*.004,Color.GREEN)
 else:
  m.shield([pin+tip,pin+side,pin-tip*1.5,pin-side],pin+Vector3.BACK*.01,Color.GREEN)
 m.oval(pin+Vector3.BACK*.012,Vector3(.013,.019,.009),Color.BLUE,6)

static func sash(a,surface,m,job,cut,tint,edge):
 var band=Color("692929" if job=="monk" else "272138").lerp(tint,.21).srgb_to_linear()
 var gold=edge.srgb_to_linear()
 var low=.048 if job=="monk" else .054
 surface.belt(a,m,[low,low+.009,.081,.086,.108,.115],[gold,band,band.lightened(.045),band,gold],job!="monk")
 var knot=surface.sample(a.belt_ring,.55 if job=="monk" else 0.)
 m.oval(knot,Vector3(.043,.034,.021),band if job=="monk" else gold)
 m.oval(knot+Vector3.BACK*.015,Vector3(.026,.023,.013),tint.srgb_to_linear(),6)
 for s in [-1,1]:
  var end=knot+Vector3(s*.043,-.119-(.038 if s==1 else 0.),.048)
  var path=[knot,knot.lerp(end,.6)+Vector3.BACK*.018,end]
  Leather.cord(m,path,.012 if job=="monk" else .005,band if job=="monk" else gold)
  m.oval(end,Vector3(.009,.013,.008),gold,6)
 if cut>=3:
  for i in range(-3,4):
   var u=i*.22
   m.oval(surface.sample(a.belt_ring,asin(u))+Vector3(0,.013,.004),Vector3.ONE*.006,gold,5)

static func dress(a,job,cut,measure,paint):
 if job=="monk":
  a.cape.hide()
  for side in ["L","R"]:
   Monk.arm(a,side,cut,paint)
   Monk.flap(a,side,cut,measure,paint)
  return
 # End the shoulder mantle above the flared skirt. Keep the collar anchored.
 if a.cape.visible:
  var bounds=a.cape.mesh.get_aabb()
  a.cape.scale.y=minf(a.cape.scale.y,(.41+.012*cut)/bounds.size.y)
  a.cape.position.y=.466-a.cape.scale.y*bounds.end.y
 var tint=paint.get_shader_parameter("dye")
 var edge=paint.get_shader_parameter("edging")
 var fabric=tint.srgb_to_linear()
 var trim=edge.srgb_to_linear()
 var seam=a.hem_seam
 var mesh=Cloth.pleats(a,LENGTH[job][cut-1],fabric,trim,measure,seam,null,job,cut)
 mesh.set_meta("robe",job+str(cut))
 Cloth.mount_hem(a,mesh)
 for side in ["L","R"]:
  var arm=a["Sleeve"+side]
  var b=measure.call(arm,-.122,.11)
  var r=maxf(b.size.x,b.size.z)*.56
  var cap=Form.new()
  var hem=-r*(.99+.11*cut)
  var span=r*(1.12 if job=="cleric" else 1.22)
  var rows=[]
  for v in [[hem,span],[hem+.009,span],[hem+.019,span*.96],[.0,r*1.13],[r*.54,r*.91],[r*.73,r*.38]]:
   rows.append([v[0],v[1],v[1],b.get_center().z,b.get_center().x])
  var tones=[Color.RED,Color.GREEN,Color(.34,0,0),Color.RED,Color.RED,Color.RED]
  var mineral=a.design.race=="olongr"
  if mineral:
   # Seat the dome over the mineral ridge and turn the hem inward.
   # A solid bottom disc would cut straight across the upper arm.
   rows[-1][0]=maxf(rows[-1][0],b.end.y+.008)
   preload("res://scale_fit.gd").enclose(arm,rows,16,side)
   rows.push_front(Limbs.ring(rows[0],hem+.006,-.006))
   tones.push_front(Color.RED)
  cap.loft(rows,tones,16,1.,null,false,mineral)
  var plate=a["plate"+side]
  Limbs.mount_piece(plate,cap,paint)
  plate.mesh.set_meta("robe_cap",true)
  a["cap_rest"+side]=Vector3.ZERO
  if a.has("reliefs"):a.reliefs["plate"+side].hide()
  var sleeve=Form.new()
  var wrist=Limbs.wrist_y(a,side)
  var cuffs=Limbs.forearm(a,side,wrist+.008,wrist*.27)
  for i in 7:
   var flare=(1.-i/6.)*(.009 if job in ["bard","cleric"] else .014+cut*.004)
   cuffs[i][1]+=flare
   cuffs[i][2]+=flare
  Limbs.band(sleeve,cuffs,fabric)
  Limbs.strap(sleeve,cuffs[0],trim,.007,true)
  if cut>1:Limbs.strap(sleeve,cuffs[1],trim,.004,true)
  Limbs.mount_cuff(a,side,sleeve)
