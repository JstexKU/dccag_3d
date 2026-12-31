extends "res://anatomy/facets.gd"
# In head lengths, local to the same joints as the other races.
var hip
var elbow
var forearm_length
var socket
var knee_height
var p
var female
var skin
var joint_tone
const Wear=preload("res://anatomy/underwear.gd")
var leggings
var piping
var welts
var l
var shoulder

func _init(figure):
 centered_quads=true
 hip=figure.hip
 elbow=figure.elbow
 forearm_length=figure.forearm
 socket=figure.socket
 knee_height=figure.knee
 p=figure.p
 l=figure.length
 female=p.female
 shoulder=figure.breadth
 skin=p.skin
 joint_tone=skin.lerp(p.shade,.067 if p.race=="human" else .24)
 leggings=p.dyes[0]
 piping=p.dyes[1]
 welts=p.dyes[2]

func torso(head_frame=null):
 var a=p.pelvis*(1.094 if female else 1.029)
 var b=p.waist*(.971 if female else 1.01)
 var chest=shoulder*(.93 if female else .983)
 var d=(.429 if female else .485)*lerpf(1.,p.mass,.824)
 var neck=(.18 if female else .219)*lerpf(1.,p.muscle,.564)*lerpf(1.,p.mass,.41)
 var demon=p.race=="demonkin"
 if demon:
  # Narrow rib cage, stronger sternum and trapezius than the elf.
  d*=.943
  neck*=.937
  chest*=.982
 elif p.elf:
  d*=.919
  neck*=.88
  chest*=.974
 var pecs=p.bust if female else .085*p.muscle
 if p.elf and not female:pecs*=.842
 var waist_depth=d*(.773 if female else .812)*lerpf(1.,p.mass,1.336)
 # Y, breadth, anterior/posterior reach, centre of sternum or sacrum.
 # The neckline follows the clavicles. The last rows form the trapezius.
 var rows=[
  [-.223,a*.54,d*.502,d*.493,-.038],
  [-.093,a*.889,d*.758,d*.889,-.036],
  [.052*l,a,d*.891,d*1.076,-.041],
  [.119*l,lerpf(a,b,.203),d*.893,d*.907,-.014],
  [.195*l,lerpf(a,b,.519),waist_depth*1.139,d*.836,.006],
  [.206*l,lerpf(a,b,.59),waist_depth*1.125,d*.821,.006],
  [.235*l,lerpf(a,b,.726),waist_depth*1.083,d*.789,.006],
  [.244*l,lerpf(a,b,.764),waist_depth*1.043,d*.772,.006],
  [.334*l,b,waist_depth,waist_depth*.928,.018],
  [.437*l,lerpf(b,chest,.157),waist_depth*1.016,d*.849,.004],
  [.528*l,lerpf(b,chest,.431),d*.924,d*.904,-.014],
  [.599*l,chest*.871,d*.992,d*.966,-.008],
  [.65*l,chest*.935,d*1.01+pecs*.693,d*1.001,-.008],
  [.735*l,chest,d*1.035+pecs,d*1.031,-.01],
  [.826*l,chest,d*1.011+pecs*.584,d*.943,-.021],
  [.899*l,shoulder*.974,d*.926+pecs*.178,d*.833,-.027],
  [.946*l,shoulder*.973,d*.857,d*.755,-.033],
  [.959*l,shoulder*.971,d*.846,d*.731,-.033],
  [l+.021,shoulder*.92,d*.738,d*.689,-.03],
  [l+.107,shoulder*.812,d*.636,d*.634,-.032],
  [l+.181,shoulder*.625,d*.511,d*.587,-.027]]
 if female:
  rows[12][2]+=pecs*.088
  rows[14][2]+=pecs*.071
 if p.shared_anatomy or demon:preload("res://anatomy/human_form.gd").trunk_rows(p,rows,d,pecs)
 # Spread the added projection across adjacent sections on narrow rib cages.
 var spread=smoothstep(.55,1.05,pecs/d) if female else 0.
 if spread>0.:
  rows[11][2]+=pecs*.052*spread
  rows[12][2]+=pecs*.091*spread
  rows[13][2]-=pecs*.058*spread
  rows[14][2]+=pecs*.073*spread
 var prev=[]
 var old=Vector3.ZERO
 var dorsal=[]
 var first=vertices.size()
 var sides=48
 for i in rows.size():
  var row=rows[i]
  var ring=[]
  var mid=Vector3(0,row[0],row[4])
  for k in sides:
   var theta=k*TAU/sides
   var u=sin(theta)
   var v=cos(theta)
   var x=signf(u)*pow(absf(u),.923)*row[1]
   var y=row[0]
   var z=signf(v)*pow(absf(v),.851)*(row[2] if v>0 else row[3])+row[4]
   var side=absf(u)
   var ridge=sin(PI*side)
   if v<0:
    # Paired shoulder blades and the lumbar curve flank the spine.
    var back=smoothstep(.471,.712,y/l)*(1.-smoothstep(.856,.974,y/l))
    z-=ridge*(back*(.086 if p.elf else .121)*p.muscle+.027*maxf(0.,1.-y*.97))*absf(v)
    z+=.038*exp(-side*7.)*smoothstep(.163,.443,y/l)*(1.-smoothstep(.91,1.06,y/l))
    if i<4:z-=.064*ridge
    if i in [13,14,15]:y+=.114*absf(.596-side)
    if i>=15 and i<=20:
     var blade=exp(-pow((side-.509)/.231,2.))
     z-=blade*[.012,.025,.031,.042,.032,.011][i-15]*p.muscle
     y+=side*side*[.0,.019,.018,.024,.021,.0][i-15]
     y+=[.0,.0,.0,.014,.04,.039][i-15]*(1.-side)
   else:
    # Sternum, lower rib margin and the planes of the external obliques.
    if i>=11 and i<=15:
     var relief=[.012,.077,.102,.069,.021][i-11]
     if female:
      # Project the two front panels separately and soften the underbust.
      z+=relief*(1.34*ridge-.47)*v
      y-=.047*ridge if i in [12,13] else 0.
     else:z+=relief*(ridge-.375)*p.muscle
     if i in [11,12]:y+=.17*absf(.481-side)
    if i>=8 and i<=11:
     y-=.053*v*v
    if i>=15 and i<=20:
     # The notch between the collar bones sits below the acromion.
     var notch=exp(-side*6.)
     y+=side*side*[.049,.081,.082,.046,.017,-.015][i-15]
     y-=v*v*[.11,.183,.182,.098,.067,.039][i-15]
     y-=notch*[.0,.04,.041,.045,.072,.036][i-15]
     z+=ridge*[.0,.012,.013,.002,.081,.009][i-15]*p.muscle
     z-=notch*[.0,.0,.0,.011,.036,.012][i-15]
    if i==20:
     # A matched pair of neck muscles runs from sternum to mastoid.
     var cord=exp(-pow((side-.231)/.204,2.))
     z+=.032*cord*p.muscle
     y+=.041*ridge
   if i>=3 and i<=8:y-=.042*v*absf(v)
   if i>=16 and i<=20:
    x*=1.+[.016,.031,.074,.148,.315][i-16]
    if i in [19,20]:y+=.014*side
    if i==20:y+=.034*(1.-side)-.019*side*side
    if i==19:y-=.009*side
   if i==20 and v>0:y+=.018*ridge
   var point=Vector3(x,y,z)
   if p.shared_anatomy or demon:point=preload("res://anatomy/human_form.gd").torso(p,i,point,side,v)
   ring.append(p.Shape.trunk(p,point,u,v,l))
  # Sample the back beside the spine so each pair follows build and sex.
  if demon and i>=13 and i<=18:
   var k=floori(ring.size()*.48) # Just lateral to the dorsal midline.
   var level=l-.36+.18*dorsal.size()
   if dorsal.size()<3 and prev[k].y<=level and level<=ring[k].y:
    dorsal.append(prev[k].lerp(ring[k],inverse_lerp(prev[k].y,ring[k].y,level)))
  if i==0:cap(ring,mid,leggings,Vector3.DOWN)
  elif p.v[19]==4 and female and i>=8 and i<=10:Wear.corset(self,prev,ring,(old+mid)*.5)
  elif i==6 and p.v[19] in [2,4]:Wear.braid(self,prev,ring,(old+mid)*.5,welts)
  elif female and i in [11,15]:Wear.bodice(self,prev,ring,(old+mid)*.5,int(i==15))
  else:
   var tint=leggings if i<=4 or (female and i in [12,13,14]) else (welts if i<=7 else skin)
   if i in [5,7]:tint=piping
   # Round the fitted front between the existing anatomical landmarks.
   # Retain the original panel boundaries, neckline and shoulder sockets.
   var half=[]
   var center=old.lerp(mid,.5)
   if i in [9,12,13,14]:
    for k in sides:
     var point=prev[k].lerp(ring[k],.5)
     var angle=k*TAU/sides
     var side=absf(sin(angle))
     var forward=maxf(0.,cos(angle))
     var crest=sin(PI*side)
     if i==9:
      point.x*=.986
      point.z-=.009*forward
     else:
      var rise=.117 if i==14 else (.084 if i==13 else -.053)
      point.z+=pecs*rise*(1.-spread*.39)*forward*(.65+.74*crest)
      point.x*=1.006 if i!=12 else .991
     half.append(point)
   for k in sides:
    var color=tint
    var u=prev[k-1]
    var v=prev[k]
    var start=old
    if not half.is_empty():
     var outward=(u+v+half[k]+half[k-1])*.25-(old+center)*.5
     face(u,v,half[k],color,outward,half[k-1])
     u=half[k-1]
     v=half[k]
     start=center
    var out=(u+v+ring[k]+ring[k-1])*.25-(start+mid)*.5
    face(u,v,ring[k],color,out,ring[k-1])
  old=mid
  prev=ring
 preload("res://anatomy/neck.gd").build(self,p,l+.258,p.heads-hip-1.,neck,head_frame,prev,old)
 soften(first,.806)
 preload("res://anatomy/human_form.gd").sockets(self)
 for root in dorsal:
  for side in [-1,1]:
   var base=Vector3(side*root.x,root.y,root.z)
   lock(base+Vector3.BACK*.045,base+Vector3(0.,.065,-.076),
    base+Vector3(-side*.039,.152,-.128),.069,p.shade)
 return finish()

# Sections follow the muscle bellies as they shift around the bone. Each row
# has a lateral drift in addition to the anterior / posterior offset.
func volume(s,rows,colors,n=12,square=.951,strength=.661,profile=null):
 var start=vertices.size()
 for r in rows:
  if r.size()==5:r[4]*=s
 limb(rows,colors,28 if n==14 else 24,square,profile)
 soften(start,strength)

func section_profile(method:Callable,s,length):
 var gain=lerpf(.81,1.08,p.relief)*p.muscle*(.59 if female else 1.)
 if method==Sections.thigh:
  if p.race=="demonkin":return Sections.femoral.bind(s,length,gain,Sections.knee_radius(p),socket)
  if p.elf:gain*=.77
  return method.bind(s,length,gain,Sections.knee_radius(p))
 if p.elf:
  return method.bind(s,length,gain*.78,p.arm*(.782 if female else .805))
 return method.bind(s,length,gain,p.arm*(.766 if female else .837))

const Sections=preload("res://anatomy/limb_sections.gd")

func upper_arm(s):
 var u=p.arm
 var b=elbow
 var d=u*(1.234 if female else 1.296)
 if p.race=="human":
  u*=1.022 if female else 1.123
  d*=.963 if female else 1.039
 var hinge=skin.lerp(p.shade,.055) if p.elf or p.race=="demonkin" else joint_tone
 volume(s,[[-b-u*.756,u*.311,u*.346,-.012],[-b-u*.422,u*.678,u*.713,-.016,.005],
  [-b*.963,u*.805,u*.824,-.009,.008],[-b*.775,u*.853,u*.974,.019,-.009],
  [-b*.64,u*.967,u*1.146,.036,-.018],[-b*.504,u*1.011,u*1.187,.027,-.023],
  [-b*.384,u*1.031,u*1.093,-.012,-.018],[-b*.291,u*1.082,u*1.048,-.018,-.008],
  [-b*.196,d*.934,d*.927,-.015,.001],[-.098,d,d*.976,-.016,.005],
  [.048,d*.983,d*.965,-.021,-.012],[.147,d*.848,d*.778,-.028,.028 if p.elf else -.06],
  [.189,d*.524,d*.512,-.028,.028 if p.elf else -.124],[.2,d*.226,d*.274,-.026,.028 if p.elf else -.168]],
  [hinge,hinge,hinge,skin,skin,skin,skin,skin,skin,skin,skin,skin,skin,skin],12,.951,.661,section_profile(Sections.upper_arm,s,b))
 # In the A-pose the medial deltoid slopes down from the clavicle.
 for i in vertices.size():
  var v=vertices[i]
  var k=smoothstep(-.242,.107,v.y)
  v.y-=k*(maxf(-.097,v.x*s)*.438+.019)
  v.x-=s*.029*k
  if p.race=="human":
   v.x-=s*.018*k
   v.x-=s*.026*pow(maxf(0.,v.x*s/d),3.)*k
   v.y-=.007*k+.029*pow(maxf(0.,v.x*s/d),2.)*k
   v.z+=.033*smoothstep(-.85,-.56,v.y)*(1.-smoothstep(-.54,-.22,v.y))
  if p.elf:
   # Tuck the medial cap under the clavicle. Keep the shaft and pivot fixed.
   var outer=maxf(0.,v.x*s/d)
   v.x-=s*k*(.009+.017*outer*outer)
   v.y-=k*(.006+.021*outer*outer)
  vertices[i]=v
  var normal=normals[i]
  normal.x+=s*k*.438*normal.y
  if p.race=="human":normal.y+=.31*k*maxf(0.,s*normal.x)
  if p.elf:normal.y+=.23*k*maxf(0.,s*normal.x)
  normals[i]=normal.normalized()
 if p.race=="human":preload("res://anatomy/human_form.gd").joint(self,-b,0.,.226)
 preload("res://anatomy/human_form.gd").sockets(self,"arm",s)
 if p.elf or p.race=="demonkin":preload("res://anatomy/human_form.gd").joint(self,-b,0.,p.arm*.93)
 if p.race=="demonkin":preload("res://anatomy/demon_arms.gd").shoulder(self,s)
 return finish()

func forearm(s):
 var u=p.arm
 var b=forearm_length
 var r=p.palm*.329
 var taper=.933 if p.elf else .92
 if p.race=="human":
  u*=.957 if female else 1.052
 # Spread the flexor bulge along the longer elven forearm.
 if p.elf:u*=.957
 var hinge=skin.lerp(p.shade,.055) if p.elf or p.race=="demonkin" else joint_tone
 volume(s,[[-b-.056,r*.931,r*.793,.003],[-b*.99,r*.995,r*.872,.004],
  [-b*.927,r*1.032,r*.881,.001],[-b*.85,r*1.049,r*.947,.0,.004],
  [-b*.672,u*.716,u*.695,-.009,.014],[-b*.526,u*.865,u*.817,.004,.021],
  [-b*.38,u*.977,u*.938,.022,.028],[-b*.277,u*1.003,u*.979,.017,.021],
  [-b*.154,u*.981*taper,u*.939*taper,.009,.017*taper],[-b*.069,u*.794,u*.789,-.006,.006],
  [-.022,u*.749,u*.752,-.019],[u*.41,u*.654,u*.669,-.021],[u*.702,u*.317,u*.356,-.016]],
  [skin,skin,skin,skin,skin,skin,skin,skin,skin,skin,hinge,hinge,hinge],12,.886,.661,section_profile(Sections.forearm,s,b))
 if p.race=="human":preload("res://anatomy/human_form.gd").joint(self,0.,0.,.213)
 preload("res://anatomy/human_form.gd").socket_end(self,b,false)
 if p.elf or p.race=="demonkin":preload("res://anatomy/human_form.gd").joint(self,0.,0.,p.arm*.93)
 if p.race=="demonkin":preload("res://anatomy/demon_arms.gd").forearm(self,s)
 return finish()

func thigh(s):
 var u=socket
 var l1=hip-knee_height
 var quad=u*(1.056 if female else 1.017)*lerpf(1.,p.muscle,.38)
 var knee=p.foot*.484*lerpf(1.,p.mass,.419)
 if p.elf:
  quad*=.964 if female else 1.012
  knee=Sections.knee_radius(p)
 elif p.race=="demonkin":
  # Broad pelvis, but keep the adductors clear of the opposite thigh.
  quad*=.952 if female else 1.023
  knee=Sections.knee_radius(p)
 if p.race=="human":
  quad*=.986 if female else 1.046
  knee*=1.037
 var patella=.969 if p.race=="human" else 1.
 Wear.thigh(self,[[-l1-knee*.945,knee*.349,knee*.378,.018,-s*.049],
  [-l1-knee*.557,knee*.838,knee*.887,.016,-s*.051],
  [-l1*.987,knee*1.022,knee*1.081*patella,.011,-s*.051],
  [-l1*.853,knee*1.15,knee*1.219,.027,-s*.036],
  [-l1*.741,quad*.768,quad*.872,.044,-s*.017],
  [-l1*.588,quad*.875,quad*1.041,.051,s*.003],
  [-l1*.444,quad*.96,quad*1.102,.031,s*.003],
  [-l1*.344,quad*1.025,quad*1.187,.012,s*.003],
  [-l1*.242,quad*1.084,quad*1.258,-.013,s*.002],
  [-l1*.114,quad*1.11,quad*1.334,-.057,-s*.005],
  [.006,quad*1.046,quad*1.248,-.077,-s*.012],
  [.167,quad*.823,quad*.975,-.068,-s*.024],[.244,quad*.651,quad*.889,-.05,-s*.042]],
  s,32,section_profile(Sections.thigh,s,l1))
 if p.race=="human":preload("res://anatomy/human_form.gd").joint(self,-l1,-s*.051,.221)
 if p.elf or p.race=="demonkin":preload("res://anatomy/human_form.gd").joint(self,-l1,-s*.051,knee*1.17)
 preload("res://anatomy/human_form.gd").sockets(self,"leg",s)
 return finish()

func shin(s):
 if p.elf or p.race=="demonkin":
  preload("res://anatomy/human_form.gd").slender_shin(self,s)
  return finish()
 var u=p.foot*.504*lerpf(1.,p.mass,.428)
 var calf=u*lerpf(.969,1.023,p.relief)*1.169*lerpf(1.,p.muscle,.674)
 var b=knee_height-.236
 var r=p.foot*.309
 if p.race=="human":
  preload("res://anatomy/human_form.gd").shin(self,s,[
   [-b-.074,r*.845,r*.941,-.012],[-b-.009,r*1.049,r*1.073,-.026],
   [-b*.941,r,r*1.096,-.027,.001],[-b*.856,r*.927,r*1.097,-.04,.001],
   [-b*.74,r*1.059,r*1.237,-.06,-.003],[-b*.633,calf*.742,calf*.832,-.077,.003],
   [-b*.506,calf*.916,calf*.995,-.091,-.008],[-b*.39,calf,calf*1.082,-.094,-.012],
   [-b*.302,calf*.97,calf*1.032,-.083,.004],[-b*.214,calf*.857,calf*.926,-.063,-.016],
   [-b*.143,u*.942,u*.978,-.024,-.037],[-b*.091,u*.954,u*.963,.003,-.044],
   [-.08,u*.979,u*.995,.013,-.051],[-.013,u*.987,u*1.033,.014,-.051],
   [.057,u*.923,u*.992,.019,-.051],[u*.86,u*.449,u*.512,.017,-.052]])
  preload("res://anatomy/human_form.gd").joint(self,0.,-s*.051,.215)
  return finish()
 volume(s,[[-b-.074,r*.845,r*.941,-.012],[-b-.009,r*1.049,r*1.073,-.026],
  [-b*.941,r,r*1.096,-.027,.001],[-b*.856,r*.927,r*1.097,-.04,.001],
  [-b*.74,r*1.059,r*1.237,-.06,-.003],[-b*.633,calf*.742,calf*.832,-.077,.003],
  [-b*.506,calf*.917,calf*.983,-.093,-.008],[-b*.393,calf,calf*1.096,-.103,-.012],
  [-b*.298,calf*.957,calf*1.022,-.091,.004],[-b*.205,calf*.824,calf*.903,-.066,-.016],
  [-b*.147,u*.891,u*.93,-.027,-.037],[-b*.076,u*.947,u*.976,.001,-.044],
  [-.048,u*.976,u*1.068,.022,-.051],[u*.443,u*.872,u*.914,.019,-.051],[u*.86,u*.449,u*.512,.017,-.052]],
  [skin,skin,skin,skin,skin,skin,skin,skin,skin,skin,skin,joint_tone,joint_tone,joint_tone,skin],12,.861)
 var start=vertices.size()
 var x=-s*.051
 loft([[-.123,u*.176,u*.075,u*.81,x],[-.052,u*.471,u*.201,u*.901,x],
  [.024,u*.54,u*.212,u*.979,x],[.121,u*.344,u*.152,u*.894,x]],skin.lerp(joint_tone,.718),8,.836)
 soften(start,.796)
 return finish()

# The nail bed lies along the distal phalanx. Carry the local frame with
# the finger, including the thumbnail as it rotates across the palm.
func nail(tip,dir,normal,r):
 var up=(normal-dir*dir.dot(normal)).normalized()
 var across=up.cross(dir).normalized()
 var bed=skin.lerp(Color("f0c1ad").srgb_to_linear(),.423)
 var edge=bed.lerp(p.light,.451)
 var prev=[]
 for pair in [[1.521,.321,.768],[1.296,.563,.79],[.504,.602,.74],[.286,.464,.673]]:
  var mid=tip-dir*r*pair[0]+up*r*pair[2]
  var half_width=across*r*pair[1]
  var side=mid-up*r*.144
  var line=[side-half_width,mid+up*.061*r,side+half_width]
  if prev:ribbon(prev,line,edge if pair[0]<.4 else bed,up)
  prev=line

func hand(s,closed,starts):
 # Positive X is the figure’s left. Point the thumb outwards in the palm-forward rest pose.
 s=-s
 var a=p.palm*(.974 if female else .981)
 var h=a*(1.042 if female else 1.014)*(1.127 if p.elf else 1.)
 var flush=skin.lerp(Color("b35c4a").srgb_to_linear(),.125)
 var pad=skin.lerp(p.light,.147)
 var first=vertices.size()
 # The palmar and dorsal arches are a single shell. Place a transverse
 # sample on each metacarpal and one between each pair of fingers.
 var prev=[]
 var old=Vector3.ZERO
 var columns=[-1.,-.928,-.722,-.479,-.211,.046,.292,.514,.73,.912,1.]
 for row in [[1.018,.409,.116],[.943,.463,.181],[.812,.486,.212],[.665,.468,.206],
   [.511,.481,.212],[.368,.461,.224],[.226,.387,.232],[.091,.337,.234],[-.092,.303,.237]]:
  var t=row[0]
  var mid=Vector3(0,-h*t,0)
  var loop=[]
  for k in 20:
   var i=mini(k,20-k)
   var u=columns[i]
   var x=row[1]*u
   var y=-h*t+a*(.407*x*x+.06*x)*smoothstep(.549,.954,t)
   var z=row[2]*pow(maxf(0.,1.-pow(absf(u),3.)),.463)
   if k<10:
    var thumb_pad=exp(-pow((t-.433)/.211,2.)-pow((u+.583)/.442,2.))
    var pinky_pad=exp(-pow((t-.507)/.288,2.)-pow((u-.621)/.37,2.))
    z+=.115*thumb_pad+.079*pinky_pad-.048*sin(PI*t)*(1.-absf(u))
   else:
    var knuckle=maxf(0.,1.-absf(t-.901)*4.643)
    z=-z
    if i in [2,4,6,8]:
     z-=.066*knuckle+.019*maxf(0.,sin(PI*t))
     y-=.039*a*knuckle
   z+=x*x*.241*smoothstep(.206,.796,t)
   loop.append(Vector3(s*x*a,y,z*a))
  if prev.is_empty():cap(loop,mid,flush,Vector3.DOWN)
  else:link(prev,loop,(old+mid)*.5,skin)
  prev=loop
  old=mid
 cap(prev,old,skin,Vector3.UP)
 soften(first,.829)
 # Each contiguous range is one independent finger morph, including its nail.
 for i in 4:
  var r=a*[.118,.121,.113,.095][i]
  var x=a*s*[-.348,-.1,.143,.349][i]
  var y=-h*[.925,.948,.91,.838][i]
  var root=Vector3(x,y,a*[.025,.001,.005,.041][i])
  starts.append(vertices.size())
  var reach=a*[.943,1.026,.974,.764][i]*(1.025 if female else 1.)*(1.173 if p.elf else 1.)
  var bend=[.751+i*.067,2.079+i*.031,3.396] if closed else [.038+i*.037,.177+i*.069,.304+i*.114]
  var path=[root]
  for k in 3:
   var dir=Vector3(s*(i-1.42)*(.017 if closed else .066),-cos(bend[k]),sin(bend[k])).normalized()
   path.append(path[-1]+dir*reach*[.463,.302,.235][k])
  var a1=path[1]
  var b=path[2]
  var c=path[3]
  var line=[root,root.lerp(a1,.41),root.lerp(a1,.791),a1,a1.lerp(b,.336),a1.lerp(b,.753),
   b,b.lerp(c,.531),b.lerp(c,.824),c]
  var radii=[r*1.11,r*1.008,r*.906,r*1.011,r*.924,r*.844,r*.896,r*.832,r*.738,r*.482]
  sweep(line,radii,[skin,skin,skin,flush,flush,skin,flush,skin,skin,pad],.946,8,Vector3.RIGHT)
  soften(starts[-1],.712)
  var normal=Vector3(0,-sin(bend[2]),-cos(bend[2]))
  nail(c,(c-b).normalized(),normal,r)
 starts.append(vertices.size())
 var base=Vector3(-s*a*.255,-h*.414,a*.074)
 var proximal=Vector3(-s*a*.414,-h*.594,a*(.367 if closed else .194))
 var distal=Vector3(-s*a*(.34 if closed else .625),-h*(.802 if closed else .764),a*(.746 if closed else .324))
 var end=Vector3(s*a*(-.004 if closed else -.796),-h*(.966 if closed else 1.061),a*(.814 if closed else .389))
 var seg=[base,base.lerp(proximal,.62),proximal,proximal.lerp(distal,.587),distal,
  distal.lerp(end,.472),distal.lerp(end,.844),end]
 var r=a*.151
 sweep(seg,[r*1.323,r*1.377,r*1.19,r*.961,r*1.056,r*.948,r*.812,r*.514],skin,.926,8,Vector3.RIGHT)
 soften(starts[-1],.782)
 nail(end,(end-distal).normalized(),Vector3(-s*.36,0,1.) if closed else Vector3(-s*.906,0,-.418),r*1.106)
 starts.append(vertices.size())
 return finish()

# Heel to metatarsal heads in transverse sections. Lift the inside of the
# sole only at the arch. The ball and heel retain broad ground contacts.
func foot(s):
 var w=p.foot
 var prev=[]
 var old=Vector3.ZERO
 var first=vertices.size()
 var metatarsals=[
  [-.256,.092,-.088,-.183,.0],[-.229,.234,-.057,-.211,.0],
  [-.178,.301,.014,-.235,.0],[-.101,.36,.069,-.236,.0],
  [-.026,.373,.122,-.236,.0],[.048,.348,.106,-.228,.008],
  [.136,.331,.062,-.213,.014],[.222,.355,.004,-.219,.01],
  [.342,.43,-.047,-.232,-.008],[.441,.479,-.062,-.236,-.014],
  [.513,.494,-.084,-.235,-.016],[.586,.424,-.131,-.217,-.024]]
 for row in metatarsals:
  var z=row[0]
  var mid=Vector3(s*row[4],(row[2]+row[3])*.5,z)
  var ring=[]
  for k in 14:
   var t=k*TAU/14
   var u=sin(t)
   var v=cos(t)
   var x=row[1]*w*signf(u)*pow(absf(u),.849)
   var y=mid.y+(row[2]-mid.y)*signf(v)*pow(absf(v),.84 if v>0 else .569)
   var arch=exp(-pow((z-.191)/.127,2.))
   y+=.076*arch*maxf(.215-u,.0)
   # Keep the outer instep above the sole as the final ring narrows.
   if v>0:y-=minf(.038,(row[2]-row[3])*.32)*u*smoothstep(.055,.339,z)
   ring.append(Vector3(s*x+mid.x,maxf(y,-.236),z))
  if prev.is_empty():cap(ring,mid,skin,Vector3.FORWARD)
  else:link(prev,ring,(mid+old)*.5,skin)
  old=mid
  prev=ring
 cap(prev,old,skin,Vector3.BACK)
 soften(first,.782)
 # The profiled elven shin already carries both ankle bones.
 if not p.elf:
  for e in [-1,1]:
   first=vertices.size()
   oval(Vector3(s*e*w*.274,-.016-.028*e,-.047),Vector3(.038,.054,.064),joint_tone,7)
   soften(first,.741)
 for i in 5:
  var r=w*[.136,.104,.094,.084,.076][i]
  var x=w*s*[-.374,-.132,.069,.254,.415][i]
  var y=-.232+r*.92
  var a=Vector3(x*.93,y+.022,.461-.014*i)
  var b=Vector3(x,y+.02,.568-.014*i)
  var c=Vector3(x+s*(i-1)*.005,y,.771-.023*i-.006*i*i)
  first=vertices.size()
  sweep([a,b,b.lerp(c,.256)+Vector3.UP*.009,b.lerp(c,.52),b.lerp(c,.827),c],
   [r*1.23,r*1.049,r,r*.936,r*.848,r*.491],skin,.962,8,Vector3.UP)
  for j in range(first,vertices.size()):vertices[j].y=maxf(vertices[j].y,-.236)
  soften(first,.739)
  nail(c,(c-b).normalized(),Vector3.UP,r*1.11)
 if p.elf:
  for i in vertices.size():
   vertices[i].z*=1.067
   normals[i]=(normals[i]/Vector3(1.,1.,1.067)).normalized()
 return finish()
