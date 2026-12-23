extends "res://anatomy/humanoid_face.gd"
# Annular cross sections in units of head height. The jaw widens toward the
# ear while the front of the chin stays short. Keep the eye socket shallow
# so the lids lie on the orbital rim when viewed from the side.
func skull():
 orbit=.442 if female else .455
 var chin=.374 if female else .384
 var brow=.394 if female else .405
 var apex=(.466 if female else .483)+[0.,-.012,.001,.012][nose]
 var radix=.38 if female else .388
 var hump=.016 if nose==3 else 0.
 var r=lerpf(apex,radix,.38)+hump
 var q=lerpf(apex,radix,.694)+hump*.87
 var n=apex-.017
 # Height, lateral radius, rise at the hinge, front depths, temple, occiput.
 var rows=[
  [.0,jaw*(.231 if female else .29),.016,chin-.026,.347,.343,.337,.325,.31,.294,.258,.212],
  [.032,jaw*(.477 if female else .524),.029,chin,chin-.002,chin-.007,chin-.015,.342,.316,.291,.217,.138],
  [.074,jaw*.784,.049,chin-.002,chin-.004,chin-.01,.352,.328,.298,.25,.147,.037],
  [.112,jaw*.973,.065,.379,.377,.37,.354,.322,.277,.211,.091,-.064],
  [.152,lerpf(jaw,w,.19),.066,.392,.391,.386,.362,.332,.285,.212,.049,-.229],
  [.189,lerpf(jaw,w,.353),.058,.396,.394,.387,.368,.34,.292,.217,.028,-.332],
  [.227,lerpf(jaw,w,.522),.049,.392,.394,.381,.369,.348,.301,.224,.018,-.405],
  [.254,lerpf(jaw,w,.633),.041,.394,.394,.383,.371,.353,.306,.23,.013,-.452],
  [.274,lerpf(jaw,w,.706),.034,.42,.409,.394,.374,.357,.309,.237,.008,-.464],
  [.295,lerpf(jaw,w,.773),.029,apex-.009,n-.008,.405,.376,.358,.312,.241,.001,-.476],
  [.313,lerpf(jaw,w,.829),.024,apex,n,.402,.376,.358,.315,.246,-.004,-.485],
  [.353,w*.969,.015,r,r-.021,.384,.374,.357,.316,.246,-.012,-.501],
  [.396,w,.006,q,q-.016,.371,.36,.343,.307,.236,-.02,-.518],
  [orbit-.018,w,.002,radix+.008,.371,.356,.342,.327,.293,.224,-.027,-.528],
  [orbit,w*.993,0.,radix,radix-.014,.353,.336,.32,.282,.214,-.036,-.534],
  [orbit+.036,w*.975,0.,radix+.002,radix-.009,.357,.341,.324,.282,.213,-.04,-.535],
  [.524,w*.965,0.,brow,brow-.004,brow-.013,brow-.031,brow-.058,.296,.218,-.044,-.536],
  [.578,w*.969,0.,brow+.002,brow,brow-.008,brow-.025,brow-.056,.299,.221,-.049,-.534],
  [.652,w*.999,0.,.397,.394,.387,.37,.338,.295,.221,-.057,-.526],
  [.735,w*.985,0.,.375,.373,.364,.347,.314,.273,.195,-.067,-.506],
  [.815,w*.906,0.,.319,.317,.307,.29,.26,.215,.149,-.077,-.464],
  [.891,w*.767,0.,.239,.238,.228,.215,.189,.151,.112,-.079,-.4],
  [.954,w*.532,0.,.129,.128,.123,.114,.098,.077,.047,-.075,-.29],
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
   if i>=7 and i<=13 and j in [1,2]:x*=wing*(.914 if female else 1.)
   var h=row[0]+row[2]*smoothstep(2.,8.,j)
   var z=row[3+mini(j,6)]
   if j>=7:z=lerpf(row[10],row[11],[0.,0.,0.,0.,0.,0.,0.,-.233,0.,.34,.679,.913,1.][j])
   # Sweep the lateral eye socket up to the temple. The malar plane
   # falls into the cheek gradually, with a shallower hollow on women.
   var lift=smoothstep(.33,.426,h)*(1.-smoothstep(.495,.62,h))
   h+=.022*lift*smoothstep(.302,.856,t)
   if j in [4,5,6,7]:
    var arch=sin((j-3)*PI*.25)
    var high=exp(-pow((h-.374)/.073,2.))
    var hollow=exp(-pow((h-.258)/.105,2.))
    x*=1.+.024*arch*high
    z+=arch*(.01*high+cheek*hollow-(.001 if female else .011)*hollow)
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
 var end=Vector3(s*[.154,.218,.153,.104][p.ear],[.546,.614,.674,.576][p.ear],-[.191,.264,.204,.342][p.ear])
 var base=Vector3(s*(w-.016),.428,.046)
 var along=Vector3(end.x+.016*s,0.,end.z-base.z)
 var normal=Vector3(-s*along.z,0.,absf(along.x)).normalized()
 var rise=end.y-base.y
 var outline=[
  [-.094,-.046,-.016],[-.046,-.083,.022],[.055,-.104,.031],[.139,-.103,.036],
  [.251,-.082,.04],[.422,-.061+.245*rise,.042],[.716,-.035+.634*rise,.024],
  [1.,rise,0.],[.689,.728*rise+.042,.018],[.429,.484*rise+.067,.032],
  [.245,.242*rise+.074,.046],[.088,.092,.04],[-.04,.074,.01],[-.114,.024,-.027]]
 var center=base+along*.179-Vector3.UP*.002+normal*.037
 var pink=skin*Color(.976,.53,.463)
 var shadow=skin*Color(.207,.068,.056)
 var first=g.vertices.size()
 var prev=[]
 # Thicken the rim at the root and narrow it as it meets the point.
 for level in 5:
  var line=[]
  for v in outline:
   var edge=base+along*v[0]+Vector3.UP*v[1]+normal*v[2]
   var taper=1.-smoothstep(.446,1.,v[0])
   var d=[-.048,-.008,.013,.014,-.006][level]
   var inset=[.104,0.,.065,.194,.296][level]
   line.append(edge.lerp(center,inset)+normal*d*(.319+.681*taper))
  if not prev:g.cap(line,center-normal*.104,skin.lerp(shade,.23),-normal)
  else:
   var tint=[skin,skin.lerp(pink,.437),skin,skin.lerp(pink,.688),pink][level]
   g.link(prev,line,center-normal*.112,tint)
  prev=line
 g.cap(prev,center-normal*.024,pink.lerp(shadow,.291),normal)
 g.soften(first,.673)
 # A dark concha confined to the base, and the S-shaped inner fold.
 var cup=[]
 for v in [[-.03,-.05],[.046,-.049],[.112,-.017],[.09,.009],[.143,.047],[.035,.037],[-.037,.003]]:
  cup.append(center+along*v[0]+Vector3.UP*v[1]+normal*.012)
 g.cap(cup,center+normal*.014,shadow,normal)
 var start=g.vertices.size()
 var fold=[]
 for v in [[.063,-.063,.041],[.161,-.055,.052],[.248,-.036,.059],[.279,-.012,.06],
  [.252,.014,.06],[.202,.034,.058],[.199,.051,.056],[.268,.065,.054],[.462,.048+.24*rise,.046],[.712,.671*rise+.012,.021]]:
  fold.append(base+along*v[0]+Vector3.UP*v[1]+normal*v[2])
 g.sweep(fold,[.004,.012,.015,.017,.019,.018,.015,.013,.008,.002],skin.lerp(pink,.485),.644,5,normal)
 g.soften(start,.739)

func nostril(s):
 var upper=[]
 var lower=[]
 for i in 5:
  var x=s*w*wing*[.086,.103,.136,.164,.183][i]
  var y=[.275,.278,.279,.277,.273][i]
  upper.append(surface(x,y,.002))
  lower.append(surface(x,y-[.001,.007,.01,.007,.001][i],.002))
 g.ribbon(lower,upper,shade.lerp(p.ink,.591))

func lips(s):
 var span=w*(.333 if female else .354)
 var height=.177 if female else .172
 var scale=.874 if female else .738
 var rose=skin*Color(.912,.386,.446)
 var lip=skin.lerp(rose,.802 if female else .531)
 var seam=p.ink.lerp(lip,.205)
 var tones=[lip.darkened(.116),lip.darkened(.298),seam,lip,lip.lerp(skin,.286),lip]
 var prev=[]
 for i in 7:
  var line=[]
  for k in 6:
   var y=[[.024,.03,.029,.019,.009,.006],[.012,.015,.013,.008,.005,.006],
    [.001,.004,.005,.003,.003,.006],[-.008,-.006,-.004,-.003,-.002,.006],
    [-.016,-.016,-.014,-.011,-.005,.006],[-.027,-.027,-.024,-.016,-.007,.006],
    [-.04,-.039,-.034,-.023,-.01,.006]][i][k]
   var x=[0.,.237,.414,.61,.831,1.][k]
   var depth=[.0,.021,.019,.016,.019,.015,.0][i]*(1.-x*x)
   line.append(surface(s*x*span,height+scale*y,.0015+depth))
  if prev:
   g.ribbon(prev.slice(0,5),line.slice(0,5),tones[i-1])
   g.face(prev[4],prev[5],line[4],tones[i-1],Vector3.BACK)
  prev=line

# Both lids, the cornea and the iris share a parametric almond aperture.
# t is the distance from the pupil in half eye widths. Clip the coloured
# iris against the opening so the upper lid always overlaps its top.
func eye(s):
 var shape=p.v[12]
 var a=w*(.417 if female else .409)
 var b=w*(.265 if female else .249)
 var h=(.029 if female else .023)*[1.,.959,.832,1.144][shape]
 var tilt=.012+[.0,.009,-.005,-.009][shape]
 var depth=.361-(.003 if shape==2 else .0)
 var dark=Color("28131f").srgb_to_linear()
 var white=Color("eaddd0").srgb_to_linear()
 var upper=[]
 var lower=[]
 var mid=[]
 var lash=[]
 var rim=[]
 var crease=[]
 var cheek_line=[]
 var contour=[]
 var first=g.vertices.size()
 for i in 13:
  var t=(i-6.)/6.
  var x=s*(a+b*t)
  var bell=1.-t*t
  var y=orbit+t*tilt
  var z=depth-.032*t-.016*t*t
  var u=h*bell*(1.-t*.144)
  var d=h*bell*(.741+t*.159)
  mid.append(Vector3(x,y,z+.004*bell))
  upper.append(Vector3(x,y+u,z))
  lower.append(Vector3(x,y-d,z))
  var weight=(.006+.008*bell+.005*t)*(1.134 if female else .88)
  lash.append(Vector3(x,y+u+weight,z+.002))
  rim.append(Vector3(x,y-d-.004*(1.+t*.684),z+.001))
  crease.append(surface(x,y+u+weight+.018,.008))
  cheek_line.append(surface(x,y-d-.022,.002))
  contour.append(surface(x,y+u+weight+.023,.008))
 g.zone=Vector2(1.,orbit)
 g.ribbon(lower,mid,white)
 g.ribbon(mid,upper,white.darkened(.218))
 var rad=(.041 if female else .035)*[1.,.963,.919,1.023][shape]
 var ink=p.ink.darkened(.555)
 for j in 3:
  var radius=rad*[1.,.878,.48][j]
  var top=[]
  var bot=[]
  var edge=g.vertices.size()
  for k in 13:
   var u=(k-6.)/6.
   var t=u*radius/b
   var x=s*(a+b*t)
   var y=orbit+t*tilt
   var z=depth-.032*t-.016*t*t+.006+.002*j
   var dy=radius*sqrt(maxf(.0,1.002-u*u))
   var arc=h*(1.-t*t)
   top.append(Vector3(x,y+minf(dy+.006,arc*(1.-t*.144)+.002),z))
   bot.append(Vector3(x,y+maxf(-dy+.006,-arc*(.741+t*.159)+.001),z))
  g.ribbon(bot,top,ink)
  if j==1:
   for i in range(edge,g.vertices.size()):
    var v=g.vertices[i]
    var t=(s*v.x-a)/b
    var u=clampf((orbit+t*tilt-v.y)/h*.63+.622,0.,1.)
    g.colours[i]=p.eye.darkened(.917).lerp(p.eye.darkened(.383),u)
 var spark=Vector3(s*a-.011,orbit+.009,depth+.016+.004*s)
 var r=.007 if female else .005
 g.shield([spark+Vector3.UP*r,spark+Vector3.RIGHT*r,spark-Vector3.UP*r,spark-Vector3.RIGHT*r],spark+Vector3.BACK*.001,Color.WHITE)
 var line=g.vertices.size()
 g.ribbon(upper,lash,dark)
 g.ribbon(rim,lower,skin.lerp(dark,.517))
 g.zone=Vector2.ZERO
 var lids=g.vertices.size()
 g.ribbon(lash,crease,skin.lerp(shade,.486))
 g.ribbon(crease,contour,skin.lerp(dark,.41))
 g.ribbon(cheek_line,rim,skin.lerp(shade,.16))
 g.soften(lids,.718)
 var end=surface(s*(a+b+w*(.114 if female else .074)),orbit+tilt+.024,.022)
 g.face(upper[-1],lash[-1],end,dark,Vector3.BACK)
 if female:
  var flick=surface(s*(a+b+w*.081),orbit+tilt+.031,.027)
  g.face(lash[-3],upper[-2],flick,dark,Vector3.BACK)
 g.face(upper[-1],end,rim[-1],dark,Vector3.BACK)
 for i in range(first,g.vertices.size()):
  var v=g.vertices[i]
  var lead=i>=line and v in lash
  if i>=lids and not lead and v not in rim and v not in upper:continue
  var t=(s*v.x-a)/b
  var at=orbit+t*tilt-.006*(1.-t*t)
  g.uv[i]=Vector2(1.,at+(.006 if lead else .0))
 var brow=[]
 var arch=[]
 var hair=p.hair.darkened(.785).lerp(dark,.747)
 for i in 9:
  var x=w*s*[.144,.193,.279,.404,.522,.621,.71,.792,.843][i]
  var y=orbit+[.069,.071,.077,.089,.102,.106,.1,.086,.073][i]
  y+=(.009 if female else -.009)+tilt*.294
  var thick=[.01,.026,.033,.034,.031,.026,.018,.009,.001][i]*(.711 if female else 1.012)
  var d=.009 if female else .016
  arch.append(surface(x,y+thick*.521,d))
  brow.append(surface(x,y-thick*.479,d+.004))
 g.ribbon(brow,arch,hair)
