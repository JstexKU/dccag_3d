extends RefCounted

# Head coordinates are measured from the chin. Millinery assets use a
# common band at y=.35, except for the taller legendary circlets.
const OPEN=["circlet","tiara","crown","ribbon","wrap","mask","regalia"]
const SOFT=["wizard","beret","brim","mitre","kettle"]
const HOODS=["hood","cowl","leaves"]

const SPECIAL=["dragonkin","demonkin","beastman","olongr"]
const OpenHelm=preload("res://open_helm.gd")

# Resolve before building hair, so an invisible item leaves the natural
# hairstyle, crest and horns intact. Inventory data is never changed.
static func show_item(race,kind):
 if race not in SPECIAL:return true
 if kind in SOFT:return false
 if race=="olongr":return kind in HOODS or kind in ["crown","tiara","circlet","regalia"]
 return true

static func bespoke(race,kind):
 return race in SPECIAL and (kind=="mask" or (kind not in OPEN and kind not in HOODS and kind not in SOFT and kind!=""))

static func style(a):
 if not a.Hat.visible:return ""
 return a.get("headgear","").trim_prefix("mill_").get_slice("_",0)

static func hair_mode(a):
 var kind=style(a)
 if kind=="":return ""
 if a.headgear.ends_with("_open") and kind not in HOODS:return "band"
 if kind in OPEN:return "band"
 if kind in HOODS:return "hood"
 if kind in SOFT:return "hat"
 return "helm"

# Tuck only the generated hair. Leave facial hair, horns and ears intact.
static func tuck(mesh,first,mode):
 if mode=="hood":return
 var w=mesh.p.skull
 for i in range(first,mesh.vertices.size()):
  var v=mesh.vertices[i]
  var band=smoothstep(.53,.69,v.y)
  if mode=="band":
   band*=1.-smoothstep(.76,.97,v.y)
   band*=smoothstep(-.6,-.26,v.z)
  if band<=0.:continue
  var radial=Vector2(v.x/w,(v.z+.062)/.464).length()
  if radial>1.:
   var ratio=lerpf(1.,.99/radial,band)
   v.x*=ratio
   v.z=(v.z+.062)*ratio-.062
  if mode!="band" and v.y>.745:
   v.y=.745+(v.y-.745)*.34
   var taper=1.-.56*smoothstep(.75,.94,v.y)
   v.x*=taper
   v.z=(v.z+.062)*taper-.062
  mesh.vertices[i]=v

static func fit(a,p,measure,palette):
 var kind=style(a)
 if bespoke(p.race,kind):
  OpenHelm.wear(a,p,kind,palette)
  return
 var brow=measure.call(a.Head,.65,.86)
 var dragon=p.race=="dragonkin"
 var wild=p.race=="beastman"
 var stone=p.race=="olongr"
 var w=p.skull
 if not (dragon or wild or stone):w=maxf(w*.96,brow.size.x*.5)
 var front=brow.end.z
 var back=maxf(brow.position.z,-.54)
 var center=(front+back)*.5
 var depth=(front-back)*.5
 var band=.706
 var sy=1.53
 var sx=(w+.034)/.331
 var sz=(depth+.036)/.325
 if kind in OPEN:
  sy=1.39
  band=.694
  if kind=="regalia":
   sx=(w+.054)/.405
   sz=(depth+.048)/.405
 elif kind in HOODS:
  sx=(w+.083)/(.37 if dragon or stone else .337)
  sy=1.81 if kind=="hood" else 1.73
  sz=(depth+.091)/.339
  center+=.029
  band=.754
 elif kind in SOFT:
  band=.726 if kind=="beret" else .752
  sy=1.54 if kind in ["brim","beret"] else 1.43
 else:
  sx+=.038
  sz+=.038
 if dragon or wild or stone:
  sx+=.096
  band+=.039
 if dragon:band+=.041
 if kind=="mask":
  sx+=.13
  center+=.029
 if kind in HOODS:
  if stone:sx+=.14
  if not (wild or dragon or stone):sx+=.048
 if kind=="regalia":band-=.05
 a.Hat.scale=Vector3(sx,sy,sz)
 a.Hat.position=Vector3(0.,band-.35*sy,center)
 bind(a,kind)
 if a.diadem.visible:
  a.diadem.position=Vector3(0,.363,.36)
  a.diadem.scale=Vector3.ONE*.77
 if kind in HOODS:openings(a,kind)

# Split models stop at the temples. Close the gap below the ears/horns
# with a flexible leather band. One shared mesh per type of fastening.
const Relief=preload("res://relief.gd")
static var bindings={}

static func bind(a,kind):
 if kind in HOODS:return
 if not (a.headgear.ends_with("_open") or a.headgear.ends_with("_elf")):return
 var padded=kind not in OPEN and kind not in SOFT
 if not bindings.has(padded):
  var m=Relief.new()
  for side in [-1.,1.]:
   var prev=[]
   for j in 17:
    var angle=lerpf(.91,PI,j/16.)
    var x=side*sin(angle)
    var z=cos(angle)
    var y=.358-.076*smoothstep(.91,2.1,angle)
    var ring=[]
    for h in [-.026,-.018,.016,.024,.074,.108]:
     var r=.336 if h<.03 else (.331 if h<.1 else .293)
     ring.append(Vector3(x*r,y+h,z*r-.007))
    if j>0:
     for k in range(1,6 if padded else 4):
      m.quad(prev[k-1],prev[k],ring[k],ring[k-1],1 if k==3 else (3 if k==5 else 0))
    if j in [1,5,13]:
     var pin=Vector3(x,0.,z)
     m.bar(ring[2]-pin*.008,ring[2]+pin*.014,.015,1)
    prev=ring
  bindings[padded]=m.finish()
 if not a.has("hat_band"):
  a.hat_band=MeshInstance3D.new()
  a.hat_band.name="NapeBand"
  a.Hat.add_child(a.hat_band)
 a.hat_band.mesh=bindings[padded]
 a.hat_band.set_surface_override_material(0,Relief.paint(["714534","c19655","815339",8]))
 a.hat_band.show()

# The short central dragon ridge stays under the hood between the horns.
static func under_hood(mesh,first):
 for i in range(first,mesh.vertices.size()):
  var v=mesh.vertices[i]
  v.y=minf(v.y,1.006)+.022*smoothstep(.64,1.14,v.y)
  mesh.vertices[i]=v

# Compile once, only for pierced headwear. Regular enamel never runs
# the distance loop or uses discard. Never modify a shared shop material.
static var pierced:Shader
static func openings(a,kind):
 if not a.Head.mesh.has_meta("passages"):return
 if not pierced:
  pierced=Shader.new()
  pierced.code="#define HEAD_PORTS\n"+preload("res://enamel.gdshader").code
 var points:PackedVector4Array=a.Head.mesh.get_meta("passages").duplicate()
 var count=points.size()/2
 assert(count<=30)
 points.resize(60)
 var nodes=[a.Hat,a.temple,a.diadem]
 if a.has("hat_band"):nodes.append(a.hat_band)
 if a.has("reliefs"):nodes.append(a.reliefs.Hat)
 var cloth=kind in HOODS or kind in SOFT or kind in ["mask","wrap","ribbon"]
 for node in nodes:
  if not node.visible:continue
  var local=a.Hat.transform if node==a.Hat else a.Hat.transform*node.transform
  for i in node.mesh.get_surface_count():
   var src=node.get_active_material(i)
   if not src is ShaderMaterial:continue
   var mat=src.duplicate()
   mat.shader=pierced
   mat.set_shader_parameter("to_head",local)
   mat.set_shader_parameter("faceted",a.design.race=="olongr")
   mat.set_shader_parameter("sewn",cloth)
   mat.set_shader_parameter("binding",Color("dbae71" if cloth else "edc386"))
   mat.set_shader_parameter("segment_count",count)
   mat.set_shader_parameter("channels",points)
   node.set_surface_override_material(i,mat)
