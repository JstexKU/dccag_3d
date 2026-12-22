extends RefCounted
# Small species-specific volumes on the existing animated links. All instances
# share geometry and paint, but an elemental or hit flash belongs to one actor.
const Relief=preload("res://relief.gd")
const B=Relief.BODY
const E=Relief.EDGE
const G=Relief.GEM
const D=Relief.DARK
const IRON=["352e43","bc9460","ff6535",5]
const IVORY=["685042","eed49d","df7038",8]
const VERDIGRIS=["2f534a","c7a86f","9deaa4",8]
const ASH=["522132","ed8943","ffce58",3]
const ICE=["254261","82dff5","d2fffb",7]
const VOID=["33235d","9470c6","72dcff",7]
const GOLD=["443137","dea854","72e4de",5]
const BRIAR=["403324","9d9a51","dbaf57",6]
const BONE=["382338","e7c793","ea4462",5]
const PLAGUE=["261b30","b58a54","f63c35",5]
const SIDES=[-1.,1.]
static var library={}
var parts={}
var palette

func part(key):
 if not parts.has(key):parts[key]=Relief.new()
 return parts[key]

func pair(key,s):
 return part(key+("L" if s<0 else "R"))

func mount(kind,joints):
 if not library.has(kind):
  sculpt(kind)
  var meshes={}
  for key in parts:
   var mesh=parts[key].finish()
   mesh.surface_set_material(0,Relief.paint(palette))
   meshes[key]=mesh
  library[kind]=meshes
 var attachments=[]
 for key in library[kind]:
  var piece=MeshInstance3D.new()
  piece.name="Relief"
  piece.mesh=library[kind][key]
  joints[key].add_child(piece)
  attachments.append(piece)
 return attachments

# A mantle tied to the upper torso. The split in front leaves the legs free.
func mantle(length,spread,ragged):
 var m=part("core")
 for s in SIDES:
  for j in 4:
   var x=.135+j*.063
   var y=length-(.13*(j%2) if ragged else .046*j)
   var z=-.128-.064*j
   var tip=x+spread+.072*j
   m.panel([s*(x-.094),1.308,s*(x+.084),1.237,s*(tip+.06),1.31-y*.83,s*tip,1.31-y,s*(tip-.187),1.31-y*.92],z,.093,B,D)
   m.bar(Vector3(s*x,1.284,z+.024),Vector3(s*tip,1.325-y,z+.024),.014,E)
  m.horn(Vector3(0,1.19,.175),Vector3(s*.492,1.561,.152),Vector3(s*.465,1.031,-.425),.125,.078,B)
  m.jewel(s*.271,1.264,.298,.07,.092)

func tusks(key,base,width,reach,radius):
 for s in SIDES:
  part(key).horn(base+Vector3(s*width,0,0),base+Vector3(s*width*1.41,-reach*.22,.111),base+Vector3(s*width*1.13,reach,.16),radius,.004,E,.86,8)

func crest(key,base,height,width,count,tone):
 var m=part(key)
 for j in count:
  var s=j/float(count-1)*2.-1.
  var x=s*width
  var stem=base+Vector3(x*.53,0.,-.135*absf(s))
  m.horn(stem,stem+Vector3(x*.48,height*.53,.04),stem+Vector3(x*.81,height*(1.-absf(s)*.47),-.2),.081,.003,tone if j%2==0 else B,.54)

func crystal(m,x,y,z,w,h,lean):
 m.panel([x-w,y,x-w+lean*.67,y+h*.76,x+lean,y+h,x+w+lean*.8,y+h*.72,x+w,y,x,y-.109],z,w*1.87,B,E,.091)
 m.jewel(x+lean*.5,y+h*.435,z+w*.64,w*.433,h*.375,G,B)

func arch(key,cx,cy,cz,r,from,to,wire,tone):
 var m=part(key)
 var start=Vector3(cx,cy,cz)
 var p=start+Vector3(cos(from),sin(from),0)*r
 for i in range(1,21):
  var a=lerpf(from,to,i/20.)
  var q=start+Vector3(cos(a),sin(a),0)*r
  m.bar(p,q,wire,tone)
  p=q

func wings(rise,length):
 for s in SIDES:
  var m=pair("wing",s)
  m.horn(Vector3(.04*s,.034,0),Vector3(.51*s,.645,.056),Vector3(1.33*s,.65,-.291),.066,.023,E)
  for i in 3:
   var start=Vector3(.554*s,.50,.042)
   var tip=Vector3((1.21-.205*i)*s,rise-length*i,-.41)
   m.horn(start,Vector3((.854-.104*i)*s,.42-.199*i,-.136),tip,.067,.004,B)
   m.horn(tip.lerp(start,.26),tip,tip+Vector3(s*.13,-.147,.052),.042,.002,E)

func shield(thorn):
 var m=part("handR")
 for s in SIDES:
  m.panel([0,.233,s*.265,.196,s*.318,-.112,s*.19,-.408,0,-.619],.60,.141,D,E)
  m.horn(Vector3(0,-.28,.627),Vector3(s*.223,-.087,.648),Vector3(s*.198,.164,.62),.041,.006,B)
  if thorn:
   for j in 3:
    var h=.091-j*.136
    m.horn(Vector3(s*.221,h,.55),Vector3(s*.468,h+.041,.62),Vector3(s*.392,h+.25,.655),.056,.004,E)
 m.jewel(0,-.079,.692,.121,.207)

func executioner():
 # A folded black cowl encloses the old comb, with an open, pointed visor.
 var m=part("head")
 for s in SIDES:
  m.panel([0,.503,s*.338,.312,s*.391,.57,s*.215,.899,0,1.011],.207,.539,B,D,.07)
  m.panel([s*.23,.426,s*.359,.509,s*.453,-.222,s*.299,-.318,s*.24,.078],.209,.402,B,D,.16)
  m.horn(Vector3(0,.496,.376),Vector3(s*.32,.378,.359),Vector3(s*.394,-.227,.261),.045,.027,E,.8)
  m.bar(Vector3(s*.041,.547,.398),Vector3(s*.287,.427,.346),.014,E)
  m.horn(Vector3(.127*s,.623,-.248),Vector3(.035*s,.94,-.44),Vector3(0,.781,-.664),.194,.024,B,.8)
 m.jewel(0,.584,.402,.067,.125)
 mantle(1.123,.204,true)
 m=part("core")
 m.panel([-.264,.894,.264,.894,.204,.259,0,.098,-.204,.259],.348,.247,B,E,.073)
 m.jewel(0,.654,.442,.106,.205,D,E)
 m.bar(Vector3(0,.725,.485),Vector3(0,.328,.473),.017,G)
 m.bar(Vector3(-.082,.521,.475),Vector3(.082,.521,.475),.015,G)
 # Long curved cleaver, brass ferrules, lit cutting edge.
 m=part("handL")
 m.panel([-.028,.528,-.525,.853,-.677,.624,-.616,.163,-.459,-.017,-.352,.168,-.057,.325],.344,.175,D,E,.105)
 m.panel([-.042,.557,-.496,.793,-.57,.412,-.458,.194,-.042,.323],.409,.064,B,D)
 m.horn(Vector3(-.497,.777,.392),Vector3(-.728,.362,.401),Vector3(-.47,.038,.378),.034,.009,G,.49,10)
 for j in 3:m.jewel(-.134-.128*j,.454+.047*j,.437,.035,.071)
 m.bar(Vector3(-.015,.493,.329),Vector3(-.015,.875,.329),.055,E)
 m.jewel(-.015,.872,.331,.074,.144)
 m=part("armR")
 m.panel([-.182,.125,.318,.305,.509,.087,.377,-.182,.006,-.177],.136,.281)
 for j in 3:m.jewel(.091+.119*j,.083,.231,.045,.099)

func sculpt(kind):
 var m
 match kind:
  "mini_executioner":
   palette=PLAGUE
   executioner()
  "orc":
   palette=IVORY
   m=part("armR")
   m.panel([-.065,.062,.293,.233,.467,.031,.358,-.226,.099,-.225],.207,.277)
   for i in 4:
    var x=.098+.086*i
    m.horn(Vector3(x,.064,.125),Vector3(x+.08,.292,.077),Vector3(x+.166,.558-.102*i,-.135),.096,.006,E)
    m.jewel(x,-.067,.31,.031,.044,D,E)
   tusks("head",Vector3(0,.021,.236),.196,.297,.068)
   m=part("handR")
   for j in 3:
    var x=(j-1)*.093
    m.horn(Vector3(x,-.111,.384),Vector3(x,-.127,.701),Vector3(x+.035,-.291,.66),.047,.005,E)
  "goblin":
   palette=VERDIGRIS
   m=part("head")
   for s in SIDES:
    m.horn(Vector3(s*.188,.226,.007),Vector3(s*.546,.38,-.063),Vector3(s*.806,.733,-.22),.118,.004,B,.53)
    m.jewel(s*.42,.36,-.001,.042,.087)
   part("handR").jewel(.019,-.119,.676,.133,.17,D,E)
  "skeleton","sprout_skeleton","fallen_crusader","death_knight":
   palette={"skeleton":IVORY,"sprout_skeleton":BRIAR,"fallen_crusader":IRON,"death_knight":ICE}[kind]
   if kind=="skeleton":
    m=part("armR")
    for j in 3:
     m.horn(Vector3(.032,.014,.1-j*.07),Vector3(.291,.181,.113-j*.07),Vector3(.351,.103+j*.093,.09-j*.098),.049,.008,E)
    part("handR").jewel(0,-.08,.684,.122,.188,B,E)
   elif kind=="sprout_skeleton":
    crest("head",Vector3(0,.49,.003),.681,.457,5,B)
    shield(true)
   elif kind=="fallen_crusader":
    mantle(.933,.201,true)
    shield(false)
   else:
    wings(.643,.45)
    shield(true)
    crest("head",Vector3(0,.469,0),.627,.391,5,G)
  "golem","deep_troll","mini_colossus":
   palette={"golem":ICE,"deep_troll":IVORY,"mini_colossus":GOLD}[kind]
   for s in SIDES:
    m=pair("arm",s)
    if kind=="golem":
     for i in 3:crystal(m,s*(.051+.108*i),.086,.096*i-.092,.148,.863-.214*i,s*(.125+.143*i))
     crystal(pair("hand",s),s*.041,-.183,.51,.159,.344,s*.053)
    elif kind=="deep_troll":
     for j in 5:
      var p=Vector3(s*(.012+j*.057),.129,.128-j*.035)
      m.horn(p,p+Vector3(.218*s,.107,.243),p+Vector3(s*.245,-.417+j*.067,.178),.113,.004,D if j%2 else B,.76)
    else:
     m.panel([-.255,.014,0,.38,.285,.063,.331,-.231,0,-.342,-.27,-.183],.231,.326)
     m.jewel(0,.033,.362,.174,.256)
   if kind=="deep_troll":
    tusks("head",Vector3(0,.011,.233),.186,.398,.089)
    m=part("core")
    for j in 7:
     var x=j*.106-.318
     m.horn(Vector3(x,1.25,-.218),Vector3(x,1.885,-.36),Vector3(x*1.84,1.682,-.74),.151,.008,B)
   elif kind=="golem":
    crystal(part("core"),0,.852,.569,.183,.501,0.)
   else:
    arch("core",0,1.548,-.317,.786,-.16,PI+.16,.047,E)
    for i in 7:
     var a=i*PI/6.
     part("core").jewel(.79*cos(a),1.548+.79*sin(a),-.286,.082,.122)
  "rat","lizard","salamander","gargoyle","toxic_basil","dragon":
   palette={"rat":IVORY,"lizard":VERDIGRIS,"salamander":ASH,"gargoyle":IRON,"toxic_basil":BRIAR,"dragon":ASH}[kind]
   var dragon=kind=="dragon"
   if kind in ["dragon","gargoyle"]:wings(.744 if dragon else .582,.563)
   if kind=="rat":
    for s in SIDES:
     part("head").horn(Vector3(.112*s,-.013,.56),Vector3(.173*s,-.188,.768),Vector3(.108*s,-.24,.655),.049,.009,E)
   elif kind=="toxic_basil":
    for s in SIDES:
     part("head").panel([.221*s,.293,.661*s,.625,.821*s,.247,.578*s,-.118,.179*s,-.091],-.042,.108,B,E)
     part("head").jewel(.586*s,.25,.004,.106,.184)
   elif dragon:
    for s in SIDES:
     part("head").horn(Vector3(s*.213,.217,.015),Vector3(s*.567,.601,-.721),Vector3(s*.764,1.029,-.906),.124,.003,E)
     for j in 3:
      part("head").horn(Vector3(.182*s,.048+j*.054,.259),Vector3(.579*s,.024+j*.156,-.087),Vector3(.684*s,.114+j*.23,-.33),.101,.006,B)
   m=part("core")
   for i in 7:
    var z=.412-i*.158
    var y=.771-absf(z)*.195
    var h={"rat":.278,"lizard":.53,"salamander":.738,"gargoyle":.593,"toxic_basil":.482,"dragon":.824}[kind]*(1.-i*.079)
    m.horn(Vector3(0,y,z),Vector3(0,y+h*.74,z-.123),Vector3(0,y+h,z-.386),.126,.005,G if kind=="salamander" else B,.52)
  "obsidian_beetle","astral_weaver":
   var beetle=kind=="obsidian_beetle"
   palette=IRON if beetle else VOID
   m=part("head" if beetle else "core")
   for s in SIDES:
    if beetle:
     m.horn(Vector3(.123*s,.215,.225),Vector3(.418*s,.544,.719),Vector3(.08*s,.955,.805),.139,.004,B)
    else:
     for i in 3:
      var q=Vector3(.226*s,1.026,-.283)
      m.horn(q,q+Vector3(.381*s,.242,.11),q+Vector3((.415+.16*i)*s,.73-.162*i,-.228),.097,.005,G)
  "slime","sporling":
   var spore=kind=="sporling"
   palette=BRIAR if spore else VERDIGRIS
   m=part("cap") if spore else part("core")
   for j in 6:
    var a=j*TAU/6.
    var p=Vector3(.251*cos(a),.289 if spore else .662,.251*sin(a))
    var top=p+Vector3(.244*cos(a),.447-(j%3)*.093,.244*sin(a))
    m.horn(p,p+Vector3(0,.403,0),top,.061,.041,B)
    m.jewel(top.x,top.y,top.z,.135 if spore else .067,.095,G,E)
  "tentacle","essence_devourer":
   palette=VOID if kind=="essence_devourer" else VERDIGRIS
   for i in 6:
    m=part("tendril"+str(i))
    var dir=Vector3(cos(i*PI/3.),0,sin(i*PI/3.))
    for j in 3:
     var v=dir*(.643-.078*j)+Vector3.UP*(.899+.13*j)
     m.horn(v,v+dir*.151+Vector3.UP*.058,v+dir*.202+Vector3.UP*.245,.067,.004,G if j==2 else E)
   if kind=="essence_devourer":
    arch("maw",0,-.03,.319,.535,0,TAU,.038,E)
    for j in 8:
     var a=j*TAU/8.
     part("maw").jewel(.489*cos(a),-.03+.489*sin(a),.349,.065,.09)
  "tome_book","scroll_mimic":
   palette=GOLD
   for s in SIDES:
    if kind=="tome_book":
     m=pair("page",s)
     m.panel([s*.101,.443,s*.56,.445,s*.56,.28,s*.41,.331,s*.304,.291],.131,.083)
     m.horn(Vector3(.433*s,.374,.119),Vector3(.713*s,.471,.075),Vector3(.596*s,.829,-.125),.063,.004,E)
    else:
     m=pair("roller",s)
     for x in [-.47,.47]:
      m.jewel(x,0,.094,.127,.158)
      m.horn(Vector3(x,0,0),Vector3(x*1.61,.043*s,0),Vector3(x*1.48,.316*s,0),.066,.008,E)
  "blight_ent","mini_boneblight":
   var ancient=kind=="mini_boneblight"
   palette=BONE if ancient else BRIAR
   for s in SIDES:
    m=pair("branch",s)
    for j in 3:
     var p=Vector3(s*(.487+.216*j),1.142-j*.195,0)
     m.horn(p,p+Vector3(.32*s,.371,0),p+Vector3(s*.109,.624,.071),.113,.005,E if ancient else B)
   if ancient:crest("core",Vector3(0,1.66,0),.976,.59,7,E)
  "drowned","miner_ghoul","imp","void_demon","mini_reaver","mini_stalker":
   match kind:
    "drowned":
     palette=VERDIGRIS
     part("core").bar(Vector3(-.293,1.12,-.141),Vector3(.71,1.765,-.375),.049,E)
     for s in SIDES:
      for i in 3:
       pair("arm",s).horn(Vector3(.09*s,.126-i*.094,.114),Vector3(.427*s,.121,-.018),Vector3(.647*s,-.177-i*.145,-.097),.073,.003,B)
    "miner_ghoul":
     palette=GOLD
     m=part("handL")
     m.horn(Vector3(-.014,.46,.328),Vector3(-.585,.806,.344),Vector3(-.876,.209,.317),.132,.004,E)
     part("head").jewel(0,.493,.333,.132,.146)
    "imp":
     palette=ASH
     wings(.617,.337)
     crest("head",Vector3(0,.44,.03),.605,.26,3,G)
    "void_demon":
     palette=VOID
     wings(.91,.515)
     tusks("head",Vector3(0,.036,.19),.149,.222,.052)
     crest("core",Vector3(0,1.172,-.217),1.004,.604,7,D)
    "mini_reaver":
     palette=ASH
     wings(.92,.56)
     for s in SIDES:
      m=pair("hand",s)
      m.horn(Vector3(.011*s,.429,.327),Vector3(.688*s,.778,.321),Vector3(.47*s,-.071,.33),.123,.01,G)
      m.jewel(.023*s,.399,.455,.086,.146)
    "mini_stalker":
     palette=VOID
     mantle(1.106,.446,true)
     for s in SIDES:
      pair("hand",s).horn(Vector3(s*.02,.082,.327),Vector3(.378*s,.567,.311),Vector3(.148*s,.993,.317),.065,.003,G)
  "phantom","chrono_phantom","dryad","archive_keeper","blood_cultist","shadow_inquisitor":
   palette={"phantom":ICE,"chrono_phantom":GOLD,"dryad":VERDIGRIS,"archive_keeper":VOID,"blood_cultist":PLAGUE,"shadow_inquisitor":BONE}[kind]
   match kind:
    "phantom":
     mantle(1.327,.369,true)
     for s in SIDES:pair("hand",s).horn(Vector3(0,-.173,.306),Vector3(.435*s,-.43,.335),Vector3(.435*s,-.864,-.174),.093,.003,G)
    "chrono_phantom":
     arch("core",0,1.47,-.347,.935,0,TAU,.043,E)
     for i in 12:
      var a=i*TAU/12.
      part("core").jewel(.933*cos(a),1.47+.933*sin(a),-.321,.061,.098)
    "dryad":
     crest("head",Vector3(0,.45,.042),.653,.514,7,B)
     for s in SIDES:
      m=pair("arm",s)
      for j in 4:m.horn(Vector3(0,.059,-.02),Vector3(.241*s,.294,.033),Vector3((.36+.101*j)*s,.404-.13*j,.062),.075,.003,G if j==1 else B,.46)
    "archive_keeper":
     mantle(.887,.373,false)
     m=part("handL")
     for s in SIDES:
      m.panel([0,.893,s*.329,1.18,s*.069,1.399],.37,.092)
    "blood_cultist":
     tusks("head",Vector3(0,.333,0),.196,.586,.107)
     m=part("handL")
     m.horn(Vector3(0,1.11,.328),Vector3(-.235,1.461,.327),Vector3(.056,1.64,.327),.109,.002,G)
    "shadow_inquisitor":
     mantle(1.16,.124,false)
     m=part("core")
     for s in SIDES:m.panel([0,1.07,s*.237,1.362,s*.477,1.571,s*.299,.915],.269,.229,D,E)
