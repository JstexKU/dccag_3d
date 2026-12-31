extends RefCounted

# A continuous section sweeps from the embedded root to the point.
# Distance along the pinna, lower and upper margins, share of tip rise.
const SECTIONS=[
 [-.10,-.029,.053,0.],[-.04,-.048,.072,0.],[.0,-.069,.086,0.],
 [.045,-.091,.098,0.],[.09,-.105,.106,0.],[.135,-.109,.112,0.],
 [.18,-.104,.115,.008],[.225,-.091,.116,.024],[.27,-.071,.115,.049],
 [.315,-.048,.112,.082],[.36,-.032,.107,.127],[.415,-.021,.099,.19],
 [.49,-.014,.086,.286],[.58,-.012,.071,.41],[.68,-.011,.055,.55],
 [.78,-.009,.039,.693],[.87,-.007,.023,.82],[.94,-.004,.011,.92],
 [.979,-.002,.004,.974]]
# Lower edge, front of the bowl, rolled upper edge, convex reverse.
const FRONT=[.0,.026,.067,.123,.19,.26,.33,.40,.47,.54,.61,.68,.75,.812,.867,.91,.95,.982,1.]
const BACK=[.964,.86,.69,.5,.31,.14,.036]

static func bell(v,center,radius):
 return exp(-pow((v-center)/radius,2.))

static func add(g,point,tint):
 g.vertices.append(point)
 g.normals.append(Vector3.ZERO)
 g.colours.append(tint)
 g.uv.append(Vector2.ZERO)

static func build(g,p,s,w):
 var style=p.ear
 var base=Vector3(s*(w-.027),.435,.065)
 var tip=Vector3(s*(w+[.154,.218,.16,.127][style]),[.554,.61,.685,.574][style],-[.226,.306,.242,.383][style])
 var axis=tip-base
 var outward=Vector3(-s*axis.z,0.,absf(axis.x)).normalized()
 var rose=p.skin*Color(1.,.72,.63)
 var first=g.vertices.size()
 var indices=PackedInt32Array()
 var sections=[]
 for i in SECTIONS.size():
  sections.append(SECTIONS[i])
  if i in [3,4,5,8,9]:
   var mid=[]
   for j in 4:
    mid.append(cubic_interpolate(SECTIONS[i][j],SECTIONS[i+1][j],SECTIONS[i-1][j],SECTIONS[i+2][j],.5))
   sections.append(mid)
 var size=FRONT.size()+BACK.size()
 var end=sections.size()*size
 for row in sections.size():
  var section=sections[row]
  var t=section[0]
  var bend=sin(PI*clampf(t,0.,1.))
  var origin=base+Vector3(axis.x*t,axis.y*section[3]+bend*[.002,-.009-.02*bell(t,.15,.173),.011,-.014][style],axis.z*t)
  var arch=.012*bend+.015*(1.-t)-.023*(1.-smoothstep(-.075,.115,t))
  var taper=1.-smoothstep(.26,1.,t)
  var thickness=minf(1.,(section[2]-section[1])/.138)*(.81 if style==3 else 1.)
  var active=smoothstep(-.05,.093,t)*taper
  for k in size:
   var front=k<FRONT.size()
   var h=FRONT[k] if front else BACK[k-FRONT.size()]
   var y=lerpf(section[1],section[2],h)
   var roundness=sqrt(maxf(0.,4.*h*(1.-h)))
   var depth=-.043*roundness+.009*active*bell(h,.63,.22)
   var tint=p.skin
   if front:
    var bowl=bell(t,.174,.108)*bell(h,.438,.206)
    var lobe=bell(t,.133,.123)*bell(h,.15,.164)
    var outer=bell(h,.944,.073)+.54*bell(h,.072,.089)
    # The antihelix rises behind the concha and divides into two crura.
    var stem=bell(t,.315-.146*bell(h,.185,.184),.073)*bell(h,.383,.226)
    var fork=bell(h,.542+.129*smoothstep(.285,.55,t),.071)*bell(t,.426,.197)
    var root=bell(h,.68,.082)*bell(t,.258,.063)
    var tragus=bell(t,.102,.048)*bell(h,.388,.092)
    depth=.032*roundness+active*(.043*outer+.022*lobe-.046*bowl+.041*stem+.029*fork+.026*root+.051*tragus)
    tint=p.skin.lerp(rose,active*(.25+.57*bowl+.16*lobe))
    tint=tint.darkened(.31*bowl*active)
   if k==0 or k==FRONT.size()-1:depth=0.
   add(g,origin+Vector3.UP*y+outward*(arch+depth*thickness),tint)
   var a=row*size+k
   var b=row*size+(k+1)%size
   if row>0:
    indices.append_array(PackedInt32Array([a-size,b-size,a,b-size,b,a]))
   else:
    indices.append_array(PackedInt32Array([end,b,a]))
   if row==sections.size()-1:indices.append_array(PackedInt32Array([end+1,a,b]))
 add(g,base+Vector3(-.12*axis.x,.011,-.12*axis.z),p.skin)
 add(g,tip,p.skin)
 preload("res://anatomy/indexed_surface.gd").build_faces(g,indices,s<0,first)
