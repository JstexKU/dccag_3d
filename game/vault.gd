extends RefCounted

# Perimeter travels clockwise on the map. Bits follow north, east, south, west.
const DIRECTIONS=[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const STONE=["655e61","375563","4b3843","66507d","495548","514555","72442e","474251","ac9690","423d69","493544"]
var caps={}
var fire={}
var flames=[]
var pending=[]
var first=0

func open(mode,grid,x,z):
 if mode!="map":return abs(x)<8 and z>(-2 if x<4 else -3)
 return z>=-7 and z<=7 and grid[z+7][x+12] not in [" ","#","|","%"]

func exposure(mode,grid,x,z):
 var mask=0
 for i in 4:
  var d=DIRECTIONS[i]
  if open(mode,grid,x+d.x,z+d.y):mask|=1<<i
 return mask

func coping(b):
 if caps.has(b):return caps[b]
 var mat=StandardMaterial3D.new()
 var img=Image.create(128,128,false,Image.FORMAT_RGB8)
 var noise=FastNoiseLite.new()
 noise.seed=b*731
 noise.frequency=.063
 var base=Color(STONE[b])
 for y in 128:
  for x in 128:
   var n=noise.get_noise_2d(x*.28,y*3.) if b==6 else noise.get_noise_2d(x,y)
   var edge=mini(mini(x,127-x),mini(y,127-y))
   if b==6:edge=mini(edge,mini(y%32,31-y%32))
   var v=(.72 if edge==0 else (1.23 if edge==1 else 1.0))+.31*n
   img.set_pixel(x,y,Color(base.r*v,base.g*v,base.b*v))
 img.generate_mipmaps()
 mat.albedo_texture=ImageTexture.create_from_image(img)
 mat.albedo_color=Color("777f83")
 mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 mat.roughness=.83
 caps[b]=mat
 return mat

func triangle(st,a,b,c,n,uv):
 var i=0
 for v in [a,b,c]:
  st.set_normal(n[i] if n is Array else n)
  st.set_uv(Vector2(v.x+1,v.z+1)*.5 if uv.is_empty() else uv[i])
  st.add_vertex(v)
  i+=1

func block(scene,b,mask,low):
 var key="vault_%d_%d_%d"%[b,mask,int(low)]
 if scene.kit.has(key):return key
 var points=[]
 for i in 4:
  var prev=(i+3)%4
  var a=DIRECTIONS[prev]
  var d=DIRECTIONS[i]
  var v=Vector3(a.x+d.x,0,a.y+d.y)
  if (mask & (1<<i)) and (mask & (1<<prev)):
   points.append(v-Vector3(d.x,0,d.y)*.305)
   points.append(v-Vector3(a.x,0,a.y)*.305)
  else:points.append(v)
 var top=.59 if low else 2.45
 var mesh=ArrayMesh.new()
 var sides=SurfaceTool.new()
 var lid=SurfaceTool.new()
 sides.begin(Mesh.PRIMITIVE_TRIANGLES)
 lid.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in points.size():
  var a=points[i]
  var c=points[(i+1)%points.size()]
  var normal=(c-a).cross(Vector3.DOWN).normalized()
  # One continuous bookcase per vertical face, never projected onto the rim.
  var l=a+Vector3.UP*(top-.115)
  var r=c+Vector3.UP*(top-.115)
  var bottom=a+Vector3.DOWN*.1
  var end=c+Vector3.DOWN*.1
  var u=.5-(c-a).length()*.25
  var uv=[Vector2(u,1),Vector2(1-u,1),Vector2(1-u,0),Vector2(u,0)]
  triangle(sides,bottom,end,r,normal,uv.slice(0,3))
  triangle(sides,bottom,r,l,normal,[uv[0],uv[2],uv[3]])
  for step in 5:
   var t=(step+1)*PI/10.
   var inset=.091*(1.-cos(t))
   var h=top-.115+.115*sin(t)
   var p=a*(1.-inset)+Vector3.UP*h
   var q=c*(1.-inset)+Vector3.UP*h
   var n=normal*cos(t)+Vector3.UP*sin(t)
   var prev_n=normal*cos(t-PI/10.)+Vector3.UP*sin(t-PI/10.)
   triangle(lid,l,r,q,[prev_n,prev_n,n],[])
   triangle(lid,l,q,p,[prev_n,n,n],[])
   l=p
   r=q
  triangle(lid,Vector3.UP*top,l,r,Vector3.UP,[])
 sides.set_material(coping(b) if low or b==6 else scene.surface(b,0 if b==8 else 2))
 lid.set_material(coping(b))
 sides.commit(mesh)
 lid.commit(mesh)
 scene.kit[key]=mesh
 return key

func begin():
 flames.clear()
 pending.clear()

# The short end of a stack is panelled, even at a junction with exposed sides.
func panel(mask,i):
 if mask==15:return i%2==1
 if mask & 5==5:return i%2==1
 if mask & 10==10:return i%2==0
 return mask & 5!=0 and i%2==1

func hearth(scene,p,k):
 var glow=StandardMaterial3D.new()
 glow.albedo_color=Color("ffca63")
 glow.emission_enabled=true
 glow.emission=Color("ff872d")
 glow.emission_energy_multiplier=2.8
 var pos=p+Vector3.UP*.38
 for side in [-1,0,1]:
  var flame=scene.tile("prop_flame",pos+Vector3(.16*side,0,.07*side),Vector3.ONE,glow)
  flames.append([flame,k+side*2])
 scene.shine(pos+Vector3.UP*.45,Color("ffaf57"),4.6)

func wall(scene,b,p,mask,low,k,cell,mode):
 if not mask:return
 if (mask & ((mask>>1)|((mask&1)<<3))):
  scene.tile("floor",p,Vector3.ONE,scene.surface(b,0))
 scene.tile(block(scene,b,mask,low),p)
 if low:return
 for i in [2,1,3,0]:
  if not (mask & (1<<i)):continue
  var d=DIRECTIONS[i]
  var dir=Vector3(d.x,0,d.y)
  var at=p+dir
  var yaw=atan2(dir.x,dir.z)
  var axis=cell.x if i%2==0 else cell.y
  var lit=posmod(int(axis),4)==1
  if b==6 and panel(mask,i):
   scene.tile("endcap",at).rotation.y=yaw
  elif lit:
   scene.tile("brazier"+str(b),at).rotation.y=yaw
   var pos=at+dir*.32+Vector3.UP*1.57
   if not fire.has(b):
    var m=StandardMaterial3D.new()
    m.albedo_color=Color(scene.game.LAMPS[b]).lightened(.28)
    m.emission_enabled=true
    m.emission=Color(scene.game.LAMPS[b])
    m.emission_energy_multiplier=2.3
    fire[b]=m
   var flame=scene.tile("prop_flame",pos,Vector3.ONE,fire[b])
   flames.append([flame,k])
   pending.append([pos+dir*.41+Vector3.UP*.18,k])
  elif b==0 and k%3==0:
   scene.tile("ossuary",at).rotation.y=yaw
  elif b==6 or k%3!=0:
   scene.tile("relief"+str(b),at).rotation.y=yaw
  if mode!="map":break

func finish(scene,color):
 first=scene.light_count
 pending.sort_custom(func(a,b):return a[0].length_squared()<b[0].length_squared())
 for source in pending:
  if scene.light_count>=scene.lamps.size():break
  scene.lamps[scene.light_count].shadow_enabled=scene.light_count-first<2
  scene.shine(source[0],color,4.55)

func pulse(scene,t):
 for f in flames:
  var u=t*6+f[1]
  f[0].scale=Vector3(.46,.51+.07*sin(u)+.045*cos(u*2.35),.46)
  f[0].rotation.z=.106*sin(u*1.72)
 var offset=first
 for i in scene.light_count:
  var u=t*6+(pending[i-offset][1] if i>=offset else i)
  scene.lamps[i].light_energy=(1.68 if i<offset else 1.15)+.15*sin(u)+.09*cos(u*2.35)
