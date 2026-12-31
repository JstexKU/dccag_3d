extends RefCounted

const Sections=preload("res://anatomy/limb_sections.gd")
const Form=preload("res://anatomy/human_form.gd")
const Plates=preload("res://anatomy/dragon_shoulders.gd")
const Wear=preload("res://anatomy/underwear.gd")

# Keep the existing hip opening and ankle pivot. Fit both halves of the
# knee to the same condyles, regardless of muscle and pelvic width.
static func thigh(g,s):
 var p=g.p
 var length=g.hip-g.knee
 var knee=Sections.knee_radius(p)
 var u=g.socket
 var quad=u*(.964 if p.female else 1.074)*lerpf(1.,p.muscle,.44)
 var gain=p.muscle*(.81 if p.female else 1.07)
 Wear.thigh(g,[
  [-length-knee*.89,knee*.41,knee*.43,.01,-s*.051],
  [-length-knee*.54,knee*.84,knee*.88,.013,-s*.051],
  [-length,knee*1.02,knee*1.05,.014,-s*.051],
  [-length*.897,knee*1.094,knee*1.172,.019,-s*.045],
  [-length*.807,knee*1.18,knee*1.29,.032,-s*.027],
  [-length*.70,quad*.801,quad*.941,.06,-s*.008],
  [-length*.57,quad*.922,quad*1.073,.056,s*.013],
  [-length*.438,quad*.984,quad*1.144,.026,s*.017],
  [-length*.338,quad*1.01,quad*1.189,.002,s*.017],
  [-length*.224,u*1.082,u*1.238,-.016,s*.011],
  [-length*.117,u*1.105,u*1.294,-.045],
  [-.019,u*1.048,u*1.231,-.053],
  [.073,u*.934,u*1.102,-.043,-s*.015],
  [.158,u*.673,u*.803,-.033,-s*.037]],
  s,24,Sections.femoral.bind(s,length,gain,knee,u))
 Form.joint(g,-length,-s*.051,knee*1.16)
 var hull=Plates.surface(g)
 var normal=Vector3(s*.95,0,.31).normalized()
 for i in 3:
  var center=Vector3(0,-length*(.222+.102*i),.037+.052*i)
  var across=Vector3(.31*s,.16,-.95)*quad*(.47-.06*i)
  var high=Vector3(0,1,.21)*length*(.075-.009*i)
  Plates.scute(g,hull,center,across,high,normal,g.skin.lerp(g.light,.21-.038*i))
 return g.finish()

static func tibia(point,x,z,r,s,length,gain,knee):
 var t=-point.y/length
 # Broad anterior crest turns into the narrow instep tendon.
 if z>0.:
  point.z+=.033*Sections.belly(t,.486,.404)*exp(-pow((x+.10*s)/.32,2.))
  point.z+=.023*exp(-pow(x/.56,2.)-pow((point.y+.018)/.146,2.))
 return Sections.calf(point,x,z,r,s,t,gain,knee)

static func shin(g,s):
 var p=g.p
 var length=g.knee-.236
 var k=Sections.knee_radius(p)
 var calf=k*(1.176 if p.female else 1.219)*lerpf(1.,p.muscle,.59)
 var r=p.foot*.35
 var gain=p.muscle*(.87 if p.female else 1.08)
 g.loft([
  [-length-.094,r*.813,r*.889,-.023],
  [-length-.009,r*1.016,r*1.029,-.021],
  [-length*.972,r*1.049,r*1.031,-.032],
  [-length*.929,r*.991,r*1.092,-.041],
  [-length*.842,r*.913,r*1.158,-.062],
  [-length*.743,r*.992,r*1.219,-.079],
  [-length*.636,calf*.718,calf*.807,-.101],
  [-length*.512,calf*.926,calf*1.004,-.126,-s*.006],
  [-length*.381,calf,calf*1.091,-.117,-s*.004],
  [-length*.291,calf*.954,calf*1.032,-.092,-s*.011],
  [-length*.209,calf*.848,calf*.936,-.061,-s*.023],
  [-length*.136,k*.961,k*1.003,-.012,-s*.035],
  [-length*.079,k*.964,k*.988,.005,-s*.044],
  [-.059,k*.997,k*1.025,.012,-s*.051],
  [.011,k*.982,k*1.04,.013,-s*.051],
  [k*.39,k*.917,k*.978,.013,-s*.051],
  [k*.684,k*.721,k*.767,.011,-s*.051],
  [k*.918,k*.381,k*.422,.006,-s*.051]],
  g.skin,24,.969,tibia.bind(s,length,gain,k))
 g.soften(0,.82)
 Form.socket_end(g,length,true)
 Form.joint(g,0.,-s*.051,k*1.15)
 var hull=Plates.surface(g)
 Plates.scute(g,hull,Vector3(-s*.051,-.041,0),Vector3.RIGHT*k*.67,Vector3.UP*k*.76,Vector3.BACK,g.skin.lerp(g.light,.25))
 var normal=Vector3(s*.89,0,.46).normalized()
 for i in 3:
  var center=Vector3(0,-length*(.27+.146*i),-.072)
  var across=Vector3(s*.46,-.11,-.89)*calf*(.69-.077*i)
  var high=Vector3.UP*length*(.113-.013*i)
  Plates.scute(g,hull,center,across,high,normal,g.skin.lerp(g.light,.28-.051*i))
 return g.finish()
