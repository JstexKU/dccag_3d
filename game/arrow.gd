extends RefCounted

# Bow-local units. The nock is the origin and +Z runs down the shaft.
const Form=preload("res://anatomy/facets.gd")
const LENGTH=1.185
static var mesh:ArrayMesh

static func build():
 var m=Form.new()
 var wood=Color("d99b59").srgb_to_linear()
 var brass=Color("e0a653").srgb_to_linear()
 var binding=Color("703427").srgb_to_linear()
 var ivory=Color("fff0c8").srgb_to_linear()
 var red=Color("bd3835").srgb_to_linear()
 var ferrule=Color("42536a").srgb_to_linear()
 var axis=Vector3.BACK
 # Ash shaft with a tapered socket, bound ends and a split horn nock.
 m.sweep([axis*.025,axis*.11,axis*.94,axis*1.05],[.015,.016,.014,.013],wood,1.,8)
 for s in [-1.,1.]:
  m.sweep([Vector3(s*.015,0,-.013),Vector3(s*.012,0,.013),axis*.037],
   [.007,.01,.016],ivory,1.,6)
 for z in [.044,.31,.968]:
  m.sweep([axis*(z-.013),axis*z,axis*(z+.014)],[.017,.019,.017],binding,1.,8)
  m.sweep([axis*z,axis*(z+.006)],[.020,.020],brass,1.,8)
 # Three swept vanes. The cock feather is red, the pair is barred ivory.
 for j in 3:
  var ray=Vector3.UP.rotated(axis,j*TAU/3.)
  var normal=axis.cross(ray)
  var last=[]
  for p in [Vector2(.065,.016),Vector2(.122,.066),Vector2(.156,.063),
    Vector2(.18,.060),Vector2(.244,.044),Vector2(.303,.016)]:
   var edge=axis*p.x+ray*.012
   var tip=axis*(p.x-.023)+ray*p.y
   var line=[edge,edge.lerp(tip,.42)+normal*.004,tip]
   if last:
    var tone=red if (j==0)!=(p.x==.18) else ivory
    m.face(last[0],line[0],line[1],tone.darkened(.24),normal,last[1])
    m.face(last[1],line[1],line[2],tone,normal,last[2])
   last=line
 m.sweep([axis*.99,axis*1.037,axis*1.086],[.019,.025,.014],ferrule,1.,8)
 m.sweep([axis*1.012,axis*1.024],[.024,.026],brass,1.,8)
 # A double-bevelled steel broadhead with a raised spine and two barbs.
 var wide=Vector3.UP.rotated(axis,-.64)
 var flat=axis.cross(wide)
 var tip=axis*LENGTH
 var root=axis*1.055
 for s in [-1.,1.]:
  var corner=axis*1.024+wide*.061*s
  var bevel=corner.lerp(root,.26)
  for face in [-1.,1.]:
   var out=flat*face
   var ridge=axis*1.079+out*.019
   var steel=Color("b3c9d8" if s*face>0. else "697f9a").srgb_to_linear()
   m.face(root,bevel,ridge,steel.darkened(.27),out)
   m.face(bevel,tip,ridge,steel,out)
   m.face(corner,tip,bevel,Color("effaff").srgb_to_linear(),out)
 mesh=m.finish()
 var paint=ShaderMaterial.new()
 paint.shader=preload("res://arrow.gdshader")
 mesh.surface_set_material(0,paint)

static func mount(parent):
 if mesh==null:build()
 var arrow=MeshInstance3D.new()
 arrow.mesh=mesh
 arrow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(arrow)
 return arrow
