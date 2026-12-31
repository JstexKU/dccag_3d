extends "res://anatomy/humanoid_hair.gd"
# Ordinary cuts retain the shared age controls. The exemplar cuts open
# more space at the temple for the horns, plaits or projecting animal ears.
func build():
 if cut==15:return
 if p.race=="beastman":
  mane()
  return
 if p.race=="dwarf" and cut==5:
  scalp()
  nape()
  swept_back()
  for s in [-1,1]:
   temple(s)
   var x=s*w
   var first=Vector3(x*.956,.513,-.099)
   var end=Vector3(x*1.19,-.614,.748+.35*(p.mass-1.)) if p.female else Vector3(x*1.056,-.614,.504)
   plait(first,end,.128,s)
   for i in 3:
    var z=.223-.164*i
    strand([Vector3(x*.417,.937,z),Vector3(x*.942,.825,z+.094),
     Vector3(x*1.121,.69,z+.036),Vector3(x,.591,z-.074),first],
     [.038,.093,.083,.061,.001],7,i,Vector3(s,.58,.34))
   strand([Vector3(x*.384,.819,.352),Vector3(x*.758,.721,.328),
    Vector3(x*.91,.517,.246),Vector3(x*.804,.337,.307),Vector3(x*.913,.183,.284)],
    [.031,.082,.046,.026,.001],9,2,Vector3(s,.156,.66))
  return
 super.build()
 if p.race=="dwarf":
  if p.female and p.ear>0:
   for s in [-1,1]:
    if p.ear==3 and s==1:continue
    plait(Vector3(s*w*.859,.545,.09),Vector3(s*w*.967,-.379,.393),.094 if p.ear==1 else .126,s)
  return
 if cut not in [10,8]:return
 # Bridge the hairline behind each horn without covering the ear rim.
 for s in [-1,1]:
  for i in 3:
   var x=w*s
   strand([Vector3(x*.359,.951,-.179),Vector3(x*.735,.91,-.139),
    Vector3(x*.951,.781,-.077),Vector3(x*.984,.697,.023),
    Vector3(x*.957,.578+.033*i,.167-.081*i)],
    [.031,.07,.081,.052,.001],6,i,Vector3(s,.36,.19))
 # Sweep the hair forward through the space between the two horn roots.
 for i in 5:
  var t=i*.25
  var x=w*(2.*t-1.)
  var reach=.137 if cut==8 else .012
  strand([Vector3(x*.411,.923,-.26),Vector3(x*.713+.103,1.071,.041),
   Vector3(x*.816+.051,1.039-.123*absf(2.*t-1.),.29),
   Vector3(x*.914-.093,.847,.399-.065*absf(2.*t-1.)),
   Vector3(x*.833-.104,.595+.078*sin(4.53*i)-reach*t,.429-.176*absf(2.*t-1.))],
   [.027,.068,.084,.063,.001],8,i,Vector3.ZERO,.518)
 if cut==8:
  for s in [-1,1]:
   var x=w*s
   strand([Vector3(x*.704,.735,.282),Vector3(x*.91,.536,.265),
    Vector3(x*.878,.275,.293),Vector3(x*1.063,.017,.333),Vector3(x*.916,-.22,.42)],
    [.046,.081,.055,.029,.001],10,2,Vector3(s,0,.81))

# The central rope supports two alternating, overlapping teardrop strands.
func plait(a,b,r,s,facial=false):
 var n=Vector3(.442*s,0.,1.)
 var d=b-a
 var side=d.normalized().cross(n).normalized()
 var outward=side.cross(d).normalized()
 # The core and the outer strands share the same centreline, even
 # where both plaits bend forward around the full beard.
 var bow=Vector3(.071*s,.01,.113 if p.race=="dwarf" and p.beard!=1 else -.086)
 if p.race=="dwarf" and p.female:bow.z=.087
 strand([a,a.lerp(b,.5)+bow,b,b+d*.194],[r*.924,r*.892,r*.694,.002],9,3,n,.859)
 for i in 10:
  var t=i/10.
  var point=a+d*t+bow*sin(PI*t)
  var hand=side*(1. if i%2 else -1.)*r*(1.-t*.228)
  var radius=r*(.696-.201*t)
  if facial:
   # Follow the bend through each crossover, tucking both ends into the core.
   var tangent=d+bow*PI*cos(PI*t)
   strand([point+hand*.64-tangent*.094,point+hand*.69+outward*r*.38,
    point+hand*.13+outward*r*.795+tangent*.059,
    point-hand*.51+outward*r*.55+tangent*.122,point-hand*.66+tangent*.174],
    [radius*.36,radius*.861,radius*.794,radius*.554,.001],5,i,n,.51)
   continue
  strand([point+hand*.48-d*.061,point+hand*.528+outward*r*.491,
   point-hand*.061+outward*r*.681+d*.076,point-hand*.692+d*.149],
   [radius*.406,radius,radius*.861,.001],4,i,n,.583)

func beard():
 var length=.683*(.728 if p.beard==2 else 1.)*[1.,1.16,.89,1.07][p.ear]
 color=color.lerp([color,Color("d9d4c8").srgb_to_linear(),Color("914232").srgb_to_linear(),
  Color("cedcef").srgb_to_linear()][p.v[5]],.48)
 # Fit the beard to the actual mandibular width, clearing the upper lip.
 g.loft([[-length*.703,w*.392,.116,.371],[-length*.349,w*.675,.181,.329],
  [.018,w*.868,.239,.21],[.138,w*.778,.171,.218]],color.darkened(.265),14)
 for i in 11:
  var t=(i-5.)/5.
  var x=w*t
  var taper=absf(t)
  var end=x*(.38 if p.beard==2 else .742)
  if p.ear==1:end*=.571
  if p.ear==2:end*=1.22
  if p.ear==3:end+=.141
  var z=.425-.241*t*t
  strand([Vector3(x*.829,.129+.156*t*t,z-.084),Vector3(x*.989,.062+.134*t*t,z+.042),
   Vector3(x,-.103,z+.117),Vector3(x*.865+.057*sin(i*1.677),-length*.478,z+.169),
   Vector3(end,-length*(1.-.363*taper+.178*cos(i*4.)),.41-.101*t*t)],
   [.042,.108,.107,.079,.001],7,i,Vector3(t,0.,1.),.611)
 for s in [-1,1]:
  var x=s*w
  strand([Vector3(x*.916,.47,.121),Vector3(x*.922,.32,.182),Vector3(x*.876,.162,.241),
   Vector3(x*.851,-.141,.267)],[.035,.089,.092,.002],7,1,Vector3(s,0,.36))
  # Sweep the cheek into the beard and split the centre below the lip.
  strand([Vector3(x*.872,.289,.173),Vector3(x*.912,.146,.271),
   Vector3(x*.86,.019,.372),Vector3(x*.819,-length*.285,.418),
   Vector3(x*.57,-length*.686,.455)],[.018,.052,.059,.044,.001],7,2,Vector3(s,0,.92),.48)
  strand([Vector3(s*.024,.062,.409),Vector3(s*.051,-.052,.563),
   Vector3(s*.072,-length*.37,.613),Vector3(s*.043,-length*.688,.522),
   Vector3(s*.016,-length*(.91+.056*s),.453)],[.014,.051,.056,.042,.001],8,3+s,Vector3.BACK,.48)
  for i in 2:
   strand([Vector3(.008*s,.221,.415),Vector3(s*.086,.218+.019*i,.481+.046*i),
    Vector3(s*.186,.168+.029*i,.502+.041*i),Vector3(s*.269,.082+.039*i,.436+.063*i),
    Vector3(s*(.384+.023*i),.086+.089*i,.373+.047*i)],
    [.03,.059-.019*i,.067-.024*i,.041-.014*i,.001],8,2-i,Vector3(s*.26,0.,1.))
  if p.beard==3:plait(Vector3(s*.194,.065,.492),Vector3(s*.133,-length*1.128,.515),.107,s,true)

func mane():
 # Low swept fur fills the crown between the ears. Keep the outer third
 # of each pinna visible even on the longest cuts.
 var bob=cut in [0,1,3,7,10]
 var fall=[.257,.334,-.213,.236,-.397,-.111,-.093,.312,-.491,-.166,.337,-.211,-.075,-.089,-.177][cut]
 var crest=.18 if cut==7 else .0
 scalp()
 for i in 9:
  var t=(i-4.)*.338
  var n=Vector3(sin(t),0.,-cos(t))
  var x=w*n.x
  var z=n.z
  var drift=.069*sin(3.783*i+cut)
  if cut==8:drift+=.124*sin(1.33*i)
  if cut==14 and i<4:continue
  strand([Vector3(x*.41,.942,z*.234-.102),Vector3(x,.742,z*.445-.087),
   Vector3(x*1.093,.486,z*.491-.095),Vector3(x*1.148+drift,.432 if bob else .065,z*.415-.223),
   Vector3(x*1.27+drift,fall+.06*sin(i*5.36),z*.435-.28)],
   [.046,.119,.133,.079,.001],7,i,n,.722)
 for i in 7:
  var t=(i-3.)/3.
  var x=w*t
  var offset=.079*sin(cut*1.76)*(1.-t*t)
  var reach=.556 if cut==3 else (.467 if cut==9 else .613)
  strand([Vector3(x*.534,.914,-.36),Vector3(x*.707+offset,1.063-.11*t*t+crest*(1.-t*t),-.056),
   Vector3(x*.741,.984-.045*t*t,.237-.085*t*t),Vector3(x*.84-offset*.378,.787,.398-.146*t*t),
   Vector3(x*.929-.072,reach+.089*cos(4.43*i+cut),.42-.163*t*t)],
   [.046,.089-.026*t*t,.092-.024*t*t,.061,.002],8,i,Vector3(.294*t,.461,.844),.49)
 if cut in [2,11]:
  plait(Vector3(0,.868 if cut==11 else .646,-.519),Vector3(.142,-.861,-.652),.148,1)
 if cut==5:
  for s in [-1,1]:
   plait(Vector3(s*w*.61,.556,-.457),Vector3(s*w*.951,-.782,-.519),.119,s)
 if cut==6:g.oval(Vector3(0,.871,-.578),Vector3(.266,.246,.21),color,10)
 if cut==12:
  for s in [-1,1]:
   g.braid(Vector3(s*w*.721,.724,-.223),Vector3(-s*w*.658,-.193,-.372),.094)
 if cut==3:
  for i in 5:
   var x=(i-2)*w*.411
   strand([Vector3(x*.627,.726,-.284),Vector3(x,.506,-.519+x*x),
    Vector3(x*1.159,.303,-.587+x*x),Vector3(x*1.089+.036,.086+.071*cos(i*3.1),-.498+x*x)],
    [.038,.098,.067,.002],6,i,Vector3(x,0,-1.))
 if bob:
  for s in [-1,1]:
   var x=s*w
   strand([Vector3(x*.89,.762,-.203),Vector3(x*1.06,.688,-.06),
    Vector3(x*1.087,.629,.054),Vector3(x*1.061,.554,.123),
    Vector3(x*.993,.465,.143)],
    [.066,.098,.069,.032,.003],6,1,Vector3(s,0,.29),.72)
  return
 for s in [-1,1]:
  if cut==14 and s<0:continue
  var x=s*w
  for i in 3:
   var z=.102-.149*i
   strand([Vector3(x*.792,.75,z),Vector3(x*1.154,.644,z-.032),
    Vector3(x*1.319,.389,z-.11),Vector3(x*1.268,.079,z-.133),
    Vector3(x*1.376,-.157,z-.023),Vector3(x*1.119,fall-.24+.124*i,z+.223)],
    [.048,.105,.112,.095,.07,.002],9,i,Vector3(s,0,.185))
