extends RefCounted

const Form=preload("res://anatomy/facets.gd")
const Relief=preload("res://relief.gd")
const Wardrobe=preload("res://wardrobe.gd")
const PANELS=32

# Original fabric tags in atelier.py. Tail capes use a single relief surface.
const CAPE_CLOTH=["40536d","9c302a","453754","3356a5","ecc67a","315799","31644f","c04124","137b80","5a307d"]

static func cloth(a,parts):
 var base=Wardrobe.MATERIALS.get(parts[1].get("material",""),Wardrobe.MATERIALS.linen)
 var dye=Color(base[0])
 if a.cape.visible:
  for slot in a.cape.mesh.get_surface_count():
   var mat=a.cape.get_active_material(slot)
   var tag=a.cape.mesh.surface_get_material(slot).resource_name.left(6)
   if tag in CAPE_CLOTH or mat.get_shader_parameter("relief"):
    dye=mat.get_shader_parameter("dye")
    break
 return dye.lerp(Color(base[0]),.21).lerp(Color("403747"),.12)

static func fit(a,kind,parts,measure):
 var dye=cloth(a,parts)
 var trim=Wardrobe.MATERIALS.get(parts[2 if a.bib.visible else 1].get("material",""),Wardrobe.MATERIALS.linen)
 var thread=Color(trim[2]).lerp(Color("cba473"),.54)
 var tones={"3d82a6":dye,"283549":dye.darkened(.29),"1b1a2c":dye.darkened(.64),"e4a452":thread,"b8d3e2":thread.lerp(dye,.36)}
 # Keep the fitted horn openings and the original enchantment parameters.
 for slot in a.Hat.mesh.get_surface_count():
  var key=a.Hat.mesh.surface_get_material(slot).resource_name.left(6)
  if not tones.has(key):continue
  # HeadFit.openings already made a private copy. Duplicating it again
  # drops the Transform3D value of the shader matrix on headless builds.
  var mat=a.Hat.get_active_material(slot)
  if not a.Head.mesh.has_meta("passages"):mat=mat.duplicate()
  mat.set_shader_parameter("dye",tones[key])
  mat.set_shader_parameter("finish",5. if key=="e4a452" else 0.)
  mat.set_shader_parameter("metal",.24 if key=="e4a452" else .02)
  a.Hat.set_surface_override_material(slot,mat)
 if not a.has("pelerine"):
  a.pelerine=MeshInstance3D.new()
  a.Spine.add_child(a.pelerine)
 a.pelerine.mesh=tailor(a,kind,measure.call(a.Spine,.31,.466))
 a.pelerine.material_override=Relief.paint([dye.to_html(false),thread.to_html(false),trim[1],0])
 a.pelerine.show()

# A gathered neck rolls out over the shoulder line. Only the hood itself
# follows the head, so the clasp and the hem stay on the doublet.
static func tailor(a,kind,chest):
 var m=Form.new()
 var neck=a.Head.scale.x*.51
 var width=absf(a.SleeveL.position.x)*1.09
 var depth=chest.size.z*.55+(.052 if a.bib.visible else .022)
 var prev=[]
 var clasp
 var rows=[0.,.17,.29,.38,.55,.72,.93,.97,1.]
 for j in rows.size():
  var t=rows[j]
  var ring=[]
  for i in PANELS:
   var angle=TAU*i/PANELS
   var x=sin(angle)
   var z=cos(angle)
   var front=maxf(z,0.)
   var back=maxf(-z,0.)
   var fold=sin(7.*angle-.9*t)+.47*sin(11.*angle+.7)
   var flare=sin(t*PI*.54)
   var radius=neck*(1.-flare)+.007*fold*t
   var tip=pow(front,6.)*(.072 if kind=="cowl" else .043)
   if kind=="leaves":tip+=.028*pow(cos(4.*angle),4.)
   var hem=.47-.046*z*z-tip-.043*back+.014*x*z
   var height=lerpf(a.Head.position.y+.005,hem,t)+.028*sin(t*PI)*absf(x)
   var roll=[-.012,.009,.014,.001,.012,.008,0.,0.,-.003][j]
   var pos=Vector3(x*(radius+width*flare+roll),height,z*(radius+depth*flare+roll)+lerpf(a.Head.position.z,chest.get_center().z,t))
   ring.append(pos)
  if j==5:clasp=ring[2]
  if j>0:
   for i in PANELS:
    var k=(i+1)%PANELS
    var out=Vector3(ring[i].x,.1,ring[i].z)
    var tint=Color([0.,.63,.88,.58,.77,1.,.86,.24,.31][j],.68 if j==7 else 0.,0.)
    m.face(prev[i],prev[k],ring[k],tint,out,ring[i])
  prev=ring
 m.oval(clasp,Vector3(.022,.022,.012),Color.GREEN,10)
 m.oval(clasp+Vector3(.003,0,.009),Vector3(.012,.014,.007),Color.BLUE,8)
 return m.finish()
