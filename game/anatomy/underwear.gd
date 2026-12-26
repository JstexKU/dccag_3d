extends RefCounted

const CLOTH=Color("343047")
const EDGE=Color("c49b67")
const BAND=Color("242238")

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
  rim.append(lower[j].lerp(upper[j],t))
 var material=CLOTH.srgb_to_linear()
 var gold=EDGE.srgb_to_linear()
 if level==0:
  g.link(lower,rim,mid,gold)
  g.link(rim,upper,mid,BAND.srgb_to_linear())
 else:
  var seam=[]
  for j in n:seam.append(lower[j].lerp(rim[j],.90))
  g.link(lower,seam,mid,material)
  g.link(seam,rim,mid,gold)
  g.link(rim,upper,mid,g.p.skin)

# Evaluate a thigh section at the leg opening instead of moving a hem
# straight up the leg. The rear panel extends farther under the seat.
static func thigh(g,rows,s,n):
 var length=-rows[2][0]
 var first=g.vertices.size()
 var skin=g.p.skin
 var prev=[]
 var old=Vector3.ZERO
 var times=[]
 for row in rows:
  if row[0]<-.30*length:times.append(row[0])
 var start=times[-1]
 var steps=times.size()
 times.append_array([0.,0.,0.,0.,0.,0.,0.])
 for i in times.size():
  var ring=[]
  var mid=Vector3.ZERO
  for j in n:
   var angle=TAU*j/n
   var u=sin(angle)
   var v=cos(angle)
   var outside=(s*u+1.)*.5
   var opening=length*lerpf(-.212,.005,smoothstep(.04,.987,outside))
   opening+=length*(.046 if g.p.female else .017)*maxf(0.,v)
   opening-=length*.061*maxf(0.,-v)
   var y=times[i]
   if i>=steps:
    var end=rows[-1][0]
    y=[lerpf(start,opening,.39),lerpf(start,opening,.74),opening,opening+.018,
     lerpf(opening+.018,end,.39),lerpf(opening+.018,end,.74),end][i-steps]
   var k=1
   while k<rows.size()-1 and y>rows[k][0]:k+=1
   var a=rows[k-1]
   var b=rows[k]
   var t=inverse_lerp(a[0],b[0],y)
   var x=lerpf(a[1],b[1],t)*u+lerpf(a[4] if a.size()>4 else 0.,b[4] if b.size()>4 else 0.,t)
   var z=lerpf(a[2],b[2],t)*v+lerpf(a[3] if a.size()>3 else 0.,b[3] if b.size()>3 else 0.,t)
   var point=Vector3(x,y,z)
   ring.append(point)
   mid+=point/n
  var tone=skin
  if i==steps+3:tone=EDGE.srgb_to_linear()
  if i>steps+3:tone=CLOTH.srgb_to_linear()
  if i==0:g.cap(ring,mid,tone,Vector3.DOWN)
  else:g.link(prev,ring,(old+mid)*.5,tone)
  old=mid
  prev=ring
 g.cap(prev,old,CLOTH.srgb_to_linear(),Vector3.UP)
 if g.p.race!="olongr":g.soften(first,.76)
