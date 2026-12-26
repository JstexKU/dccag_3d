extends RefCounted

# Head units. Preserve the ear roots and rear cap used by every haircut.
static func face(v,female):
 var y=v.y
 var x=absf(v.x)
 var front=smoothstep(.03,.25,v.z)
 var jaw=1.-smoothstep(.10,.31,y)
 var arch=exp(-pow((y-.375)/.074,2.)-pow((x-.236)/.10,2.))
 var hollow=exp(-pow((y-.238)/.082,2.)-pow((x-.217)/.103,2.))
 v.x*=1.+jaw*(.086 if female else -.031)+.014*arch-.012*hollow
 v.z+=front*(.013*arch-.004*hollow)
 # A gradual break at the nasal root, an alar crease and a chin pad.
 var center=exp(-pow(x/.068,2.))
 v.z+=center*(.012*exp(-pow((y-.401)/.057,2.))-.009*exp(-pow((y-.477)/.033,2.)))*front
 v.z-=front*.01*exp(-pow((x-.088)/.029,2.)-pow((y-.295)/.032,2.))
 v.z+=front*exp(-pow(x/.146,2.))*(.012*exp(-pow((y-.065)/.043,2.))-.009*exp(-pow((y-.119)/.023,2.)))
 v.y+=.023*jaw*smoothstep(.073,.25,x)
 return v

static func torso(p,i,point,side,v):
 var power=p.muscle*(.53 if p.female else 1.)
 if i<=3:
  # Round the iliac crest into the articulated thigh.
  point.x*=([.91,.939,.928,.984] if p.female else [.91,.961,.969,.994])[i]
 if i in [17,18,19]:
  point.y-=smoothstep(.76,1.,side)*[.0,.013,.012][i-17]
 if i>=6 and i<=11:
  # Carry the obliques from the iliac crest into the lower ribs.
  point.x*=1.+[.008,.014,.052,.044,.026,.008][i-6]
 if i>=8 and i<=15:
  if v>0.:
   var belly=exp(-pow((side-.275)/.224,2.))
   var oblique=exp(-pow((side-.738)/.159,2.))
   point.z+=power*v*(belly*[.031,.066,.059,.009,0.,0.,0.,0.][i-8]+oblique*[.018,.032,.018,.006,0.,0.,0.,0.][i-8])
   if not p.female and i>=11:
    var pec=exp(-pow((side-.46)/.348,2.))
    point.z+=power*v*(pec-.27)*[.004,.054,.072,.054,.024][i-11]
    point.y-=pec*[.0,.023,.008,.0,.0][i-11]
  else:
   var scapula=exp(-pow((side-.555)/.248,2.))
   point.z+=v*power*scapula*[.006,.014,.026,.043,.05,.058,.046,.017][i-8]
   point.z-=v*.024*exp(-side*8.)
 if i>=9 and i<=17:
  point.x*=1.+power*[.008,.023,.039,.045,.039,.029,.016,.009,.006][i-9]
 if i>=15 and i<=19 and v>0.:
  point.z+=power*v*sin(PI*side)*[.009,.022,.015,.013,-.035][i-15]
 return point

# Keep the kneecap on the shin surface instead of a separate hard shell.
static func shin(g,s,rows):
 var old=Vector3.ZERO
 var prev=[]
 var n=32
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
    z+=crest*.029*smoothstep(1.,6.,i)*(1.-smoothstep(8.,11.,i))
    z+=.039*exp(-pow(u/.517,2.)-pow((mid.y+.014)/.134,2.))
   ring.append(mid+Vector3(row[1]*u,0,z))
  if i==0:g.cap(ring,mid,g.skin,Vector3.DOWN)
  else:g.link(prev,ring,(old+mid)*.5,g.skin)
  prev=ring
  old=mid
 g.cap(prev,old,g.skin,Vector3.UP)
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
     v.y=lerpf(a.y,b.y,t)
     ring.append(v)
    result.append(ring)
  result.append(sections[i])
 return result

# Shape the bridge and alae after subdivision so the narrow crease at the
# side of the nose has samples of its own. Preserve the chosen nose variant.
static func nose_ring(loop,f):
 for j in loop.size():
  var v=loop[j]
  if v.z<.21:continue
  var x=absf(v.x)
  var y=v.y
  # Round the mental eminence continuously into the labiomental fold.
  # The paired philtrum ridges end on the peaks of the upper lip.
  if y<.27:
   var taper=1.-smoothstep(.113,.239,x)
   var chin=(.377 if f.female else .391)-.018*pow(x/.128,2.)
   chin-=.039*exp(-pow(y/.025,2.))
   chin-=.022*exp(-pow((y-.117)/.034,2.))
   var blend=(1.-smoothstep(.095,.162,y))*taper
   v.z=lerpf(v.z,chin,blend)
   var philtrum=exp(-pow((y-.222)/.036,2.))
   v.z+=philtrum*(.004*exp(-pow((x-.028)/.016,2.))-.003*exp(-pow(x/.015,2.)))
   loop[j]=v
  var mask=(1.-smoothstep(.115,.219,x))*smoothstep(.211,.27,y)*(1.-smoothstep(.408,.472,y))
  if mask<=0.:continue
  var width=f.w*f.wing
  var root=smoothstep(.31,.482,y)
  var tip_y=[.311,.322,.305,.301][f.nose]
  var tip=exp(-pow((y-tip_y)/.037,2.))
  var bridge=(.077 if f.female else .095)+[0.,-.008,.005,.021][f.nose]
  var dorsum=bridge*(1.-root*.939)*smoothstep(.248,.341,y)
  var side=width*(.154+.052*tip+.038*root)
  var nose=dorsum*exp(-pow(x/side,2.))
  nose+=(f.tip-.374-bridge+.009)*tip*exp(-pow(x/(width*.169),2.))
  var wing=exp(-pow((x/width-.179)/.087,2.)-pow((y-.296)/.029,2.))
  var fold=exp(-pow((x/width-.282)/.069,2.)-pow((y-.302)/.042,2.))
  var cheek=.374-.138*x+.012*exp(-pow((y-.25)/.061,2.))-.023*root
  cheek+=.012*exp(-pow((x-.147)/.089,2.)-pow((y-.366)/.065,2.))
  var z=cheek+nose+(.034 if f.female else .041)*wing-.007*fold
  z+=.03*exp(-pow(x/.03,2.)-pow((y-.268)/.021,2.))
  # Blend the tip into the nasal dorsum instead of ending in a point.
  z-=.009*exp(-pow(x/.059,2.)-pow((y-.319)/.023,2.))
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
  var t=blend*smoothstep(-.19,.44,n.dot(target))
  g.normals[i]=inverse*n.lerp(target,t).normalized()
