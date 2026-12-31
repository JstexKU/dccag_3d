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
 var hump=[.002,-.006,-.003,.024][nose]
 var r=lerpf(apex,radix,.298)+hump
 var q=lerpf(apex,radix,.672)+hump*.87
 var n=apex-(.014 if female else .016)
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
  loop=refine_ring(loop)
  contours.append(loop.slice(24,39))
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

func ear(s):
 preload("res://anatomy/elf_ear.gd").build(g,p,s,w)

func nostril(s):
 var upper=[]
 var lower=[]
 for i in 5:
  var x=s*w*wing*[.064,.091,.132,.16,.185][i]
  var y=[.272,.279,.283,.281,.274][i]
  upper.append(surface(x,y,.005))
  lower.append(surface(x,y-[.001,.007,.01,.007,.001][i],.005))
 g.ribbon(lower,upper,shade.lerp(p.ink,.597))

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
