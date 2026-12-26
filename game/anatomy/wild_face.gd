extends "res://anatomy/humanoid_face.gd"
# Skull coordinates use the same height and frontal meridians as the other
# heads. The two arcades extend forwards from independent jaw hinges.
var dragon
var cat
var muzzle_width
var front
var undercoat

func build():
 dragon=p.race=="dragonkin"
 cat=p.feline
 front=g.snout
 orbit=.531 if dragon else .486
 muzzle_width=(.227 if dragon else (.157 if cat else .146))*[1.,.823,1.103,.945][nose]
 if female:muzzle_width*=.921
 undercoat=skin.lerp(Color("ecd8ba").srgb_to_linear(),.491 if not dragon else .218)
 skull()
 muzzle()
 for s in [-1,1]:
  eye(s)
  if dragon:scales(s)
  else:
   pinna(s)
   ruff(s)
  if p.v[5]!=0:markings(s)

func skull():
 var start=g.vertices.size()
 var old=[]
 var depth=.063 if dragon else .023
 # Height, width, muzzle plane, nape and orbit recession.
 for row in [[.017,jaw*.47,.278,-.081,0.],[.076,jaw*.773,.34,-.239,0.],
  [.167,jaw,.397,-.353,0.],[.248,w*.924,.419,-.426,0.],
  [.332,w*.986,.437,-.478,0.],[orbit-.097,w*1.012,.439,-.512,.017],
  [orbit-.047,w,.434,-.525,.033],[orbit,w*.98,.421,-.536,.047],
  [orbit+.049,w*.991,.414,-.538,.034],[orbit+.104,w,.429,-.525,.009],
  [.716,w*.983,.414,-.497,0.],[.82,w*.908,.331,-.436,0.],
  [.915,w*.677,.209,-.359,0.],[.976,w*.337,.067,-.207,0.]]:
  var ring=[]
  for k in range(-12,12):
   var j=absi(k)
   var t=[0.,.116,.249,.398,.556,.718,.858,.963,1.,.935,.747,.405,0.][j]
   var x=row[1]*t
   var y=row[0]
   var z=lerpf(row[2],row[3],[0.,.004,.016,.034,.063,.104,.179,.303,.491,.68,.84,.96,1.][j])
   if j<8:
    z+=depth*(1.-smoothstep(.493,.799,y))*(1.-t*.431)
    z-=row[4]*sin(PI*t)
    y+=.019*smoothstep(.22,.852,t)*exp(-pow((y-orbit)/.127,2.))
   if female:x*=1.-.091*(1.-smoothstep(.111,.439,y))
   ring.append(Vector3(signi(k)*x,y,z))
  ring=refine_ring(ring)
  contours.append(ring.slice(24,39))
  if old:g.link(old,ring,Vector3(0,row[0],-.032),skin)
  else:g.cap(ring,Vector3(0,.012,.116),undercoat,Vector3.DOWN)
  old=ring
 g.cap(old,Vector3(0,1.,-.088),skin,Vector3.UP)
 g.soften(start,.593 if dragon else .861)
 for i in range(start,g.vertices.size()):
  var v=g.vertices[i]
  var arch=exp(-pow((v.y-orbit)/.081,2.)-pow((absf(v.x)/w-.5)/.318,2.))
  var tint=skin.lerp(shade,arch*smoothstep(.187,.371,v.z)*.931)
  if not dragon:
   var mask=smoothstep(.169,.372,v.z)*(1.-smoothstep(.224,.395,v.y))
   tint=tint.lerp(undercoat,mask)
  g.colours[i]=tint

func markings(s):
 var mark=p.v[5]
 var pigment=shade.lerp(p.ink,.57) if not dragon else skin.lerp(p.hair,.64)
 # A contrasting mantle follows the eye sockets. Smaller marks sit on
 # the same facial meridians, including on the short feline skull.
 if not dragon and mark==3:
  var high=[]
  var low=[]
  for i in 8:
   var u=float(i)/7.
   var x=s*w*(.113+.757*u)
   low.append(surface(x,orbit+.061+.048*u,.005))
   high.append(surface(x,orbit+.063+.21*sin(PI*u)+.08*u,.005))
  g.ribbon(low,high,pigment)
  return
 for i in 3:
  var x=s*w*(.293+.177*i)
  var y=orbit+.159+.043*sin(i*2.)
  var r=.023 if dragon else .019
  if (not dragon and mark==1) or (dragon and mark==2):
   g.sweep([surface(x,y+.033),surface(x+s*.045,y+.072,.013),surface(x+s*.088,y+.121)],
    [r*.369,r,.001],pigment,.491,5,Vector3.BACK)
  else:
   if mark==3:r*=.58
   g.shield([surface(x-r,y),surface(x,y+r*1.53),surface(x+r,y),surface(x,y-r)],
    surface(x,y,.012),pigment)

func brow(s,tilt,_dark):
 var upper=[]
 var lower=[]
 var edge=[]
 var ridge=[]
 for i in 8:
  var t=i/7.
  var x=s*w*(.193+.67*t)
  var y=orbit+.046+tilt*(2.*t-1.)+.022*sin(PI*t)
  var h=(.018 if not dragon else .037)*sin(PI*(.052+.902*t))
  lower.append(surface(x,y,.012))
  edge.append(surface(x,y+h*.81,.032 if dragon else .018))
  upper.append(surface(x,y+.017+h*1.457,.002))
  ridge.append(surface(x,y+.007+h*1.175,.041 if dragon else .014))
 g.ribbon(lower,edge,shade.darkened(.096))
 g.ribbon(edge,ridge,skin.lerp(p.hair,.277))
 g.ribbon(ridge,upper,skin.lerp(p.light,.203) if dragon else skin.lerp(undercoat,.361))

# Cross sections perpendicular to the snout, including the lip line.
func arcade(rows,color):
 var old=[]
 var prev=Vector3.ZERO
 var first=g.vertices.size()
 for row in rows:
  var loop=[]
  var q=Vector3(0,row[1],row[0])
  for j in 24:
   var angle=j*TAU/24
   var x=sin(angle)
   var y=cos(angle)
   loop.append(q+Vector3(row[2]*signf(x)*pow(absf(x),.817),
    (row[3] if y>0. else row[4])*signf(y)*pow(absf(y),.81),0))
  if old:g.link(old,loop,prev.lerp(q,.5),color)
  else:g.cap(loop,q,color,Vector3.FORWARD)
  prev=q
  old=loop
 g.cap(old,prev+Vector3.BACK*.011,color,Vector3.BACK)
 g.soften(first,.588 if dragon else .849)

func muzzle():
 var x=muzzle_width
 var hinge=.167 if dragon else .163
 var gap=.249 if dragon else .244
 var jaw_end=front-(.028 if dragon else (.041 if cat else .052))
 var center=lerpf(.311,front,.491)
 # Keep the hinge broad and tuck the chin behind the nose.
 arcade([[hinge,.207,jaw*1.081,.146,.151],[.331,.174,x*1.29,.109,.114],
  [center,.178,x*1.091,.084,.089],[jaw_end-.052,.187,x*.919,.077,.071],
  [jaw_end,.193,x*.716,.058,.054]],undercoat)
 arcade([[.267,.237,jaw*.847,.027,.02],[center,gap,x*1.072,.026,.027],
  [front-.068,gap+.004,x*.968,.022,.021],[jaw_end-.004,gap+.006,x*.685,.012,.014]],p.ink)
 arcade([[.196,.345,jaw*1.066,.136,.105],[.311,.352,x*1.27,.144,.103],
  [center,.344,x*1.096,.137 if dragon else .12,.094],
  [front-.072,.335,x,.109 if dragon else .093,.088],
  [front,.339,x*.781,.061,.071]],skin)
 if dragon:
  # Keeled nasal bridge, labial plates, nostril lips and visible fangs.
  var keel=[.0,-.013,.018,.047][nose]
  for s in [-1,1]:
   # A broad masseter bridges the jaw angle and the last labial plate.
   var first=g.vertices.size()
   g.sweep([Vector3(s*w*.632,.397,.184),Vector3(s*w*.792,.273,.241),
    Vector3(s*w*.641,.158,.312),Vector3(s*x*.815,.139,.487)],
    [.103,.131,.118,.053],skin.lerp(undercoat,.24),.846,8,Vector3.RIGHT)
   g.soften(first,.66)
   # Continue the high orbital ridge into the horn root; the inner
   # scute stays on the skull when the crest is hidden by a helmet.
   var crest=skin.lerp(p.hair,.191)
   g.sweep([surface(s*w*.21,.615),surface(s*w*.41,.672,.044),
    surface(s*w*.657,.744,.039),Vector3(s*w*.752,.798,.061)],
    [.014,.061,.084,.093],[skin,skin.lerp(p.light,.109),crest,crest],.56,7,Vector3.BACK)
   var out=Vector3(s*.667,.641,.416)
   var q=Vector3(x*s*.716,.395,front-.048)
   var edge=[]
   var inset=[]
   for i in 10:
    var t=TAU*i/10
    var d=Vector3(s*.031,-.032,-.003)*cos(t)+Vector3(-s*.024,-.017,.058)*sin(t)
    edge.append(q+d)
    inset.append(q+d*.583+out*.013)
   g.link(edge,inset,q-out*.149,skin.lerp(p.light,.211))
   g.cap(inset,q+out*.005,p.ink,out)
   for i in 4:
    var a=Vector3(x*s*(1.137-.066*i),.295,.408+i*(front-.506)/3.)
    g.shield([a+Vector3(-s*.024,.061,-.075),a+Vector3(-s*.028,.054,.062),
     a+Vector3(-s*.023,-.027,.058),a+Vector3(-s*.016,-.038,-.049)],a+Vector3(s*.027,0.,0.),
     skin.lerp(p.light,.259),Vector3.RIGHT*s)
   for i in 2:
    var a=Vector3(x*s*(.976-.146*i),.308,front-.238+.151*i)
    g.sweep([a,a+Vector3(0,-.048,-.002),a+Vector3(s*.009,-.142+.029*i,-.039)],
     [.028,.021,.001],Color("f4ddbb").srgb_to_linear(),.847,6,Vector3.RIGHT)
   g.sweep([Vector3(s*.081,.563,.413),Vector3(s*.091,.501+keel*.42,.496),
    Vector3(s*.082,.436+keel,center+.046),Vector3(s*.049,.413,front-.051)],
    [.021,.048,.036,.004],skin.lerp(p.light,.218),.642,6,Vector3.UP)
 else:
  # A tapered bridge from the inner eye corners to the nose leather.
  var pad=front+.008
  arcade([[.338,.423,x*.73,.121,.073],[.422,.426,x*.694,.085,.081],
   [center+.034,.404,x*.63,.069,.061],[front-.021,.378,x*.516,.031,.053]],skin)
  for s in [-1,1]:
   var first=g.vertices.size()
   # Carry the light muzzle up the lateral cheek, behind the whisker pad.
   g.sweep([Vector3(s*w*.71,.365,.216),Vector3(s*w*.537,.291,.324),
    Vector3(s*x*.877,.289,center),Vector3(s*x*.59,.283,pad-.046)],
    [.052,.082,.069,.061],[skin,skin.lerp(undercoat,.32),skin.lerp(undercoat,.63),undercoat],
    .708,8,Vector3.UP)
   g.oval(Vector3(s*x*.468,.297,pad-.051),Vector3(x*.685,.071,.074),undercoat,16)
   g.soften(first,.819)
   for i in 3:
    var a=Vector3(s*x*(.376+.201*i),.314-.018*(i%2),pad+.022-.004*i)
    g.shield([a+Vector3.RIGHT*.006,a+Vector3.UP*.007,a-Vector3.RIGHT*.006,a-Vector3.UP*.007],
     a+Vector3.BACK*.003,shade)
  var z=front+.048
  var r=x*[.803,.598,.692,.674][p.ear]
  var n=Color("4a242c" if cat else "2c222b").srgb_to_linear()
  g.loft([[.297,r*.229,.027,z-.031],[.323,r*(.534 if cat else .791),.046,z-.035],
   [.363,r,.059,z-.047],[.391,r*.954,.049,z-.051],[.407,r*.642,.031,z-.059]],n,16,.79)
  for s in [-1,1]:
   var q=Vector3(r*s*.539,.356,z+.006)
   g.shield([q+Vector3(s*.024,.013,0),q+Vector3(-s*.018,.006,.006),
    q+Vector3(-s*.013,-.012,0),q+Vector3(s*.011,-.014,0)],q+Vector3.BACK*.005,n.darkened(.842))

func pinna(s):
 var height=[.433,.326,.537,.382][p.ear]*[1.,.823,1.119,.709 if s==1 else .982][p.v[14]]
 var reach=[.107,.229,.171,.196][p.ear]
 var a=Vector3(s*w*.718,.697,.197)
 var axis=Vector3(s*.859,0,-.51)
 var n=Vector3(s*.51,0,.859)
 var center=a+Vector3(s*.047,.129+height*.226,-.042)
 var outline=[[-.125,.065],[-.103,.21],[-.027,.272],[.058,.41],[.089,.68],
  [.128,.935],[.144,1.],[.167,.927],[.197,.646],[.225,.345],[.231,.144],[.167,.011],[.034,-.047]]
 var old=[]
 var first=g.vertices.size()
 for layer in [[.856,-.093],[1.,-.026],[.958,.014],[.772,.029],[.634,-.003]]:
  var loop=[]
  for t in outline:
   var top=smoothstep(.135,1.,t[1])
   # Broad feline pinnae flare from the base. Canine tips lean forward.
   var width=[1.31,1.418,1.388,1.372][p.ear]
   var bow=sin(PI*clampf(t[1],0.,1.))
   var q=a+axis*(t[0]*width+(reach-.092)*top-.032*bow)+Vector3(0,.129+t[1]*height,(-.103 if cat else .011)*top)
   q+=n*bow*.024
   loop.append(center.lerp(q,layer[0])+n*layer[1]*(1.-.713*top))
  loop=refine_ring(loop)
  if old.is_empty():g.cap(loop,center-n*.169,skin,-n)
  else:g.link(old,loop,center-n*.22,skin.lerp(p.hair,.368))
  old=loop
 g.cap(old,center-n*.028,skin.lerp(p.ink,.683),n)
 g.soften(first,.541)
 for i in 3:
  var root=center+axis*(-.031+.054*i)
  g.sweep([root-n*.059,root+Vector3.UP*(height*.125),root+Vector3.UP*height*(.278+.087*i)+axis*.06],
   [.052,.049,.001],undercoat,.583,5,n)
 if p.ear==3:
  var q=a+axis*(.144*1.372+reach-.092)+Vector3(0,.066+height,-.103)
  g.sweep([q,q+Vector3.UP*.116,q+Vector3(.048*s,.251,-.032)],[.034,.027,.001],p.hair,.696,5,n)

func ruff(s):
 # Follow the cheekbone into a broken, downward fan of guard hairs.
 var n=Vector3(s,0,.779)
 var spread=[1.,.844,1.08,1.16][p.ear]
 for i in 5:
  var k=[.0,.049,.097,.171,.221][i]
  var a=Vector3(s*w*.539,.473-k,.308-.237*k)
  var b=Vector3(s*w*.918,.438-k,.223-.039*i)
  var reach=[.237,.419,.298,.387,.179][i]
  var drop=[.034,.131,.246,.348,.418][i]
  var c=Vector3(s*w*(.94+reach*spread),.467-drop*spread,-.034-.041*i)
  if p.ear==2:c.y+=.077
  var tone=undercoat.lerp(skin,[.956,.646,.355,.124,.211][i])
  g.sweep([a,b,b.lerp(c,.437)+Vector3.UP*.021,c],[.046,.107,.079,.002],tone,.781,7,n)
  if i in [0,2,4]:
   var edge=c+Vector3(-s*.033,-.032,.094)
   g.lock(a,b+Vector3(s*.056,-.006,.052),edge,.037,tone.lerp(skin,.24),.476,n)
  if i in [1,3]:
   g.lock(a,b+Vector3(s*.056,.019,.035),c+Vector3(-s*.055,-.068,.068),
    .049,tone.lerp(undercoat,.36),.59,n)

func cheek_scute(s,at,axis,r,tone):
 var edge=[]
 var rim=[]
 var n=Vector3(s*.87,0,.49)
 var up=Vector3.UP
 for uv in [Vector2(-.66,.0),Vector2(-.26,.59),Vector2(.44,.49),Vector2(.93,.04),Vector2(.28,-.48),Vector2(-.34,-.42)]:
  var offset=(axis*uv.x+up*uv.y)*r
  edge.append(at+offset-n*r*.23)
  rim.append(at+offset*.819+n*r*.084)
 g.link(edge,rim,at-n*r,tone.darkened(.15))
 g.shield(rim,at+n*r*.212,tone,n)

func scales(s):
 # Two staggered rows turn from the jaw hinge toward the temple.
 var axis=Vector3(s*.49,.14,-.87)
 for row in 2:
  for i in 3:
   var along=(i+.44*row)*.079
   var at=Vector3(s*w*.759,.346-.069*row,.279)+axis*along
   cheek_scute(s,at,axis,.071-.008*row,skin.lerp(p.light,.178-.046*i))

 # The plates overlap from the brow down to the corner of the jaw.
 for i in 4:
  var k=[.0,.103,.223,.326][i]
  var a=Vector3(s*w*.71,.641-k,.304)
  var b=Vector3(s*w*1.008,.612-k,.041)
  var c=Vector3(s*w*[1.223,1.456,1.334,1.127][i],[.867,.684,.348,.081][i],
   [-.452,-.691,-.527,-.331][i])
  var tone=skin.lerp(p.hair,.276-.042*i)
  g.sweep([a,b,b.lerp(c,.504)+Vector3.UP*.028,c],[.035,.112,.084,.001],
   tone,.693,6,Vector3.RIGHT*s)
  var rim=[a+Vector3.UP*.065,a+Vector3.DOWN*.058,b-Vector3.UP*.107,
   b.lerp(c,.478)+Vector3.UP*.013,b+Vector3.UP*.094]
  var ridge=a.lerp(b,.74)+Vector3(s*.089,.014,.032)
  var lip=[]
  for point in rim:lip.append(point.lerp(ridge,.112)+Vector3.RIGHT*s*.018)
  g.link(rim,lip,ridge-Vector3.RIGHT*s*.25,shade)
  g.shield(lip,ridge,skin.lerp(p.light,.169-.027*i),Vector3(s,0,1))
