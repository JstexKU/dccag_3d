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
 w=p.skull*(.905 if p.female else .933)
 cut=p.cut
 color=p.hair
 dark=color.darkened(.425)
 shine=color.lerp(Color("daab85").srgb_to_linear(),.087 if color.r<.15 else .119)
 short=cut in [1,3,7,10] or (cut==0 and not p.female)
 tied=cut in [2,5,6,11,12]
 long=not short and not tied
 part=-1. if p.ear==1 else 1.
 lift=.08 if p.ear==2 else 0.
 hairline=.035*p.age+(.054 if p.ear==3 else 0.)
 tie=Vector3(0,.964 if cut in [6,11] else .614,-.513)

func lock(path,radii,axis,variation=0,flat=.581):
 var first=g.vertices.size()
 var hue=color.lerp(shine,[.0,.38,.07,.63,.18][variation%5])
 var shades=[]
 for i in path.size():
  shades.append(hue.lerp(dark,.54 if i<=1 else (.34 if i==path.size()-1 else .0)))
 g.sweep(path,radii,shades,flat,6,axis)
 g.soften(first,.568)

func build():
 if cut==15:return
 var low=cut in [1,7,10]
 var vol=.011 if low else .035
 var prev=[]
 for i in 6:
  var ring=[]
  for j in 24:
   var a=TAU*j/24
   var u=sin(a)
   var z=cos(a)
   var fringe=.757+hairline-.086*absf(u)+.018*sin(a*4.)*part
   var y=lerpf(.287,.584,smoothstep(-1.,-.029,z))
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
 for s in [-1,1]:
  temple(s)
 if tied:
  gather()
 else:
  nape()
  forelock()
 if cut==7:
  for i in 6:
   var a=Vector3(0,.937-.064*absf(i-2.),.309-.148*i)
   lock([a,a+Vector3(0,.161,-.019),a+Vector3(0,.334,-.103),a+Vector3(.013,.371,-.211)],[.081,.103,.069,.004],Vector3.BACK,i,.895)
 if cut==8 or cut==4 or cut==13 or cut==14 or (cut==0 and p.female):
  for s in [-1,1]:
   if cut==14 and s*part<0:continue
   for i in 3:
    var d=.21-i*.219
    var y=[-.144,-.249,-.147][i]-(.368 if cut in [4,8] else 0.)
    var x=s*(w+.026+i*.019)
    lock([Vector3(x*.61,.909,d),Vector3(x,.692,d+.042),Vector3(x*1.092,.394,d),
     Vector3(x*.991,.205,d+.081),Vector3(x*1.163,.006,d+.075),Vector3(x*.828,y,d+.206)],
     [.074,.109,.094,.084,.063,.003],Vector3.RIGHT*s,i,.742)

func temple(s):
 var high=cut in [1,7,10] or (cut==14 and s*part<0)
 var side=Vector3(s,0,0)
 var a=s*w
 for i in (2 if high else 4):
  var y=.58+i*.052
  var x=a*(.994-.071*i)
  var e=tie if tied else Vector3(x*.871,y-.134,-.462)
  var offset=.0 if high else .023
  lock([Vector3(x*.927,y+.028,.144+.06*i),
   Vector3(x+offset*s,y+.04,.033+i*.02),Vector3(x*.986+offset*s,y+.038,-.189),e],
   [.031,.045 if high else .073,.043 if high else .084,.006],side,i,.558)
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
  var t=(i-4.)*.317
  var n=Vector3(sin(t),0,-cos(t))
  var x=n.x*w
  var z=n.z
  var a=Vector3(x*.524,.943,.253*z-.093)
  var b=Vector3(x*.991,.744+.045*sin(i),.468*z-.086)
  var c=Vector3(x*1.045,.499+.045*cos(3.2*i),.507*z-.065)
  var reach=.279+.042*sin(i*3.93) if short else -.475+.118*cos(i*3.68)
  if cut==13:reach=.004+.042*sin(i)
  if cut==1:reach=.354+.182*absf(n.x)
  var tip=Vector3(x*.888+.051*sin(i*4.97),reach,.473*z-.061)
  if short:
   lock([a,b,c,tip],[.047,.118,.089,.004],n,i,.436 if cut==1 else .637)
  else:
   var d=Vector3(x*1.117,.274,.498*z-.079)
   var e=Vector3(x*1.013,.11,.448*z-.074)
   tip.x+=sin(2.4*i)*.079
   tip.z+=.123*sin(i*2.7)
   var transition=e.lerp(tip,.487)+Vector3(.033*sin(i),0.,-.042)
   lock([a,b,c,d,e,transition,tip],[.065,.134,.139,.13,.119,.086,.005],n,i,.671)

func forelock():
 for i in 8:
  var u=(i-3.5)/3.5
  var x=u*w*part
  var dx=part*(.207 if cut in [0,14,10] else .069)
  var fringe=cut==9 or (long and cut!=8)
  var r=(1.-u*u)
  var y=.759-.082*u*u+.032*sin(4.44*i)+hairline
  var high=(.012 if cut==1 else .044)+lift
  var over=.0
  if cut==7:continue
  if cut==3:dx=0.;y+=.046
  if cut==10:high+=.076
  if fringe:y-=.136
  if cut==14:y-=.162*maxf(u,0.)
  if cut==1:dx*=.47;y-=.026
  if cut==0 and not p.female:over=.056;high+=.039*(1.-absf(u-.33))
  var root=Vector3(x*.908-dx*.29,y,.336-.143*u*u)
  var peak=Vector3(x*.896+dx*.42,.911-.125*u*u+high*.78+.04*cos(i*1.54),.379-.138*u*u+over)
  var top=Vector3(x*.889+dx*.31,1.019+high*r-.121*u*u+.035*sin(1.502*i),.083-.048*u*u)
  var heel=Vector3(x*.899,.96-.172*u*u,-.25)
  var end=Vector3(x*.756,.624+.082*sin(i*3.),-.527+.19*u*u)
  if fringe or cut in [1,14]:
   root.x+=dx*.817
   root.z+=.057
   lock([heel,top,peak,root.lerp(peak,.37)+Vector3(.013,.0,.047),root],[.052,.112,.099,.062,.003],Vector3.UP,i,.617)
  else:
   var front=root+Vector3(dx*.21,.054+.036*r,.07+over*.581)
   var tip=peak+Vector3(dx*.726,.093+.029*cos(i*2.),.028-.057*u)
   lock([root,front,peak,peak.lerp(top,.421)+Vector3(0,.044,.032),top,heel,end],[.022,.052,.082,.095,.102,.107,.002],Vector3.BACK,i,.607)
   if i in [2,4,6] and cut!=3:
    lock([root,front,peak,tip],[.032,.048,.045,.002],Vector3.BACK,i+2,.832)

func gather():
 for i in 9:
  var u=(i-4.)*.25
  var x=w*u
  var a=Vector3(x*.917,.769-.097*u*u+hairline,.331-.117*u*u)
  var b=Vector3(x*1.014,.882-.137*u*u+lift+.019*sin(i),.342-.117*u*u)
  var c=Vector3(x,.995+.066*(1.-u*u)-.122*u*u+lift,.067)
  var d=Vector3(x*.866,1.011-.112*u*u,-.247)
  lock([a,b,b.lerp(c,.47)+Vector3(0,.046,.023),c,d,tie],[.024,.071,.089,.081,.099,.031],Vector3.BACK,i,.61)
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
    lock([a-.099*d,a,a+.101*d],[.056,.098,.034],Vector3.UP,i,.8)
 else:
  g.sweep([tie,tie+Vector3(0,.076,-.084)],[.119,.116],p.seam.darkened(.406),1.,10,Vector3.UP)
  for i in 7:
   var a=TAU*i/7.
   var n=Vector3(sin(a),0,cos(a))
   var x=n.x*.152
   var z=n.z*.148
   lock([tie+Vector3(0,.046,-.06),Vector3(x*.82,1.116-.076*n.z,-.686),Vector3(x,1.047-.084*n.z,-.822),
    Vector3(x*1.092,.805,-.868+z),Vector3(x*.87-.032,.502,-.791+z),Vector3(x*1.05,.281,-.704+z),
    Vector3(x*1.09+.089*sin(i),-.068+.172*sin(i*4.),-.816+.169*n.z)],
    [.045,.107,.12,.099,.081,.064,.003],Vector3.UP,i,.794)

# Direct growth from the jaw hinge down towards the chin. Keep a recess
# under the lower lip and separate the moustache from the cheek locks.
func beard():
 var jaw=clampf(p.jaw*1.081,.179,w*.916)
 var length=[.083,0.,.273,.234][p.beard]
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
  if p.beard==3:g.braid(Vector3(s*x*.559,-.09,.372),Vector3(s*.051,-.322,.064),.058)
