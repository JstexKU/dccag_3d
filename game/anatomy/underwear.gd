extends RefCounted

const Shape=preload("res://anatomy/body_shape.gd")
const CLOTH=Color("343047")
const EDGE=Color("c49b67")
const BAND=Color("242238")

# Woven ground and contrasting border, shared by torso and leg openings.
const DYES={"human":"653147","elf":"256257","dwarf":"743822","dragonkin":"305169","demonkin":"55264b","beastman":"674b33","olongr":"344354"}
static func palette(p):
 var dye=Color(DYES[p.race])
 var style=p.v[19]
 var cloth=[CLOTH,dye.darkened(.21),dye,dye.lerp(Color("eee1ca"),.64),dye.darkened(.4)][style]
 var edge=[EDGE,Color("d9c7aa"),Color("eabf79"),dye,Color("bc8956")][style]
 return [cloth.srgb_to_linear(),edge.srgb_to_linear(),cloth.darkened(.27).srgb_to_linear()]

static func braid(g,a,b,mid,tint):
 var n=b.size()
 for j in n:
  var thread=g.p.dyes[1] if (j%4 in [1,2] if g.p.v[19]==2 else j in [0,1,n-1]) else tint
  g.face(a[j-1],a[j],b[j],thread,(a[j]+b[j])*.5-mid,b[j-1])

# Join each cup to a low back band. Both edges share vertices with the
# body surface, including where the neckline dips at the sternum.
static func bodice(g,lower,upper,mid,level):
 var n=upper.size()
 var rim=[]
 for j in n:
  var angle=TAU*j/n
  var front=smoothstep(-.12,.69,cos(angle))
  var arch=sin(PI*absf(sin(angle)))
  var t=.15 if level==0 else lerpf(.08,.47+.49*arch,front)
  if level==1:
   t=clampf(t+[0.,.11,.042,-.067,.095][g.p.v[19]]*front,.05,.97)
   if g.p.v[19]==2:t+=.029*cos(angle*12.)
  rim.append(lower[j].lerp(upper[j],t))
 var material=g.p.dyes[0]
 var gold=g.p.dyes[1]
 if level==0:
  g.link(lower,rim,mid,gold)
  if g.p.v[19] in [2,4]:braid(g,rim,upper,mid,g.p.dyes[2])
  else:g.link(rim,upper,mid,g.p.dyes[2])
 else:
  var seam=[]
  for j in n:seam.append(lower[j].lerp(rim[j],.90))
  g.link(lower,seam,mid,material)
  g.link(seam,rim,mid,gold)
  g.link(rim,upper,mid,g.p.skin)

# Evaluate a thigh section at the leg opening instead of moving a hem
# straight up the leg. The rear panel extends farther under the seat.
static func thigh(g,rows,s,n,profile=null):
 var style:int=g.p.v[19]
 var length:float=-rows[2][0]
 var first=g.vertices.size()
 var skin=g.p.skin
 var prev=[]
 var old=Vector3.ZERO
 var times=[]
 for row in rows:
  if row[0]<-.30*length:times.append(row[0])
 var start:float=times[-1]
 var steps=times.size()
 # Each column follows one meridian. The hem cut and its blend into
 # the thigh only depend on this angle, not on the current ring.
 var columns=[]
 var end:float=rows[-1][0]
 var depth:float=g.p.thigh_depth
 var gain:float=g.p.thigh*(1.-.52*depth)
 for j in n:
  var angle:float=TAU*j/n
  var u:=sin(angle)
  var v:=cos(angle)
  var outside:float=(s*u+1.)*.5
  var opening:=length*lerpf(-.212,.005,smoothstep(.04,.987,outside))
  opening+=length*(.046 if g.p.female else .017)*maxf(0.,v)
  opening-=length*.061*maxf(0.,-v)
  if style==1:opening=lerpf(opening,-.102*length,.33)
  if style==2:opening-=.009*length*(1.+cos(angle*12.))
  if style==3:opening+=.026*length*outside
  if style==4:opening=lerpf(opening,-.237*length,.85)
  opening=clampf(opening,start+.018,rows[-1][0]-.029)
  columns.append([u,v,lerpf(start,opening,.39),lerpf(start,opening,.74),opening,
   opening+.018,lerpf(opening+.018,end,.39),lerpf(opening+.018,end,.74),end])
 for i in steps+7:
  var ring=[]
  var mid=Vector3.ZERO
  for column in columns:
   var u:float=column[0]
   var v:float=column[1]
   var y:float=times[i] if i<steps else column[2+i-steps]
   var k=1
   while k<rows.size()-1 and y>rows[k][0]:k+=1
   var a=rows[k-1]
   var b=rows[k]
   var t=inverse_lerp(a[0],b[0],y)
   var x=lerpf(a[1],b[1],t)*u+lerpf(a[4] if a.size()>4 else 0.,b[4] if b.size()>4 else 0.,t)
   var z=lerpf(a[2],b[2],t)*v+lerpf(a[3] if a.size()>3 else 0.,b[3] if b.size()>3 else 0.,t)
   var point:=Vector3(x,y,z)
   if profile!=null:point=profile.call(point,u,v,lerpf(a[1],b[1],t))
   var fullness:float=gain*Shape.bell((y/length+.32)/.58)
   point.x*=1.+fullness*(.68+.32*s*u)
   point.z*=1.+fullness
   if depth>0.:
    # Let the quadriceps taper toward the patella without moving either socket.
    var along:=-y/length
    var taper:=depth*smoothstep(-.1,.26,along)*(1.-smoothstep(.59,.89,along))
    point.z*=1.-.138*taper
    point.x*=1.-.057*taper
   ring.append(point)
   mid+=point/n
  var tone=skin
  if i==steps+3:tone=g.p.dyes[1]
  if i>steps+3:tone=g.p.dyes[0]
  if i==0:g.cap(ring,mid,tone,Vector3.DOWN)
  else:g.link(prev,ring,(old+mid)*.5,tone)
  old=mid
  prev=ring
 g.cap(prev,old,g.p.dyes[0],Vector3.UP)
 if g.p.race!="olongr":g.soften(first,.76)

# Inlay the crossed tape directly into the two front panels. Every edge
# lies on the same loops as the bodice, so there is no second shell.
static func corset(g,a,b,mid):
 var n=b.size()
 for j in n:
  var left=a[j-1]
  var right=a[j]
  var top=b[j]
  var corner=b[j-1]
  var out=(left+right+top+corner)*.25-mid
  if j not in [0,1]:
   var piping=j in [3,n-2]
   g.face(left,right,top,g.p.dyes[2 if piping else 0],out,corner)
   continue
  # Two chevrons meet on the centre seam.
  var lower=[0.,.08,.24,1.]
  var upper=[0.,.76,.92,1.]
  if j==0:
   lower.reverse()
   upper.reverse()
   for k in 4:
    lower[k]=1.-lower[k]
    upper[k]=1.-upper[k]
  for k in 3:
   g.face(left.lerp(right,lower[k]),left.lerp(right,lower[k+1]),corner.lerp(top,upper[k+1]),
    g.p.dyes[1 if k==1 else 2],out,corner.lerp(top,upper[k]))
