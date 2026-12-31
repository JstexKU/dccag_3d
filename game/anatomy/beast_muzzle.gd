extends RefCounted

# A single closed section runs from the bridge over both whisker pads,
# through the lip crease and under the mandible. Heights are in head units.
static func build(f):
 var g=f.g
 var first=g.vertices.size()
 var kind=f.p.ear
 var x=f.muzzle_width*[1.07,1.08,.93,1.145][kind]
 var cheek=f.w*[.755,.736,.656,.814][kind]
 var chin=[.132,.144,.158,.131][kind]
 var crown=[.506,.497,.496,.501][kind]
 var old=[]
 var last=Vector3.ZERO
 # Depth, transverse radius, bridge height, lip height, chin height.
 # Interpolate along the available length even for the shortest cat nose.
 var root=.325
 for row in [[-.1,cheek*.72,.434,.253,.127],[0.,cheek,.484,.248,.086],
  [.29,lerpf(cheek,x,.53),crown,.238,.091],
  [.54,x*1.14,lerpf(crown,.411,.51),.228,.107],
  [.78,x*1.046,.418,.219,chin-.012],[.94,x,.389,.215,chin+.012],
  [1.,x*.896,.373,.221,chin+.036]]:
  var t=row[0]
  var z=.19 if t<0. else lerpf(root,f.front,t)
  var radius=row[1]
  var lip=row[3]
  var jaw_scale=clampf(f.jaw/f.w,.4,.82)
  var ring=[]
  for j in range(-12,12):
   var k=absi(j)
   var dx=[0.,.26,.46,.64,.87,1.,.945,.849,.796,.818,.66,.381,0.][k]
   var dy=[1.,.963,.824,.689,.583,.372,.162,.061,0.,-.19,-.61,-.9,-1.][k]
   # Carry the arch below the eye and round off the masseter before the lip fold.
   var blend=1.-smoothstep(.0,.54,t)
   dx=lerpf(dx,sqrt(maxf(0.,1.-dy*dy)),blend*.86)
   dx*=1.+(jaw_scale-.61)*smoothstep(7.,10.,k)*(.98-.55*t)
   var y=lip+dy*(row[2]-lip if dy>0. else lip-row[4])
   var setback=smoothstep(.42,1.,t)*smoothstep(6.,11.,k)*(.019 if f.cat else .041)
   ring.append(Vector3(signi(j)*dx*radius,y,z-setback))
  var mid=Vector3(0,lip+.039,z)
  if old:g.link(old,ring,last.lerp(mid,.5),f.skin)
  else:g.cap(ring,mid,f.skin,Vector3.FORWARD)
  old=ring
  last=mid
 # Paired convex pads with a shallow median cleft under the leather.
 for side in [-1,1]:
  var outer=[]
  var ridge=[]
  var seam=[]
  for k in 13:
   var edge=old[(12+side*k)%24]
   var rise=[0.,.004,.012,.024,.033,.036,.031,.019,.009,.011,.014,.009,0.][k]
   var mid=[0.,.006,.011,.015,.017,.016,.013,.009,.006,.013,.018,.012,0.][k]
   var lift=[0.,0.,0.,0.,.002,.005,.009,.011,.012,.011,.007,.002,0.][k]
   outer.append(edge)
   ridge.append(Vector3(edge.x*.56,edge.y+lift*.19,edge.z+rise))
   seam.append(Vector3(0,edge.y+lift,edge.z+mid))
  g.ribbon(outer,ridge,f.skin)
  g.ribbon(ridge,seam,f.skin)
 g.soften(first,.83)
 for i in range(first,g.vertices.size()):
  var v=g.vertices[i]
  var u=smoothstep(root,f.front,v.z)
  var pale=(1.-smoothstep(.288,.379,v.y))*lerpf(.18,1.,smoothstep(.325,.52,v.z))
  var mid=1.-smoothstep(0.,x*.64,absf(v.x))
  var line=lerpf(.244,.22,u)+.012*mid*u
  var crease=1.-smoothstep(.002,.011,absf(v.y-line))
  g.colours[i]=f.skin.lerp(f.undercoat,pale).lerp(f.p.ink,crease*smoothstep(.365,.48,v.z))
