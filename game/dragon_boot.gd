extends RefCounted

const Paw=preload("res://anatomy/dragon_foot.gd")

# A single welt runs around all three toes. Use the actual reaches of
# the claw tips, in medial-to-lateral order on either foot.
static func outline(foot,side,armoured):
 var half=foot.size.x*.5+(.009 if armoured else .006)
 var reach=foot.end.z/Paw.RAYS[1].x
 var tip=PackedFloat32Array()
 for ray in Paw.RAYS:tip.append(ray.x*reach+(.012 if armoured else .009))
 var edge=[]
 for i in 3:
  var left=[-1.,-.35,.37][i]
  var right=[-.35,.37,1.][i]
  var x=Paw.RAYS[i].y*reach/half
  var z=tip[i]
  edge.append(Vector2(left,foot.end.z*.82 if i>0 else z-.036))
  edge.append(Vector2(lerpf(left,x,.42),z-.009))
  edge.append(Vector2(x,z))
  edge.append(Vector2(lerpf(x,right,.58),z-.009))
 edge.append(Vector2(1.,tip[2]-.033))
 # Narrow through the arch and cup the heel, independently of toe width.
 var rear=foot.position.z-.009
 var flank=[Vector2(1.015,foot.end.z*.54),Vector2(.86,foot.end.z*.32),
  Vector2(.73,.014),Vector2(.69,rear*.47),Vector2(.48,rear*.87)]
 edge.append_array(flank)
 edge.append(Vector2(0.,rear))
 for i in range(flank.size()-1,-1,-1):edge.append(Vector2(-flank[i].x,flank[i].y))
 for i in edge.size():edge[i].x*=side*half
 return edge

# Build from sole to collar. The knuckle ridges fade into the vamp before
# the ankle. All bands share the same vertices along their boundaries.
static func build(m,side,foot,ankle,upper,sole,trim,toe,vamp,armoured):
 var edge=outline(foot,side,armoured)
 var h=foot.size.y
 var center=Vector2(ankle.get_center().x,ankle.get_center().z)
 var radius=Vector2(ankle.size.x,ankle.size.z)*.55
 var rows=[[],[],[],[],[],[],[],[],[],[]]
 var toes=foot.end.z
 for j in edge.size():
  var p=edge[j]
  var front=j<=12
  var ridge=sin(PI*(j%4)/4.) if front else 0.
  var angle=(j-6)*.17 if front else 1.02+(j-12)*(TAU-2.04)/12.
  var collar=center+radius*Vector2(side*sin(angle),cos(angle))
  var ball=Vector2(p.x*.97,toes*(.55+.096*ridge)) if front else p*.96
  var bridge=ball.lerp(collar,.42)
  var rise=smoothstep(.71,1.,p.y/toes)
  var heel=1.-smoothstep(-.05,.0,p.y)
  var bevel=p.lerp(ball.lerp(collar,.14),.12)
  rows[0].append(Vector3(p.x*.96,-.006+rise*.008,p.y*.968))
  rows[1].append(Vector3(p.x,.002+rise*.007,p.y))
  rows[2].append(Vector3(p.x,.007+rise*.007,p.y))
  rows[3].append(Vector3(p.x*.98,.011+rise*.007,p.y*.99))
  rows[4].append(Vector3(bevel.x,h*(.42+.08*ridge+.25*heel),bevel.y))
  rows[5].append(Vector3(ball.x,h*(.61+.18*ridge+.16*heel),ball.y))
  rows[6].append(Vector3(bridge.x,h*(.86+.075*ridge),bridge.y))
  # A raised leather binding behind the toe plates, sewn into the
  # upper so it stays on the boot during heel strike and push-off.
  var throat=ball.lerp(collar,.73)
  var lip=bridge.lerp(throat,.34)
  rows[7].append(Vector3(lip.x,h*(.96+.06*ridge),lip.y))
  rows[8].append(Vector3(throat.x,h*1.04,throat.y))
  rows[9].append(Vector3(collar.x,h+.013,collar.y))
 var binding=trim if armoured else upper.darkened(.42)
 var colors=[sole,sole,trim,sole,toe,vamp,upper,binding,upper,upper]
 m.centered_quads=true
 m.cap(rows[0],Vector3(0,-.006,toes*.35),sole,Vector3.DOWN)
 for i in range(1,rows.size()):
  for j in edge.size():
   var color=colors[i]
   if j>0 and j<=12 and i in [4,5,6]:
    # The outer facets form the seam between adjacent leather pockets.
    var fold=j%4 in [0,1]
    if i==6:color=vamp if armoured else upper
    if fold:color=color.darkened(.29 if armoured else .22)
   elif i in [4,5]:color=upper
   var a=rows[i-1][j-1]
   var b=rows[i-1][j]
   var out=(b-a).cross(Vector3.UP)*side
   m.face(a,b,rows[i][j],color,out,rows[i][j-1])
 m.cap(rows[-1],Vector3(center.x,h+.013,center.y),upper,Vector3.UP)
