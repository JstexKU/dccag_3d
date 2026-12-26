extends "res://anatomy/humanoid_face.gd"
# Annular cross sections in units of head height. The jaw widens toward the
# ear while the front of the chin stays short. Keep the eye socket shallow
# so the lids lie on the orbital rim when viewed from the side.
func skull():
 orbit=.458 if female else .466
 var chin=.377 if female else .391
 var brow=.394 if female else .409
 var apex=(.457 if female else .471)+[0.,-.012,.001,.012][nose]
 var radix=.378 if female else .388
 var hump=.014 if nose==3 else 0.
 var r=lerpf(apex,radix,.298)+hump
 var q=lerpf(apex,radix,.672)+hump*.87
 var n=apex-(.011 if female else .014)
 var angle=jaw*(.947 if female else 1.02)
 # Height, lateral radius, rise at the hinge, front depths, temple, occiput.
 # The first rings turn under the chin. Posterior arcs blend into the nape
 # before widening at the occiput. Keep both lip corners on the same ring.
 var rows=[
  [.0,angle*(.218 if female else .31),.015,chin-.042,.334,.332,.329,.32,.306,.287,.251,.212],
  [.025,angle*(.436 if female else .511),.024,chin-.007,chin-.009,chin-.011,chin-.02,.34,.313,.283,.221,.124],
  [.055,angle*.706,.045,chin,chin-.002,chin-.009,.355,.331,.291,.242,.159,.012],
  [.094,angle*.921,.067,chin-.005,chin-.006,chin-.012,.352,.317,.269,.192,.076,-.131],
  [.137,lerpf(angle,w,.11),.087,.383,.381,.377,.359,.326,.276,.203,.023,-.247],
  [.178,lerpf(angle,w,.263),.08,.398,.396,.388,.369,.335,.283,.216,.013,-.316],
  [.217,lerpf(angle,w,.411),.072,.405,.403,.387,.371,.342,.288,.218,.006,-.381],
  [.247,lerpf(angle,w,.535),.062,.397,.401,.392,.37,.346,.296,.221,-.002,-.427],
  [.269,lerpf(angle,w,.626),.055,.427,.423,.412,.372,.348,.299,.228,-.008,-.452],
  [.288,lerpf(angle,w,.711),.046,apex-.005,n-.003,.422,.374,.35,.304,.235,-.013,-.468],
  [.307,lerpf(angle,w,.778),.036,apex,n,.413,.375,.353,.309,.242,-.02,-.481],
  [.343,w*.951,.023,r,r-.018,.387,.372,.355,.317,.249,-.025,-.501],
  [.393,w*.996,.009,q,q-.014,.373,.361,.346,.312,.238,-.028,-.522],
  [orbit-.024,w,0.,radix+.009,.374,.357,.342,.327,.296,.227,-.035,-.535],
  [orbit,w*.992,0.,radix,radix-.014,.351,.333,.319,.281,.213,-.04,-.54],
  [orbit+.032,w*.973,0.,radix+.003,radix-.009,.357,.34,.323,.282,.213,-.047,-.542],
  [.534,w*.961,0.,brow,brow-.003,brow-.012,brow-.029,brow-.054,.298,.219,-.051,-.542],
  [.584,w*.966,0.,brow+.008,brow+.006,brow-.004,brow-.02,brow-.05,.304,.225,-.056,-.537],
  [.656,w*.99,0.,.403,.402,.395,.377,.345,.299,.223,-.063,-.526],
  [.731,w*.987,0.,.382,.38,.371,.351,.316,.27,.189,-.071,-.506],
  [.809,w*.929,0.,.331,.328,.318,.297,.264,.217,.151,-.079,-.47],
  [.884,w*.799,0.,.254,.252,.24,.221,.195,.155,.103,-.081,-.41],
  [.951,w*.553,0.,.139,.137,.129,.117,.099,.071,.036,-.077,-.294],
  [.994,w*.206,0.,.006,.005,.004,0.,-.007,-.021,-.035,-.069,-.145]]
 var start=g.vertices.size()
 var prev=[]
 for i in rows.size():
  var row=rows[i]
  var loop=[]
  for k in range(-12,12):
   var j=absi(k)
   var t=[0.,.092,.208,.377,.553,.721,.863,.963,1.,.945,.764,.428,0.][j]
   var x=t*row[1]
   if i>=7 and i<=12 and j in [1,2]:x*=wing*(.914 if female else 1.)
   var h=row[0]+row[2]*smoothstep(2.,8.,j)
   var z=row[3+mini(j,6)]
   if j>=7:z=lerpf(row[10],row[11],[0.,0.,0.,0.,0.,0.,0.,-.233,0.,.34,.679,.913,1.][j])
   # Sweep the lateral eye socket up to the temple. The malar plane
   # falls into the cheek gradually, with a shallower hollow on women.
   var lift=smoothstep(.33,.426,h)*(1.-smoothstep(.495,.62,h))
   h+=.022*lift*smoothstep(.302,.856,t)
   if j in [4,5,6,7,8] and i>=4 and i<=13:
    # Let each cheek follow its actual height, independent of the close
    # vertical spacing of the rings at the tip of the nose.
    var sweep=smoothstep(.14,.465,h)
    var weight=smoothstep(.121,.24,h)*(1.-smoothstep(.36,.466,h))
    x=lerpf(x,t*lerpf(angle,w,sweep),weight*.932)
    if j<=6:
     var malar=lerpf([.321,.27,.198][j-4],[.352,.311,.242][j-4],smoothstep(.141,.386,h))
     z=lerpf(z,malar,weight*.87)
   if j in [4,5,6,7]:
    var arch=sin((j-3)*PI*.25)
    var high=exp(-pow((h-.374)/.073,2.))
    var hollow=exp(-pow((h-.258)/.105,2.))
    x*=1.+.025*arch*high
    z+=arch*(.007*high+cheek*hollow-(.003 if female else .009)*hollow)
   if j>=8:
    # Preserve the width of the hinge, narrowing just behind it toward the neck.
    # Widen the back gradually, avoiding a ledge at the base of the ear.
    var nape=smoothstep(8.,11.,j)
    if i>=4 and i<=13:
     x=lerpf(x,t*lerpf(angle,w,smoothstep(.167,.44,h)),nape*.923)
    x*=1.-.197*nape*(1.-smoothstep(.131,.449,h))
    h-=.039*nape*sin(PI*smoothstep(.04,.44,h))
   elif j<4:
    # Shallow philtrum and two alar planes beside the bridge.
    if j==0:z-=.003*exp(-pow((h-.235)/.026,2.))
    if j==2:z+=.008*exp(-pow((h-.288)/.023,2.))
   loop.append(Vector3(signi(k)*x,h,z))
  contours.append(loop.slice(12,20))
  var mid=Vector3(0,row[0],(row[3]+row[11])*.5)
  if i==0:g.cap(loop,mid+Vector3.UP*.007,shade,Vector3.DOWN)
  else:g.link(prev,loop,mid,skin)
  prev=loop
 g.cap(prev,Vector3(0,1.,-.071),skin,Vector3.UP)
 g.soften(start,.914)
 # Paint broad regions continuously across triangles in linear colour.
 var rose=skin*Color(1.,.593,.548)
 for i in range(start,g.vertices.size()):
  var v=g.vertices[i]
  var t=absf(v.x)/w
  var cheek_heat=exp(-pow((v.y-.361)/.081,2.)-pow((t-.607)/.317,2.))
  var nose_heat=exp(-pow((v.y-.299)/.047,2.)-pow(t/.23,2.))
  var socket=exp(-pow((v.y-orbit-.03)/.064,2.)-pow((t-.449)/.364,2.))
  var front=smoothstep(.107,.314,v.z)
  var c=skin.lerp(rose,(cheek_heat*(.628 if female else .408)+nose_heat*.66)*front)
  c=c.lerp(shade,.534*socket*front+.255*(1.-smoothstep(.0,.08,v.y)))
  g.colours[i]=c

# The helix curls out from the temple and tapers back to a single tip.
# Local X travels along the ear, local Y is vertical, Z faces outward.
func ear(s):
 var reach=[.143,.197,.144,.101][p.ear]
 var height=[.558,.624,.679,.592][p.ear]
 var depth=[.204,.269,.226,.337][p.ear]
 var base=Vector3(s*(w-.027),.435,.065)
 var along=Vector3(s*(reach+.027),0.,-depth-base.z)
 var normal=Vector3(-s*along.z,0.,absf(along.x)).normalized()
 var rise=height-base.y
 # Broad rounded lobe, narrow waist below the antihelix, swept point.
 # The upper helix turns into the temple rather than ending on the skin.
 var outline=[
  [.023,-.024,.027],[-.017,-.068,.011],[.026,-.092,.024],[.102,-.099,.033],
  [.192,-.093,.04],[.263,-.069,.044],[.33,-.017,.043],[.486,.32*rise-.024,.038],
  [.704,.654*rise-.032,.019],[1.,rise,0.],[.695,.812*rise+.026,.016],
  [.453,.525*rise+.066,.034],[.233,.273*rise+.087,.044],[.092,.098,.039],
  [-.016,.082,.022],[-.045,.04,.013]]
 var center=base+along*.196+Vector3.UP*.004+normal*.032
 var pink=skin*Color(.973,.566,.486)
 var shadow=skin*Color(.242,.094,.084)
 var first=g.vertices.size()
 var prev=[]
 for level in 5:
  var line=[]
  for v in outline:
   var edge=base+along*v[0]+Vector3.UP*v[1]+normal*v[2]
   var taper=1.-smoothstep(.334,1.,v[0])
   var d=[-.042,-.005,.014,.013,-.009][level]
   var inset=[.077,0.,.059,.168,.298][level]
   line.append(edge.lerp(center,inset)+normal*d*(.237+.763*taper))
  if not prev:g.cap(line,center-normal*.088,skin.lerp(shade,.264),-normal)
  else:
   var tint=[skin,skin.lerp(pink,.321),skin,skin.lerp(pink,.614),pink.darkened(.157)][level]
   g.link(prev,line,center-normal*.112,tint)
  prev=line
 # Recess the concha into the shell. Grade its colour to the outer fold.
 var floor_start=g.vertices.size()
 var floor_center=center-along*.046-Vector3.UP*.007-normal*.022
 g.cap(prev,floor_center,pink,normal)
 for i in range(floor_start,g.vertices.size()):
  var v=g.vertices[i]
  g.colours[i]=pink.lerp(shadow,.923*(1.-smoothstep(.015,.117,v.distance_to(floor_center))))
 g.soften(first,.753)
 var start=g.vertices.size()
 var fold=[]
 for v in [[.039,-.059,.027],[.115,-.064,.042],[.202,-.054,.05],[.253,-.033,.052],
  [.249,-.006,.052],[.211,.022,.053],[.212,.042,.054],[.277,.059,.055],
  [.424,.044+.193*rise,.047],[.682,.641*rise+.012,.023]]:
  fold.append(base+along*v[0]+Vector3.UP*v[1]+normal*v[2])
 g.sweep(fold,[.004,.011,.014,.015,.013,.012,.014,.013,.009,.002],skin.lerp(pink,.354),.65,5,normal)
 g.soften(start,.806)
 # A small tragus obscures the front edge of the opening in profile.
 var lip=base-along*.014+normal*.024
 g.cap([lip-Vector3.UP*.036,lip+along*.099-Vector3.UP*.024,
  lip+along*.105+Vector3.UP*.001,lip+Vector3.UP*.029,lip-along*.067],
  lip+along*.045+normal*.008,skin.lerp(pink,.282),normal)

func nostril(s):
 var upper=[]
 var lower=[]
 for i in 5:
  var x=s*w*wing*[.064,.091,.132,.16,.185][i]
  var y=[.272,.279,.283,.281,.274][i]
  upper.append(surface(x,y,.005))
  lower.append(surface(x,y-[.001,.007,.01,.007,.001][i],.005))
 g.ribbon(lower,upper,shade.lerp(p.ink,.597))

func lips(s):
 var span=w*(.325 if female else .36)
 var height=.17 if female else .171
 var scale=1.082 if female else .824
 var rose=skin*Color(.892,.314,.423)
 var lip=skin.lerp(rose,.924 if female else .549)
 var seam=p.ink.lerp(lip,.183)
 var tones=[lip.darkened(.116),lip.darkened(.298),seam,lip,lip.lerp(skin,.296),lip.darkened(.17)]
 var prev=[]
 for i in 7:
  var line=[]
  for k in 6:
   var y=[[.024,.03,.029,.019,.009,.006],[.012,.015,.013,.008,.005,.006],
    [.001,.004,.005,.003,.003,.006],[-.008,-.006,-.004,-.003,-.002,.006],
    [-.016,-.016,-.014,-.011,-.005,.006],[-.027,-.027,-.024,-.016,-.007,.006],
    [-.041,-.04,-.035,-.024,-.011,.006]][i][k]
   var x=[0.,.237,.414,.61,.831,1.][k]
   var depth=[.0,.011,.014,.008,.016,.015,.0][i]*(1.-x*x)
   line.append(surface(s*x*span,height+scale*y,.0015+depth))
  if prev:
   g.ribbon(prev.slice(0,5),line.slice(0,5),tones[i-1])
   g.face(prev[4],prev[5],line[4],tones[i-1],Vector3.BACK)
  prev=line

# Wrap the almond aperture around the orbit. Sample the same curved shell for
# the white of the eye and the iris so a narrow face cannot bury the pupil.
func cornea(x,y,t):
 return surface(x,y,.005+.016*(1.-t*t)).z

func eye(s):
 var shape=p.v[12]
 var a=w*(.428 if female else .421)
 var b=w*(.245 if female else .232)
 var h=(.0265 if female else .023)*[1.,.959,.832,1.144][shape]
 var tilt=(.016 if female else .014)+[0.,.007,-.005,-.009][shape]
 var dark=Color("28131f").srgb_to_linear()
 var white=Color("f1e4dc").srgb_to_linear().lerp(skin,.124)
 var upper=[]
 var lower=[]
 var mid=[]
 var lash=[]
 var rim=[]
 var crease=[]
 var cheek_line=[]
 var contour=[]
 var first=g.vertices.size()
 for i in 11:
  var t=(i-5.)/5.
  var x=s*(a+b*t)
  var bell=1.-t*t
  var y=orbit+t*tilt
  var z=cornea(x,y,t)
  var u=h*bell*(1.-t*.23)
  var d=h*bell*(.693+t*.267)
  mid.append(Vector3(x,y,z+.003*bell))
  upper.append(Vector3(x,y+u,z))
  lower.append(Vector3(x,y-d,z))
  var weight=(.002+.01*bell+.009*smoothstep(-.5,1.,t))*(1.015 if female else .738)
  lash.append(Vector3(x,y+u+weight,z+.003+.007*smoothstep(.3,1.,t)))
  rim.append(Vector3(x,y-d-.003*(1.+t*.72),z+.001))
  # Fade the crease into the canthi instead of ending in a straight wall.
  crease.append(surface(x,y+u+weight+.004+.019*bell,.002+.006*bell))
  contour.append(surface(x,y+u+weight+.006+.026*bell,.001+.004*bell))
  cheek_line.append(surface(x,y-d-.009-.018*bell,.0004))
 g.ribbon(lower,mid,white)
 g.ribbon(mid,upper,white.darkened(.248))
 var rad=(.036 if female else .033)*[1.,.963,.919,1.023][shape]
 var ink=p.ink.darkened(.641)
 for j in 3:
  var radius=rad*[1.,.847,.453][j]
  var top=[]
  var bot=[]
  var edge=g.vertices.size()
  for k in 9:
   var u=(k-4.)/4.
   var t=u*radius/b
   var x=s*(a+b*t)
   var y=orbit+t*tilt
   var z=cornea(x,y,t)+.005+.0014*j
   var dy=radius*sqrt(maxf(.0,1.002-u*u))
   var arc=h*(1.-t*t)
   top.append(Vector3(x,y+minf(dy+.005,arc*(1.-t*.23)+.001),z))
   bot.append(Vector3(x,y+maxf(-dy+.005,-arc*(.693+t*.267)+.001),z))
  g.ribbon(bot,top,ink)
  if j==1:
   for i in range(edge,g.vertices.size()):
    var v=g.vertices[i]
    var t=(s*v.x-a)/b
    var u=clampf((orbit+t*tilt-v.y)/h*.68+.629,0.,1.)
    g.colours[i]=p.eye.darkened(.928).lerp(p.eye.darkened(.219),u)
 var spark=Vector3(s*a-.009,orbit+.009,0)
 var st=(s*spark.x-a)/b
 spark.z=cornea(spark.x,orbit+st*tilt,st)+.011
 var r=.005 if female else .004
 g.shield([spark+Vector3.UP*r,spark+Vector3.RIGHT*r,spark-Vector3.UP*r,spark-Vector3.RIGHT*r],spark+Vector3.BACK*.001,Color.WHITE)
 var line=g.vertices.size()
 g.ribbon(upper,lash,dark)
 g.ribbon(rim,lower,skin.lerp(dark,.442))
 var lids=g.vertices.size()
 g.ribbon(lash,crease,skin.lerp(shade,.395))
 g.ribbon(crease,contour,skin.lerp(dark,.349))
 g.ribbon(cheek_line,rim,skin.lerp(shade,.132))
 g.soften(lids,.844)
 var end=surface(s*(a+b+w*(.132 if female else .078)),orbit+tilt+(.027 if female else .021),.018)
 g.face(upper[-1],lash[-1],end,dark,Vector3.BACK)
 if female:
  var flick=surface(s*(a+b+w*.094),orbit+tilt+.03,.021)
  g.face(lash[-3],lash[-1],flick,dark,Vector3.BACK)
 g.face(upper[-1],end,rim[-1],dark,Vector3.BACK)
 for i in range(first,g.vertices.size()):
  var v=g.vertices[i]
  var lead=i>=line and v in lash
  if i>=lids and not lead and v not in rim and v not in upper:continue
  var t=(s*v.x-a)/b
  var at=orbit+t*tilt-.007*(1.-t*t)
  # UV.x = 2 marks the eyelid margin. It travels over the projecting
  # cornea at closure, while iris and catchlight stay behind the lash.
  var offset=.002 if i<line else (.007 if lead else (-.002 if v in upper else .0))
  g.uv[i]=Vector2(1. if i<line else 2.,at+offset)
 brow(s,tilt,dark)

func brow(s,tilt,dark):
 var lower=[]
 var upper=[]
 var tint=p.hair.darkened(.799).lerp(dark,.781 if female else .699)
 for i in 9:
  var x=w*s*[.142,.191,.266,.369,.53,.626,.703,.811,.844][i]
  var arch=[.064,.068,.074,.089,.102,.107,.104,.096,.088] if female else [.056,.055,.06,.073,.088,.092,.089,.081,.072]
  var y=orbit+arch[i]+tilt*.293+.003*s*sin(i*PI/8.)
  var thick=[.004,.019,.027,.029,.026,.021,.015,.008,.001][i]*(.76 if female else 1.125)
  upper.append(surface(x,y+thick*.541,.012))
  lower.append(surface(x,y-thick*.459,.014))
 g.ribbon(lower,upper,tint)
