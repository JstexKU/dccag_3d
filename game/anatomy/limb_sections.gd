extends RefCounted

# Sample a longitudinal muscle belly in fractions of bone length. The
# circumferential coordinate u is positive laterally on either side.
static func belly(t,center,width):
 var x=clampf((t-center)/width,-1.,1.)
 return (1.-x*x)*(1.-x*x)

# Both rigid segments turn about the same local origin. Fit only the
# overlapping ends to a common radius, leaving the shafts and pivots alone.
static func joint_surface(point,center,radius,upper,knee=false):
 var local=point-center
 var along=local.y*(1. if upper else -1.)/radius
 var weight=1.-smoothstep(.06,1.14,along)
 if weight<=0.:return point
 if not upper and along<0.:
  var tip_scale=1.-(.31 if knee else .61)*smoothstep(.43,.87,-along)
  local.x*=tip_scale
  local.z*=tip_scale
 var normal=local.normalized()
 var tip=maxf(0.,-normal.z)*maxf(0.,-normal.y)
 var reach=radius*((.926 if upper else 1.014)+.098*tip-.048*normal.x*normal.x)
 if knee:
  # Femoral condyles remain just inside the upper tibia. The patella
  # faces forward and travels with the shin through flexion.
  var front=maxf(0.,normal.z)
  var patella=exp(-pow(normal.x/.54,2.)-pow((normal.y+.09)/.65,2.))
  # Leave the shaft profile intact on the exposed side of the joint.
  weight*=1.-.84*smoothstep(-.28,.48,along)
  reach=radius*((.957 if upper else .999)+.072*front-.037*normal.x*normal.x)
  if not upper:reach+=radius*.139*patella*front
 return point.lerp(center+normal*reach,weight*.89)

static func upper_arm(point,x,z,r,s,length,power,radius):
 var t=-point.y/length
 var u=x*s
 var front=maxf(z,0.)
 var back=maxf(-z,0.)
 # Recentre the buried shoulder cap. In abduction the medial edge
 # rotates down and becomes the visible roof of the armpit.
 var cap_weight=smoothstep(-.046,.151,point.y)
 point.x=lerpf(point.x,s*.028+x*r*.81,cap_weight)
 var axilla=belly(t,.018,.247)*maxf(0.,-u)
 point.x+=s*r*.274*axilla
 point.z*=1.-.134*axilla
 var cap=belly(t,.187,.246)
 var biceps=belly(t,.608,.298)
 var triceps=belly(t,.479,.377)
 var gain=r*power
 point.x+=s*gain*(.108*cap*maxf(0.,u)-.043*belly(t,.402,.144)*u)
 point.z+=gain*(.092*cap*z+.132*biceps*front*(1.-u*.42)-.179*triceps*back*(1.+u*.38))
 # Triceps tendon runs down to the olecranon. Narrow the anterior
 # fold and carry the rear profile around the end of the humerus.
 var end=smoothstep(.797,1.04,t)
 point.z-=r*end*(.025+.074*front)
 point.x+=s*r*.063*u*belly(t,.962,.115)
 if t>1.:
  var tip=smoothstep(.0,.13,t-1.)
  point.x*=1.-.35*tip
  point.z*=1.-.33*tip
  point.y-=r*.045*back
 return joint_surface(point,Vector3.DOWN*length,radius,true)

static func forearm(point,x,z,r,s,length,power,radius):
 var t=-point.y/length
 var u=x*s
 var gain=r*power
 # Stagger the radial ridge and the medial flexor mass. The distal
 # section flattens towards the wrist without moving the wrist socket.
 var lateral=belly(t,.303,.332)*maxf(0.,u)
 var medial=belly(t,.219,.246)*maxf(0.,-u)
 var distal=belly(t,.718,.182)
 point.x+=s*gain*(.111*lateral-.096*medial+.048*u*distal)
 point.z+=gain*(.091*lateral+.045*medial-.115*distal*z-.058*belly(t,.462,.32)*maxf(-z,0.))
 # Ease the neck below the elbow and flatten the ulnar border.
 var proximal=belly(t,.051,.172)
 point.x+=r*x*.066*proximal
 point.z-=r*(.064*proximal+.081*belly(t,.25,.25)*maxf(0.,z))
 point.z-=gain*.061*belly(t,.555,.267)*maxf(0.,-u)
 return joint_surface(point,Vector3.ZERO,radius,false)

static func knee_radius(p):
 # Dwarf hip breadth varies more than foot width, especially for the
 # female frame. Both sides of the hinge must use the same radius.
 if p.race=="dwarf":return p.foot*.353+p.pelvis*.105
 if p.race=="demonkin":return p.foot*.414+p.pelvis*.056
 return p.foot*.504*lerpf(1.,p.mass,.428)

static func thigh(point,x,z,r,s,length,power,radius):
 var t=-point.y/length
 var u=s*x
 var gain=r*power
 var front=maxf(z,0.)
 var back=maxf(-z,0.)
 # The lateral head peaks higher than the medial teardrop. Taper
 # the hamstrings into two flanking tendons behind the knee.
 var outer=belly(t,.474,.354)*maxf(u,0.)
 var inner=belly(t,.822,.177)*maxf(-u,0.)
 var tendon=belly(t,.82,.22)*back
 point.x+=s*gain*(.084*outer-.098*inner*(.46+front))
 point.x+=s*r*u*(.017*belly(t,.694,.216)-.024*belly(t,.45,.193))
 point.z+=gain*(.104*belly(t,.546,.349)*front+.122*inner*front-.125*belly(t,.482,.33)*back)
 # Ease the abrupt change from thigh girth to knee width, strongest
 # on wide hips. Retain the medial insertion above the kneecap.
 var taper=clampf((r/radius-1.22)*.15,.0,.104)*belly(t,.707,.175)
 point.x-=x*r*taper
 point.z-=z*r*taper*.81
 point.x+=x*radius*.059*belly(t,.862,.108)
 point.x+=s*.009*belly(t,.788,.193)
 point.z+=gain*tendon*(.055-.187*absf(u))
 return joint_surface(point,Vector3(-s*.051,-length,0.),radius,true,true)

static func femoral(point,x,z,r,s,length,gain,knee,socket):
 var shape=thigh(point,x,z,r,s,length,gain,knee)
 # Round the inner adductors into the groin without crossing the midline.
 var gap=socket+shape.x*s
 var limit=socket*.16
 if gap<limit:
  shape.x=s*(-socket+limit*exp((gap-limit)/limit))
 return shape

static func calf(point,x,z,r,s,t,power,radius):
 var u=x*s
 var back=maxf(-z,0.)
 var gain=r*power
 # Stagger the peaks of the gastrocnemius and broaden the soleus
 # beneath it. The medial belly extends lower on the inner contour.
 var inner=belly(t,.451,.297)*maxf(0.,-u)
 var outer=belly(t,.329,.278)*maxf(0.,u)
 point.x+=s*gain*(.054*outer-.074*inner+.088*u*belly(t,.642,.265))
 point.z-=gain*(.178*inner+.141*outer)*back
 point.z+=.023*belly(t,.315,.223)+.012*belly(t,.604,.219)
 point.x+=s*(.005*belly(t,.209,.132)-.018*belly(t,.314,.122))
 # Narrow posterior ridge of the Achilles. Preserve the ankle socket.
 var tendon=belly(t,.804,.213)*back
 point.x*=1.-.29*tendon
 point.z-=r*.234*tendon*exp(-pow(u/.315,2.))
 var lateral=u>0.
 var bone=belly(t,.971 if lateral else .929,.06)*pow(absf(u),4.)
 point.x+=s*r*signf(u)*bone*.127
 point.z+=r*bone*(-.083 if lateral else .074)
 return joint_surface(point,Vector3(-s*.051,0.,0.),radius,false,true)
