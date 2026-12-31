extends RefCounted

# Head units. Preserve the ear roots and rear cap used by every haircut.
static func jaw_flare(y,female):
 return 1.+(1.-smoothstep(.10,.31,y))*(.086 if female else -.031)

static func face(v,female):
 var y=v.y
 var x=absf(v.x)
 var front=smoothstep(.03,.25,v.z)
 var jaw=1.-smoothstep(.10,.31,y)
 v.x*=jaw_flare(y,female)
 # A gradual break at the nasal root, an alar crease and a chin pad.
 var center=exp(-pow(x/.068,2.))
 v.z+=center*(.012*exp(-pow((y-.401)/.057,2.))-.009*exp(-pow((y-.477)/.033,2.)))*front
 v.z-=front*.01*exp(-pow((x-.088)/.029,2.)-pow((y-.295)/.032,2.))
 v.z+=front*exp(-pow(x/.146,2.))*(.012*exp(-pow((y-.065)/.043,2.))-.009*exp(-pow((y-.119)/.023,2.)))
 v.y+=.023*jaw*smoothstep(.073,.25,x)
 # Lift the outer chin into the mandibular border, leaving its centre low.
 var rim=(1.-smoothstep(.0,.109,y))*smoothstep(.167,.293,v.z)
 v.y+=rim*(.018 if female else .014)*smoothstep(.011,.119,x)
 return v

# d already contains the mass scale. Share a lumbar curve from the
# sacrum to the lower ribs and reserve extra fullness for the abdomen.
static func trunk_rows(p,rows,d,pecs):
 var fullness=p.mass-1.
 var anterior=[.906,.911,.91,.902,.898,.855,.852,.917] if not p.female else [.878,.869,.865,.853,.849,.796,.801,.897]
 var lumbar=[.985,.886,.874,.843,.832,.783,.807,.896]
 var soft=[.17,.43,.45,.5,.51,.55,.44,.23]
 for j in lumbar.size():
  var row=rows[j+3]
  row[2]=d*(anterior[j]+soft[j]*fullness)
  row[3]=d*lumbar[j]
 # Width at the lower ribs must follow the actual waist. A fixed
 # chest fraction used to make a second waist on broad frames.
 var flank=rows[9][1]
 var chest=rows[13][1]
 for i in range(10,13):
  rows[i][1]=lerpf(flank,chest,[.295,.577,.818][i-10])
 # Make the transition into the sternum gradual on both sides of
 # the lower rib margin. Keep the pelvis and clavicle pivots fixed.
 if p.female:
  rows[11][2]=d*1.038
  rows[12][2]-=pecs*.114
  rows[13][2]-=pecs*.089
  rows[14][2]-=pecs*.045
 else:
  rows[11][2]=d*1.024
  rows[12][2]-=.017*p.muscle
  rows[13][2]-=.024*p.muscle

static func torso(p,i,point,side,v):
 # Elves retain the longer, narrower trunk and smaller deltoid socket.
 # Share rib and lumbar landmarks, with shallower muscle relief.
 var power=p.muscle*(.53 if p.female else 1.)
 if p.elf:power*=.72
 var fullness=p.mass-1.
 if i<=3 and p.elf:
  # Narrow the lower edge of the pelvis into the upper thigh.
  point.x*=([.95,.961,.954,.988] if p.female else [.96,.976,.982,.997])[i]
 elif i<=3:
  var width=([.91,.939,.928,.984] if p.female else [.91,.961,.969,.994])[i]
  if p.race=="demonkin":
   # Carry the iliac crest into the outer thigh, keeping the tail seat free.
   width+=smoothstep(.42,.93,side)*[.0,.034,.022,.006][i]
   if i==0:point.y-=.162*(1.-smoothstep(.0,.73,side))
  point.x*=width
 if i>=13 and i<=19:
  # Two axillary folds taper out of the pectoral and latissimus
  # surfaces towards the medial deltoid. Leave the hollow between them.
  var edge=smoothstep(.703,.978,side)
  var fold=[.0,.22,.59,.91,1.,.86,.39][i-13]
  if p.elf:fold*=.46
  point.x+=signf(point.x)*p.arm*edge*fold*(.337-.162*absf(v))
  point.z+=p.arm*edge*fold*v*(.59 if v>0. else .71)
 if i in [17,18,19]:
  point.y-=smoothstep(.76,1.,side)*[.0,.013,.012][i-17]
 if i>=3 and i<=10:
  var sacrum=exp(-pow(side/.26,2.))
  if v<0.:
   # Taper the paired lumbar muscles into the sacrum.
   var lumbar=exp(-pow((side-.285)/.196,2.))
   point.z+=v*(lumbar*.024*power-sacrum*.012)*[.34,.57,.61,.72,.81,1.,.86,.49][i-3]
  else:
   point.z+=v*v*[.006,.013,.016,.026,.031,.0,.0,.0][i-3]
 if i>=6 and i<=11:
  # Carry the obliques from the iliac crest into the lower ribs.
  point.x*=1.+[.008,.013,.042,.032,.019,.008][i-6]
 if i>=8 and i<=15:
  if v>0.:
   # A broad abdominal wall with a shallow central groove. The flank
   # shifts laterally towards the lower ribs instead of a vertical cut.
   var belly=exp(-pow((side-.25)/.336,2.))
   var oblique=exp(-pow((side-.604-.041*(i-8))/.22,2.))
   if i<=11:
    point.z+=v*v*([.033,.026,.017,.007][i-8]+maxf(0.,fullness)*[.12,.096,.043,.0][i-8])
    point.z-=v*exp(-side*12.)*.017*power
    point.x*=1.+[.009,.013,.012,.0][i-8]*(1.1 if p.female else 1.)
   point.z+=power*v*(belly*[.022,.041,.044,.014,0.,0.,0.,0.][i-8]+oblique*[.027,.044,.039,.022,0.,0.,0.,0.][i-8])
   if i>=11:
    # Let the chest fan towards the arm. Keep a flatter central plane.
    var sternum=exp(-pow(side/.19,2.))
    var fold=exp(-pow((side-.71)/.215,2.))
    point.z+=v*sternum*[.006,.022,.026,.017,.009][i-11]
    point.z+=v*fold*[.015,.026,.036,.041,.016][i-11]
    point.y-=side*side*[.037,.031,.0,.0,.0][i-11]
   if not p.female and i>=11:
    var pec=exp(-pow((side-.46)/.348,2.))
    point.z+=power*v*(pec-.27)*[.004,.033,.047,.046,.026][i-11]
    point.y-=pec*[.0,.023,.008,.0,.0][i-11]
  else:
   # Spread the inferior scapular angle across adjacent rows. Preserve
   # the lumbar hollow but avoid a shelf below the shoulder blades.
   var blade=sin(PI*side)*absf(v)
   point.z+=blade*p.muscle*[.0,-.013,-.024,-.007,.036,.055,.034,.0][i-8]
   var scapula=exp(-pow((side-.44-.026*(i-11))/.251,2.))
   point.z+=v*power*scapula*[.0,.008,.013,.017,.029,.041,.062,.043][i-8]
   point.z-=v*.024*exp(-side*8.)
   var lat=exp(-pow((side-.79)/.246,2.))
   point.z+=v*power*lat*[0.,.009,.025,.054,.072,.062,.033,.011][i-8]
   point.z+=v*exp(-pow((side-.24)/.185,2.))*[.018,.029,.03,.021,.01,0.,0.,0.][i-8]
 if i>=9 and i<=17:
  point.x*=1.+power*[.008,.023,.039,.045,.039,.029,.016,.009,.006][i-9]
 if i>=15 and i<=19 and v>0.:
  point.z+=power*v*sin(PI*side)*[.009,.022,.015,.013,-.035][i-15]
 return point

# Keep the kneecap on the shin surface instead of a separate hard shell.
const Sections=preload("res://anatomy/limb_sections.gd")
# Slender lower leg. Keep the medial calf full for longer, then taper
# into the tendon. All heights follow the existing ankle and knee pivots.
static func slender_shin(g,s):
 var demon=g.p.race=="demonkin"
 var u=Sections.knee_radius(g.p)
 var calf=u*(1.106 if g.female else 1.144)*lerpf(1.,g.p.muscle,.58)
 if demon:calf*=1.027 if g.female else 1.044
 var b=g.knee_height-.236
 var r=g.p.foot*.309
 shin(g,s,[
  [-b-.074,r*.845,r*.941,-.012],[-b-.009,r*1.049,r*1.073,-.026],
  [-b*.941,r,r*1.096,-.027,.001],[-b*.856,r*.94,r*1.093,-.036,.001],
  [-b*.745,r*1.055,r*1.216,-.051,-.003],[-b*.634,calf*.742,calf*.812,-.063,.003],
  [-b*.506,calf*.898,calf*.976,-.079,-.008],[-b*.374,calf,calf*1.067,-.084,-.012],
  [-b*.293,calf*.962,calf*1.024,-.077,.004],[-b*.213,calf*.868,calf*.939,-.052,-.016],
  [-b*.143,u*.942,u*.978,-.024,-.037],[-b*.091,u*.954,u*.963,.003,-.044],
  [-.08,u*.979,u*.995,.013,-.051],[-.013,u*.987,u*1.033,.014,-.051],
  [.057,u*.923,u*.992,.019,-.051],[u*.86,u*.449,u*.512,.017,-.052]],.93 if demon else .76)
 joint(g,0.,-s*.051,u*1.14)

static func shin(g,s,rows,relief=1.):
 var old=Vector3.ZERO
 var prev=[]
 var n=32
 var radius=Sections.knee_radius(g.p)
 # Give the lateral malleolus a lower crest between the two ankle rings.
 var ankle=[]
 for j in 5:ankle.append(lerpf(rows[1][j] if j<4 else 0.,rows[2][j],.48))
 rows.insert(2,ankle)
 # Support the kneecap silhouette when the shin swings back.
 var crown=[]
 for j in 5:crown.append(lerpf(rows[-2][j],rows[-1][j],.48))
 rows.insert(rows.size()-1,crown)
 for i in rows.size():
  var row=rows[i]
  var mid=Vector3(s*row[4] if row.size()==5 else 0.,row[0],row[3])
  var ring=[]
  for k in n:
   var t=TAU*k/n
   var u=sin(t)
   var v=cos(t)
   var z=v*row[2]
   if v>0.:
    var crest=exp(-pow((u+.108*s)/.29,2.))
    z+=crest*.029*smoothstep(2.,7.,i)*(1.-smoothstep(9.,12.,i))
    z+=.022*exp(-pow(u/.517,2.)-pow((mid.y+.014)/.134,2.))
   var along=-mid.y/(g.knee_height-.236)
   var point=mid+Vector3(row[1]*u,0,z)
   ring.append(Sections.calf(point,u,v,row[1],s,along,g.p.muscle*(.78 if g.female else 1.)*relief,radius))
  if i==0:g.cap(ring,mid,g.skin,Vector3.DOWN)
  else:g.link(prev,ring,(old+mid)*.5,g.skin)
  prev=ring
  old=mid
 g.cap(prev,Vector3(-s*.051,radius,0.),g.skin,Vector3.UP)
 g.soften(0,.82)
 socket_end(g,g.knee_height-.236,true)

# Round the buried end of a rigid segment and keep a broad contact at the
# pivot. Flatten the anterior ridge at the wrist but retain the ankle bones.
static func socket_end(g,length,ankle):
 var radius=g.p.foot*.309 if ankle else g.p.palm*.329
 for i in g.vertices.size():
  var v=g.vertices[i]
  var t=(v.y+length)/radius
  if t>1.3:continue
  var edge=1.-smoothstep(-.59 if ankle else -.44,.18,t)
  var center=-.022 if ankle else .003
  var xy=Vector2(v.x,v.z-center)
  var scale=1.-edge*(.23 if ankle else .42)
  if ankle:scale+=.05*exp(-pow((t-.05)/.49,2.))*absf(xy.x/radius)
  v.x=xy.x*scale
  v.z=center+xy.y*scale
  g.vertices[i]=v
  var normal=g.normals[i]
  var radial=Vector3(xy.x,-edge*radius*.4,xy.y).normalized()
  var weight=(1.-smoothstep(.0,1.3,t))*smoothstep(.38,.87,normal.dot(radial))
  g.normals[i]=normal.lerp(radial,.84*weight).normalized()

# Blend only the intersecting ends of the rigid sections. The buried
# caps keep their normals as the elbow and knee bend.
static func joint(g,y,offset,radius):
 for i in g.vertices.size():
  var v=g.vertices[i]
  var t=1.-smoothstep(.043,radius,absf(v.y-y))
  if t<=0.:continue
  var radial=Vector3(v.x-offset,0.,v.z).normalized()
  var around=Vector3(v.x-offset,v.y-y,v.z).normalized()
  if offset==0.:
   radial=around.lerp(radial,smoothstep(.0,radius,absf(v.y-y))).normalized()
  else:
   var buried=v.y if y==0. else y-v.y
   radial=radial.lerp(around,smoothstep(-.45,.08,buried/radius)).normalized()
  var n=g.normals[i]
  var weight=smoothstep(.57,.872,n.dot(radial))
  g.normals[i]=n.lerp(radial,.94*t*weight).normalized()

# Use each neighbouring cheek section as a tangent instead of giving
# every intermediate row the slope of a flat strip.
static func subdivide(sections):
 var result=[]
 for i in sections.size():
  if i>=1 and i<=16:
   for t in ([.333,.667] if i<=10 else [.5]):
    var ring=[]
    for j in sections[i].size():
     var a=sections[i-1][j]
     var b=sections[i][j]
     var v=a.cubic_interpolate(b,sections[maxi(i-2,0)][j],sections[i+1][j],t)
     # Closely spaced nasal rows extend across the cheek. Tangents
     # measured per unit height prevent transverse ridges between them.
     var meridian=absi(j-24)
     if i>=4 and i<=14 and meridian>=5 and meridian<=18:
      var lo=sections[i-2][j]
      var hi=sections[i+1][j]
      var h=b.y-a.y
      if h>0. and lo.y<a.y and b.y<hi.y:
       var left=(b-lo)*(h/(b.y-lo.y))
       var right=(hi-a)*(h/(hi.y-a.y))
       v=a.lerp(b,t*t*(3.-2.*t))+t*(1.-t)*((1.-t)*left-t*right)
     # Preserve arc spacing behind the temples and facial landmarks in front.
     v.y=lerpf(v.y,lerpf(a.y,b.y,t),smoothstep(-.24,-.06,v.z))
     ring.append(v)
    result.append(ring)
  result.append(sections[i])
 return result

# Fit the underside to a convex arc across the jaw and into the throat.
# Evaluate after subdivision so the intermediate rings follow the contour.
static func chin_floor(v,f):
 var side=v.x/(f.jaw*(.94 if f.female else .97))
 var forward=v.z-.271
 var arc=.003+.156*side*side+forward*forward*(3.28 if forward>0. else .95)
 var blend=(1.-smoothstep(.032,.096,v.y))*smoothstep(.10,.22,v.z)
 blend*=1.-.84*smoothstep(.31,.38,v.z)
 v.y=lerpf(v.y,arc,.89*blend)
 return v

# Shape the bridge and alae after subdivision so the narrow crease at the
# side of the nose has samples of its own. Preserve the chosen nose variant.
static func nose_ring(loop,f):
 for j in loop.size():
  var v=loop[j]
  if v.y<.096:
   v=chin_floor(v,f)
   loop[j]=v
  if v.z<.21:continue
  var x=absf(v.x)
  var y=v.y
  # Preserve the chin rings below the labiomental fold. Projecting
  # their underside onto the frontal plane creates a hard shelf in profile.
  if y<.27:
   var taper=1.-smoothstep(.17,.55,x/f.jaw)
   var fold=(.359 if f.female else .369)-.016*pow(x/.128,2.)
   var blend=exp(-pow((y-.117)/.024,2.))*taper*smoothstep(.22,.325,v.z)
   v.z=lerpf(v.z,fold,blend)
   var philtrum=exp(-pow((y-.222)/.036,2.))
   v.z+=philtrum*(.004*exp(-pow((x-.028)/.016,2.))-.003*exp(-pow(x/.015,2.)))
   loop[j]=v
  var mask=(1.-smoothstep(.106,.195,x))*smoothstep(.211,.27,y)*(1.-smoothstep(.408,.472,y))
  if mask<=0.:continue
  var width=f.w*f.wing
  var u=x/width
  var root=smoothstep(.303,.481,y)
  var tip_y=[.31,.317,.304,.3][f.nose]
  var tip=exp(-pow((y-tip_y)/.046,2.))
  var bridge=(.068 if f.female else .081)+[0.,-.012,.003,.018][f.nose]
  var dorsum=bridge*(1.-root*.92)*smoothstep(tip_y-.058,tip_y+.004,y)
  var side=.133+.051*tip+.051*root
  var nose=dorsum*exp(-pow(u/side,2.))
  nose+=(f.tip-.388-bridge)*tip*exp(-pow(u/.152,2.))
  var wing=exp(-pow((u-.204)/.068,2.)-pow((y-.29)/.025,2.))
  var fold=exp(-pow((u-.284)/.06,2.)-pow((y-.292)/.033,2.))
  var cheek=.374-.128*x+.005*exp(-pow((y-.25)/.068,2.))-.023*root
  cheek+=.012*exp(-pow((x-.147)/.089,2.)-pow((y-.366)/.065,2.))
  var z=cheek+nose+(.037 if f.female else .042)*wing-.007*fold
  # The columella continues into the paired ridges of the upper lip.
  z+=.021*exp(-pow(u/.066,2.)-pow((y-.265)/.018,2.))
  z+=.003*exp(-pow((u-.155)/.057,2.)-pow((y-.281)/.015,2.))
  z+=.005*exp(-pow((x-.026)/.015,2.)-pow((y-.237)/.026,2.))
  z-=.0065*nostril_depth(u,y)
  v.z=lerpf(v.z,z,mask)
  loop[j]=v

# Evaluate the same normal field on each side of the moving seam in the
# neutral pose. Store it in joint space so it follows the limb when posed.
static func sockets(g,limb="",side=0):
 var arm=limb=="arm"
 var basis=Basis(Vector3.BACK,side*(.536 if arm else .046))
 var inverse=basis.inverse()
 var origin=Vector3(side*(g.shoulder if arm else g.socket),g.l if arm else 0.,0.)
 for i in g.vertices.size():
  var roll=0.
  var radial=Vector3.ZERO
  if arm and g.p.elf:
   # The inner shoulder turns outwards on a high reach. Round its
   # buried end in joint space before fitting the clavicle slope.
   var local=g.vertices[i]
   var center=Vector3(0.,-.032,-.019)
   radial=(local-center).normalized()
   roll=smoothstep(-.105,.115,local.y)*(1.-smoothstep(-.22,.72,radial.x*side))
   var reach=g.p.arm*(1.105 if g.female else 1.16)
   g.vertices[i]=local.lerp(center+radial*reach,roll*.82)
  var v=basis*g.vertices[i]+origin
  if arm and v.y>g.l-.125:
   # Carry the clavicle slope into a rounded deltoid. The outer falloff
   # follows the arm radius as both the build and muscle preset change.
   var radius=g.p.arm*(1.265 if g.female else 1.384)
   var t=(absf(v.x)-g.shoulder)/radius
   var depth=(v.z+.022)/radius
   var cap=.143-.046*t-.064*t*t-.046*pow(t,4.)-.155*depth*depth
   var weight=smoothstep(-.125,.012,v.y-g.l)*smoothstep(-.87,-.33,t)
   weight*=1.-smoothstep(.26,.86,absf(depth))
   v.y+=clampf(cap-(v.y-g.l),-.032,.046)*weight*.877
   g.vertices[i]=inverse*(v-origin)
  elif limb=="leg" and v.y>-.51:
   var crest=exp(-pow((v.y-.021)/.204,2.))
   v.x+=side*(.025 if g.female else .019)*crest*smoothstep(1.,1.93,absf(v.x)/g.socket)
   g.vertices[i]=inverse*(v-origin)
  var x=absf(v.x)
  if roll>0.:
   g.normals[i]=g.normals[i].lerp(radial,roll*.91).normalized()
  var n=basis*g.normals[i]
  var target=Vector3.ZERO
  var blend=0.
  if v.y>g.l-.49 and x>g.shoulder-.435:
   var dx=x-g.shoulder
   var y=v.y-g.l
   blend=smoothstep(-.435,-.211,dx)*(1.-smoothstep(.14,.37,dx))*smoothstep(-.49,-.195,y)
   var top=smoothstep(-.282,.156,y)
   var lateral=.157+1.64*maxf(0.,dx)+.31*(1.-top)
   target=Vector3(signf(v.x)*lateral,top*1.02-.055,(v.z+.018)*3.95)
  elif v.y<.46 and v.y>-.51:
   var u=x/g.socket
   blend=smoothstep(-.51,-.22,v.y)*(1.-smoothstep(.189,.46,v.y))
   var outer=smoothstep(.68,2.13,u)
   var slope=.36*smoothstep(-.136,.334,v.y)-.044
   target=Vector3(signf(v.x)*outer*outer,slope,(v.z+.041)*1.99)
  if blend<=0. or target.is_zero_approx():continue
  target=target.normalized()
  var t=blend*smoothstep(-.19,.44,n.dot(target))*(1.-roll)
  g.normals[i]=inverse*n.lerp(target,t).normalized()

# Rear meridians share topology with the face, but the closely spaced
# lip and nose rows must not dictate the curvature of the occipital bone.
# Head units, from the mandibular angle up to the parietal vault.
const NAPE=[
 Vector2(.006,.271),Vector2(.059,.167),Vector2(.143,-.069),
 Vector2(.184,-.194),Vector2(.219,-.280),Vector2(.258,-.345),
 Vector2(.299,-.400),Vector2(.327,-.430),Vector2(.355,-.455),
 Vector2(.384,-.477),Vector2(.414,-.495),Vector2(.441,-.508),
 Vector2(.469,-.519),Vector2(.496,-.528),Vector2(.522,-.534)]
static func occiput(row,meridian,point,_width,rear_depth):
 if row<2 or row>=NAPE.size() or meridian<9:return point
 var t=(meridian-8)*.25
 var pole=NAPE[row]
 var side=smoothstep(.0,1.,t)
 var depth=[.336,.684,.922,1.][meridian-9]
 # Lift the rear sections toward the centre of the occiput.
 point.z+=(pole.y-rear_depth)*depth
 point.y=lerpf(point.y,pole.x,side)
 return point

# Fit the mastoid to each jaw before blending into the parietal vault.
# The skull narrows behind the ear, but must not pinch at the jaw hinge.
static func temporal(v,j,f):
 if j>=9 and j<=11 and v.y>.14 and v.y<.56:
  var h=clampf((v.y-.14)/.31,0.,1.)
  var radius=lerpf(f.jaw*.81,f.w,1.-pow(1.-h,2.1))
  var target=radius*[.951,.763,.427][j-9]
  var blend=smoothstep(.14,.20,v.y)*(1.-smoothstep(.42,.56,v.y))
  v.x=lerpf(v.x,signf(v.x)*target,blend)
 # The arch rises from the cheek to the anterior ear root.
 if j>=6 and j<=9 and v.y>.23 and v.y<.72:
  var arch=exp(-pow((v.y-.397+.12*v.z)/.074,2.))
  var hollow=exp(-pow((v.y-.536)/.097,2.))
  var band=smoothstep(.23,.36,v.y)*(1.-smoothstep(.56,.72,v.y))
  var depth=(.005 if f.female else .007)*arch-(.008 if f.female else .010)*hollow
  v.x+=signf(v.x)*depth*band*[.17,.92,.79,.18][j-6]
 return v

# The jaw, buccal pad and malar ridge share one section across the
# mouth, cheek and temple. Use the local height of each meridian.
static func cheek_plane(v,j,f):
 var y=v.y
 var weight=smoothstep(.084,.142,y)*(1.-smoothstep(.401,.464,y))
 if weight<=0.:return v
 var k=j-3
 var side=[.41,.58,.735,.875,.966,1.][k]
 var mandible=f.jaw*(.94 if f.female else .97)
 var height=clampf((y-.113)/.293,0.,1.)
 var width=lerpf(mandible,f.w*.977,1.-pow(1.-height,1.43))
 # face() adds the lower jaw flare after these control points.
 var flare=jaw_flare(y,f.female)
 var fullness=clampf(f.p.mass-1.,-.11,.24)
 var pad=exp(-pow((y-.258)/.106,2.))
 var arch=exp(-pow((y-.351-.071*(side-.55))/.074,2.))
 var hollow=exp(-pow((y-.261)/.083,2.)-pow((side-.79)/.18,2.))
 var fat=pad*((.016 if f.female else .012)+.034*fullness)
 var relief=.006 if f.p.v[3]==3 else .003
 var volume=fat+arch*(.009 if f.female else .012)-relief*hollow
 var lower=[.347,.322,.281,.213,.12,.038][k]
 var upper=[.354,.34,.301,.23,.119,-.015][k]
 var depth=lerpf(lower,upper,smoothstep(.14,.408,y))
 # Support the mouth corner from below without lifting the lip seam.
 depth+=exp(-pow((y-.174)/.075,2.))*[.006,.010,.008,.003,0.,0.][k]
 depth-=smoothstep(.359,.466,y)*[.038,.031,.024,.011,.006,.003][k]
 var forward=[.45,.9,1.,.82,.38,0.][k]
 var lateral=[0.,.11,.42,.67,.68,.5][k]
 v.x=lerpf(v.x,(width*side+volume*lateral)/flare,weight)
 v.z=lerpf(v.z,depth+volume*forward,weight)
 return v

# Normalized lateral distance keeps the aperture within its own wing.
static func nostril_depth(u,y):
 var height=.27-.038*(u-.13)
 return exp(-pow((u-.128)/.067,4.)-pow((y-height)/.009,2.))
