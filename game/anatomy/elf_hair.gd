extends "res://anatomy/humanoid_hair.gd"
# Sweep a flattened lock along a spline. Use the scalp normal for the
# crown and a fixed outward direction for loose lengths below the ears.
func strand(points,widths,steps,seed,normal=Vector3.ZERO,thickness=.53):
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
 var shade=color.darkened(.488)
 var glint=color.lerp(shine,.78)
 var hue=color.lerp(shine,[.112,.349,.197,.656,.033][seed%5])
 var section=[Vector2(1.,-.052),Vector2(.382,.858),Vector2(-.463,.971),Vector2(-1.,.026),Vector2(.029,-.916)]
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
  var shine_weight=sin(PI*float(i)/steps)
  for j in loop.size():
   var edge=[.694,.055,.166,.651,.975][j]
   var c=hue.lerp(shade,.266*(1.-shine_weight)+edge*.718)
   tint[loop[j]]=c.lerp(glint,.697*shine_weight*(1.-edge))
  if i==0:g.cap(loop,q,shade,-dir)
  else:g.link(old,loop,(q+path[i-1])*.5,hue)
  old=loop
  prev=cross_axis
 for i in range(start,g.vertices.size()):
  g.colours[i]=tint.get(g.vertices[i],shade)
 g.soften(start,.687)

func build():
 if cut not in [3,8]:
  super.build()
  return
 scalp()
 var short_cut=cut==3
 # Gather hair above the helix, keeping the lobe and the tip exposed.
 for s in [-1,1]:
  var x=s*w
  for i in 2:
   var y=.582+i*.089
   strand([Vector3(x*.611,.741+i*.084,.264),Vector3(x*.904,y+.061,.199),
    Vector3(x*1.034,y+.018,-.015),Vector3(x*.907,y+.084,-.278),Vector3(x*.419,.582+.031*i,-.508)],
    [.031,.089,.091,.109,.002],6,i)
  strand([Vector3(x*.754,.74,.22),Vector3(x*.933,.614,.159),
   Vector3(x*.991,.528,.128),Vector3(x*.962,.379,.148)],
   [.054,.069,.032,.001],6,2,Vector3(s,0,.51))
 if short_cut:crop()
 else:waves()

func crop():
 for i in 9:
  var t=(i-4.)*.323
  var n=Vector3(sin(t),0.,-cos(t))
  var x=n.x*w
  var z=n.z
  var reach=.218+.062*sin(3.43*i)+.13*absf(n.x)
  strand([Vector3(x*.501,.913,z*.187-.089),Vector3(x*.969,.761,.472*z-.069),
   Vector3(x*.984,.559,.508*z-.073),Vector3(x*.96,.393,.51*z-.103),
   Vector3(x*.874+.083*sin(i*1.94),reach,.54*z-.157)],[.061,.132,.096,.073,.002],6,i,n)
 # Side part with asymmetric, overlapping swept bangs.
 for i in 7:
  var t=(i-3.)/3.
  var x=t*w
  var r=1.-t*t
  var a=Vector3(x*.761,.726+.07*r,-.451+.179*t*t)
  var b=Vector3(x*.996+.028,.916+.115*r,-.218)
  var c=Vector3(x*.931+.079*r,.914+.146*r+.025*cos(i*3.),.037)
  var d=Vector3(x*.939+.081*r,.877+.119*r,.279-.096*t*t)
  var e=Vector3(x*.966-.018,.784+.058*r,.389-.092*t*t)
  var end=Vector3(x*.852-.113,.586+.097*sin(i*2.7),.436-.137*t*t)
  if i>=5:
   end=Vector3(x*1.165,.643-.12*t,.216+.145*r)
   e.x+=.027
  strand([a,b,c,d,e,end],[.036,.113,.113,.12,.075,.002],10,i)
 for i in 4:
  var t=i/3.
  var a=Vector3(w*(.562-.46*t),.927,-.168)
  var b=Vector3(w*(.697-.546*t),1.027+.071*t,.049)
  var c=Vector3(w*(.434-.665*t),1.03+.048*t,.253)
  var d=Vector3(w*(.186-.931*t),.927-.079*t,.439-.064*t)
  var end=Vector3(w*(-.193-.827*t),.53+.071*i,.432-.151*t*t)
  strand([a,b,c,d,end],[.039,.063,.071,.047,.001],10,i+1)
 for s in [-1,1]:
  var x=s*w
  strand([Vector3(x*.617,.911,.211),Vector3(x*.92,.898,.104),
   Vector3(x*1.054,.817,-.084),Vector3(x*1.023,.702,-.29),
   Vector3(x*.851,.567,-.452)],[.046,.119,.099,.071,.002],8,2)
  strand([Vector3(x*.61,.917,.242),Vector3(x*.945,.817,.289),Vector3(x*1.078,.644,.241),
   Vector3(x*.963,.489,.244)],[.041,.083,.049,.001],7,4)

func waves():
 # Lift the part above the scalp and join the two swept halves.
 strand([Vector3(-.011,.743,.323),Vector3(-.016,.873,.314),
  Vector3(-.026,.974,.154),Vector3(.013,.981,-.143),
  Vector3(0,.869,-.427)],[.028,.063,.078,.091,.003],9,4)
 # Back lengths fall behind the shoulders. Vary their rhythm and ends.
 for i in 7:
  var t=(i-3.)*.388
  var n=Vector3(sin(t),0.,-cos(t))
  var x=n.x*w
  var z=n.z
  var reach=-.629+.089*sin(2.567*i)
  strand([Vector3(x*.497,.931,.217*z-.106),Vector3(x*.916,.727,.464*z-.098),
   Vector3(x*.965,.473,.468*z-.125),Vector3(x*1.099,.192,.462*z-.188),
   Vector3(x*1.289,-.071,.404*z-.226),Vector3(x*1.079,-.361,.364*z-.258),
   Vector3(x*1.244+.047*cos(i*2.21),reach,.342*z-.137)],
   [.054,.173,.181,.194,.195,.156,.002],8,i,n,.782)
 for s in [-1,1]:
  var x=s*w
  for i in 4:
   var d=[-.195,-.003,.166,.284][i]
   var h=[.952,.993,.971,.899][i]
   var top=Vector3(-.011,h-.089,d-.032)
   var b=Vector3(x*.367-.014,h+.034,d+.036)
   var c=Vector3(x*.884,.911-.037*i,d-.009)
   var e=Vector3(x*1.055,.753-i*.035,-.229+.081*i)
   var f=Vector3(x*.893,.714-.019*i,-.398)
   var end=Vector3(x*.24,.586,-.526)
   strand([top,b,c,e,f,end],[.048,.136,.128,.096,.066,.002],9,i)
  strand([Vector3(-.012,.741,.334),Vector3(x*.285,.866,.361),
   Vector3(x*.648,.827,.355),Vector3(x*.91,.721,.249),
   Vector3(x*1.077,.631,.082),Vector3(x*1.044,.615,-.156),
   Vector3(x*.742,.594,-.408)],[.017,.111,.114,.097,.076,.061,.001],10,2,Vector3(s*.326,.5,1.),.413)
  # A loose S-curve borders the cheek, ending above the collarbone.
  strand([Vector3(-.017,.737,.363),Vector3(x*.297,.815,.436),
   Vector3(x*.717,.751,.384),Vector3(x*.827,.613,.323),
   Vector3(x*.912,.386,.305),Vector3(x*1.064,.202,.343),
   Vector3(x*.923,.038,.381),Vector3(x*.76,-.133-.057*s,.325)],
   [.031,.076,.066,.047,.027,.02,.012,.001],14,2,Vector3(s*.341,0,1.),.43)
  strand([Vector3(-.009,.79,.349),Vector3(x*.346,.961,.32),Vector3(x*.778,.914,.262),
   Vector3(x*.978,.773,.165),Vector3(x*1.033,.668,-.09)],
   [.008,.067,.088,.058,.002],8,3,Vector3(s*.271,.481,1.),.532)
  strand([Vector3(x*.791,.764,.26),Vector3(x*.924,.637,.243),
   Vector3(x*.961,.51,.223),Vector3(x*1.062,.279,.231),
   Vector3(x*1.162,.11-.093*s,.292)],[.025,.046,.023,.013,.002],8,1,Vector3(s*.714,0,1.))
  strand([Vector3(x*.766,.593,-.204),Vector3(x*.989,.337,-.242),
   Vector3(x*1.066,.143,-.146),Vector3(x*1.066,-.116,-.061),
   Vector3(x*1.061,-.331,.183),Vector3(x*.89,-.551,.334),
   Vector3(x*.984,-.756,.433)],[.071,.102,.094,.084,.093,.069,.001],11,1,Vector3(s,0.,.542),.79)
