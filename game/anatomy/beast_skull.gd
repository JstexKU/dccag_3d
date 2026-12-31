extends RefCounted

# Width at the mastoid, occipital depth, vault height, nape drop, ear bed.
const PROFILE=[
 [.092,.051,.019,.081,.038],
 [.014,-.034,-.012,.041,.019],
 [-.072,.022,-.021,.054,.024],
 [.121,.006,.009,.075,.043]
]

static func shape(p,x,y,z):
 var profile=PROFILE[p.ear]
 var rear=1.-smoothstep(-.36,.18,z)
 var side=smoothstep(.35,.91,x/p.skull)
 var base=1.-smoothstep(.19,.62,y)
 var arch=sin(PI*smoothstep(.07,.93,y))
 var mass=.86 if p.female else 1.
 var width=profile[0]*mass*arch+.087*base-.065*smoothstep(.57,.84,y)
 var ear=side*exp(-pow((y-.762)/.127,2.))*(1.-smoothstep(.18,.36,z))
 var dx=x*(1.+rear*width)+profile[4]*ear
 var dz=rear*(.074*base-profile[1]*arch*mass-.039*smoothstep(.62,.85,y))
 var dy=profile[2]*smoothstep(.72,1.,y)-rear*base*profile[3]*(1.38-1.10*side)
 return Vector3(dx,y+dy,z+dz)

static func seat(p,q,side):
 var root=1.-smoothstep(.811,.992,q.y)
 var rear=1.-smoothstep(.04,.21,q.z)
 var spread=.064*smoothstep(.72,.87,q.y)*(1.-smoothstep(.94,1.14,q.y))
 return q+Vector3(side*spread,0,.422*spread)+Vector3(-side*.045,-.024,-rear*[.086,.058,.068,.093][p.ear])*root

# Keep the normal field across the overlapping skull and neck close to
# the same radial direction, without flipping the buried cap triangles.
static func nape(g,i,v):
 var amount=(1.-smoothstep(.145,.385,v.y))*(1.-smoothstep(-.105,.115,v.z))
 var radial=Vector3(v.x,v.y*.72-.02,v.z+.026).normalized()
 var n=g.normals[i]
 g.normals[i]=n.lerp(radial,amount*.98*smoothstep(-.215,-.089,v.y)*smoothstep(.04,.56,n.dot(radial))).normalized()
