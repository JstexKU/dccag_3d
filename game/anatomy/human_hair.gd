extends "res://anatomy/humanoid_hair.gd"

# A shallow widow's peak and a recessed arc above each temple. Turn the
# underside into the forehead before expanding to the volume of the locks.
func scalp():
 var cropped=cut in [1,7,10]
 var start=g.vertices.size()
 var prev=[]
 for i in 7:
  var ring=[]
  for j in 40:
   var a=TAU*j/40.
   var u=sin(a)
   var z=cos(a)
   var fringe=.713+hairline*.72+.042*sin(absf(u)*4.)+.016*sin(3.*a)*part
   var y=lerpf(.287,.586,smoothstep(-1.,-.029,z))
   y=lerpf(y,fringe,smoothstep(.03,.61,z))
   if cropped or (cut==14 and u*part<0.):y+=.025
   var h=lerpf(y,1.02,[0.,.068,.2,.39,.61,.85,1.][i])
   var vol=(.011 if cropped else .035)*smoothstep(0.,2.,i)
   var mul=1.-.062*smoothstep(.71,.81,h)-.836*pow(maxf(0.,(h-.808)/.23),2.)
   if i==0:mul*=.916
   ring.append(Vector3((w+vol)*u*mul,h,(.464+vol)*z*mul-.071))
  if i>0:g.link(prev,ring,Vector3(0,.661,-.072),dark if i<3 or cropped else color.darkened(.17))
  else:g.cap(ring,Vector3(0,.667,-.109),dark,Vector3.DOWN)
  prev=ring
 g.cap(prev,Vector3(0,1.036,-.074),color,Vector3.UP)
 g.soften(start,.796)

func temple(s):
 if cut in [1,7,10] or (cut==14 and s*part<0):
  super.temple(s)
  return
 var side=Vector3(s,0,0)
 var x=w*s
 for i in 4:
  var t=i/3.
  var end=tie if tied else Vector3(x*(.84-.18*t),.39+.22*t,-.47)
  lock([Vector3(x*(.88-.28*t),.569+.158*t+hairline*.36,.15+.135*t),
   Vector3(x*(1.-.096*t),.607+.21*t,.108+.081*t),
   Vector3(x*(1.025-.15*t),.641+.193*t,-.083),
   Vector3(x*(.916-.126*t),.561+.198*t,-.299),end],
   [.012,.054+.02*t,.069+.018*t,.064,.003],side,i,.49)
 var bearded=p.beard in [2,3] or (p.beard==0 and p.age>0)
 lock([Vector3(x*.85,.732,.161),Vector3(x*.941,.621,.156),Vector3(x*.958,.519,.124),
  Vector3(x*.934,.294 if bearded or p.female else .382,.141 if p.female else .116)],
  [.034,.06,.039,.004],side,1,.48)
 if tied and cut!=6:
  var reach=.18 if cut==11 else .071
  lock([Vector3(x*.47,.863,.284),Vector3(x*.786,.782,.328),Vector3(x,.592,.215),
   Vector3(x*1.06,.392,.239),Vector3(x*.85,reach-.043*s,.307)],
   [.022,.038,.029,.017,.002],Vector3(s*.54,0,.7),2,.563)

func beard():
 var jaw=p.mandible
 var wedge=p.beard==2
 var length=[.076,0.,.302,.226][p.beard]
 var start=g.vertices.size()
 # Round the underside towards the throat. Keep the rear edge within
 # the jaw and taper the long beard towards the front of the chin.
 g.loft([[-length*.91,jaw*.18,.026,.376],
  [-length*.74,jaw*(.39 if wedge else .54),.068,.343],
  [-length*.43,jaw*(.62 if wedge else .78),.128,.29],
  [-length*.14,jaw*.873,.166,.24],
  [.039,jaw*.973,.176,.224],[.092,jaw,.145,.241],
  [.137,jaw*.914,.12,.231]],dark,20,.96)
 g.soften(start,.84)
 for s in [-1,1]:
  var side=Vector3(s,0,.28)
  var x=s*jaw
  # The upper anchor follows the temple, the lower one the mandible.
  lock([Vector3(s*w*.966,.493,.122),Vector3(s*w*.936,.318,.142),
   Vector3(s*lerpf(jaw,w,.39),.184,.161),Vector3(x*.91,.075,.19),
   Vector3(x*.712,-length*.24,.247)],[.017,.053,.078,.073,.004],side,2,.56)
  # Sweep the back of the beard around the angle of the jaw.
  lock([Vector3(s*w*.929,.353,.102),Vector3(s*lerpf(jaw,w,.545),.223,.118),
   Vector3(x*.929,.103,.119),Vector3(x*.742,.012,.178),
   Vector3(x*.411,-length*.58,.284)],[.016,.046,.067,.067,.006],side,4,.52)
  lock([Vector3(s*w*.79,.317,.196),Vector3(s*lerpf(jaw,w,.33)*.908,.207,.234),
   Vector3(x*.928,.092,.247),Vector3(x*.8,.014,.273),
   Vector3(x*(.395 if wedge else .652),-length*.69,.315)],
   [.009,.055,.073,.054,.003],Vector3(s*.82,0,.58),3,.58)
  for i in 5:
   var u=(i+.5)/5.
   var root=lerpf(jaw,w,.25*u)
   var a=Vector3(s*root*u*.839,.112+.162*u*u,.351-.083*u*u)
   var b=Vector3(x*u*.88,.072+.085*u*u,.393-.106*u*u)
   var c=Vector3(x*u*.864,.012+.025*u*u+.009*sin(4.*i),.411-.114*u*u)
   var tip=Vector3(x*u*(.266 if wedge else .787),-length*(1.12-.529*u*u+.048*cos(i*3.84)),.395-.091*u*u)
   var width=.202*jaw
   lock([a,b,c,tip],[.009,width*.88,width,.003],Vector3(s*u,0,1.-u*.64),i,.56)
  var lip=lerpf(jaw,w,.42)*s
  lock([Vector3(s*.006,.234,.391),Vector3(lip*.19,.228,.416),
   Vector3(lip*.349,.211,.395),Vector3(lip*.451,.176,.374),Vector3(lip*.548,.104,.364)],
   [.013,.028,.031,.023,.003],Vector3.BACK,1,.682)
  if p.beard==3:g.braid(Vector3(x*.513,-.074,.37),Vector3(s*.051,-length*1.376,.064),.058)
