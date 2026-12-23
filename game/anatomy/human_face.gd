extends RefCounted
# Frontal meridians follow the nasal ridge, tear ducts, pupils, cheek and
# temple. The lower loops climb towards the ear to form the jaw in profile.
var g
var p
var skin
var shade
var flush
var w
var female
var nose
var tip
var wing
var orbit
var cheek
var jaw

func _init(mesh,design):
 g=mesh
 g.centered_quads=true
 p=design
 female=p.female
 w=p.skull*(.905 if female else .933)
 skin=p.skin
 shade=p.shade
 flush=skin.lerp(Color("be5646").srgb_to_linear(),.19)
 nose=p.v[11]
 tip=(.478 if female else .498)+[.0,-.013,.002,.013][nose]
 wing=[1.,.836,1.257,1.03][nose]
 orbit=.468 if female else .473
 cheek=(p.mass-1.)*.069+(.012 if p.v[3]==3 else .0)
 jaw=clampf(p.jaw*(1.019 if female else 1.081),.179,w*.916)

func build():
 var first=g.vertices.size()
 # Y, half breadth, depth at the front seven meridians, temple, rear pole,
 # height at jaw angle. Each cross-section closes behind the ear.
 var bridge=(tip-.373)*.699+(.026 if nose==3 else 0.)
 var chin=.361 if female else .382
 var brow=.394 if female else .409
 var rows=[
  [0.,jaw*(.351 if female else .41),chin-.045,.326,.319,.313,.301,.288,.272,.24,.14,.006],
  [.032,jaw*(.541 if female else .725),chin,chin-.004,chin-.011,chin-.024,chin-.041,chin-.067,.266,.167,.04,.027],
  [.078,jaw*(.821 if female else .958),chin-.008,chin-.011,chin-.021,chin-.032,.322,.281,.217,.092,-.069,.062],
  [.116,jaw, .359,.358,.352,.34,.312,.279,.214,.072,-.194,.094],
  [.165,lerpf(jaw,w,.274),.382,.381,.373,.353,.324,.273,.205,.048,-.307,.09],
  [.211,lerpf(jaw,w,.446),.383,.387,.373,.35,.321,.274,.197,.028,-.394,.074],
  [.252,lerpf(jaw,w,.634),.384,.392,.368,.348,.316,.275,.205,.023,-.449,.062],
  [.269,w*.896,.426,.407,.38,.35,.322,.281,.217,.018,-.463,.057],
  [.295,w*.917,tip-.008,.445,.397,.355,.331,.291,.229,.011,-.475,.047],
  [.319,w*.952,tip,tip-.032,.387,.36,.339,.302,.239,.006,-.49,.037],
  [.352,w*.973,.379+bridge,.425,.373,.363,.346,.314,.249,.003,-.499,.024],
  [.399,w*.995,.375+bridge*.652,.397,.36,.354,.339,.313,.248,-.01,-.514,.014],
  [orbit-.03,w*.991,.391,.364,.344,.326,.312,.291,.229,-.024,-.521,.003],
  [orbit,w*.983,.378,.359,.326,.306,.289,.269,.216,-.034,-.53,.0],
  [orbit+.043,w*.977,.383,.369,.35,.33,.31,.277,.216,-.042,-.536,0.],
  [.548,w*.986,brow,brow-.004,brow-.008,brow-.024,brow-.05,.305,.224,-.052,-.536,0.],
  [.592,w*.985,brow-.003,brow-.003,brow-.01,brow-.027,brow-.062,.294,.214,-.058,-.534,0.],
  [.684,w*.999,.389,.39,.383,.363,.33,.292,.219,-.069,-.524,0.],
  [.761,w*.983,.365,.365,.359,.341,.31,.269,.191,-.077,-.499,0.],
  [.844,w*.884,.301,.3,.294,.277,.248,.201,.145,-.079,-.445,0.],
  [.921,w*.689,.202,.202,.195,.179,.154,.124,.084,-.079,-.367,0.],
  [.973,w*.424,.091,.09,.087,.078,.064,.043,.018,-.072,-.247,0.],
  [1.,w*.155,-.016,-.016,-.017,-.021,-.025,-.03,-.039,-.068,-.125,0.]]
 var prev=[]
 for i in rows.size():
  var row=rows[i]
  var loop=[]
  for k in range(-12,12):
   var j=absi(k)
   var x=[0.,.122,.257,.41,.58,.735,.875,.966,1.,.951,.763,.427,0.][j]*row[1]
   if i>=6 and i<=14 and j<=2:x*=lerpf(1.,wing,.61 if j==2 else .81)*(.73 if j==1 else 1.)
   var z=row[2+mini(j,6)]
   if j>=7:z=lerpf(row[9],row[10],[0.,0.,0.,0.,0.,0.,0.,-.222,0.,.336,.684,.922,1.][j])
   if i in [3,4,5,6,7,8] and j in [4,5,6]:z+=cheek
   if i in [9,10,11] and j in [4,5,6]:z+=cheek*.48
   var y=row[0]+row[11]*smoothstep(2.,9.,j)
   if j>=4 and j<=7:y+=.025*sin((j-3)*.73)*smoothstep(.19,.328,y)*(1.-smoothstep(.353,.484,y))
   if i in [3,4,5] and j<4:z+=.005
   loop.append(Vector3(signi(k)*x,y,z))
  if i==0:g.cap(loop,Vector3(0,.003,.271),shade,Vector3.DOWN)
  else:
   for k in loop.size():
    var j=ceili(absf(k-12.5))
    var c=skin
    if i<2:c=c.lerp(shade,.27)
    if i in [7,8,9,10,11,12] and j in [4,5,6,7]:c=skin.lerp(flush,1.48 if p.v[5]==2 else .45)
    if i in [8,9] and j<=2:c=skin.lerp(flush,.57)
    if i in [12,13,14,15]:c=c.lerp(shade,[.123,.351,.417,.206][i-12])
    if i in [4,5,6] and j<4:c=skin.lerp(flush,.57)
    var a=prev[k-1]
    var b=prev[k]
    var mid=Vector3(0,row[0],(row[2]+row[10])*.5)
    var out=(a+b+loop[k]+loop[k-1])*.25-mid
    out.y=0.
    g.face(a,b,loop[k],c,out,loop[k-1])
  prev=loop
 g.cap(prev,Vector3(0,1.,-.071),skin,Vector3.UP)
 g.soften(first,.813)
 for i in range(first,g.vertices.size()):
  var v=g.vertices[i]
  var t=smoothstep(.15,.295,absf(v.x))*smoothstep(.15,.32,v.z)
  var cheek_heat=exp(-pow((v.y-.381)/.061,2.))*t
  var c=g.colours[i].lerp(flush,cheek_heat*(.952 if p.v[5]==2 else .434))
  if not female:
   var stubble=(1.-smoothstep(.064,.186+t*.129,v.y))*smoothstep(.017,.244,v.z)
   c=c.lerp(c.darkened(.317).lerp(p.hair,.139),stubble*(.201 if p.beard==1 else .432))
  g.colours[i]=c
 for s in [-1,1]:
  nostril(s)
  lips(s)
  ear(s)
  eye(s)
  details(s)

func nostril(s):
 var x=s*.056*wing
 var first=g.vertices.size()
 g.loft([[.265,.019*wing,.025,.39,x],[.279,.031*wing,.032,.397,x],
  [.299,.028*wing,.031,.396,x],[.317,.02*wing,.025,.396,x*.92]],flush,8)
 g.soften(first,.76)
 var a=Vector3(x,.276,.428)
 g.shield([a+Vector3(-s*.022,.003,.008),a+Vector3(s*.004,.007,.004),a+Vector3(s*.016,.0,-.004),
  a+Vector3(-s*.002,-.006,-.006)],a,shade.lerp(p.ink,.57),Vector3(0,-1,1))

func lips(s):
 var span=(.14 if female else .147)*[1.,1.04,.97,1.][p.v[3]]
 var rise=1.053 if female else .813
 var lip=skin.lerp(Color("ab4147").srgb_to_linear(),.537 if female else .374)
 var seam=p.ink.lerp(shade,.32)
 var lines=[]
 for i in 6:
  var line=[]
  for k in 5:
   var y=[[.026,.036,.029,.015,-.004],[.006,.012,.014,.006,-.004],
    [-.001,.002,.004,.001,-.004],[-.008,-.006,-.004,-.005,-.004],
    [-.022,-.022,-.019,-.012,-.004],[-.042,-.041,-.033,-.016,-.004]][i][k]
   var z=[.389,.414,.412,.411,.414,.351][i]-(.005 if not female and i in [1,2,3,4] else 0.)
   var x=[0.,.249,.476,.743,1.][k]
   z=lerpf(z,.35+(w-.36)*.3,x*x)
   line.append(Vector3(x*span*s,.174+rise*y,z))
  lines.append(line)
 for i in 5:
  g.ribbon(lines[i],lines[i+1],[lip,lip.darkened(.29),seam,lip.lerp(p.light,.26),lip][i])

func ear(s):
 var center=Vector3(s*w*.993,.416,-.045)
 var axis=Vector3(.51*s,.114,-.845)
 var n=Vector3(s*.852,0.,.529)
 var edge=[[-.069,.072],[-.053,.114],[.004,.145],[.062,.137],[.092,.097],[.087,.038],[.067,-.026],[.036,-.104],[-.006,-.133],[-.05,-.109],[-.059,-.046]]
 var first=g.vertices.size()
 var old=[]
 for t in [[.83,-.044],[1.,.006],[.914,.037],[.743,.044],[.589,.017]]:
  var ring=[]
  for a in edge:ring.append(center+(axis*a[0]+Vector3.UP*a[1])*t[0]+n*t[1])
  if old.is_empty():g.cap(ring,center-n*.068,shade,-n)
  else:g.link(old,ring,center-n*.071,skin.lerp(flush,.728))
  old=ring
 g.cap(old,center+n*.006,shade,n)
 g.soften(first,.61)
 g.sweep([center+n*.029-axis*.034-Vector3.UP*.064,center+n*.041+axis*.024-Vector3.UP*.018,
  center+n*.036+axis*.035+Vector3.UP*.043,center+n*.03-axis*.016+Vector3.UP*.074],[.01,.017,.011,.003],skin,.74,6,n)

func eye(s):
 var shape=p.v[12]
 var a=w*.388
 var b=w*(.242 if female else .219)
 var h=(.024 if female else .021)*[1.,1.,.795,1.192][shape]
 var tilt=(.012 if female else .006)+[0.,.011,-.005,-.009][shape]
 var base=Vector3(s*a,orbit,.364-.005*int(shape==2))
 var right=Vector3(b*s,tilt,-.031)
 var dark=p.hair.darkened(.535).lerp(p.ink,.62)
 var white=Color("dfd5c6").srgb_to_linear()
 var top=[]
 var bot=[]
 var mid=[]
 var lash=[]
 var fold=[]
 var lower=[]
 for i in 9:
  var t=(i-4.)/4.
  var center=base+right*t-Vector3.BACK*.029*t*t
  var bell=1.-t*t
  var u=h*bell*(1.-t*.231)
  var d=h*bell*(.781+t*.15)
  mid.append(center+Vector3.BACK*(.006*bell))
  top.append(center+Vector3.UP*u)
  bot.append(center-Vector3.UP*d)
  lash.append(top[-1]+Vector3(0,(.005+.007*bell)*(.91 if not female else 1.17),.003))
  fold.append(center+Vector3(0.,u+.024+.004*bell,.005))
  lower.append(center-Vector3(0.,d+.026,.009))
 g.zone=Vector2(1,orbit)
 g.ribbon(mid,top,white.darkened(.201))
 g.ribbon(bot,mid,white)
 # The limbal ring follows the two lids. Clip it at the aperture, so even
 # the narrowest shape keeps a full-sized iris without a startled stare.
 for j in 3:
  var r=(.034 if female else .031)*[1.,.839,.464][j]
  var c=base+Vector3(0,.002,.009+.003*j)
  var pts=[]
  for k in 16:
   var x=sin(TAU*k/16.)*r
   var t=x/b
   var dy=clampf(cos(TAU*k/16.)*r,-h*(1.-t*t)*.765-.001,h*(1.-t*t)*.926-.002)
   pts.append(c+right*t+Vector3(0,dy,-.033*t*t))
  g.shield(pts,c+Vector3.BACK*.002,[dark,p.eye.darkened(.433),p.ink][j])
 var spark=base+Vector3(-.008,.011,.023+.003*s)
 g.shield([spark+Vector3.UP*.006,spark+Vector3.RIGHT*.006,spark-Vector3.UP*.005,spark-Vector3.RIGHT*.006],spark+Vector3.BACK*.001,Color.WHITE)
 g.ribbon(top,lash,dark)
 g.zone=Vector2.ZERO
 # Move only the inner lid boundaries with the iris when blinking.
 var start=g.vertices.size()
 g.ribbon(lash,fold,skin.lerp(shade,.251))
 g.ribbon(lower,bot,skin.lerp(flush,.59))
 for i in range(start,g.vertices.size()):
  if g.vertices[i] in lash or g.vertices[i] in bot:g.uv[i]=Vector2(1,orbit)
 g.soften(start,.623)
 g.sweep([fold[0],fold[2],fold[4],fold[6],fold[8]],[.001,.004,.005,.004,.001],shade.darkened(.066),.627,5)
 g.zone=Vector2(1,orbit)
 g.sweep([bot[0],bot[3],bot[6],bot[8]],[.001,.003,.003,.002],shade.darkened(.24),.8,5)
 g.zone=Vector2.ZERO
 var brow=[]
 var rim=[]
 for i in 6:
  var z=[.402,.403,.39,.362,.322,.265][i]+(.0 if female else .015)
  var y=orbit+[.063,.068,.081,.096,.091,.069][i]+tilt*.356
  var point=Vector3([.151,.249,.404,.577,.696,.827][i]*s*w,y,z)
  var d=[.013,.033,.034,.031,.019,.001][i]*(.81 if female else 1.18)
  rim.append(point+Vector3.UP*d*.52)
  brow.append(point-Vector3.UP*d*.48)
 g.ribbon(brow,rim,dark)
 g.ribbon(rim,rim.map(func(v):return v-Vector3.BACK*.042),dark.darkened(.205))

func details(s):
 if p.v[5]==1:
  for i in 11:
   var x=w*(.267+fmod(i*.182+(s+1)*.067,.464))
   var y=.358+.045*sin(i*7.71+s*.67)
   var a=Vector3(s*x,y,.376-.081*pow(x/w/.767,3.))
   var r=.003+.003*absf(sin(i*2.85))
   g.shield([a+Vector3.UP*r,a+Vector3.RIGHT*r,a-Vector3.UP*r,a-Vector3.RIGHT*r],a+Vector3.BACK*.0006,shade.darkened(.071))
 if p.v[5]==3:
  for j in 2:
   g.sweep([Vector3(s*w*(.556+.123*j),.392,.352-.019*j),Vector3(s*w*(.623+.106*j),.347,.346-.032*j),
    Vector3(s*w*(.682+.096*j),.279+j*.017,.298-.037*j)],[.006,.014,.002],shade.lerp(p.ink,.525),.524,5)
 if p.age>0:
  var tone=shade.lerp(skin,.661-.102*p.age)
  g.sweep([Vector3(s*.071,.297,.411),Vector3(s*.11,.249,.361),Vector3(s*.141,.204,.331),Vector3(s*.145,.161,.306)],[.001,.002*p.age,.003,.001],tone,.6,5)
  g.sweep([Vector3(s*w*.354,.419,.357),Vector3(s*w*.55,.411,.343),Vector3(s*w*.762,.44,.278)],[.002,.005*p.age,.002],tone,.66,5)
  if p.age==2:
   for i in 2:
    g.sweep([Vector3(0,.632+.031*i,.402),Vector3(s*w*.31,.637+.031*i,.384),
     Vector3(s*w*.61,.625+.031*i,.326)],[.002,.004,.001],tone,.564,5)
