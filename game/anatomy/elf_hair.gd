extends "res://anatomy/humanoid_hair.gd"
var armored=false

# Sweep a flattened lock along a spline. Use the scalp normal for the
# crown and a fixed outward direction for loose lengths below the ears.
func strand(points,widths,steps,seed,normal=Vector3.ZERO,thickness=.53):
 # Drape the lower lengths over the cape. Adjust the centreline before
 # sweeping the cross sections so the normals follow the fitted curve.
 if armored and cut==8 and points[-1].y<-.55:
  for i in points.size():
   var fall=smoothstep(-.19,.764,-points[i].y)
   points[i].z-=(.447+.24*absf(normal.x))*fall
 var path=[]
 var radii=[]
 for i in steps+1:
  var u=float(i)/steps*(points.size()-1)
  var k=mini(floori(u),points.size()-2)
  var a=maxi(k-1,0)
  var b=mini(k+2,points.size()-1)
  path.append(points[k].cubic_interpolate(points[k+1],points[a],points[b],u-k))
  radii.append(maxf(.001,cubic_interpolate(widths[k],widths[k+1],widths[a],widths[b],u-k)))
 var start=g.vertices.size()
 var old=[]
 var prev=Vector3.ZERO
 var shade=color.darkened(.758)
 var glint=color.lerp(Color.WHITE,.081 if color.r>.35 else .037)
 var hue=color.darkened([.042,.118,.008,.179,.079][seed%5])
 var section=[Vector2(1.,-.052),Vector2(.382,.858),Vector2(-.463,.971),Vector2(-1.,.026),Vector2(.029,-.916)]
 if thickness<=.52:
  section=[Vector2(1.,-.052),Vector2(.123,.942),Vector2(-1.,.026),Vector2(.029,-.916)]
 var tint={}
 for i in path.size():
  var q=path[i]
  var dir=(path[mini(steps,i+1)]-path[maxi(0,i-1)]).normalized()
  # A single point closes the distal end without a tiny, flat end cap.
  if i==steps:
   g.cap(old,q,hue,dir)
   tint[q]=hue.lerp(shade,.27)
   break
  var n=normal
  if n==Vector3.ZERO:
   n=(q-Vector3(0,.569,-.069))*Vector3(1.502,1.,1.)
  var cross_axis=dir.cross(n).normalized()
  if i and prev.dot(cross_axis)<0.:cross_axis=-cross_axis
  var up=cross_axis.cross(dir).normalized()
  var loop=[]
  for pt in section:loop.append(q+radii[i]*(pt.x*cross_axis+pt.y*thickness*up))
  var shine_weight=pow(sin(PI*float(i)/steps),.622)
  for j in loop.size():
   var edge=[.95,.001,.244,.876,.975][j] if section.size()==5 else [.934,.01,.858,.972][j]
   var c=hue.lerp(shade,.332*(1.-shine_weight)+edge*.879)
   tint[loop[j]]=c.lerp(glint,.537*shine_weight*(1.-edge))
  if i==0:g.cap(loop,q,shade,-dir)
  else:g.link(old,loop,(q+path[i-1])*.5,hue)
  old=loop
  prev=cross_axis
 for i in range(start,g.vertices.size()):
  g.colours[i]=tint.get(g.vertices[i],shade)
 g.soften(start,.737)

func build():
 if cut not in [3,8]:
  super.build()
  return
 # Reserve headroom for the warm key in the workshop shader.
 color=color.lerp(Color("b4c1d9").srgb_to_linear(),.153 if color.r>.39 else .0)
 color=color.darkened(.109 if color.r>.45 else .0)
 roots()
 # Keep the low edge of the temple clear of all four ear silhouettes.
 for s in [-1,1]:
  var x=s*w
  strand([Vector3(x*.58,.747,.276),Vector3(x*.91,.65,.185),
   Vector3(x*1.022,.613,-.022),Vector3(x*.894,.619,-.275),Vector3(x*.43,.48,-.491)],
   [.041,.087,.078,.099,.002],7,1)
  strand([Vector3(x*.633,.742,.259),Vector3(x*.95,.599,.199),
   Vector3(x*.957,.503,.171),Vector3(x*.931,.368,.134)],
   [.039,.054,.032,.001],5,3,Vector3(s,0,.49),.43)
 if cut==3:crop()
 else:waves()

# A close-fitting underlayer under the swept locks. Its front edge dips at
# the part, recedes along the brow and ends above the root of the ear.
func roots():
 var start=g.vertices.size()
 var old=[]
 for i in 5:
  var ring=[]
  for j in 20:
   var theta=TAU*j/20.
   var x=sin(theta)
   var z=cos(theta)
   var fringe=.789-.174*pow(absf(x),1.69)-.042*exp(-pow((x+.139)/.19,2.))
   var y=lerpf(.262+.034*sin(5.*theta),.599,smoothstep(-.83,-.032,z))
   y=lerpf(y,fringe,smoothstep(0.,.578,z))
   y=lerpf(y,1.016,[0.,.311,.606,.823,1.][i])
   var k=sqrt(maxf(.04,1.-pow(maxf(0.,y-.689)/.359,2.)))
   # Tuck the lower edge under the nape locks.
   var inset=1.-.17*(1.-smoothstep(.187,.369,y))
   ring.append(Vector3((w+.023)*k*x*inset,y,.496*k*z*inset-.067))
  if old:g.link(old,ring,Vector3(0,.64,-.07),color.darkened(.341 if i==1 else .234))
  else:g.cap(ring,Vector3(0,.681,-.068),dark,Vector3.DOWN)
  old=ring
 g.cap(old,Vector3(0,1.029,-.069),color.darkened(.211),Vector3.UP)
 g.soften(start,.846)

func crop():
 # Shingled nape with staggered lengths and an outward flick at the tips.
 for i in 8:
  var t=(i-3.5)*.352
  var n=Vector3(sin(t),0.,-cos(t))
  var x=n.x*w
  var z=n.z
  var reach=.139+.092*sin(i*2.35)+.153*absf(n.x)
  var drift=.087*sin(i*1.74)
  strand([Vector3(x*.41,.894,z*.253-.066),Vector3(x*.923,.742,.469*z-.066),
   Vector3(x*1.02,.566,.515*z-.068),Vector3(x*1.044+drift*.45,.314+.109*absf(n.x),.455*z-.101),
   Vector3(x*.85+drift,reach,.407*z-.144)],[.042,.118,.112,.049,.002],6,i,n,.611)
 # Two crossed tips cover the centre of the hairline behind the neck.
 for s in [-1,1]:
  strand([Vector3(-s*.083,.612,-.532),Vector3(-s*.139,.456,-.603),
   Vector3(-s*.082,.328,-.592),Vector3(s*.062,.169+s*.044,-.511)],
   [.054,.083,.061,.001],5,3+s,Vector3.FORWARD,.48)
 for i in 7:
  var t=(i-3.)*.413
  var n=Vector3(sin(t),0.,-cos(t))
  var x=n.x*w
  strand([Vector3(.028,.96,-.233),Vector3(x*.613+.037,.902,n.z*.318-.119),
   Vector3(x,.733,n.z*.524-.077),Vector3(x*1.073-.076,.549,n.z*.521-.093),
   Vector3(x*1.038-.139,.329+.091*sin(i*3.49),n.z*.56-.107)],
   [.027,.104,.116,.079,.001],6,i,n,.456)
 # Two unequal groups fan from a high part. The longer fringe passes
 # over one brow, the opposite side sweeps away from the temple.
 for i in 7:
  var t=i/6.
  var x=w*(-1.+2.*t)
  var lift=1.-pow(2.*t-1.,2.)
  var edge=[.391,.604,.432,.579,.453,.528,.41][i]
  var root=Vector3(.06+x*.38,.887,-.313)
  var arc=Vector3(.055+x*.806,.949+.086*lift,-.147)
  var high=Vector3(.067+x*.906,.933+.129*lift+.022*sin(i*3.1),.093)
  var fall=Vector3(.041+x,.819+.116*lift,.251+.104*lift)
  var turn=Vector3(x-.043,.652+.084*lift,.311+.142*lift)
  var tip=Vector3(x-.033-.115*lift,edge,.211+.201*lift)
  if i>=5:
   turn.x+=.052
   tip=Vector3(x+.067,edge,.24+.156*lift)
  strand([root,arc,high,fall,turn,tip],[.047,.085,.114,.092,.057,.001],9,i)
 for s in [-1,1]:
  var x=s*w
  for i in 3:
   var d=.117*i
   strand([Vector3(x*.366,.927,.233-d),Vector3(x*.813,.922,.256-d),
    Vector3(x*1.067,.814,.172-d),Vector3(x*1.059,.733,.001-d),
    Vector3(x*(1.284-.034*i),.584+.03*i,-.122-d)],
    [.031,.086,.087,.059,.002],6,i,Vector3.ZERO,.518)
  strand([Vector3(x*.578,.913,.255),Vector3(x*.931,.825,.272),
   Vector3(x*1.035,.651,.26),Vector3(x*.976,.436,.23)],
   [.031,.078,.046,.001],7,4,Vector3(s,.21,.76))
  # Longer curls behind the ear soften the transition to the nape.
  strand([Vector3(x*.721,.749,-.279),Vector3(x*.877,.539,-.343),
   Vector3(x*.956,.409,-.318),Vector3(x*.862,.265,-.213),Vector3(x*.832,.159,-.071)],
   [.042,.109,.081,.047,.001],7,4,Vector3(s,0.,-.374))
  strand([Vector3(x*.903,.697,-.223),Vector3(x*.982,.405,-.213),
   Vector3(x*.837,.289,-.173),Vector3(x*.862,.227,-.06)],
   [.034,.064,.043,.001],6,1,Vector3(s,.11,0),.486)
 for i in 4:
  var t=i/3.
  strand([Vector3(.069-.126*t,.939,-.279),Vector3(.118-.178*t,1.054,-.074),
   Vector3(.133-.298*t,1.058+.048*sin(t*PI),.185),
   Vector3(.099-.359*t,.963-.036*t,.389-.092*t),
   Vector3(-.054-.246*t,.768+.061*t,.46-.112*t),
   Vector3(-.044-.296*t,.506+.075*t+.105*sin(8.*t),.419-.13*t)],
   [.027,.059,.073,.065,.045,.001],10,i,Vector3.ZERO,.41)
 # A thin curl arcs back across the main fringe and out past the part.
 strand([Vector3(-.144,.961,.168),Vector3(-.015,1.091,.189),Vector3(.178,1.06,.153),
  Vector3(.302,.947,.241),Vector3(.346,.813,.319),Vector3(.311,.649,.389)],
  [.019,.043,.064,.048,.03,.001],11,3,Vector3(.3,.34,1.),.406)
 strand([Vector3(.071,.929,.138),Vector3(.169,1.041,.121),Vector3(.289,.981,.06),
  Vector3(.374,.92,-.037),Vector3(.483,.957,-.122)],
  [.037,.061,.066,.038,.001],8,1,Vector3(.6,.65,.42),.474)
 # Break up the top silhouette with a small counter-sweep.
 strand([Vector3(.075,.991,-.175),Vector3(.044,1.064,-.069),
  Vector3(-.124,1.159,.006),Vector3(-.249,1.069,.121)],
  [.025,.042,.024,.001],7,2,Vector3.BACK)

func waves():
 # A continuous curved ridge covers the roots running along the part.
 strand([Vector3(-.054,.747,.367),Vector3(-.061,.885,.311),Vector3(-.042,1.004,.145),
  Vector3(-.018,1.02,-.087),Vector3(.011,.961,-.287),Vector3(.043,.805,-.445)],
  [.021,.063,.071,.089,.073,.001],10,1)
 # Long lengths flow past the shoulder blades. The side locks roll out
 # toward the collarbone while the central mass stays behind the back.
 for i in 7:
  var t=(i-3.)*.384
  var n=Vector3(sin(t),0.,-cos(t))
  var x=n.x*w
  var z=n.z
  var drift=.089*sin(i*1.789)
  strand([Vector3(x*.367,.938,.203*z-.123),Vector3(x*.836,.784,.396*z-.142),
   Vector3(x*1.047,.558,.469*z-.156),Vector3(x*1.196,.257,.422*z-.227),
   Vector3(x*1.083+drift,.012,.391*z-.267),Vector3(x*1.273+drift,-.305,.321*z-.331),
   Vector3(x*1.412,-.676,.295*z-.264),Vector3(x*1.183-drift,-1.029,.362*z-.231),
   Vector3(x*1.409-.123,-1.468+.179*cos(i*2.52),.304*z-.286)],
   [.043,.151,.166,.163,.16,.148,.137,.109,.002],12,i,n,.517)
 for i in 3:
  var t=(i-1.)*.766
  var n=Vector3(sin(t),0.,-cos(t))
  var x=n.x*w
  var z=n.z
  strand([Vector3(x*.569,.884,z*.319-.126),Vector3(x*.878,.684,z*.509-.15),
   Vector3(x*1.186,.398,z*.504-.239),Vector3(x*1.136-.082,.089,z*.477-.298),
   Vector3(x*1.234-.048,-.241,z*.419-.337),Vector3(x*1.24+.09,-.61,z*.395-.323),
   Vector3(x*1.404+.093,-.893+.082*i,z*.417-.297)],
   [.033,.098,.091,.092,.084,.058,.002],10,i,n,.486)
 for s in [-1,1]:
  var x=s*w
  # The part follows the curvature of the skull instead of making two peaks.
  for i in 4:
   var d=[-.276,-.097,.079,.231][i]
   var h=[.916,.99,.997,.933][i]
   var y=.852-.015*i
   strand([Vector3(-.034,h-.062,d),Vector3(x*.328-.033,h+.004,d+.054),
    Vector3(x*.768,.929-.023*i,d+.037),Vector3(x*1.069,y-.065,-.261+.119*i),
    Vector3(x*.913,.671-.018*i,-.371+.069*i),Vector3(x*.298,.584,-.553)],
    [.029,.109,.128,.123,.082,.002],8,i,Vector3.ZERO,.518)
  # Lift the outer wave above the temple, then tuck it behind the helix.
  strand([Vector3(-.047,.751,.327),Vector3(x*.252-.041,.877,.37),
   Vector3(x*.633,.827,.349),Vector3(x*.961,.722,.211),
   Vector3(x*1.078,.661,.066),Vector3(x*1.016,.624,-.138),
   Vector3(x*.702,.565,-.38)],[.018,.092,.114,.093,.082,.058,.001],
   10,1,Vector3(s*.53,.636,.81),.517)
  # S-shaped framing curl, thinner and shorter on the tucked side.
  strand([Vector3(-.052,.766,.362),Vector3(x*.302-.032,.825,.431),
   Vector3(x*.629,.742,.425),Vector3(x*.816,.604,.344),
   Vector3(x*.903,.444,.271),Vector3(x*.821,.249,.279),
   Vector3(x*.939,.103-.041*s,.314),Vector3(x*.89,-.025-.123*s,.303)],
   [.021,.067,.053,.042,.032,.022,.011,.001],12,2,Vector3(s*.382,0,1.),.562)
  if armored:
   # Tuck the two long front pieces behind the ears and outside the
   # collar. A rigid lock over the breastplate cuts through it on turns.
   strand([Vector3(x*.844,.614,-.172),Vector3(x*1.14,.356,-.187),
    Vector3(x*1.238,.117,-.281),Vector3(x*1.217,-.094,-.397),
    Vector3(x*1.141,-.304,-.464),Vector3(x*1.168,-.531,-.53),
    Vector3(x*1.329,-.783,-.491),Vector3(x*1.047,-1.207-.108*s,-.451)],
    [.046,.104,.096,.079,.066,.059,.051,.001],14,4,Vector3(s,0.,-.685),.748)
  else:
   strand([Vector3(x*.844,.614,-.172),Vector3(x*1.14,.356,-.187),
    Vector3(x*1.205,.117,-.158),Vector3(x*1.088,-.094,-.008),
    Vector3(x*.973,-.304,.276),Vector3(x*1.269,-.479,.447),
    Vector3(x*1.339,-.709,.536),Vector3(x*1.059,-.897,.595),
    Vector3(x*1.168,-1.154-.097*s,.617)],
    [.046,.104,.096,.079,.066,.059,.051,.041,.001],14,4,Vector3(s,0.,.685),.748)

  strand([Vector3(-.055,.758,.354),Vector3(x*.141-.056,.899,.352),
   Vector3(x*.569-.049,.93,.275),Vector3(x*.856,.835,.203),Vector3(x*1.048,.687,.112),
   Vector3(x*.902,.628,-.143)],[.016,.058,.072,.054,.047,.001],9,2,Vector3(s*.414,.61,.785),.439)

 # Short overlapping locks form a single woven band above the left ear.
 for i in 10:
  var t=i/9.
  var side=1. if i%2 else -1.
  var z=.234-.441*t
  var x=-w*(1.207-.226*pow((z+.014)/.261,2.))
  var y=.752-.127*t-.054*sin(PI*t)
  strand([Vector3(x+.063,y+.059*side,z+.067),Vector3(x-.011,y+.025*side,z+.028),
   Vector3(x-.013,y-.006*side,z-.021),Vector3(x+.022,y-.032*side,z-.091)],
   [.004,.042,.032,.001],4,i,Vector3(-1.,.51,z),.51)
