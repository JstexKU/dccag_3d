extends RefCounted

# Eye-cut profiles: rest height, arch rise, apex, tail height, thickness.
const BROW_PROFILES=[
 [0.,.019,.59,-.004,1.],
 [.002,.023,.64,.001,.91],
 [-.003,.012,.55,-.006,1.08],
 [.005,.020,.54,-.009,.94]]

static func demon_tilt(f):
 return (.021 if f.female else .018)+[0.,.006,-.005,-.009][f.p.v[12]]

static func brow(f,s,tilt,dark):
 var demon=f.p.race=="demonkin"
 var dwarf=f.p.race=="dwarf"
 var profile=BROW_PROFILES[f.p.v[12]]
 var lower=[]
 var bevel=[]
 var crest=[]
 var upper=[]
 var base=f.p.hair.darkened(.50).lerp(dark,.38)
 var start=f.g.vertices.size()
 var inner=.139 if dwarf else .171
 var length=.683 if dwarf else .61
 var steps=16 if demon else 18
 if demon:
  inner=.15
  length=.655
  base=base.lerp(dark,.46)
 for i in range(steps+1):
  var t=float(i)/steps
  var x=s*f.w*(inner+length*t)
  var slant=s*.006*(1.-smoothstep(.0,.17,t))
  var peak=profile[2]
  var rise=profile[1]*(1.18 if f.female else .94)
  var y=f.orbit+(.068 if f.female else .063)+profile[0]
  if dwarf:
   y-=.003 if f.female else .006
   rise*=1.16 if f.female else .87
   peak+=.038
  if demon:
   y+=.024*t-(.001 if f.female else .003)
   peak+=.04
   rise*=1.24
  if t<=peak:
   y+=rise*sin(.5*PI*t/peak)
  else:
   var tail=(t-peak)/(1.-peak)
   y+=lerpf(rise,profile[3],tail*tail*(2.-tail))
  y+=tilt*(t-.35)*.72+.0015*s*sin(PI*t)
  if dwarf and f.female:
   # Lift the outer third of the arch, tapering into both fixed ends.
   var lift=.009*exp(-pow((t-.55)/.192,2.))-.003*exp(-pow((t-.25)/.124,2.))
   y+=lift*smoothstep(.12,.22,t)*(1.-smoothstep(.59,.755,t))
  elif dwarf:
   # The inner end sits low against the nasal root, lifting at the arch.
   y+=(.006*sin(PI*t)-.011*(1.-smoothstep(.12,.433,t)))*smoothstep(.14,.245,t)*(1.-smoothstep(.44,.657,t))
  var root=smoothstep(0.,.165,t)
  var width=(.024 if f.female else .031)*profile[4]
  if dwarf:width*=1.23 if f.female else 1.46
  width*=(.22+.78*root)*(1.-.24*t-.70*pow(t,2.65))
  # Clear the sharp change of slope over the medial orbital rim.
  var edge=.0028+.0021*(1.-smoothstep(.19,.42,t))
  if dwarf:edge+=.003
  if demon:edge+=.0012+.0011*exp(-pow((t-.31)/.164,2.))
  lower.append(f.surface(x-slant,y-width*.53,edge))
  bevel.append(f.surface(x-slant*.55,y-width*.29,edge+.086*width))
  crest.append(f.surface(x+slant*.25,y+.13*width,edge+.154*width))
  upper.append(f.surface(x+slant,y+width*.47,edge))
 var first_index=f.g.indices.size()
 f.g.ribbon(lower,bevel,base.darkened(.13))
 f.g.ribbon(bevel,crest,base)
 f.g.ribbon(crest,upper,base.lerp(f.p.hair,.054 if demon else .16))
 if dwarf and f.female:fit_brow_tail(f,start,first_index)
 for i in range(start,f.g.vertices.size()):
  var u=(absf(f.g.vertices[i].x)/f.w-inner)/length
  var fade=.27*(1.-smoothstep(.0,.18,u))+.17*smoothstep(.85,1.,u)
  f.g.colours[i]=f.g.colours[i].lerp(f.skin,fade)
 f.g.soften(start,.739)

# Near the temple the outer rim dips below the centre of its row.
# Reproject missed samples after tessellation to preserve the original
# diagonal and vertex layout. Rebuild normals before smoothing the brow.
static func fit_brow_tail(f,start,first_index):
 var g=f.g
 var moved={}
 for i in range(start,g.vertices.size()):
  var v=g.vertices[i]
  if not is_equal_approx(v.z,.21):continue
  g.vertices[i]=f.surface(v.x,v.y,.0058,true)
  moved[i]=true
 if moved.is_empty():return
 for i in range(first_index,g.indices.size(),3):
  var a=g.indices[i]
  var b=g.indices[i+1]
  var c=g.indices[i+2]
  if not (a in moved or b in moved or c in moved):continue
  var normal=(g.vertices[c]-g.vertices[a]).cross(g.vertices[b]-g.vertices[a]).normalized()
  for k in [a,b,c]:g.normals[k]=normal

# Build across the midline so the tubercle and the lower lip share
# continuous normals. At each end all rows meet in a single corner.
static func lips(f,s):
 var dwarf=f.p.race=="dwarf"
 var demon=f.p.race=="demonkin"
 if s<0:return
 var span=f.w*(.377 if f.female else .39)
 var scale=.98 if f.female else .81
 if dwarf:
  span=f.w*(.359 if f.female else .377)
  scale*=.95 if f.female else 1.07
 var rose=f.skin.lerp(f.skin*Color(.898,.336,.411),.746 if f.female else .478)
 if demon:
  rose=f.skin.lerp(f.p.ink,.52 if f.female else .33)
  span=f.w*(.38 if f.female else .389)
 var steps=9 if demon else 12
 var seam=f.p.ink.lerp(rose,.255)
 var tones=[f.skin.lerp(rose,.23),rose,rose.darkened(.09),rose.darkened(.31),
  seam,seam,rose.darkened(.12),rose,rose.lerp(f.skin,.16),f.skin.lerp(rose,.22)]
 var first=f.g.vertices.size()
 var previous=[]
 var tints={}
 for i in tones.size():
  var row=[]
  for j in range(-steps,steps+1):
   var u=absf(j)/steps
   var center=exp(-pow(u/.232,2.))
   var bow=exp(-pow((u-.264)/.177,2.))
   var corner=smoothstep(.71,1.,u)
   var taper=(1.-u*u*u)*(1.-.46*corner)
   var y=.172+(.002*bow-.0018*center-.003*sin(PI*u))*taper+.001*corner
   if demon:y+=.003*smoothstep(.48,1.,u)-.001*bow
   if dwarf:y+=.002*center-.001*corner
   if dwarf and not f.female:
    y+=(.0007*bow-.002*smoothstep(.35,.68,u))*(1.-smoothstep(.53,.73,u))
   var top=(.022+.007*bow-.012*u)*taper
   var bottom=(.035-.018*u*u)*taper
   if dwarf and f.female:
    # Paired upper peaks and a broad lower cushion, easing into the corners.
    top*=1.+.146*bow+.075*center
    bottom*=1.+.16*(1.-smoothstep(.33,.72,u))
    y+=.003*smoothstep(.42,.93,u)-.002*center
   elif dwarf:
    top*=1.+.105*(1.-smoothstep(.38,.57,u))
    bottom*=1.+.145*(1.-smoothstep(.38,.57,u))
   var height=[top,top*.76,top*.45,top*.18,.0018*taper,-.0024*taper,
    -bottom*.26,-bottom*.52,-bottom*.79,-bottom][i]
   var projection=[.0,.008,.013,.011,.006,.005,.011,.015,.011,.0][i]
   var volume=1.+(.16*center if i<5 else .10*bow)
   if dwarf:volume*=1.19-.11*corner
   var point=f.surface(span*j/12.,y+height*scale,.0019+projection*volume*scale*taper)
   row.append(point)
   tints[point]=tones[i].lerp(f.skin,corner*(.73 if i in [4,5] else .95))
  if previous:f.g.ribbon(previous,row,rose)
  previous=row
 for i in range(first,f.g.vertices.size()):f.g.colours[i]=tints[f.g.vertices[i]]
 f.g.soften(first,.864)

static func eye(f,s,tilt,gaze):
 var demon=f.p.race=="demonkin"
 var dwarf=f.p.race=="dwarf"
 var kind=f.p.v[12]
 var center=f.w*(.427 if f.female else .419)
 var span=f.w*(.226 if f.female else .228)
 var height=(.026 if f.female else .022)*[1.,.959,.86,1.127][kind]
 if dwarf:
  center=f.w*.412
  span=f.w*(.209 if f.female else .204)
  height*=1.025 if f.female else .953
 if demon:
  center=f.w*.432
  span=f.w*(.241 if f.female else .233)
  height*=1.104
 var heavy=dwarf and not f.female
 var lift=height*.24*gaze.y
 var ink=f.p.ink.darkened(.448)
 var lid=f.skin.lerp(f.flush,.419)
 var lash=ink.lerp(f.p.hair,.126)
 var sclera=Color("f1e7de").srgb_to_linear().lerp(f.skin,.198)
 if demon:
  sclera=f.p.eye.darkened(.762)
  lash=ink.darkened(.16)
  lid=f.skin.lerp(f.shade,.165)
 var strips=[]
 for i in 11:strips.append([])
 var first=f.g.vertices.size()
 var motion={}
 var half=8 if demon else 12
 for i in range(2*half+1):
  var t=float(i-half)/half
  var x=s*(center+span*t)
  var y=f.orbit+tilt*t
  var u=1.-t*t
  var top=u*(height*(1.-.21*t)+lift)
  var low=u*(height*(.706+.203*t)-lift*.36)
  var z=f.surface(x,y,.004+.017*u).z
  var line=(.0012+.007*u+.0035*smoothstep(.0,.8,t)*(1.-smoothstep(.76,1.,t)))*(1.015 if f.female else .793)
  if dwarf and f.female:
   line+=.005*u*smoothstep(-.46,.63,t)
  if demon:
   line+=(.007 if f.female else .003)*u*smoothstep(-.44,.55,t)+.004*smoothstep(.68,1.,t)
  var closure=y-.010*u*(1.-.17*t)
  var roll=.003+.011*u
  if heavy:roll+=.002*u
  var upper=y+top+line
  var lower=y-low-.0027
  var section=[
   f.surface(x,upper+roll+.014*u+.006,.0016),
   f.surface(x,upper+roll+.008*u+.004,.0043),
   Vector3(x,upper+roll,z+.002),
   Vector3(x,upper,z+.003),
   Vector3(x,y+top,z+.002),
   Vector3(x,y,z+.002+.0007*u),
   Vector3(x,y-low,z+.002),
   Vector3(x,lower,z+.002),
   Vector3(x,lower-.003-.008*u,z+.001),
   f.surface(x,lower-.007-.017*u,.003),
   f.surface(x,lower-.013-.025*u,.001)]
  for k in strips.size():strips[k].append(section[k])
  motion[section[3]]=Vector2(2.,closure+.0015+.003*u)
  motion[section[4]]=Vector2(2.,closure-.0012)
  motion[section[6]]=Vector2(2.,closure+.001)
  motion[section[7]]=Vector2(2.,closure-.0016-.0014*u)
 var shades=[lid.lerp(f.shade,.49),lid.lerp(f.shade,.16),lid,lash,
  sclera.darkened(.216),sclera,lid.lerp(ink,.329),lid,lid.lerp(f.shade,.121),f.skin]
 for i in shades.size():
  var start=f.g.vertices.size()
  f.g.ribbon(strips[i],strips[i+1],shades[i])
  for k in range(start,f.g.vertices.size()):
   var v=f.g.vertices[k]
   if i in [4,5]:
    var t=(s*v.x-center)/span
    var duct=smoothstep(.78,.97,-t)
    var white=shades[i].lerp(f.flush,.48*pow(absf(t),3.))
    if demon:
     f.g.colours[k]=shades[i].lerp(ink,.62*pow(absf(t),3.))
    else:f.g.colours[k]=white.lerp(f.flush.lerp(ink,.22),duct)
    f.g.uv[k]=Vector2(1.,v.y)
   elif motion.has(v):f.g.uv[k]=motion[v]
 f.g.soften(first,.694)
 if demon:
  # Carry a single tapered lash to the temple. Its inner edge follows the lid.
  var corner=strips[4][-1]
  var tip=f.surface(corner.x+s*f.w*(.081 if f.female else .056),corner.y+(.016 if f.female else .011),.006)
  var start=f.g.vertices.size()
  f.g.face(strips[3][-1],corner,tip,lash,Vector3.BACK)
  for k in range(start,f.g.vertices.size()):
   var v=f.g.vertices[k]
   if motion.has(v):f.g.uv[k]=motion[v]
 var iris=(.033 if f.female else .031)*[1.,.953,.931,1.027][kind]
 if dwarf:iris*=1.158 if f.female else 1.16
 # Follow the slope of each socket. Keep the pupil inside the narrowest cut.
 var offset=s*gaze.x*span*.31
 var aim_y=f.orbit+tilt*offset/span+height*(.105+.45*gaze.y)
 var disc=f.g.vertices.size()
 for layer in 3:
  var above=[]
  var below=[]
  var radius=iris*[1.,.883,.428][layer]
  var start=f.g.vertices.size()
  var samples=8 if demon else 10
  var slit=demon and layer==2
  var rx=iris*[.176,.148,.124,.222][kind] if slit else radius
  for i in range(2*samples+1):
   var u=float(i-samples)/samples if demon else (i-10.)*.1
   var dx=offset+rx*u
   var t=dx/span
   var x=s*(center+dx)
   var y=f.orbit+tilt*t
   var dy=radius*sqrt(maxf(.0,1.001-u*u))
   if slit:dy=iris*.81*(1.-.94*pow(absf(u),1.37))
   var u_lid=1.-t*t
   var z=f.surface(x,y,.0067+.017*(1.-t*t)+.00092*layer).z
   var ceiling=y+u_lid*(height*(1.-.21*t)+lift)
   var floor_y=y-u_lid*(height*(.706+.203*t)-lift*.36)
   var hi=clampf(aim_y+dy,floor_y+.0004,ceiling)
   var lo=clampf(aim_y-dy,floor_y,hi-.0004)
   above.append(Vector3(x,hi,z))
   below.append(Vector3(x,lo,z))
  f.g.ribbon(below,above,ink)
  if layer==1:
   for i in range(start,f.g.vertices.size()):
    var v=f.g.vertices[i]
    var t=clampf((f.orbit-v.y)/height*.573+.561,0.,1.)
    if demon:
     f.g.colours[i]=f.p.eye.darkened(.53).lerp(f.p.eye.lerp(Color.WHITE,.105),t)
    else:f.g.colours[i]=f.p.eye.darkened(.824).lerp(f.p.eye.lerp(Color.WHITE,.067),t)
 var x=s*(center+offset)-.009
 var t=(s*x-center)/span
 var rim=f.orbit+tilt*t+(1.-t*t)*(height*(1.-.21*t)+lift)
 var spark=Vector3(x,minf(aim_y+.006,rim-.0045),f.surface(x,f.orbit+tilt*t,.009+.017*(1.-t*t)).z)
 var r=.004
 f.g.shield([spark+Vector3.UP*r,spark+Vector3.RIGHT*r,spark-Vector3.UP*r,spark-Vector3.RIGHT*r],
  spark+Vector3.BACK*.0006,Color.WHITE)
 for i in range(disc,f.g.vertices.size()):f.g.uv[i]=Vector2(1.,f.g.vertices[i].y)
 brow(f,s,tilt,ink)

# Fit the open root inside the temple. Keep the helix, concha and tragus
# on the same surface so the inner folds remain attached in profile.
static func ear(f,s):
 var dwarf=f.p.race=="dwarf"
 const Pinna=preload("res://anatomy/human_ear_data.gd")
 var first=f.g.vertices.size()
 var scale=.00281 if f.female else .00297
 for i in range(0,Pinna.POINTS.size(),4):
  var outward=(Pinna.POINTS[i]*.01-101.)*scale
  var up=(Pinna.POINTS[i+1]*.01-157.)*scale
  var front=(Pinna.POINTS[i+2]*.01-20.)*scale
  # Lift the anterior root out of the temple, retaining a recessed bowl.
  var root=smoothstep(-.074,.042,front)*(1.-smoothstep(.072,.096,front))
  var bowl=exp(-pow((front-.013)/.037,2.)-pow((up+.004)/.049,2.))
  var fold=exp(-pow((front+.024-.39*up)/.019,2.)-pow((up-.018)/.067,2.))
  outward+=.027*root+.009*fold-.006*bowl
  # Round the inner lobe into the root instead of exposing a pointed lip.
  var lobe=1.-smoothstep(-.131,-.073,up)
  var inner=1.-smoothstep(.0,.051,outward)
  up+=lobe*(.004+.012*inner+.009*smoothstep(.018,.056,front))
  outward-=lobe*(.009*inner+.013*smoothstep(.024,.067,front))
  front-=.009*lobe*smoothstep(.023,.055,front)
  if Pinna.POINTS[i+3]:outward=minf(outward-.014,-.047-.038*(1.-smoothstep(-.124,-.06,up)))
  var origin=.431
  if dwarf:
   origin=.414
   outward*=1.22 if outward>0. else 1.08
   var crown=smoothstep(.045,.137,up)
   up*=.916-.074*crown
   outward-=.014*crown*smoothstep(.023,.104,outward)
   front=front*1.14-.083*up
  f.g.vertices.append(Vector3(s*(f.w+outward),origin+up,-.039+front))
  f.g.colours.append(f.skin.lerp(f.flush,.48+.4*bowl))
  f.g.normals.append(Vector3.ZERO)
  f.g.uv.append(Vector2.ZERO)
 if dwarf:relax_pinna(f.g,first,Pinna)
 preload("res://anatomy/indexed_surface.gd").build_faces(f.g,Pinna.TRIANGLES,s<0,first)

# Average on the existing triangle graph, pinning the temple seam.
static func relax_pinna(g,first,pinna):
 var count=g.vertices.size()-first
 var sums=PackedVector3Array()
 var degree=PackedInt32Array()
 sums.resize(count)
 degree.resize(count)
 for i in range(0,pinna.TRIANGLES.size(),3):
  for k in 3:
   var index=pinna.TRIANGLES[i+k]
   sums[index]+=g.vertices[first+pinna.TRIANGLES[i+(k+1)%3]]
   degree[index]+=1
 for i in count:
  if pinna.POINTS[4*i+3] or not degree[i]:continue
  var v=g.vertices[first+i]
  var weight=.23+.22*smoothstep(.455,.521,v.y)
  g.vertices[first+i]=v.lerp(sums[i]/degree[i],weight)
