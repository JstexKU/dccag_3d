"""Rebuild editable city and jointed actor with blender -b -t 6 --factory-startup -P capital.py"""
from pathlib import Path
import bpy,math,random,os
from mathutils import Vector
from math import sin,cos,pi
random.seed(54)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
mats={}
def mat(h):
 if h not in mats:
  m=bpy.data.materials.new(h);m.use_nodes=True
  bs=m.node_tree.nodes.get('Principled BSDF')
  c=[(v/255)**2.2 for v in bytes.fromhex(h)]+[1]
  bs.inputs['Base Color'].default_value=c;m.diffuse_color=c
  if h in ['ffbe58','54ffed','86eaff']:
   bs.inputs['Emission Color'].default_value=c;bs.inputs['Emission Strength'].default_value=1.5
  if h in ['dfa553','52617b','c1d9e3','dcb361','bcb4c9','b6b069']:
   bs.inputs['Metallic'].default_value=.57
   bs.inputs['Roughness'].default_value=.29
  else:bs.inputs['Roughness'].default_value=.69
  mats[h]=m
 return mats[h]
V=[];F=[];C=[];smooth=set()
def store(name,at=(0,0,0),parent=None):
 mesh=bpy.data.meshes.new(name)
 mesh.from_pydata(V,[],F)
 obj=bpy.data.objects.new(name,mesh);sc.collection.objects.link(obj)
 colors=list(dict.fromkeys(C))
 for h in colors:mesh.materials.append(mat(h))
 for poly,h in zip(mesh.polygons,C):poly.material_index=colors.index(h)
 for idx in smooth:mesh.polygons[idx].use_smooth=True
 smooth.clear()
 mesh.update()
 obj.parent=parent;obj.location=(at[0],-at[1],at[2])
 V.clear();F.clear();C.clear()
 return obj
def solid(a,b,c):
 n=len(a);i=len(V);V.extend(a+b)
 F.extend([tuple(range(i+n-1,i-1,-1)),tuple(range(i+n,i+2*n))])
 for j in range(n):
  k=(j+1)%n;F.append((i+j,i+k,i+n+k,i+n+j))
 C.extend([c]*(n+2))
def box(x,y,z,w,d,h,c,s=1,l=1):
 def row(r,q,t):return [(x+u*w*r/2,-y+v*d*q/2,t) for u,v in [(-1,-1),(1,-1),(1,1),(-1,1)]]
 # Chamfer larger pieces, preserving their footprint and collision edges.
 if min(w,d,h) < .045 or min(s,l)<.35:
  solid(row(1,1,z),row(s,l,z+h),c);return
 e=min(.055,.105*min(w,d,h))
 def border(t,inset):
  a=w*(1+t*(s-1))*.5-inset;b=d*(1+t*(l-1))*.5-inset
  r=min(e,a*.32,b*.32)
  return [(x+u,-y+v,z+t*h) for u,v in [(-a+r,-b),(a-r,-b),(a,-b+r),(a,b-r),(a-r,b),(-a+r,b),(-a,b-r),(-a,-b+r)]]
 rows=[border(0,e*.56),border(e*.62/h,0),border(1-e/h,0)]
 if min(w,d,h)>.17:
  rows.append(border(1-.29*e/h,.29*e))
 rows.append(border(1,e*.76))
 rings(rows,c,False)
def rings(rows,c,soft=True):
 n=len(rows[0]);i=len(V)
 for row in rows:V.extend(row)
 F.append(tuple(range(i+n-1,i-1,-1)));C.append(c)
 for _ in rows[1:]:
  for j in range(n):
   k=(j+1)%n
   if soft:smooth.add(len(F))
   F.append((i+j,i+k,i+n+k,i+n+j));C.append(c)
  i+=n
 F.append(tuple(range(i,i+n)));C.append(c)
def cyl(x,y,z,r,h,c,k=1,n=10):
 n=n*2 if n>=8 else n
 def row(rad,t):return [(x+rad*cos(j*2*pi/n),-y+rad*sin(j*2*pi/n),t) for j in range(n)]
 if n>=16 and k>.25:
  b=min(.035,h*.14,r*.1)
  rows=[row(r*.94,z),row(r,z+b),row(r*k,z+h-b),row(r*k*.94,z+h)]
  if r>.09 and h>.09:
   rows.insert(1,row(.985*r,z+b*.31))
   rows.insert(-1,row(.985*r*k,z+h-b*.31))
  rings(rows,c)
 else:solid(row(r,z),row(r*k,z+h),c)
def beam(a,b,r,c):
 a,b=[Vector((x,-y,z)) for x,y,z in (a,b)]
 u=(b-a).normalized();v=u.orthogonal().normalized()*r;w=u.cross(v)
 length=(b-a).length
 if length<1.e-7:return
 if r>=.038 and length>3.1*r:
  lip=u*min(.13*r,.023)
  profile=[(a,.89),(a+lip,1),(b-lip,1),(b,.89)]
  sides=16
 else:
  profile=[(a,1),(b,1)]
  sides=12
 rings([[p+scale*(v*cos(j*2*pi/sides)+w*sin(j*2*pi/sides)) for j in range(sides)] for p,scale in profile],c)
def gem(x,y,z,r,c):
 # A single closed brilliant cut. Offset the crown against the girdle.
 count=8 if r<.085 else 12
 def band(rad,h,offset):
  return [(x+rad*r*cos((j+offset)*2*pi/count),-y+rad*r*sin((j+offset)*2*pi/count),z+r*h) for j in range(count)]
 rings([band(.61,-.7,0),band(1,.015,0),band(1,.13,0),band(.70,.688,.5),band(.39,.92,.5)],c,False)
dark='452f35';oak='835038';gold='dfa553';stone='97898a';cream='f2d5a3';light='ffbe58';teal='28606a'
roofs=['923d34','bc5134',teal,'374962','763751','596967']
def tree(x,y,r):
 cyl(x,y,0,.135*r,1.4*r,oak,.54,7)
 c,c2=random.choice([('bd4924','e98126'),('c97c1b','efb635'),('365e46','6c9445'),('872738','bf4031')])
 for j in range(3):
  a=j*2.094
  gem(x+.48*r*cos(a),y+.48*r*sin(a),1.6*r,.74*r,c)
 gem(x,y,2.14*r,.84*r,c2)
def garden_tree(x,y):
 # Dense crowns only in the six walkable fountain gardens.
 mid,hi=random.choice([('bd4924','e98126'),('c97c1b','efb635'),('365e46','6c9445'),('872738','bf4031')])
 shade={'bd4924':'853233','c97c1b':'ad4b2c','365e46':'214542','872738':'611d38'}[mid]
 cyl(x,y,0,.159,1.59,oak,.53,14)
 for k in range(6):
  a=k*pi/3
  beam((x,y,.17),(x+.35*cos(a),y+.35*sin(a),.018),.072,oak)
  beam((x,y,.72+.064*k),(x+.63*cos(a),y+.63*sin(a),1.56),.062,oak)
 for k in range(49):
  a=k*2.4
  t=k/49
  r=.732*(1-t*t)**.5
  bx=x+r*cos(a);by=y+r*sin(a);bz=1.36+.92*t+.079*cos(5*a)
  tint=shade if t<.24 else mid if t<.73 else hi
  rings([[(bx+.37*cos(h)*cos(i*pi/6),-by+.354*cos(h)*sin(i*pi/6),bz+.296*sin(h)) for i in range(12)] for h in [-1.52,-.96,-.36,.25,.83,1.52]],tint)
  for n in range(6):
   f=a+n*.79
   u=Vector((cos(f),-sin(f),0))
   v=Vector((sin(f),cos(f),0))
   b=Vector((bx,-by,bz+.099))+.213*u
   rows=[]
   for step in range(5):
    m=step*.25
    d=b+u*.318*m+Vector((0,0,.12*sin(m*pi)-.09*m))
    w=.004+.088*sin(pi*m)
    rows.append([d+v*w,d+Vector((0,0,w*.51)),d-v*w,d-Vector((0,0,w*.14))])
   rings(rows,hi if n%4==0 else tint,False)
lights=[]
def lantern(x,y,style=0):
 lights.append([x,y,style])
def house(x,y,w,d,h,roof,kind=-1):
 plaster=random.choice([cream,'f4bb79','c7855f','e3bb98'])
 if kind in [1,2,4]:plaster='e7d5bb'
 box(x,y,0,w+.18,d+.18,.42,stone)
 box(x,y,.36,w,d,h-.36,plaster)
 for side in (-1,1):
  for sign in (-1,1):box(x+side*(w/2-.05),y+sign*(d/2-.05),.28,.19,.19,h,dark)
 for z in [h-.22,h*.54]:box(x,y,z,w+.14,d+.14,.14,dark)
 fy=y+d/2
 for dx in [-.34,.34]:
  for z in ([.71,h*.55+.12] if h>3.4 else [.76]):
   u=x+dx*w
   box(u,fy,z,.83,.14,.97,dark)
   box(u,fy+.08,z+.08,.62,.06,.74,light)
   box(u,fy+.13,z+.07,.056,.045,.78,oak)
   box(u,fy+.13,z+.49,.65,.05,.06,oak)
   for side in (-1,1):
    beam((u+.36*side,fy,z-.34),(u+.36*side,fy+.19,z-.064),.049,dark)
    box(u+.348*side,fy+.097,z+.064,.053,.08,.834,oak)
   box(u,fy+.082,z+.87,.944,.202,.084,oak)
   box(u,fy+.1,z-.08,.98,.29,.12,oak)
  box(x+dx*w*.64,fy,.34,.12,.17,h-.35,dark)
 for i in [-1,1]:
  for dy in [-.22,.22]:
   box(x+i*w*.5,y+d*dy,.83,.15,.65,.96,dark)
   box(x+i*(w*.5+.08),y+d*dy,.91,.05,.49,.79,light)
 box(x,fy,.02,1.27,.25,1.96,dark)
 box(x,fy+.13,.02,.99,.1,1.78,oak)
 for z in [.4,1.35]:box(x,fy+.19,z,1,.05,.075,gold)
 # Door leaves, riveted straps, knocker and carved lintel.
 for j in range(1,6):box(x-.495+.165*j,fy+.182,.17,.011,.012,1.61,dark)
 for z in [.4,1.35]:
  for dx in [-.421,-.273,.273,.421]:gem(x+dx,fy+.217,z+.037,.038,dark)
 beam((x+.261,fy+.16,.91),(x+.261,fy+.268,.91),.082,gold)
 for j in range(18):
  def handle(i):return (x+.261+.089*cos(i*pi/9),fy+.265,.83+.094*sin(i*pi/9))
  beam(handle(j),handle(j+1),.019,gold)
 for side in (-1,1):
  box(x+side*.573,fy+.123,.14,.118,.165,1.71,oak)
  for level in [.16,1.75]:box(x+side*.573,fy+.153,level,.194,.205,.117,stone)
 for j in range(9):
  box(x+(j-4)*.154,fy+.143,1.86,.148,.221,.214 if j==4 else .159,stone if j!=4 else gold,.88)
 box(x,fy+.35,0,1.65,.91,.15,stone)
 for i in range(5):
  width=w+.66-i*.16;depth=(d+.78)*(1-i*.19)
  box(x,y,h+i*.41,width,depth,.46,roof,(width-.21)/width,max(.07,(depth-(d+.78)*.2)/depth))
  # Offset courses of tapered shingles. Ridges follow the actual roof slope.
  pitch=(d+.78)*.1
  count=max(5,int(width/.51))
  for sign in (-1,1):
   for j in range(count):
    u=(j+.5)/count-.5
    def shingle(t):
     hw=(width-.21*t)*.486/count
     cx=x+u*(width-.21*t)
     yy=y+sign*(depth*.5-pitch*t+.008)
     zz=h+i*.41+.46*t
     return [(cx+sign*dx,-yy-sign*lip,zz) for dx,lip in [(-hw,0),(0,.047),(hw,0),(0,-.021)]]
    solid(shingle(.005),shingle(.989),roof)
 box(x,y,h+2.01,w+.14,.26,.18,gold if kind>=0 else dark)
 box(x+w*.28,y-.48,h+.55,.46,.54,1.79,stone)
 box(x+w*.28,y-.48,h+2.26,.61,.68,.18,dark)
 for j in range(4):
  box(x+w*.28,y-.48,h+1.49+.192*j,.486,.565,.043,dark)
 box(x+w*.28,y-.48,h+2.44,.411,.489,.013,'292537')
 if kind in [0,3,5,6,7]:
  for j in range(9):box(x+(j-4)*.51,fy+.52,2.16,.52,1.43,.27,cream if j%2 else roof,1,.82)
  for a in [-2.14,2.14]:cyl(x+a,fy+.98,0,.064,2.26,oak)
 if kind in [1,2,4,7]:
  for a in [-1,1]:
   u=x+3.3*a
   cyl(u,y,0,1.04,h+1.14,plaster,1,8)
   cyl(u,y,h+.9,1.25,.25,dark)
   cyl(u,y,h+1.14,1.42,3.2,roof,.055,8)
   gem(u,y,h+4.38,.2,gold)
   box(u,y+.99,h-.46,.36,.15,.92,light)
 if kind==2:
  beam((x,y,h+2),(x,y,h+4),.1,gold);beam((x-.55,y,h+3.45),(x+.55,y,h+3.45),.09,gold)
 if kind==3:
  for a in [-2,2]:cyl(x+a,fy+1.3,0,.44,.88,oak);cyl(x+a,fy+1.3,.57,.45,.086,dark)
 if kind==5:
  box(x+2,fy+.64,0,1.5,1.2,.74,stone);gem(x+2,fy+.69,.88,.44,light)
 if kind==6:
  for a in [-2,2]:box(x+a,fy+.5,.71,1,.16,1.32,'af572c',.66)
 if kind>=0:
  # Raised scalloped tile courses on both pitches, staggered by half a tile.
  tones=[roof,''.join('%02x'%int(v*.84) for v in bytes.fromhex(roof)),''.join('%02x'%min(255,int(v*1.14)) for v in bytes.fromhex(roof))]
  for s in [-1,1]:
   for k in range(10):
    reach=(d+.78)*.5*(1-.095*k)
    span=w+.66-.08*k
    for j in range(16):
     u=x+span*((j+.5+.36*(k%2))/16-.5)
     r=span/32
     rows=[]
     for t in [0,.5,.89,1]:
      rows.append([(u+q*r,-y-s*(reach-.207*t+.059*(1-q*q)*(1-t)),h+.205*k+.232*t+.043*(1-q*q)) for q in [-1,-.7,0,.7,1]])
     for a,b in zip(rows,rows[1:]):
      for f in range(4):
       points=[a[f],a[f+1],b[f+1],b[f]]
       if s<0:points.reverse()
       ix=len(V);V.extend(points);F.append(tuple(range(ix,ix+4)));C.append(tones[(j*j+7*k+j*k)%3])
   beam((x+s*.61,fy+.18,.115),(x+s*.61,fy+.18,1.92),.072,dark)
   for t in [-1,1]:
    u=x+t*2.15
    for z in ([.71,h*.55+.12] if h>3.4 else [.76]):
     box(u+s*.491,fy+.11,z,.172,.12,.89,roof)
     for a in range(6):box(u+s*.491,fy+.182,z+.073+.131*a,.17,.052,.044,oak)
   for z in [.28,1.61,1.87]:cyl(x+s*.61,fy+.18,z,.09,.078,gold)
   if kind in [0,3,5,6,7]:
    beam((x+s*2.14,fy+.97,1.74),(x+s*1.66,fy+.97,2.18),.046,oak)
    for z in [.16,1.72,2.08]:cyl(x+s*2.14,fy+.98,z,.09,.06,gold)
   for i in range(6):
    box(x+s*3.13,fy,.41+i*.43,.264,.259,.408,stone if i%2 else dark)
  for j in range(11):
   u=x+(j-5)*.546
   beam((u-.266,y,h+2.17),(u+.266,y,h+2.17),.162,roof)
  for i in range(5):box(x-.4+i*.2,fy+.19,.12,.177,.04,1.58,oak if i%2 else dark)
  gem(x+.289,fy+.253,.855,.079,gold)
  for a in range(12):
   t=pi*a/12;v=t+pi/12
   beam((x+.618*cos(t),fy+.171,1.81+.266*sin(t)),(x+.618*cos(v),fy+.171,1.81+.266*sin(v)),.067,oak)
  if kind in [0,3,5,6,7]:
   for j in range(9):
    u=x+(j-4)*.51
    box(u,fy+1.184,1.96,.5,.085,.27,cream if j%2 else roof)
    box(u,fy+1.184,1.832,.26,.085,.133,cream if j%2 else roof,1.91)
def gate(x,y):
 for side in [-1,1]:
  u=x+side*2.72
  cyl(u,y,0,1.38,4.7,'5d5364',1,8)
  for z in [.2,3.7,4.68]:cyl(u,y,z,1.55,.28,stone,1,8)
  cyl(u,y,4.96,1.65,2.85,teal,.03,8)
  gem(u,y,7.88,.18,gold)
  box(u,y+1.35,1.6,.88,.13,2.21,'a32739');box(u,y+1.44,2.03,.15,.08,1.52,gold)
 box(x,y,0,4,.9,4.14,'433e54')
 box(x,y+.51,0,2.92,.17,2.32,'54ffed')
 for j in range(17):
  a=pi*j/16
  box(x+1.58*cos(a),y+.62,2.25+1.56*sin(a),.48,.61,.51,stone)
  box(x+1.35*cos(a),y+.49,2.15,.29,.19,.21+1.34*sin(a),'54ffed')
 for i in [-1,1]:box(x+1.61*i,y+.62,0,.44,.64,2.4,stone)
 for i in range(-3,4):box(x+i*.55,y,4.12,.33,.92,.51,stone)
 for j in range(3):box(x,y+1+j*.53,0,3.57,.58,.42-.12*j,stone)
box(45,25,-.39,260,210,.32,'65734b')
for x in [4,9,23,30,38,52,59,67,81,84]:
 box(x+.5,21,-.055,2.51,42,.059,'ba9a7d')
for y in [2,12,16,26,30,40]:
 box(44.5,y+.5,-.047,84,2.64,.058,'b59a86')
 for j in range(3):
  for k in range(56):
   box(3+k*1.49+(j%2)*.61,y-.32+j*.82,.011,1.447,.785,.017,random.choice(['c7ac97','d7bc9d','c4aa93','bda38d']))
for x in [26.5,55.5]:
 for y in [9,23,37]:
  box(x,y,-.04,7,1.43,.062,'dcbd8a')
  for row in range(4):
   for j in range(10):
    box(x-3.28+j*.718+.17*(row%2),y-.556+row*.372,-.044,.706,.362,.063,['ab8875','b4957c','c9a989','bca68c'][(j*19+row*7+j*row)%4])
  fy=y-2.67
  # Water is rendered by the game. Both lips surround a recessed pool.
  cyl(x,fy,0,1.52,.17,stone,1.04,32)
  cyl(x,fy,.17,1.47,.16,'276472',1,32)
  def lip(rad,h,r,tint):
   rings([[(x+(rad+r*cos(t*pi/8))*cos(k*pi/40),-fy+(rad+r*cos(t*pi/8))*sin(k*pi/40),h+r*sin(t*pi/8)) for k in range(80)] for t in range(17)],tint)
  lip(1.46,.344,.129,cream)
  lip(1.55,.252,.038,gold)
  cyl(x,fy,.3,.407,.69,cream,.46,24)
  for z,r in [(.48,.374),(.831,.256),(1.004,.306)]:lip(r,z,.052,gold)
  cyl(x,fy,.96,.246,.266,cream,2.52,32)
  lip(.605,1.219,.053,gold)
  cyl(x,fy,1.221,.105,.134,gold,.78,24)
  for sign in [-1,1]:
   garden_tree(x+sign*1.99,y-4.34)
   garden_tree(x+sign*2.91,y+1.66)
   lantern(x+sign*2.267,y-1.11,1)
   for k in range(7):
    box(x+sign*1.38,y-1.263+.062*k,.526,1.42,.057,.032,dark if k%2 else oak)
   for z in [.45,.78]:box(x+sign*1.38,y-1.07,z,1.43,.32,.11,oak)
   for dx in [-.48,.48]:box(x+sign*1.38+dx,y-1.07,0,.1,.18,.8,dark)
   for j in range(14):
    bx=x+sign*random.uniform(.32,1.7);by=y+random.uniform(1,2)
    flower=random.choice(['e95044','ffbc3d','fff0b0','bd659c'])
    cyl(bx,by,-.07,.024,.289,'365e46')
    for k in range(5):
     gem(bx+.069*cos(k*1.257),by+.069*sin(k*1.257),.195,.078,flower)
    gem(bx,by,.227,.061,'efb635')
store('Promenades')
for row in range(3):
 y=9+14*row
 for col,x in enumerate([16,45,74]):
  kind=[[0,1,2],[7,8,3],[6,5,4]][row][col]
  if kind==8:gate(x,y)
  else:house(x,y,6.35,3.79,3.35 if kind in [0,5,6] else 4.19,['b22d32','344a7b',teal,'ae4728','613c70','454555','96512b','3c9082'][kind],kind)
  for sign in [-1,1]:
   garden_tree(x+4.58*sign,y+.22)
   lantern(x+sign*3.74,y+2.28)
   house(x+sign*3.29,y-3.54,3.64,2.65,random.uniform(2.49,4.25),random.choice(roofs))
  if kind==0:
   for side in [-1,1]:
    for j in range(4):gem(x+side*(1.15+j*.32),y+2.35,.65,.18,['d43c28','8aa244','d99024','aa3847'][j])
    box(x+side*1.66,y+2.35,.09,1.71,.66,.49,oak)
  # Work surfaces are tucked into the recess between the window and sidewalk.
  if kind in [1,2,4,7]:
   for sign in [-1,1]:
    u=x+sign*1.98
    v=y+2.25
    for leg in [-.54,.54]:
     box(u+leg,v,.025,.095,.47,.77,dark)
    box(u,v,.73,1.51,.63,.11,oak)
    box(u,v+.32,.735,1.54,.035,.071,gold)
    if kind==1:
     for k in range(5):box(u+.22+.027*k,v,.85+.064*k,.57,.39,.061,["823550","375b6b",cream][k%3])
     cyl(u-.37,v,.84,.105,.17,"323042",.64)
     beam((u-.37,v,.91),(u-.22,v,1.4),.026,cream)
    elif kind==2:
     for k in range(5):
      h=.16+.073*((k+1)%3)
      cyl(u-.48+.24*k,v,.84,.075,h,cream)
      gem(u-.48+.24*k,v,.88+h,.06,light)
    elif kind==4:
     for a in [-.39,.39]:
      box(u+a,v,.84,.28,.26,.18,dark)
      cyl(u+a,v,1.,.049,.96,"afbbb9",.08,8)
      box(u+a,v,1.22,.44,.066,.087,gold)
    else:
     for k in range(4):
      f=u-.48+.32*k
      gem(f,v,.99,.147,["86eaff","812754","53b583","e68731"][k])
      cyl(f,v,1.04,.061,.17,teal)
      cyl(f,v,1.21,.074,.054,oak)
  store('Ward'+str(kind))
for y in [6,10,20,24,34,38]:
 for x in [1,34.5,63.5,88]:
  house(x,y,4.55,3.33,random.uniform(2.38,4.51),random.choice(roofs))
 for x in [7.05,82.99]:tree(x,y,1)
 store('Homes'+str(y))
for y in [14.94,28.94,43.3]:
 for x in range(12,81,3):
  if x not in [24,30,39,51,60,66]:
   # Keep both lanes leading to each bridge free, without changing later random draws.
   u={15:14,45:43,75:76.7}.get(x,x) if y>42 else x
   tree(u,y,random.uniform(.55,.87))
# South gardens, canal and bridges
box(45,50.5,-.05,87,4.35,.067,'318696')
for y in [48.3,52.7]:
 box(45,y,0,85,.27,.25,stone)
for j in range(145):
 box(random.uniform(3,86),random.uniform(48.6,52.4),.021,random.uniform(.27,1.56),.061,.012,'6fbeb9')
for y in [46,54,58]:
 box(44.5,y+.5,-.04,84,2.38,.064,'d3b392')
for x in [4,16,30,45,59,74,84]:
 box(x+.5,50,-.031,2.22,19,.063,'d6b596')
 for j in range(16):
  box(x+.5,48.1+j*.32,.043,2.33,.305,.114,oak)
 for side in [-1,1]:
  beam((x+.5+side*1.14,48,.85),(x+.5+side*1.14,53,.85),.065,dark)
  for z in range(48,54):cyl(x+.5+side*1.14,z,.1,.076,.79,dark)
  lantern(x+.5+side*1.54,47.87,2)
for left,right in zip([4,16,30,45,59,74],[16,30,45,59,74,84]):
 for x in range(left+3,right-1,2):
  tree(x,44.22,random.uniform(.91,1.25));tree(x,56.98,.86)
  for j in range(7):
   gem(x+random.uniform(-.75,.75),random.uniform(42.4,43.32),.25,.17,random.choice(['e7553c','f09733','eeb8d9']))
 for x in [left+4,right-3]:
  for z in [.37,.73]:box(x,53.34,z,2,.29,.12,oak)
  for a in [-.8,.8]:box(x+a,53.34,0,.13,.21,.76,dark)
store('RiverGardens')
for j in range(244):
 x=random.uniform(-27,117);y=random.uniform(-25,83)
 if -9<x<100 and -7<y<67:continue
 r=random.uniform(1,3)
 cyl(x,y,0,r,2.45*r,random.choice(['285a48','335047','467454']),.02,7)
 for t in [.27,.58]:
  cyl(x,y,r*t,r*(1.11-t*.34),r*(2.45-t),C[-1],.015,9)
 cyl(x,y,r*.115,1.19*r,.22*r,C[-1],.766,11)
store('Hills')

for y in [-3,63]:
 for x in range(-8,100,5):house(x,y,4.61,4.1,random.uniform(3,6),random.choice(roofs))
for x in [-4,94]:
 for y in range(2,62,5):house(x,y,4.31,4.37,random.uniform(2,5.3),random.choice(roofs))
store('Outskirts')
def export(path):
 bpy.ops.export_scene.gltf(filepath=os.path.abspath('game/'+path+'.glb'),export_format='GLB',export_animations=False,export_cameras=False,export_lights=False)
export('Capital')
city=list(sc.objects)
for obj in city:sc.collection.objects.unlink(obj)
skin='dc996e';coat='3d82a6';boot='382733'
box(0,0,-.076,.37,.31,.23,coat,.88,.86)
box(0,0,.135,.32,.27,.39,coat,1.31,1.07)
box(0,0,.149,.38,.31,.075,dark)
box(0,.162,.154,.09,.04,.06,gold)
box(0,0,.481,.47,.35,.102,'dcb361',.81,.93)
box(0,0,.55,.18,.16,.12,skin)
for s in [-1,1]:
 beam((s*.18,.12,.476),(s*.117,.146,.204),.032,oak)
body=store('Spine' ,(0,0,.78))
gem(0,0,.173,.238,skin)
gem(0,-.048,.262,.256,oak)
for i in [-1,1]:
 box(i*.088,.198,.157,.052,.04,.067,boot)
 box(i*.208,-.02,.108,.073,.22,.21,oak)
box(0,.217,.092,.057,.048,.067,skin)
head=store('Head',(0,0,.607),body)
cyl(0,0,.319,.313,.067,coat,1,12);cyl(0,0,.38,.215,.169,coat,.64)
cyl(0,0,.389,.215,.035,gold,.946,16)
store('Hat' ,(0,0,0),head)
box(0,-.21,.17,.35,.17,.31,oak)
box(0,-.21,.33,.41,.19,.076,gold)
for s in [-1,1]:
 box(.118*s,-.297,.189,.044,.021,.214,dark)
 gem(.118*s,-.306,.283,.031,gold)
 box(.186*s,-.209,.208,.069,.11,.103,oak)
store('Pack' ,(0,0,0),body)
for side,s in [('L',-1),('R',1)]:
 box(0,0,-.357,.146,.164,.367,'554453',1.18,1.09)
 box(.071*s,0,-.344,.035,.149,.106,dark)
 upper=store('Thigh'+side,(s*.106,0,.78))
 box(0,0,-.327,.132,.149,.356,boot,1.1,1.09)
 box(0,.06,-.419,.149,.267,.119,boot)
 box(0,0,-.11,.159,.178,.065,oak)
 box(0,.06,-.419,.154,.279,.033,dark)
 gem(0,.088,-.078,.031,gold)
 store('Knee' +side,(0,0,-.36),upper)
 gem(0,0,0,.125,coat);box(0,0,-.294,.134,.15,.317,coat,1.24,1.27)
 arm=store('Sleeve'+side,(s*.267,0,.466),body)
 box(0,0,-.22,.117,.127,.247,oak)
 box(0,0,-.221,.133,.14,.064,gold)
 gem(0,.01,-.275,.093,skin)
 store('Elbow'+side,(0,0,-.286),arm)
for a in [-1,1]:
 cyl(.165*a,0,.302,.105,.211,'716056',.015,5)
 cyl(.165*a,.041,.308,.061,.16,'b8786b',.02,9)
 cyl(.165*a,.064,.334,.036,.122,'ba837b',.15,7)
store('Ears'  ,(0,0,0),head)
for a in [-1,1]:
 beam((.16*a,0,.28),(.31*a,0,.42),.076,cream)
 beam((.31*a,0,.42),(.28*a,0,.58),.041,gold)
 beam((.282*a,0,.393),(.31*a,0,.421),.08,gold)
 cyl(.28*a,0,.56,.042,.101,cream,.014,9)
store('Horns' ,(0,0,0),head)
box(0,.189,-.106,.215,.12,.189,oak,1.34,.9)
for j in range(5):cyl((j-2)*.041,.234,-.172+.018*abs(j-2),.006,.161,oak,5,8)
store('Beard' ,(0,0,0),head)
export('Walker')
rig=list(sc.objects)
for obj in rig:
 if not obj.parent:obj.location+=Vector((45,-12,0))
for obj in rig:sc.collection.objects.unlink(obj)
exec(Path("lamplighter.py").read_text())
for obj in city+rig:sc.collection.objects.link(obj)
sc.world=bpy.data.worlds.new('Twilight')
sc.world.color=(.5,.57,.81)
bpy.ops.object.light_add(type='SUN',location=(15,-10,20))
sun=bpy.context.object;sun.rotation_euler=(.47,-.6,.12);sun.data.energy=3;sun.data.color=(1,.77,.53);sun.data.angle=.13
bpy.ops.object.camera_add()
cam=bpy.context.object;sc.camera=cam;cam.data.type='ORTHO'
def view(x,y,size):
 target=Vector((x,-y,1))
 cam.location=target+Vector((7,-21,23));cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler()
 cam.data.ortho_scale=size
view(45,30,120)
sc.render.engine='CYCLES';sc.cycles.samples=4;sc.cycles.use_denoising=True
sc.render.resolution_x=1440;sc.render.resolution_y=810;sc.render.resolution_percentage=100
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('Capital.blend'),compress=True)
