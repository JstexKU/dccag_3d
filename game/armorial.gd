extends RefCounted

const Relief=preload("res://relief.gd")
const B=Relief.BODY
const E=Relief.EDGE
const G=Relief.GEM
const D=Relief.DARK
const SIGIL={
 "human":"e5ad55","elf":"78dfaa","dwarf":"ff983a","beastman":"ffcf79",
 "demonkin":"ff5172","dragonkin":"ff732c","olongr":"61ebda"}
static var library={}

# Each mirrored pair uses one mold. A negative scale mirrors the whole closed
# volume, including its bevels. No runtime edits to the source meshes.
static func mount(a):
 a.reliefs={}
 for key in ["plateL","plateR","shinL","shinR","bib","Hat","main","off"]:
  var n=MeshInstance3D.new()
  n.name="Heraldry"
  n.visible=false
  a[key].add_child(n)
  a.reliefs[key]=n
  a.solids.append(n)

static func wear(a,slot,kind,race,palette,factor=1.):
 var n=a.reliefs[slot]
 var key=[kind,race] if kind in ["shoulder","greave","belt","helm","blade"] else [kind]
 if not library.has(key):
  var m=Relief.new()
  match kind:
   "shoulder":shoulder(m,race)
   "greave":greave(m,race)
   "belt":belt(m,race)
   "helm":helm(m,race)
   _:weapon(m,kind,race)
  if m.points.is_empty():return
  library[key]=m.finish()
 n.mesh=library[key]
 n.set_surface_override_material(0,Relief.paint(palette))
 n.scale=Vector3(-1 if slot in ["plateL","shinL"] else 1,1,1)*factor
 if slot in ["main","off"]:n.scale*=preload("res://weapon_fit.gd").section(a.weapon)
 n.visible=true

static func fit(a,race,job,finishes,heavy,weapon_form):
 for n in a.reliefs.values():n.visible=false
 if finishes.is_empty():return
 for side in ["L","R"]:
  if a.bib.visible:wear(a,"plate"+side,"shoulder",race,finishes[2],1. if heavy else .79)
  if a["shin"+side].visible:wear(a,"shin"+side,"greave",race,finishes[3])
 if a.bib.visible:wear(a,"bib","belt",race,finishes[2])
 if a.Hat.visible and job in ["tank","warrior","paladin"] and not a.headgear.begins_with("mill_crown_"):
  wear(a,"Hat","helm",race,finishes[1])
 if not a.main.visible:return
 var metal=finishes[0]
 var style=a.weapon
 if style in ["blade","thrust","knives","dagger"]:style="blade"
 if style in ["mace","hammer"]:style="hammer"
 # Monk meshes already include the knuckle guard and the correct blade count.
 if job=="monk" and style in ["claw","fist"]:return
 # Named staves already carry their own crown and gem.
 if style=="spell":return
 # These pairs share a cast head in the standard kit. Use the actual
 # item form so a material change alone never changes its silhouette.
 if job=="cleric" and weapon_form==4:style="light_mace"
 if job=="paladin" and weapon_form==3:style="sun_morningstar"
 wear(a,"main",style,race,metal)
 # Shields have a modelled boss. A second flat relief obscures the rim.
 if a.off.visible and not a.shield:wear(a,"off",style,race,metal)

static func shoulder(m,race):
 match race:
  "human":
   # Fluted rondel over a split lappet.
   m.panel([.02,.08,.19,.16,.32,.045,.30,-.13,.205,-.29,.073,-.16],.205,.18)
   for i in 3:
    var x=.123+i*.064
    m.bar(Vector3(x,.033,.252),Vector3(x,-.116-(i%2)*.07,.252),.012)
   m.jewel(.185,.044,.262,.064,.071)
  "elf":
   for i in 3:
    var x=.15+.078*i
    var y=.44-.134*i
    m.panel([.022,-.08,.056,.104,x,y,x+.044,y-.21,.189,-.106],.07+i*.058,.105,B,E,.105)
    m.horn(Vector3(.074,-.07,.113+i*.058),Vector3(.171,.014,.113+i*.058),Vector3(x,y-.04,.113+i*.058),.014,.003,G)
  "dwarf":
   # Stepped, chamfered forge plates and a square-set rune.
   for i in 3:
    var h=.156-.103*i
    var x=.36-.022*i
    m.panel([.042,h-.02,.11,h+.065,x-.048,h+.065,x,h,x-.025,h-.083,.108,h-.106],.147+.037*i,.248)
    m.jewel(x-.054,h-.012,.231+.037*i,.025,.023,E,D)
   m.panel([.026,.091,.168,.172,.31,.09,.31,-.069,.17,-.16,.026,-.074],.282,.103,D)
   m.jewel(.168,.009,.32,.091,.115)
   m.jewel(.168,.009,.344,.037,.063,D,E)
  "beastman":
   for i in 5:
    var x=.02+.058*i
    var y=.071-.022*i
    m.horn(Vector3(x,y,.111),Vector3(x+.127,.059,.258),Vector3(x+.141,-.227+.026*i,.209),.078,.005,D if i%2 else B,.65)
   for i in 3:
    m.horn(Vector3(.097+.064*i,.026,.148),Vector3(.172+.077*i,.063,.23),Vector3(.203+.095*i,.26-i*.037,.211),.061,.004,E)
  "demonkin":
   m.panel([.025,.036,.217,.201,.329,.065,.196,-.19,.067,-.071],.2,.22)
   for i in 2:
    var x=.146+i*.018
    m.horn(Vector3(x,.03,.13-i*.16),Vector3(.51,.129,-.01-i*.17),Vector3(.315+.084*i,.46-.16*i,-.202-i*.13),.089,.004,D,.8,10)
   m.jewel(.185,.034,.273,.047,.115)
  "dragonkin":
   for i in 3:
    var x=.182+.096*i
    var y=.384-.13*i
    var z=.048+.074*i
    m.panel([.005,.047,x,y,x+.055,y-.21,.222,-.167,.044,-.108],z,.142,B,E,.12)
    m.jewel(x*.74,y*.43,z+.052,.033,.072,G,D)
  "olongr":
   for i in 3:
    var x=.135+.085*i
    var y=[.445,.313,.207][i]
    m.panel([x-.135,.044,x-.061,y-.078,x+.044,y,x+.094,y-.115,x+.106,-.027,x,-.186],.032+i*.079,.206,D,B,.18)
    m.jewel(x,.052,.109+i*.079,.044,.116,G,E)

static func greave(m,race):
 var h={"elf":.159,"dwarf":.054,"dragonkin":.13,"olongr":.114}.get(race,.088)
 m.panel([-.092,-.041,-.06,.025,0,h,.084,.013,.124,-.06,.067,-.155,0,-.214,-.068,-.139],.17,.102)
 m.jewel(.012,-.056,.208,.039,.08,G,D)
 if race in ["elf","dragonkin","demonkin"]:
  m.horn(Vector3(.082,-.116,.061),Vector3(.188,-.012,.076),Vector3(.191,h,-.072),.049,.005,E)

static func belt(m,race):
 var long=race in ["human","elf","demonkin"]
 var h=.373 if long else .267
 for side in [-1,1]:
  var s=float(side)
  m.panel([0,.156,s*.188,.153,s*.283,.082,s*.259,-.008,s*.126,.042,0,.051],.259,.123,D,B)
  for j in 3:
   m.jewel(s*(.087+j*.065),.105-.014*j,.292,.014,.018,E,D)
  m.panel([s*.048,.085,s*.197,.038,s*.219,-h*.67,s*.13,-h,s*.032,-h*.69],.248,.095)
  m.bar(Vector3(s*.129,.052,.287),Vector3(s*.129,-h+.065,.287),.012,E)
 m.jewel(0,.098,.313,.103,.086,D,E)
 m.jewel(0,.097,.347,.045,.056)

static func helm(m,race):
 # The forehead stays exposed below the band. Open sides accommodate the ears.
 for s in [-1.,1.]:
  match race:
   "elf","dragonkin":
    for i in 3:
     var x=.282+.075*i
     var y=.77-.089*i
     m.horn(Vector3(s*.225,.404,.173-.094*i),Vector3(s*x,.58,.03-.127*i),Vector3(s*(x+.112),y,-.308),.069,.004,B if i==1 else E,.5)
   "dwarf":
    m.horn(Vector3(s*.242,.394,.033),Vector3(s*.541,.432,.06),Vector3(s*.451,.691,-.083),.101,.006,E,.8,9)
    m.horn(Vector3(s*.236,.396,.03),Vector3(s*.327,.42,.045),Vector3(s*.361,.466,.035),.116,.071,B)
   "beastman":
    m.horn(Vector3(s*.207,.387,.18),Vector3(s*.35,.373,.318),Vector3(s*.259,.163,.34),.068,.005,E)
   "demonkin":
    m.panel([0,.396,s*.167,.43,s*.259,.632,s*.043,.56],.264,.146)
   "olongr":
    m.jewel(s*.152,.542,.119,.1,.203)
   "human":
    m.horn(Vector3(0,.51,.134),Vector3(s*.056,.931,-.127),Vector3(s*.079,.432,-.51),.112,.014,B,.73,12)
 m.jewel(0,.496,.296,.071,.122)

static func weapon(m,style,race):
 match style:
  "axe":
   for s in [-1.,1.]:
    m.panel([s*.044,.93,s*.304,1.045,s*.364,.846,s*.322,.582,s*.278,.463,s*.057,.669],.039,.094,B,E,.17)
    m.jewel(s*.183,.798,.078,.073,.12)
    m.bar(Vector3(s*.083,.777,.09),Vector3(s*.173,.779,.09),.017)
   m.jewel(0,.775,.109,.089,.129,D,E)
   m.jewel(0,.775,.142,.043,.074)
  "bow":
   for s in [-1.,1.]:
    m.horn(Vector3(0,s*.118,0),Vector3(0,s*.262,.219),Vector3(0,s*.469,.035),.044,.004,E)
    m.horn(Vector3(0,s*.161,0),Vector3(0,s*.214,.199),Vector3(0,s*.303,.207),.045,.007,G)
  "spell":
   for s in [-1.,1.]:
    m.horn(Vector3(0,.654,0),Vector3(s*.418,.862,-.052),Vector3(s*.31,1.31,-.046),.066,.008,B)
    m.bar(Vector3(s*.278,1.038,-.045),Vector3(s*.224,1.038,.042),.028,E)
    m.jewel(s*.224,1.038,.052,.062,.123)
   m.jewel(0,.71,.097,.085,.157)
  "light_mace":
   # Swept wings clasp the sides of the flanged head.
   for s in [-1.,1.]:
    for j in 3:
     var y=.669+.081*j
     m.horn(Vector3(s*.062,y,.102),Vector3(s*.276,y+.036,.167),Vector3(s*(.29+.03*j),y+.167,.072),.049,.005,E,.59)
   m.jewel(0,.808,.268,.098,.175,D,E)
   m.jewel(0,.81,.308,.064,.112,G,E)
  "sun_morningstar":
   # A sun disc on the front face leaves the mace spikes exposed.
   for i in 8:
    var axis=Vector3(cos(TAU*i/8.),sin(TAU*i/8.),0.)
    var c=Vector3(0,.836,.236)
    m.horn(c+axis*.045,c+axis*.122,c+axis*(.253 if i%2==0 else .19),.04,.004,E,.6)
   m.jewel(0,.836,.244,.134,.134,B,E)
   m.jewel(0,.836,.303,.077,.077,G,E)
  "hammer":
   for s in [-1.,1.]:
    m.panel([0,.554,s*.244,.675,s*.209,.811,0,.848],.044,.125)
   m.jewel(0,.728,.144,.078,.166)
  "shield":
   for s in [-1.,1.]:
    for j in 3:
     var x=s*(.159+j*.055)
     m.panel([0,.061,x,.279-.066*j,x,-.021-.049*j,0,-.204],.292-j*.018,.098,B,E)
   m.jewel(0,.016,.369,.086,.165)
  "book":m.jewel(0,0,.365,.096,.142)
  "song":m.jewel(0,-.465,.139,.081,.121)
  "claw":
   for i in [-1,0,1]:
    m.horn(Vector3(0,i*.063,.112),Vector3(.113,i*.105,.328),Vector3(.012,i*.096,.5),.05,.003,E)
  "blade":
   for s in [-1.,1.]:
    var w=.29 if race in ["dwarf","olongr"] else .214
    m.horn(Vector3(0,.17,.047),Vector3(s*w,.12,.021),Vector3(s*w,.33,0),.052,.007,E)
   m.jewel(0,.176,.088,.068,.096)
