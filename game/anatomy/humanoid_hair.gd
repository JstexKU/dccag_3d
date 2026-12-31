extends RefCounted
# Broad locks share a scalp and the same parting. A tied style gathers the
# back and side locks into the same tie point instead of hiding them in a cap.
var g
var p
var w
var color
var dark
var shine
var cut
var short
var tied
var long
var part
var lift
var hairline
var tie

func _init(mesh,design):
 g=mesh
 g.centered_quads=true
 p=design
 w=p.head_width if p.shared_anatomy else p.skull
 cut=p.cut
 color=p.hair
 dark=color.darkened(.378)
 shine=color.lerp(Color("f3ccb1").srgb_to_linear(),.063 if color.r<.15 else .18)
 short=cut in [1,3,7,10] or (cut==0 and not p.female)
 tied=cut in [2,5,6,11,12]
 long=not short and not tied
 # The first human trait sets the hairline. On elves it only selects ears.
 var style=0 if p.elf else p.ear
 part=-1. if style==1 else 1.
 lift=.08 if style==2 else 0.
 hairline=.035*p.age+(.054 if style==3 else 0.)
 tie=Vector3(0,.964 if cut in [6,11] else .614,-.513)

func lock(path,radii,axis,variation=0,flat=.581):
 # An offset keel, two bevels and a shaded underside give a lock a
 # distinct parting and a sharp edge. Transport the section along the arc.
 var first=g.vertices.size()
 var hue=color.lerp(shine,[.0,.38,.07,.63,.18][variation%5])
 var section=[Vector2(1.,-.1),Vector2(.823,.412),Vector2(.508,.784),Vector2(.216,.913),
  Vector2(-.171,1.),Vector2(-.662,.611),Vector2(-1.,-.041),Vector2(-.539,-.632),Vector2(0.,-.842),Vector2(.614,-.586)]
 # Ease the abrupt turns between combing guides. Keep both anchors fixed.
 var guide=[]
 var widths=[]
 for k in path.size():
  if k:
   var left=maxi(k-2,0)
   var right=mini(k+1,path.size()-1)
   guide.append(path[k-1].cubic_interpolate(path[k],path[left],path[right],.5))
   widths.append(maxf(.001,cubic_interpolate(radii[k-1],radii[k],radii[left],radii[right],.5)))
  guide.append(path[k])
  widths.append(radii[k])
 path=guide
 radii=widths
 var prev=[]
 var old=path[0]
 for i in path.size():
  var a=path[maxi(0,i-1)]
  var b=path[mini(path.size()-1,i+1)]
  var dir=(b-a).normalized()
  if absf(dir.dot(axis))>.96:axis=Vector3.UP if absf(dir.y)<.8 else Vector3.RIGHT
  var across=dir.cross(axis).normalized()
  axis=across.cross(dir).normalized()
  var q=path[i]
  var t=float(i)/(path.size()-1)
  if i>0 and i<path.size()-1:q=q*.78+(a+b)*.11
  var ring=[]
  for pt in section:ring.append(q+radii[i]*(pt.x*across+pt.y*flat*axis))
  if i==0:g.cap(ring,q,dark,-dir)
  else:
   var mid=(q+old)*.5
   var tint=hue.lerp(dark,.58*pow(absf(t*2.-1.),2.))
   for j in ring.size():
    var out=(prev[j-1]+prev[j]+ring[j]+ring[j-1])*.25-mid
    var c=tint.lerp(dark,[.64,.247,.09,.037,.016,.155,.33,.68,.77,.749][j])
    if j in [3,4]:c=c.lerp(shine,(.277 if j==3 else .166)*sin(PI*t))
    g.face(prev[j-1],prev[j],ring[j],c,out,ring[j-1])
  old=q
  prev=ring
  if i==path.size()-1:g.cap(ring,q,hue,dir)
 g.soften(first,.704)

# Sweep a flattened lock along a spline. Use the scalp normal for the
# crown and a fixed outward direction for loose lengths below the ears.
func strand(points,widths,steps,seed,normal=Vector3.ZERO,thickness=.53):
 prepare_strand(points,normal)
 steps=ceili(steps*1.52)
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
 # Unequal ridges split the highlight along each tapered clump.
 var section=[Vector2(1.,-.052),Vector2(.798,.525),Vector2(.429,.921),Vector2(.179,.844),
  Vector2(-.296,1.),Vector2(-.721,.683),Vector2(-1.,.026),Vector2(-.551,-.676),
  Vector2(.029,-.916),Vector2(.652,-.564)]
 var shadows=[.95,.392,.021,.312,.156,.403,.876,.957,.975,.961]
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
   var edge=shadows[j]
   var c=hue.lerp(shade,.332*(1.-shine_weight)+edge*.879)
   tint[loop[j]]=c.lerp(glint,.537*shine_weight*(1.-edge))
  if i==0:g.cap(loop,q,shade,-dir)
  else:g.link(old,loop,(q+path[i-1])*.5,hue)
  old=loop
  prev=cross_axis
 for i in range(start,g.vertices.size()):
  g.colours[i]=tint.get(g.vertices[i],shade)
 g.soften(start,.737)

func prepare_strand(_points,_normal):
 pass

func scalp():
 var low=cut in [1,7,10]
 var vol=.011 if low else .035
 var prev=[]
 var start=g.vertices.size()
 for i in 6:
  var ring=[]
  for j in 40:
   var a=TAU*j/40
   var u=sin(a)
   var z=cos(a)
   var fringe=.744+hairline-.102*absf(u)+.034*sin(a*3.)*part
   var y=lerpf(.287,.612,smoothstep(-1.,-.029,z))
   y=lerpf(y,fringe,smoothstep(.03,.551,z))
   if (cut==14 and u*part<0.) or low:y+=.025
   var k=.996 if i==0 else 1.
   var h=lerpf(y,1.02,[0.,.162,.343,.601,.853,1.][i])
   var mul=1.-.062*smoothstep(.71,.81,h)-.836*pow(maxf(0.,(h-.808)/.23),2.)
   var x=(w+vol)*u*k*mul
   var d=(.464+vol)*z*k*mul-.071
   ring.append(Vector3(x,h,d))
  if i>0:g.link(prev,ring,Vector3(0,.661,-.072),dark if i<2 or low else color.darkened(.17))
  else:g.cap(ring,Vector3(0,.667,-.109),dark,Vector3.DOWN)
  prev=ring
 g.cap(prev,Vector3(0,1.036,-.074),color,Vector3.UP)
 g.soften(start,.796)

func build():
 if cut==15:return
 scalp()
 for s in [-1,1]:
  temple(s)
 if tied:
  gather()
 else:
  nape()
  if cut==8:parted()
  elif cut==3 or (cut==0 and not p.female):swept_back()
  else:forelock()
 if p.race=="human" and cut in [0,11]:loose_ends()
 if cut==7:
  for i in 6:
   var a=Vector3(0,.937-.064*absf(i-2.),.309-.148*i)
   lock([a,a+Vector3(0,.161,-.019),a+Vector3(0,.334,-.103),a+Vector3(.013,.371,-.211)],[.081,.103,.069,.004],Vector3.BACK,i,.895)
 if cut==4 or cut==13 or cut==14 or (cut==0 and p.female):
  for s in [-1,1]:
   if cut==14 and s*part<0:continue
   for i in 3:
    var d=.21-i*.219
    if p.elf and i>0:d-=.211
    var y=[-.144,-.249,-.147][i]-(.368 if cut==4 else 0.)
    var x=s*(w+.026+i*.019)
    if cut==4:x+=s*.064
    var guides=[Vector3(x*.61,.909,d),Vector3(x,.692,d+.042),Vector3(x*1.092,.394,d),
     Vector3(x*.991,.205,d+.081),Vector3(x*1.163,.006,d+.075),Vector3(x*.828,y,d+.206)]
    if p.race=="demonkin":
     # Part the side locks around the pinna and sweep forward below the lobe.
     var gap=[.046,-.271,-.178][i]
     var tuck=[.033,.068,.085][i]
     for k in guides.size():
      guides[k].z+=gap*[.36,.94,1.,.58,.34,0.][k]
      if k in [1,2]:guides[k].x-=s*tuck
    lock(guides,[.074,.109,.094,.084,.063,.003],Vector3.RIGHT*s,i,.742)

# A loose crossing wave breaks the combed ridges. Keep the hairline
# controls independent of the two showcase cuts.
func loose_ends():
 var side=part
 if cut==0 and not p.female:
  for i in 4:
   var t=i/3.
   strand([Vector3(side*.226,1.016,.138),Vector3(side*(.129-.143*t),1.102-.089*t,.304),
    Vector3(side*(-.153-.107*t),.996-.14*t,.417-.06*t),
    Vector3(-side*(.258+.066*t),.803-.117*t,.372-.056*t),
    Vector3(-side*(.168+.178*t),.565+.038*i,.411-.143*t)],
    [.023,.068,.072,.054,.001],9,i,Vector3(-side*.424,.36,1.),.502)
  # Carry the part across the front ridges and break the straight fringe.
  for i in 3:
   var offset=i*.042
   strand([Vector3(side*.286,1.005,.089),Vector3(side*.207,1.092-offset,.342),
    Vector3(side*(.102-offset),.994-offset,.439),
    Vector3(side*(-.066-offset),.878-offset,.479-offset*.37),
    Vector3(side*(-.152-offset),.723-offset,.436-offset*.57),
    Vector3(side*(-.105-offset),.667-offset,.414-offset*.67)],
    [.018,.038,.049,.036,.024,.002],11,3+i,Vector3(.28*side,.36,1.),.486)
  for s in [-1,1]:
   for i in 3:
    var x=s*w
    strand([Vector3(x*.894,.722,-.178),Vector3(x*1.03,.493,-.217-i*.058),
     Vector3(x*.903,.281,-.253-i*.064),Vector3(x*(.782+.084*i),.171-.039*i,-.202-.135*i)],
     [.034,.086,.061,.001],6,i,Vector3(s,0,-.5),.484)
 elif cut==11:
  # Narrow overlapping arcs gather into the braided temple.
  for i in 3:
   var dx=i*.064
   strand([Vector3(.175-dx,.967,.213),Vector3(.122-dx,.871,.406),
    Vector3(.031-dx,.741+.019*i,.442),Vector3(-.14-dx,.683+.024*i,.392-.039*i),
    Vector3(-.285-dx*.65,.649+.031*i,.275-.064*i)],
    [.012,.029,.035,.024,.002],9,2+i,Vector3(-.49,.18,1.),.41)
  for s in [-1,1]:
   var x=s*w
   strand([Vector3(.04,.978,.235),Vector3(x*.54,.884,.367),
    Vector3(x*.902,.679,.313),Vector3(x*.953,.441,.251),
    Vector3(x*.812,.26,.282),Vector3(x*.856,.061+.105*s,.315)],
    [.038,.068,.058,.042,.026,.001],10,2,Vector3(s,.015,.85))
  for i in 7:
   var t=i/6.
   var z=.234-.59*t
   var x=-w*(1.106-.396*t*t)
   var y=.682+.178*t
   var side_y=.06 if i%2 else -.06
   strand([Vector3(x+.044,y+side_y,z+.06),Vector3(x-.023,y+.39*side_y,z),
    Vector3(x-.017,y-.19*side_y,z-.052),Vector3(x+.045,y-side_y,z-.126)],
    [.015,.048,.042,.001],5,i,Vector3(-1,.43,z),.498)

func temple(s):
 var high=cut in [1,7,10] or (cut==14 and s*part<0)
 var side=Vector3(s,0,0)
 var a=s*w
 for i in (2 if high else 4):
  var y=(.611 if p.elf else .573)+i*.058
  var x=a*(.994-.071*i)
  var e=tie if tied else Vector3(x*.871,y-.134,-.462)
  var offset=.0 if high else .023
  lock([Vector3(x*.927,y+.028,.144+.06*i),
   Vector3(x+offset*s,y+.063,.06+i*.02),Vector3(x*.986+offset*s,y+.039,-.149),
   Vector3(x*.82+offset*s,y+.013,-.367),e],
   [.031,.045 if high else .081,.043 if high else .087,.063,.003],side,i,.558)
 if not high:
  lock([Vector3(a*.823,.739,.151),Vector3(a*.944,.648,.163),Vector3(a*.954,.537,.132),
   Vector3(a*.942,.373 if not p.female else .282,.109+.063*int(p.female))],
   [.066,.077,.046,.006],side,1,.488)
 if tied and cut!=6:
  var reach=.18 if cut==11 else .071
  var start=Vector3(s*w*.47,.863,.284)
  lock([start,Vector3(s*w*.786,.782,.328),Vector3(a,.592,.215),Vector3(a*1.06,.392,.239),
   Vector3(a*.85,reach-.043*s,.307)],[.022,.038,.029,.017,.002],Vector3(s*.54,0,.7),2,.563)

func nape():
 for i in 9:
  var t=(i-4.)*(.269 if p.elf else .317)
  var n=Vector3(sin(t),0,-cos(t))
  var x=n.x*w
  var z=n.z
  var a=Vector3(x*.524,.943,.253*z-.093)
  var b=Vector3(x*.991,.744+.045*sin(i),.468*z-.086)
  var c=Vector3(x*1.045,.499+.045*cos(3.2*i),.507*z-.065)
  var reach=.279+.042*sin(i*3.93) if short else -.475+.118*cos(i*3.68)
  if cut==13:reach=.004+.042*sin(i)
  if cut==1:reach=.293+.083*absf(n.x)
  var tip=Vector3(x*.888+.051*sin(i*4.97),reach,.473*z-.061)
  if cut==3:tip+=Vector3(n.x*.116,.05+.065*sin(i*2.7),n.z*.151)
  if cut==8:tip+=Vector3(n.x*.111,-.24+.105*sin(i),-.075)
  if short:
   lock([a,b,c,tip],[.047,.118,.089,.004],n,i,.436 if cut==1 else .637)
  else:
   var d=Vector3(x*1.117,.274,.498*z-.079)
   var e=Vector3(x*1.013,.11,.448*z-.074)
   if cut==8:e.x+=.088*sin(i*2.1)
   tip.x+=sin(2.4*i)*.079
   tip.z+=.123*sin(i*2.7)
   var transition=e.lerp(tip,.487)+Vector3(.033*sin(i),0.,-.042)
   lock([a,b,c,d,e,transition,tip],[.065,.134,.139,.13,.119,.086,.005],n,i,.671)

# Fan away from an off-centre hairline, with a second layer over the crown.
func swept_back():
 var swept=cut==3
 for i in 9:
  var t=(i-4.)*.25
  var u=t*part
  var arch=1.-t*t
  var x=w*u
  var dx=part*(.075 if swept else .213)*arch
  var height=lift+(.027 if swept else .083)*arch+.027*sin(i*2.356)
  var a=Vector3(x*.911-dx*.364,.628+.075*arch+hairline+.022*sin(2.46*i),.174+.151*arch)
  var b=Vector3(x*1.044-dx*.094,.719+.066*arch+height*.417,.217+.204*arch)
  if p.race=="human":
   # Recede the roots along the forehead. Keep the second guide above
   # the root even when the mature hairline meets the swept crown.
   a.x*=.93
   a.y-=.31*hairline
   a.z-=.55*hairline+.026*u*u
   b.x*=.957
   b.y=maxf(b.y,a.y+.072)
   b.z-=.46*hairline+.022*u*u
  var c=Vector3(x*1.061+dx*.589,.839+.126*arch+height,.173+.177*arch)
  var d=Vector3(x*.998+dx*.861,.862+.174*arch+height,.031+.08*arch)
  var e=Vector3(x*.968+dx*.682,.821+.197*arch+height*.818,-.167)
  var f=Vector3(x*.886+dx*.223,.706+.197*arch+height*.487,-.391)
  var tip=Vector3(x*.782+dx*.137,.657+.119*arch+.123*sin(i*4.22),-.51-.092*arch)
  lock([a,b,c,d,e,f,tip],[.024,.081,.099,.106,.114,.079,.003],Vector3.BACK,i,.487)
  if i%2==1 or i==4:
   var tail=Vector3(x*1.36+dx*.884,.708+.237*arch+height+.049*sin(i*3.77)-.054,-.371-.112*arch)
   lock([b,c+Vector3.UP*.036,d+Vector3.UP*.056,e+Vector3.UP*.029,tail],
    [.012,.047,.067,.053,.002],Vector3.BACK,i+2,.579)
 if swept:
  lock([Vector3(-part*w*.417,.917,.164),Vector3(-part*w*.445,.936,.382),
   Vector3(-part*w*.342,.816,.448),Vector3(-part*w*.233,.704,.439),Vector3(part*w*.048,.633,.411)],
   [.016,.055,.062,.032,.002],Vector3.BACK,2,.61)
  # Temple locks leave the upper ear uncovered.
  for s in [-1,1]:
   lock([Vector3(s*w*.31,.948,.184),Vector3(s*w*.58,.878,.389),
    Vector3(s*w*.847,.773,.332),Vector3(s*w*.973,.679,.225),Vector3(s*w*1.186,.622,.058)],
    [.031,.058,.081,.047,.002],Vector3.BACK,1,.517)
 else:
  lock([Vector3(-part*w*.765,.812,.251),Vector3(-part*w*.524,.918,.374),
   Vector3(-part*w*.193,.994,.461),Vector3(part*w*.429,1.103,.339),Vector3(part*w*.964,1.106,.084)],
   [.011,.054,.072,.054,.002],Vector3.BACK,3,.648)

# Wave away from a small parting and back behind the ear. The front pair
# traces the cheek before falling forward across the clavicle.
func parted():
 for s in [-1,1]:
  var x=w*s
  for i in 5:
   var a=Vector3(-w*part*.156,[.853,.948,.978,.934,.779][i],-.279+i*.158)
   var b=Vector3(x*.406,[.953,1.018,1.04,.986,.892][i],-.261+i*.162)
   var start=a.lerp(b,.49)+Vector3(0,.009,.006)
   var c=Vector3(x*.903,[.839,.924,.957,.919,.827][i],-.276+i*.149)
   var d=Vector3(x*1.117,.762-.024*i,-.303+i*.132)
   var e=Vector3(x*1.076,.678-.045*i,-.412+i*.152)
   var f=Vector3(x*1.141,.387-.027*i,-.402+i*.159)
   if i<4:
    e+=Vector3(0,.116,-.094*i)
    f.z-=.142*i
   lock([a,start,b,c,d,e,f],[.017,.044,.08,.113,.11,.077,.003],Vector3.UP,i,.427)
  for i in 3:
   var d=[.187,-.261,-.439][i]
   var reach=-.418-.112*i-.051*s
   var a=Vector3(x*(.793-i*.156),.745,d+.112)
   var b=Vector3(x*(1.106-.088*i),.57,d+.053)
   var c=Vector3(x*1.194,.346,d+.047)
   var e=Vector3(x*1.063,.139,d+.091)
   var f=Vector3(x*1.21,-.117,d+.072)
   var g1=Vector3(x*1.18,reach+.191,d+.212)
   var tip=Vector3(x*.806,reach,d+.11)
   lock([a,b,c,e,f,g1,tip],[.049,.081,.068,.067,.083,.061,.002],Vector3.RIGHT*s,i,.72)
  lock([Vector3(-w*part*.13,.787,.378),Vector3(x*.412,.864,.452),Vector3(x*.879,.726,.393),
   Vector3(x*1.08,.529,.282),Vector3(x*.965,.313,.32),Vector3(x*1.071,.102+.132*s,.333)],
   [.016,.057,.058,.033,.019,.001],Vector3.BACK,3,.588)

func forelock():
 for i in 8:
  var u=(i-3.5)/3.5
  var x=u*w*part
  var dx=part*(.207 if cut in [0,14,10] else .069)
  var fringe=cut==9 or long
  var r=(1.-u*u)
  var y=.759-.082*u*u+.032*sin(4.44*i)+hairline
  var high=(.012 if cut==1 else .044)+lift
  if cut==7:continue
  if cut==10:high+=.076
  if fringe:y-=.136
  if cut==14:y-=.162*maxf(u,0.)
  if cut==1:dx*=.47;y-=.026
  var root=Vector3(x*.908-dx*.29,y,.336-.143*u*u)
  var peak=Vector3(x*.896+dx*.42,.911-.125*u*u+high*.78+.04*cos(i*1.54),.379-.138*u*u)
  var top=Vector3(x*.889+dx*.31,1.019+high*r-.121*u*u+.035*sin(1.502*i),.083-.048*u*u)
  var heel=Vector3(x*.899,.96-.172*u*u,-.25)
  var end=Vector3(x*.756,.624+.082*sin(i*3.),-.527+.19*u*u)
  if fringe or cut in [1,14]:
   root.x+=dx*.817
   root.z+=.057
   var turn=root.lerp(peak,.37)+Vector3(.013,.0,.047)
   if cut==1 and i in [0,1,6,7]:
    # The outer two locks barely turn at the brow on a narrow skull.
    # Orient the section from the scalp instead of the vertical tangent.
    strand([heel,top,peak,turn,root],[.046,.089,.073,.038,.002],6,i,Vector3.ZERO,.479)
   else:lock([heel,top,peak,turn,root],[.052,.112,.099,.062,.003],Vector3.UP,i,.617)
  else:
   var front=root+Vector3(dx*.21,.054+.036*r,.07)
   var tip=peak+Vector3(dx*.726,.093+.029*cos(i*2.),.028-.057*u)
   lock([root,front,peak,peak.lerp(top,.421)+Vector3(0,.044,.032),top,heel,end],[.022,.052,.082,.095,.102,.107,.002],Vector3.BACK,i,.607)
   if i in [2,4,6]:
    lock([root,front,peak,tip],[.032,.048,.045,.002],Vector3.BACK,i+2,.832)

func gather():
 for i in 9:
  var u=(i-4.)*.25
  var x=w*u
  var a=Vector3(x*.917,.709-.108*u*u+hairline*.577+.032*sin(2.35*i),.333-.153*u*u)
  var b=Vector3(x*1.017+.047,maxf(a.y+.093,.818-.108*u*u+lift+.026*sin(i)),.384-.17*u*u)
  var c=Vector3(x*.887+.061,.995+.066*(1.-u*u)-.122*u*u+lift,.067)
  var d=Vector3(x*.782+.032,1.021-.197*u*u,-.247)
  var e=Vector3(x*.512,.941-.123*u*u,-.444)
  if cut==11:e.y+=.094-.089*u*u
  lock([a,b,b.lerp(c,.47)+Vector3(0,.052,.054),c,d,e,tie],[.026,.061,.081,.086,.093,.069,.018],Vector3.BACK,i,.524)
 # The lower hairline converges on the same tie as the swept crown.
 for i in 7:
  var t=(i-3.)*.443
  var x=w*sin(t)
  var z=-cos(t)
  var a=Vector3(x*.913,.334+.146*absf(sin(t)),z*.406-.047)
  var b=Vector3(x*1.033,.471+.069*absf(sin(t)),z*.486-.067)
  var c=Vector3(x*1.082,lerpf(.544,tie.y,.287),z*.426-.183)
  var d=Vector3(x*.641,lerpf(.565,tie.y,.756),z*.179-.437)
  strand([a,b,c,d,tie],[.043,.093,.092,.063,.001],6,i,Vector3(sin(t),0,z),.51)
 if cut==11:
  for i in 3:
   var x=w*(i-1.)
   lock([Vector3(x*.566-.111,.741,.286),Vector3(x*.763-.076,.82,.402-.034*i*i),
    Vector3(x*.801+.052,.99,.33-.026*i),Vector3(x*.744+.128,1.086-.02*i,.026),
    Vector3(x*.537+.136,1.046-.037*i,-.268),tie],
    [.006,.029,.059,.067,.048,.009],Vector3.BACK,i,.617)
 if cut==2 or cut==5:
  if cut==2:g.braid(tie,Vector3(0,-1.15,-.106),.145)
  else:
   for s in [-1,1]:g.braid(Vector3(s*w*.932,.54,-.205),Vector3(.078*s,-.958,.534),.12)
 elif cut==6:
  for i in 7:
   var a=TAU*i/7.
   var r=Vector3(cos(a),sin(a),0)
   lock([tie+r*.114,tie+r*.223-Vector3.BACK*.056,tie+r*.177-Vector3.BACK*.217,tie-r*.007-Vector3.BACK*.269],
    [.075,.117,.102,.069],r,i,.653)
 elif cut==12:
  for s in [-1,1]:
   for i in 9:
    var t=(i+.47)*.33
    var a=Vector3(w*s*1.069*sin(t),.859-.18*sin(t)-.121*t,.476*cos(t)-.076)
    var d=Vector3(s*cos(t),-.73,-sin(t))
    if p.race=="demonkin":
     var arch=exp(-pow((t-1.6)/.69,2.))
     a.y+=.202*arch
     d.y=-.24-.94*(t-1.6)*arch
    lock([a-.099*d,a,a+.101*d],[.056,.098,.034],Vector3.UP,i,.8)
 else:
  g.sweep([tie,tie+Vector3(0,.076,-.084)],[.119,.116],p.seam.darkened(.406),1.,10,Vector3.UP)
  for i in 7:
   var a=TAU*i/7.
   var n=Vector3(sin(a),0,cos(a))
   var x=n.x*.152
   var z=n.z*.148
   lock([tie+Vector3(0,.052,-.066),Vector3(x*.62,1.104-.079*n.z,-.671),
    Vector3(x,1.123-.107*n.z,-.777),Vector3(x*1.152,1.031-.094*n.z,-.941+z*.653),
    Vector3(x*1.246,.848,-.971+z),Vector3(x*.93-.044,.61,-.927+z),Vector3(x*.837,.367,-.799+z),
    Vector3(x*1.266,.148+.092*sin(i*4.),-.851+z),Vector3(x*1.442+.067*sin(i),-.071+.187*sin(i*4.),-1.024+.211*n.z)],
    [.047,.083,.12,.124,.114,.092,.084,.063,.003],Vector3.UP,i,.736)

# Direct growth from the jaw hinge down towards the chin. Keep a recess
# under the lower lip and separate the moustache from the cheek locks.
func beard():
 var jaw=p.mandible
 var length=[.083,0.,.273,.234][p.beard]*(.559 if p.elf else 1.)
 var x=jaw+.031
 var start=g.vertices.size()
 g.loft([[-length,x*(.302 if p.beard==2 else .496),.082,.33],
  [-length*.651,x*.797,.173,.255],[.012,x*.948,.237,.179],
  [.081,x,.211,.183],[.119,x*.919,.156,.223]],dark,14,.792)
 g.soften(start,.718)
 for s in [-1,1]:
  var cheek=Vector3(s*w*.893,.387,.128)
  lock([cheek,Vector3(s*w*.933,.277,.167),Vector3(s*x*.966,.147,.162),
   Vector3(s*x*.816,.02,.241),Vector3(s*x*.574,-.651*length,.308)],
   [.023,.048,.076,.064,.005],Vector3.RIGHT*s,2,.648)
  for i in 5:
   var u=(i+.413)/5.
   var a=Vector3(s*jaw*u,.102+.174*u*u,.374-.128*u*u)
   var b=Vector3(s*x*u,.074+.094*u*u,.419-.164*u*u)
   var c=Vector3(s*x*u,.011,.443-.162*u*u)
   var tip=Vector3(x*u*s*(.37 if p.beard==2 else .861),-length*(1.243-.696*u*u+.144*cos(i*3.841)),.422-.123*u*u)
   lock([a,b,c,tip],[.031,.052,.054,.003],Vector3(s*u,0,1.-u*.67),i,.696)
  var corner=Vector3(s*.138,.194,.366)
  lock([Vector3(s*.006,.234,.391),Vector3(s*.057,.228,.416),
   Vector3(s*.106,.211,.405),corner+Vector3.BACK*.034,Vector3(s*.196,.118,.368)],
   [.013,.028,.031,.023,.003],Vector3.BACK,1,.682)
  if p.beard==3:g.braid(Vector3(s*x*.559,-.09,.372),Vector3(s*.051,-length*1.376,.064),.058)
