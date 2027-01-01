extends RefCounted

const Form=preload("res://anatomy/facets.gd")
const Cloth=preload("res://civilian_clothes.gd")
const Limbs=preload("res://limb_gear.gd")

# The band follows the upper arm directly, even when the fist is raised.
static func arm(a,side,cut,paint):
 var sleeve=a["Sleeve"+side]
 var elbow=a["Elbow"+side]
 sleeve.material_overlay=null
 elbow.material_overlay=null
 var band=Form.new()
 var length=-elbow.position.y
 var rows=Limbs.profile(sleeve,-length*(.66 if cut==4 else .55),-length*(.18 if cut==2 else .39),1.)
 if a.drake:preload("res://scale_fit.gd").enclose(sleeve,rows,12,side)
 band.loft(rows,[Color.RED,Color.GREEN,Color.RED,Color.RED,Color.RED,Color.RED,Color.GREEN])
 var node=a["plate"+side]
 Limbs.mount_piece(node,band,paint)
 node.mesh.set_meta("armband",true)
 if a.has("reliefs"):a.reliefs["plate"+side].hide()
 var wrist=Limbs.wrist_y(a,side)
 var wraps=Limbs.forearm(a,side,wrist+.001,wrist*[.44,.32,.21,.27][cut-1])
 var m=Form.new()
 var linen=Color(["c4ab80","ddcba0","473337","344349"][cut-1]).srgb_to_linear()
 Limbs.band(m,wraps,linen.darkened(.24))
 for i in 6:
  var r=wraps[i]
  var upper=wraps[i+1]
  var start=m.vertices.size()
  Limbs.band(m,[Limbs.ring(r,r[0],.002),Limbs.ring(upper,upper[0]-.002,.004)],linen if i%2 else linen.darkened(.14))
  for j in range(start,m.vertices.size()):
   var p=m.vertices[j]
   m.vertices[j].y+=.14*(p.x-r[4])*(-1. if side=="L" else 1.)
 if cut>=3:
  var leather=Color("512e21").srgb_to_linear()
  Limbs.panel(m,wraps[1],wraps[5],leather,.007)
  for i in [1,5]:Limbs.strap(m,wraps[i],leather,.007,true)
 Limbs.mount_cuff(a,side,m)

# Short overlapping side vents stay on their respective thighs.
static func flap(a,side,cut,measure,paint):
 var leg=a["Thigh"+side]
 var sign_x=-1. if side=="L" else 1.
 var length=-a["Knee"+side].position.y*[.32,.53,.26,.44][cut-1]
 var m=Form.new()
 var prev=[]
 for h in [0.,.26,.78,.92,1.]:
  var y=-length*h
  var b=measure.call(leg,y-.055,y+.055)
  var ring=[]
  for j in 13:
   var u=j/12.
   var angle=lerpf(-.56+.42*h,2.94-.24*h,u)
   var z=cos(angle)*(b.size.z*.57+.032)
   var x=sin(angle)*(b.size.x*.55+.023)
   var rise=h*h*(.045*absf(u-.43)*2.)
   ring.append(Vector3(b.get_center().x+x*sign_x,y+rise,b.get_center().z+z))
  if prev:
   for j in range(1,13):
    var tone=Color.GREEN if h==1. else Color.RED
    if j in [1,12]:tone=Color(.34,0,0)
    m.face(prev[j-1],prev[j],ring[j],tone,ring[j]-b.get_center(),ring[j-1])
  prev=ring
 var panel=Cloth.attach(a,"tasset"+side,leg,m.finish())
 panel.set_surface_override_material(0,paint)
