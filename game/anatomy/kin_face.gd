extends "res://anatomy/humanoid_face.gd"
# Keep the orbital surface continuous with each skull. The same frontal
# meridians locate the eyelids, nose, markings and mouth on the new planes.
func build():
 match p.race:
  "dwarf":
   jaw=clampf(jaw*1.142,w*.734,w*.939)
   tip+=.023 if female else .032
   wing*=1.206
   cheek+=.018
  "demonkin":
   jaw=clampf(jaw*1.342,w*.585,w*.778)
   tip-=.012
   wing*=.911
  "olongr":
   jaw=clampf(jaw*1.104,w*.66,w*.927)
   tip+=.033
   cheek+=.009
 super.build()

func landmark(v,j):
 var y=v.y
 var t=absf(v.x)/w
 var front=smoothstep(.046,.314,v.z)
 var ridge=exp(-pow((y-.566)/.062,2.))*front
 var high=exp(-pow((y-.381)/.087,2.))*front
 match p.race:
  "dwarf":
   # Low forehead, broad ascending ramus and a forward mandibular angle.
   v.x*=1.+.066*exp(-pow((y-.194)/.144,2.))
   v.z+=front*(.041*(1.-smoothstep(.068,.237,y))+.012*high)
   v.z+=ridge*(.027 if female else .049)-.047*smoothstep(.636,.949,y)*front
   if j in [1,2]:v.z+=.014*exp(-pow((y-.299)/.048,2.))
   if j<3:v.z+=.014*exp(-pow((y-.266)/.022,2.))
  "demonkin":
   v.x*=1.+.071*high*t-.049*exp(-pow((y-.187)/.132,2.))
   v.z+=(.024*high-.022*exp(-pow((y-.263)/.065,2.)))*smoothstep(.306,.612,t)
   v.z+=.018*ridge
   if j<2:v.z+=.012*exp(-pow((y-.385)/.063,2.))
  "olongr":
   v.x*=1.+.046*smoothstep(.18,.36,y)*(1.-smoothstep(.55,.713,y))
   if j<=2:v.z+=.028*exp(-pow((y-.396)/.11,2.))
   v.z+=.038*ridge+front*.034*(1.-smoothstep(.066,.162,y))
 return v

func ear(s):
 if p.race=="olongr":return
 if p.race=="dwarf":
  super.ear(s)
  return
 # A hooked point with a rolled rim. The root sits below the horn socket.
 var root=Vector3(s*(w-.027),.422,.057)
 var axis=Vector3(s*.243,0.,-.304)
 var n=Vector3(s*.758,0.,.652)
 var center=root+axis*.184+n*.021
 var edge=[[-.04,-.045],[.053,-.094],[.203,-.087],[.32,-.035],[.632,.036],
  [1.,.203],[.756,.132],[.433,.126],[.233,.12],[.037,.091],[-.045,.04]]
 var first=g.vertices.size()
 var old=[]
 for layer in [[.92,-.038],[1.,0.],[.925,.029],[.781,.035],[.665,.008]]:
  var loop=[]
  for t in edge:
   var rim=root+axis*t[0]+Vector3.UP*t[1]
   loop.append(center.lerp(rim,layer[0])+n*layer[1]*(1.-.84*t[0]))
  loop=refine_ring(loop)
  if not old:g.cap(loop,center-n*.06,shade,-n)
  else:g.link(old,loop,center-n*.082,skin.lerp(shade,.17))
  old=loop
 g.cap(old,center-n*.009,shade.darkened(.213),n)
 g.soften(first,.769)
 g.sweep([center-Vector3.UP*.064,center+axis*.111-Vector3.UP*.019,
  center+Vector3.UP*.027,center+axis*.383+Vector3.UP*.089],
  [.006,.017,.013,.002],skin,.687,5,n)

func brow(s,tilt,dark):
 if p.race!="olongr":
  super.brow(s,tilt,dark)
  return
 # The brow slab overhangs the light in the socket.
 slab(s,[[.064,.534],[.28,.512],[.68,.554],[.856,.626],[.653,.716],[.284,.684]],
  [.45,.588],.049,p.light.lerp(skin,.69))

# Each mineral tile is bedded in the skull with a bevel and a raised plane.
func slab(s,outline,ridge,depth,tone):
 var top=surface(s*w*ridge[0],ridge[1],depth)
 var lower=[]
 var upper=[]
 for a in outline:
  var q=surface(s*w*a[0],a[1],.004)
  lower.append(q-Vector3.BACK*.018)
  upper.append(q.lerp(top,.088)+Vector3.BACK*.009)
 g.link(lower,upper,top-Vector3.BACK*.177,shade)
 var bevel=[]
 for point in upper:bevel.append(point.lerp(top,.158)+Vector3.BACK*.005)
 g.link(upper,bevel,top-Vector3.BACK*.121,tone.lerp(p.light,.288))
 g.shield(bevel,top,tone)

func details(s):
 if p.race=="dwarf":
  if p.age>0:
   for i in p.age:
    g.ribbon([surface(0.,.65+.043*i),surface(w*s*.43,.629+.044*i)],
     [surface(0.,.655+.043*i),surface(w*s*.43,.634+.044*i)],shade)
  return
 if p.race=="demonkin":
  if p.v[5]==0:return
  for i in 3:
   var x=s*w*(.526+.091*i)
   var y=.338+.023*i
   var h=[.0,.016,.067,.098][p.v[5]]*(1.-.133*i)
   var r=.014 if p.v[5]!=3 else .009
   g.shield([surface(x,y),surface(x+s*r,y-h*.51),surface(x+s*.024,y-h),surface(x-s*r,y-h*.59)],
    surface(x,y-h*.43,.009),p.eye.lerp(shade,.417))
  return
 # Mineral ears form recessed acoustic slits between the temple plates.
 var ear=Vector3((w+.115)*s,.458,-.026)
 var axis=Vector3(s*.376,0.,-.927)
 var normal=Vector3(s*.927,0.,.376)
 var rim=[]
 var cavity=[]
 var foot=[]
 for uv in [Vector2(-.076,.054),Vector2(.035,.112),Vector2(.14,.155),Vector2(.103,-.021),Vector2(.018,-.095),Vector2(-.053,-.061)]:
  var offset=axis*uv.x+Vector3.UP*uv.y
  foot.append(ear+offset-normal*.155)
  rim.append(ear+offset+normal*.044)
  cavity.append(ear+offset*.53+normal*.011)
 g.link(foot,rim,ear-normal*.247,skin.lerp(shade,.166))
 g.link(rim,cavity,ear-normal*.12,skin.lerp(p.light,.18))
 g.cap(cavity,ear,shade.darkened(.41),normal)
 var vein=p.hair.lerp(p.eye,.531)
 slab(s,[[.298,.403],[.57,.412],[.819,.471],[.879,.342],[.692,.263],[.42,.307]],
  [.61,.357],.046,skin.lerp(p.light,.146))
 slab(s,[[.381,.289],[.669,.249],[.854,.314],[.794,.224],[.529,.154],[.449,.179]],
  [.61,.218],.042,skin.lerp(shade,.292))
 slab(s,[[.044,.674],[.41,.716],[.609,.744],[.492,.821],[.052,.911]],
  [.241,.786],.058,skin.lerp(p.light,.21))
 for i in 3:
  var a=Vector3(w*s*(.809+i*.023),.619-.119*i,.184)
  var b=Vector3(s*(w+.061-.016*i),.638-.118*i,-.041)
  var c=Vector3(w*s*(1.212-.132*i),.823-.17*i,-.48+.031*i)
  g.sweep([a,b,c],[.094,.119,.006],skin.lerp(shade,i*.166),.786,5,Vector3.RIGHT)
 var vein_path=[surface(s*.018,.804,.062),surface(s*.061,.732,.053),surface(s*.027,.68,.036),surface(s*.063,.616,.061)]
 g.sweep(vein_path,[.002,.01,.006,.001],vein,.411,4)
 if p.v[5]==3:
  var jasper=Color("bf5336").srgb_to_linear()
  var path=[surface(s*.149,.393,.056),surface(s*.221,.334,.059),surface(s*.197,.302,.048),surface(s*.241,.254,.051)]
  g.sweep(path,[.005,.023,.013,.002],jasper,.61,6)
 elif p.v[5]>0:g.marks(s)
