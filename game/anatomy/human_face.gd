extends "res://anatomy/humanoid_face.gd"

# Project the arch onto the changing forehead slope. The bottom of the
# eyebrow and the fine outer tail follow the skin.
func brow(s,tilt,dark):
 var lower=[]
 var bevel=[]
 var crest=[]
 var upper=[]
 var base=p.hair.darkened(.618).lerp(dark,.493)
 var start=g.vertices.size()
 for i in 19:
  var t=i/18.
  var x=s*w*(.158+.643*t)
  var arch=sin(PI*pow(t,1.31))
  var y=orbit+(.071 if female else .059)+(.031 if female else .023)*arch
  y+=tilt*(t-.4)+.003*s*arch+.01*t-.016*smoothstep(.66,1.,t)
  var width=(.024 if female else .032)*(.235+.765*smoothstep(.0,.163,t))
  width*=1.-.946*pow(t,1.78)
  lower.append(surface(x,y-width*.53,.004))
  bevel.append(surface(x,y-width*.266,.006+.065*width))
  upper.append(surface(x,y+width*.47,.0048))
  crest.append(surface(x,y+.045*width,.0056+.142*width))
 g.ribbon(lower,bevel,base.darkened(.143))
 g.ribbon(bevel,crest,base)
 g.ribbon(crest,upper,base.lerp(p.hair,.116))
 g.soften(start,.739)

# The lip seam changes direction under the paired peaks of the upper lip.
# Rows converge on a single corner on each side of the mouth.
func lips(s):
 var span=w*(.382 if female else .397)
 var scale=1.01 if female else .826
 var rose=skin.lerp(skin*Color(.898,.336,.411),.826 if female else .508)
 var seam=p.ink.lerp(rose,.321)
 var colors=[rose.lerp(skin,.21),rose,rose.darkened(.26),seam,
  rose.darkened(.14),rose.lerp(skin,.211),rose.lerp(skin,.317),rose.darkened(.059)]
 var old=[]
 var start=g.vertices.size()
 for i in 9:
  var row=[]
  for j in 13:
   var u=j/12.
   var curve=1.-u*u
   var bow=exp(-pow((u-.243)/.181,2.))
   var y=.172+.006*u*u-.003*sin(PI*u)
   var top=(.022+.01*bow-.014*u)*curve
   var bottom=(.039-.016*u*u)*curve
   var height=[top,top*.68,top*.337,.002*curve,-.005*curve,-bottom*.303,
    -bottom*.566,-bottom*.81,-bottom][i]
   var d=[.001,.012,.017,.013,.01,.015,.019,.014,.001][i]*scale
   row.append(surface(s*span*u,y+scale*height,.0014+d*curve))
  if old:g.ribbon(old,row,colors[i-1])
  old=row
 g.soften(start,.773)

# Keep the iris at its natural radius while the lids travel over it. UV.x
# follows the existing export and studio convention. Only the two mobile
# lid boundaries use the forward displacement of the Blink morph.
func eye(s):
 var kind=p.v[12]
 var center=w*(.427 if female else .419)
 var span=w*(.226 if female else .228)
 var height=(.026 if female else .022)*[1.,.959,.86,1.127][kind]
 var tilt=(.011 if female else .007)+[0.,.006,-.004,-.007][kind]
 var ink=p.ink.darkened(.448)
 var lid=skin.lerp(flush,.419)
 var lash=ink.lerp(p.hair,.126)
 var sclera=Color("f1e7de").srgb_to_linear().lerp(skin,.198)
 var strips=[]
 for i in 11:strips.append([])
 var first=g.vertices.size()
 var motion={}
 for i in 25:
  var t=(i-12.)/12.
  var x=s*(center+span*t)
  var y=orbit+tilt*t
  var u=1.-t*t
  var top=height*u*(1.-.21*t)
  var low=height*u*(.706+.203*t)
  var z=surface(x,y,.004+.017*u).z
  var line=(.0012+.007*u+.0035*smoothstep(.0,.8,t)*(1.-smoothstep(.76,1.,t)))*(1.015 if female else .793)
  var closure=y-.006*u
  var roll=.004+.009*u
  var upper=y+top+line
  var lower=y-low-.0027
  var section=[
   surface(x,upper+roll+.014*u+.006,.0016),
   surface(x,upper+roll+.008*u+.004,.0043),
   Vector3(x,upper+roll,z+.002),
   Vector3(x,upper,z+.003),
   Vector3(x,y+top,z+.002),
   Vector3(x,y,z+.002+.0007*u),
   Vector3(x,y-low,z+.002),
   Vector3(x,lower,z+.002),
   Vector3(x,lower-.003-.008*u,z+.001),
   surface(x,lower-.007-.017*u,.003),
   surface(x,lower-.013-.025*u,.001)]
  for k in strips.size():strips[k].append(section[k])
  motion[section[3]]=Vector2(2.,closure+.005)
  motion[section[4]]=Vector2(2.,closure-.0015)
  motion[section[6]]=Vector2(2.,closure+.001)
  motion[section[7]]=Vector2(2.,closure-.003)
 var shades=[lid.lerp(shade,.443),lid.lerp(shade,.222),lid,lash,
  sclera.darkened(.216),sclera,lid.lerp(ink,.329),lid,lid.lerp(shade,.121),skin]
 for i in shades.size():
  var start=g.vertices.size()
  g.ribbon(strips[i],strips[i+1],shades[i])
  for k in range(start,g.vertices.size()):
   var v=g.vertices[k]
   if i in [4,5]:
    var t=(s*v.x-center)/span
    g.colours[k]=shades[i].lerp(flush,.51*pow(absf(t),3.))
    g.uv[k]=Vector2(1.,v.y)
   elif motion.has(v):g.uv[k]=motion[v]
 g.soften(first,.694)
 var iris=(.033 if female else .031)*[1.,.953,.931,1.027][kind]
 var disc=g.vertices.size()
 for layer in 3:
  var above=[]
  var below=[]
  var radius=iris*[1.,.883,.428][layer]
  var start=g.vertices.size()
  for i in 21:
   var u=(i-10.)*.1
   var dx=radius*u
   var t=dx/span
   var x=s*(center+dx)
   var y=orbit+tilt*t
   var dy=radius*sqrt(maxf(.0,1.001-u*u))
   var h=height*(1.-t*t)
   var z=surface(x,y,.0067+.017*(1.-t*t)+.00092*layer).z
   above.append(Vector3(x,minf(y+h*(1.-.21*t),orbit+.004+dy),z))
   below.append(Vector3(x,maxf(y-h*(.706+.203*t),orbit+.004-dy),z))
  g.ribbon(below,above,ink)
  if layer==1:
   for i in range(start,g.vertices.size()):
    var v=g.vertices[i]
    var t=clampf((orbit-v.y)/height*.573+.561,0.,1.)
    g.colours[i]=p.eye.darkened(.824).lerp(p.eye.lerp(Color.WHITE,.067),t)
 var x=s*center-.009
 var spark=Vector3(x,orbit+.009,surface(x,orbit-s*.009/span*tilt,.026).z)
 var r=.004
 g.shield([spark+Vector3.UP*r,spark+Vector3.RIGHT*r,spark-Vector3.UP*r,spark-Vector3.RIGHT*r],
  spark+Vector3.BACK*.0006,Color.WHITE)
 for i in range(disc,g.vertices.size()):g.uv[i]=Vector2(1.,g.vertices[i].y)
 brow(s,tilt,ink)
