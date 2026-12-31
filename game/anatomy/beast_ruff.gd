extends RefCounted

# Each band runs from the zygoma towards the back of the jaw.
# Relative lengths of the four tufts, sweep angle and jaw flare.
const PROFILE=[
 [[.45,1.01,.71,.64],.149,.049],
 [[.19,.46,.32,.19],.091,.02],
 [[.56,1.16,.63,.36],.048,.019],
 [[.45,.92,.72,1.06],.195,.073]
]

static func build(f,s):
 var g=f.g
 var start=g.vertices.size()
 var profile=PROFILE[f.p.ear]
 var old=[]
 for j in 17:
  var u=[0.,.042,.105,.174,.228,.268,.359,.452,.499,.537,.622,.71,.769,.831,.911,.963,1.][j]
  var arch=sin(PI*u)
  var i=mini(j/4,3)
  var ridge=[0.,.32,1.,.51][j%4]
  var length=profile[0][i]*ridge
  var flow=profile[1]*(.23+1.16*u)
  var y=.445-.314*u
  var x=.54+.128*arch-.187*u
  var z=.238+.061*arch-.069*u
  var end_x=x+.512+profile[2]*arch+length*(.316-.014*u)-.122*pow(u,7.)
  var end_z=-.009-.057*u-.16*length
  var ring=[]
  # Tangent distance, depth away from the skull, lift.
  for row in [[0.,0.,0.],[.26,.063,.011],[.58,.079-.009*ridge,.009],
   [.84,.029-.009*ridge,.0],[1.,0.,0.],[.67,-.075,0.],[.25,-.139,0.],[0.,-.114,0.]]:
   var t=row[0]
   var offset=row[1]
   var reach=lerpf(x,end_x,t)+offset*1.52-.41*length*t*(1.-t)
   var h=y+row[2]-flow*(.48+.52*length)*t*t
   var depth=lerpf(z,end_z,t)+offset+.249*length*t*(1.-t)
   if offset<0.:
    depth-=arch*[.139,.087,.134,.123][f.p.ear]*smoothstep(.0,.075,-offset)
    reach+=.019*arch*smoothstep(.0,.075,-offset)
   ring.append(Vector3(s*f.w*reach,h,depth))
  var tint=f.skin.lerp(f.undercoat,.76*smoothstep(.04,.77,u))
  var mid=ring[2].lerp(ring[5],.52)
  if old:
   for k in 8:
    var a=old[k-1]
    var b=old[k]
    var c=ring[k]
    var d=ring[k-1]
    g.face(a,b,c,f.skin.lerp(tint,[.0,.22,.79,1.,1.,.87,.52,.12][k]),(b-a).cross(c-a)*-s,d)
  else:g.cap(ring,mid,tint,Vector3.UP)
  if j==16:g.cap(ring,mid,tint,Vector3.DOWN)
  old=ring
 g.soften(start,.82)
