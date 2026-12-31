"""City only: blender -b -t 4 --factory-startup -P capital.py -- --city-only
Use --lamps-only for the street lamp library. Omit flags for the full editable scene and Walker export.
"""
from pathlib import Path
from contextlib import contextmanager
import bpy,math,random,os,sys,json,bisect
from mathutils import Vector
from math import sin,cos,pi
city_pass=True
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
# Shared with Godot. Slopes stay below one to keep neighbouring streets ordered.
plan=json.loads((Path(__file__).parent/'game/capital_layout.json').read_text())
# Only the lanes inside a district move. Leave the civic spine in world space.
quarters=[(q['width'],[[y,dx] for y,dx,dz in q['streets']],[[y,dz] for y,dx,dz in q['streets']])
          for q in plan['quarters'].values()]
def shift(axis,t):
 i=bisect.bisect_right(axis,[t,math.inf])
 if not i or i==len(axis):return 0.
 a,b=axis[i-1];c,d=axis[i]
 return b+(d-b)*(t-a)/(c-a)

def plot(x,v,z):
 dx=0.
 dy=shift(plan['river'],x)*shift(plan['river_weight'],-v)
 for width,side,depth in quarters:
  if width[0][0]<x<width[-1][0]:
   w=shift(width,x)
   dx+=w*shift(side,-v)
   dy+=w*shift(depth,-v)
 return x+dx,v-dy,z

def breaks(*profiles):
 return sorted({a for profile in profiles for a,b in profile})
columns=breaks(plan['river'],*(q[0] for q in quarters))
row_cuts=breaks(plan['river_weight'],*(q[1] for q in quarters))
rigid=[]

V=[];F=[];C=[];smooth=set()
anchors=[]
def anchor(name):
 # Average the current primitive's vertices after the lot transform.
 anchors.append((name,len(V)))

def store(name,at=(0,0,0),parent=None,local=False):
 mesh=bpy.data.meshes.new(name)
 if city_pass and not local and name not in ('Hills','Ramparts'):
  # Houses use a rigid local frame so walls, rafters and windows stay square.
  start=0
  for first,last,x,y in rigid:
   V[start:first]=[plot(*p) for p in V[start:first]]
   u,v,_=plot(x,-y,0)
   left,right=plot(x-2,-y,0),plot(x+2,-y,0)
   a=math.atan2(right[1]-left[1],right[0]-left[0])
   c,s=cos(a),sin(a)
   V[first:last]=[(u+(i-x)*c-(j+y)*s,v+(i-x)*s+(j+y)*c,k) for i,j,k in V[first:last]]
   start=last
  V[start:]=[plot(*p) for p in V[start:]]
  rigid.clear()
  for kind,end in anchors:
   marker=bpy.data.objects.new(kind+str(end),None)
   sc.collection.objects.link(marker)
   marker.location=sum((Vector(p) for p in V[end-8:end]),Vector())/8
  anchors.clear()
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
@contextmanager
def moving(name,x,y,z):
 # Export each moving part around a real pivot. Keep lot geometry batched.
 global V,F,C,smooth
 batch=V,F,C,smooth
 V,F,C,smooth=[],[],[],set()
 try:
  yield
  u,v,h=plot(x,-y,z)
  store(name,(u,-v,h),local=True)
 finally:
  V,F,C,smooth=batch

def solid(a,b,c):
 n=len(a);i=len(V);V.extend(a+b)
 F.extend([tuple(range(i+n-1,i-1,-1)),tuple(range(i+n,i+2*n))])
 for j in range(n):
  k=(j+1)%n;F.append((i+j,i+k,i+n+k,i+n+j))
 C.extend([c]*(n+2))
def box(x,y,z,w,d,h,c,s=1,l=1):
 # Split long road and quay meshes at bends, including the capstones.
 if city_pass and max(w,d)>4 and min(w,d)<8 and s==l==1:
  horizontal=w>d
  center,length,axis=(x,w,columns) if horizontal else (y,d,row_cuts)
  lo,hi=center-length/2,center+length/2
  cuts=[lo]+[a for a in axis if lo+.001<a<hi-.001]+[hi]
  if len(cuts)>2:
   for a,b in zip(cuts,cuts[1:]):
    if horizontal:box((a+b)/2,y,z,b-a,d,h,c)
    else:box(x,(a+b)/2,z,w,b-a,h,c)
   return
 def row(r,q,t):return [(x+u*w*r/2,-y+v*d*q/2,t) for u,v in [(-1,-1),(1,-1),(1,1),(-1,1)]]
 # Chamfer larger pieces, preserving their footprint and collision edges.
 if (city_pass and min(w,d,h)<.23) or min(w,d,h) < .045 or min(s,l)<.35:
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
 n=n*2 if n>=8 and not city_pass else n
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
 if city_pass:
  profile=[(a,1),(b,1)]
  sides=6 if r<.06 else 8
 elif r>=.038 and length>3.1*r:
  lip=u*min(.13*r,.023)
  profile=[(a,.89),(a+lip,1),(b-lip,1),(b,.89)]
  sides=16
 else:
  profile=[(a,1),(b,1)]
  sides=12
 rings([[p+scale*(v*cos(j*2*pi/sides)+w*sin(j*2*pi/sides)) for j in range(sides)] for p,scale in profile],c)
def gem(x,y,z,r,c):
 # A single closed brilliant cut. Offset the crown against the girdle.
 count=6 if city_pass else (8 if r<.085 else 12)
 def band(rad,h,offset):
  return [(x+rad*r*cos((j+offset)*2*pi/count),-y+rad*r*sin((j+offset)*2*pi/count),z+r*h) for j in range(count)]
 rings([band(.61,-.7,0),band(1,.015,0),band(1,.13,0),band(.70,.688,.5),band(.39,.92,.5)],c,False)
dark='452f35';oak='835038';gold='dfa553';stone='97898a';cream='f2d5a3';light='ffbe58';teal='28606a'
ward_roofs=['a03838','344a7b',teal,'9e503d','674257','454555','865032','3c9082']
def foliage(x,y,z,w,d,h,phase,tint):
 # Uneven, offset rings give the crown a lit shoulder and a narrow underside.
 rows=[]
 for k,(level,radius) in enumerate([(-.84,.49),(-.19,1.),(.59,.82),(.92,.34)]):
  row=[]
  for i in range(6):
   a=phase+i*pi/3+k*.21
   r=radius*(1+.14*sin(3.7*i+phase+k))
   row.append((x+w*(r*cos(a)+level*.14),-y+d*r*sin(a),z+h*(level+.108*sin(a*3+k))))
  rows.append(row)
 rings(rows,tint,False)

def tree(x,y,r,style=None):
 style=style if style is not None else int(x*7+y*3)%4
 colors=[('305748','608053'),('496447','8f994d'),('9b5237','cd8639'),('7d353f','b95736')]
 low,high=colors[(int(x/6)+int(y/5)+random.randrange(2))%4]
 # Local variation must not advance the generator for neighbouring lots.
 angle=(x*3.71+y*7.53)%(2*pi)
 if style==0:
  for j in range(3):
   a=angle+j*2.39
   foliage(x+.38*r*cos(a),y+.24*r*sin(a),r*(.32+.09*j),.49*r,.41*r,.39*r,a,low if j!=2 else high)
  return
 r*=1+.09*sin(angle*3)
 if style==1:
  # Narrow cypresses on medians, with taller solitary specimens.
  side=.13*cos(angle)
  cyl(x,y,0,.108*r,1.31*r,oak,.53,6)
  for j in range(3):
   a=angle+2.4*j
   beam((x,y,.54*r),(x+.37*r*cos(a),y+.34*r*sin(a),1.25*r),.045*r,oak)
  foliage(x,y,1.48*r,.59*r,.51*r,.86*r,angle,low)
  foliage(x+r*side,y,2.18*r,.43*r,.42*r,r*(.83+.18*sin(angle)),angle+1,high)
  return
 if style==3:r*=1.14
 dx,dy=.14*r*cos(angle),.13*r*sin(angle)
 fork=(x+dx,y+dy,1.29*r)
 beam((x,y,0),fork,.119*r,oak)
 for j in range(4):
  a=angle+j*2.4
  length=r*(.54+.17*sin(a*4))*(1.15 if style==3 else .89)
  u=x+dx+length*cos(a);v=y+dy+.84*length*sin(a)
  h=1.48+r*(.66+.23*j)
  joint=(u-.18*r*cos(a),v-.16*r*sin(a),h-.54*r)
  beam(fork,joint,.069*r,oak)
  beam(joint,(u,v,h),.044*r,dark)
  foliage(u,v,h,.66*r,.59*r,r*(.55 if style==3 else .69),a,low if j<2 else high)
 foliage(x+dx*2,y+dy*2,1.48+1.68*r,.68*r,.63*r,.66*r,angle,high)
 if city_pass and 3<x<86 and 1<y<60:anchor('LeafSource')

def hedge(x,y,w,d,h):
 # One straight clipped base with a broken line of new growth.
 box(x,y,.13,w,d,h*.74,'305748',.96,.89)
 n=max(1,round(w/.54))
 for j in range(n):
  u=x+w*((j+.5)/n-.5)
  box(u,y,.13+h*.69,w/n*1.01,d*.89,h*(.27+.067*cos(j*2.4+x)),'496447' if j%3 else '608053',.86,.75)

def pot(x,y,z,s,tint):
 cyl(x,y,z,.17*s,.39*s,'9b5237',1.45,8)
 cyl(x,y,z+.35*s,.27*s,.086*s,'cd8639',1,8)
 foliage(x,y,z+.5*s,.29*s,.26*s,.24*s,x,'496447')
 for i in range(4):
  a=x+i*2.4
  cyl(x+.157*s*cos(a),y+.15*s*sin(a),z+s*(.64+.07*cos(a)),s*.052,.097*s,tint,1.72,5)

def ivy(x,y,z,length,side):
 # Paired leaves fan away from the stem. Keep the centre of the glazing clear.
 for k in range(3):
  u=x+side*k*.23
  v=y+.028*k
  h=z
  for i in range(round(length*(1-.26*k)/.23)):
   a=u+.079*sin(i*1.67+x)
   beam((u,v,h),(a,v,h-.23),.022,'305748')
   for s in (-1,1):
    p=len(V)
    w=.12+.032*sin(i+k+s)
    V.extend([(a,-v,h),(a+s*w,-v-.074,h-.03),(a+s*w*1.34,-v-.12,h-.23),(a+s*w*.19,-v-.064,h-.16),(a+s*w*.72,-v-.15,h-.104)])
    for j in range(4):
     face=(p+j,p+(j+1)%4,p+4)
     F.append(face if s<0 else face[::-1]);C.append('496447' if (i+j+k)%3 else '608053')
   u=a;h-=.23

def sill(x,y,z,tint):
 box(x,y+.13,z,1.05,.34,.18,oak,1.08,1.08)
 for i in range(5):
  u=x+(i-2)*.21
  cyl(u,y+.19,z+.16,.135,.141,'496447',.68,6)
  cyl(u,y+.22,z+.26+.046*sin(i*2+x),.064,.083,tint if i%3 else cream,1.48,6)

def garden_tree(x,y,scale=1.):
 tree(x,y,scale*random.uniform(.83,1.12),random.choice([1,2,2,3]))

def planter(x,y,w):
 first=len(V)
 box(x,y,-.066,w,.51,.446,'8e6650',1.09,1.1)
 for j in range(int(w*4)):
  u=x-w*.5+.15+j*.25
  gem(u,y,.44,.241,'496447')
  for k in [-1,1]:gem(u+.08*k,y+.07*k,.61,.094,random.choice(['d38049','ecd7ad','ac4852']))
 rigid.append((first,len(V),x,y))

def barrel(x,y,s=1):
 cyl(x,y,0,.39*s,.92*s,oak,1,10)
 for h in [.11,.72]:cyl(x,y,h*s,.41*s,.083*s,'43434b',1,10)
 cyl(x,y,.922*s,.337*s,.023,dark,1,10)

def crate(x,y,z=0):
 box(x,y,z,.77,.73,.68,oak)
 for h in [.08,.55]:box(x,y,z+h,.82,.77,.07,dark)
 beam((x-.3,y+.39,z+.09),(x+.3,y+.39,z+.59),.051,'af8656')

def gable(x,y,z,w,d,h,c):
 box(x,y,z,w,d,h,c,.025,1)
 for sign in [-1,1]:
  beam((x,y+d/2,z+h),(x+sign*w*.5,y+d/2,z),.075,dark)

# House lots retain their frontage and the city's seeded variation stream.
ward_tiles={
 'quay':('546766','4c5968','775449'),
 'exchange':('91493b','814337','865043'),
 'chapter':('4c5968','546766','61706b'),
 'court':('4c5968','52617b','784347'),
 'kilns':('775449','60635a','814337'),
}
def ward_at(x,y):
 if y>46:return 'quay'
 if y>29:return 'kilns'
 if x<31:return 'exchange'
 if x>59:return 'chapter'
 return 'court'

def local_front(x,y,w,d,h,slot,ward,roof):
 f=y+d*.5
 if ward=='exchange':
  # Drapers' hoods above the street windows, with alternating woven hems.
  for side in (-1,1):
   u=x+side*w*.34
   for i in range(-2,3):
    tint=cream if i%2 else ('496447' if slot%2 else roof)
    box(u+i*.21,f+.31,1.88,.21,.56,.083,tint)
    box(u+i*.21,f+.56,1.73,.21,.08,.17,tint,.81)
 elif ward=='quay':
  # A high loading hatch and projecting tackle on the canal side.
  if slot in (1,3):
   box(x,f+.05,h+.06,1.09,.12,1.16,dark)
   for s in (-1,1):
    box(x+s*.23,f+.13,h+.12,.43,.09,1.,oak)
    for t in (.26,.92):box(x+s*.23,f+.19,h+t,.39,.04,.06,dark)
   box(x,f+.37,h+1.24,.15,1.24,.16,dark)
   beam((x,f+.83,h+1.3),(x,f+.83,h+.32),.025,cream)
   beam((x-.09,f+.83,h+1.18),(x+.09,f+.83,h+1.18),.13,oak)
  else:
   for s in (-1,1):
    box(x+s*w*.462,f+.12,.39,.14,.23,h-.39,oak)
    beam((x+s*w*.462,f+.12,h-.8),(x+s*w*.25,f+.12,h-.14),.062,oak)
 elif ward=='kilns':
  # Paired louvred ridge vents above the workshops.
  if slot in (0,2,4):
   for j in range(3):box(x-.54,y,h+1.97+j*.17,1.56,.66,.095,dark)
   gable(x-.54,y,h+2.39,1.75,.91,.39,roof)
  else:
   for s in (-1,1):beam((x,f+.06,h+.24),(x+s*w*.34,f+.06,h+.24),.072,oak)
   box(x,f+.06,h+.2,.13,.16,1.21,dark)
 elif ward=='chapter':
  if slot in (1,3):
   # Pale stepped coping frames the narrow end gables.
   rise=1.65 if slot==1 else 2.14
   for i in range(-3,4):
    dz=rise*(1-abs(i)/4)+.17
    box(x+i*w/8,f+.245,h,w/8,.21,dz,'cbb7a4')
    box(x+i*w/8,f+.245,h+dz,w/8+.04,.29,.097,roof)
   beam((x,f+.34,h+.85),(x,f+.43,h+.85),.37,dark)
   beam((x,f+.43,h+.85),(x,f+.46,h+.85),.278,light)
  else:
   for s in (-1,1):
    for a in (-1,1):box(x+s*w*.34+a*.51,f+.13,.73,.18,.12,.91,'546766')
 elif ward=='court' and slot!=2:
  # Narrow lanterns on the ridge of the civic houses.
  z=h+(1.51 if slot==1 else 1.94)
  cyl(x,y,z-.19,.49,.5,stone,1,8)
  cyl(x,y,z+.31,.39,.46,light,1,8)
  for s in (-1,1):
   for t in (-1,1):box(x+.28*s,y+t*.28,z+.3,.075,.075,.49,dark)
  cyl(x,y,z+.77,.62,.86,roof,.055,8)
  gem(x,y,z+1.64,.096,gold)

entrances=[]
def dwelling(x,y,w,d,h,block,facing=0):
 first=len(V)
 # Adjacent parcels alternate cross gables, dormers, hipped roofs and shops.
 slot=(int(y*1.6)+int(x*2.3)+block)%5
 # Recess the end houses to give the side courts a wider mouth.
 if 63<x<64 and 23<y<25:y-=.19
 ward=ward_at(x,y)
 roof=random.choice(ward_tiles[ward])
 w*=random.uniform(.83,1.)
 d*=random.uniform(.81,1.)
 h=min(h,3.05) if slot==1 else h
 entrances.append((x,y,facing,d))
 house(x,y,w,d,h,roof,-1-slot)
 front=y+d/2
 if slot in [0,2] and h>3.2:
  box(x,front+.18,2.09,w*.74,.63,.17,dark)
  for j in range(7):box(x+w*.11*(j-3),front+.45,2.23,.066,.071,.63,oak)
  box(x,front+.45,2.83,w*.74,.11,.09,dark)
  for side in [-1,1]:beam((x+side*w*.3,front,1.62),(x+side*w*.3,front+.42,2.14),.071,oak)
 elif slot==3:
  box(x,front+.23,1.99,2.1,.81,.19,roof)
  for side in [-1,1]:beam((x+side*.8,front,1.59),(x+side*.8,front+.55,2.),.064,oak)
 if slot in [1,4]:
  sill(x-w*.34,front,.51,'b95736' if ward=='exchange' else 'ba667d')
 if slot==2 and ward!='kilns':
  ivy(x+w*.48,front+.16,h-.18,h*.62,-1)
 if slot==3 and ward in ('chapter','court','exchange'):
  pot(x+w*.32,front+.36,.015,.94,cream)
 if slot in [0,4]:
  box(x-.42,y+d*.29,h+.34,1.13,1.04,.87,'d2b691')
  box(x-.42,y+d*.29+.54,h+.49,.58,.08,.56,light)
  gable(x-.42,y+d*.29,h+1.18,1.48,1.32,.68,roof)

 local_front(x,y,w,d,h,slot,ward,roof)
 if facing:
  # Align the whole house, including its stoop, towards the inner street.
  c,s=cos(facing),sin(facing)
  V[first:]=[(x+(u-x)*c-(v+y)*s,-y+(u-x)*s+(v+y)*c,z) for u,v,z in V[first:]]
 rigid.append((first,len(V),x,y))

lights=[]
def lantern(x,y,style=0):
 lights.append([x,y,style])
def house(x,y,w,d,h,roof,kind=-1):
 plaster=random.choice(['d5be9e','c6a37f','b78567','cbb7a4'])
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
 if kind in [0,2,5,6]:pass
 elif kind in [-2,-4]:
  gable(x,y,h,w+.58,d+.53,2.14 if kind==-4 else 1.65,roof)
 elif kind==-3:
  box(x,y,h,w+.51,d+.51,1.68,roof,.6,.05)
  box(x,y,h+1.66,w*.64,.22,.14,dark)
 else:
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
 if city_pass and kind<0 and int(x+y)%3==0:anchor('Chimney')
 if kind in [0,7]:
  for j in range(9):box(x+(j-4)*.51,fy+.52,2.16,.52,1.43,.27,cream if j%2 else roof,1,.82)
  for a in [-2.14,2.14]:cyl(x+a,fy+.98,0,.064,2.26,oak)
 if kind==3:
  for a in [-2,2]:cyl(x+a,fy+1.3,0,.44,.88,oak);cyl(x+a,fy+1.3,.57,.45,.086,dark)
 if kind==5:
  barrel(x+2,fy+.63,1.14)
  cyl(x+2,fy+.63,1.08,.354,.014,'42626b')
 if kind==6:
  for a in [-2,2]:box(x+a,fy+.5,.71,1,.16,1.32,'af572c',.66)
 if kind>=0:
  # Raised scalloped tile courses on both pitches, staggered by half a tile.
  tones=[roof,''.join('%02x'%int(v*.84) for v in bytes.fromhex(roof)),''.join('%02x'%min(255,int(v*1.14)) for v in bytes.fromhex(roof))]
  for s in [-1,1]:
   for k in range(0 if kind in [0,2,5,6] else 10):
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
   if kind in [0,7]:
    beam((x+s*2.14,fy+.97,1.74),(x+s*1.66,fy+.97,2.18),.046,oak)
    for z in [.16,1.72,2.08]:cyl(x+s*2.14,fy+.98,z,.09,.06,gold)
   for i in range(6):
    box(x+s*3.13,fy,.41+i*.43,.264,.259,.408,stone if i%2 else dark)
  for j in range(0 if kind in [0,2,5,6] else 11):
   u=x+(j-5)*.546
   beam((u-.266,y,h+2.17),(u+.266,y,h+2.17),.162,roof)
  for i in range(5):box(x-.4+i*.2,fy+.19,.12,.177,.04,1.58,oak if i%2 else dark)
  gem(x+.289,fy+.253,.855,.079,gold)
  for a in range(12):
   t=pi*a/12;v=t+pi/12
   beam((x+.618*cos(t),fy+.171,1.81+.266*sin(t)),(x+.618*cos(v),fy+.171,1.81+.266*sin(v)),.067,oak)
  if kind in [0,7]:
   for j in range(9):
    u=x+(j-4)*.51
    box(u,fy+1.184,1.96,.5,.085,.27,cream if j%2 else roof)
    box(u,fy+1.184,1.832,.26,.085,.133,cream if j%2 else roof,1.91)
def archway(x,y,z,r,c):
 for sign in [-1,1]:
  box(x+sign*r,y,0,.24,.31,z,c)
  for h in [.12,z-.16]:box(x+sign*r,y,h,.38,.43,.21,c)
 for j in range(12):
  a=j*pi/12;b=(j+1)*pi/12
  beam((x+r*cos(a),y,z+r*sin(a)),(x+r*cos(b),y,z+r*sin(b)),.154,c)

def pennant(x,y,z,c):
 beam((x-.59,y,z),(x+.59,y,z),.07,dark)
 with moving('Streamer'+str(round(x*10)),x,y,z):
  for j in range(-4,5):box(j*.11,.042*cos(j*2),-1.6+.1*abs(j),.115,.06,1.6-.1*abs(j),c)
  gem(0,.094,-.68,.24,gold)

def canopy(x,y,z,w,d,c):
 for i in range(9):
  u=x+w*((i+.5)/9-.5)
  shade=c if i%4<2 else 'dec592'
  beam((u,y-d*.5,z+.18),(u,y+d*.5,z-.15),w/16,shade)
  box(u,y+d*.5,z-.44,w/9,.11,.31,shade,.81)
 for side in (-1,1):
  cyl(x+side*(w*.5-.09),y+d*.5,0,.065,z-.12,oak)
  beam((x+side*(w*.5-.09),y+d*.5,z-.84),(x+side*(w*.5-.09),y,z),.058,dark)

def clockface(x,y,z,r):
 beam((x,y-.17,z),(x,y,z),r,dark)
 beam((x,y,z),(x,y+.065,z),r*.85,cream)
 for i in range(12):
  a=i*pi/6
  gem(x+r*.71*cos(a),y+.08,z+r*.71*sin(a),.063,oak)
 for dx,dz in [(-.36,.41),(.56,.23)]:beam((x,y+.1,z),(x+r*dx,y+.11,z+r*dz),.057,dark)

def workshop(x,y,h,roof,k):
 front=y+1.895
 # The pavement begins at y+2.5. Keep side workshops in the blocked lots.
 if k==0:
  for side in [-1,1]:
   u=x+side*4.43
   canopy(u,y-.31,2.38,2.19,2.01,'68754c' if side<0 else 'be793d')
   box(u,y+1.25,0,1.94,.76,.82,oak)
   for i in range(3):
    v=u+(i-1)*.59
    cyl(v,y+1.28,.82,.22,.21,'ad7643',1.25)
    for j in range(5):gem(v+.13*cos(j*2.4),y+1.26+.14*sin(j*2.4),1.04+.04*(j%3),.115,['a33e36','749049','e0a747'][i])
   crate(u,y-1.73);barrel(u+.77,y-1.65,.85)
  for i in range(3):cyl(x-2.66+i*.28,front+.29,0,.134,1.23-i*.15,['385774','7a834a','ba7851'][i])
  for i in range(3):gem(x+2.72,front+.16,.26+i*.46,.34,'ceb184')
  u=x+1.53
  beam((u,front+.46,.85),(u,front+.46,1.75),.041,dark)
  beam((u-.52,front+.46,1.68),(u+.52,front+.46,1.68),.044,gold)
  for s in [-1,1]:
   cyl(u+s*.43,front+.46,1.17,.16,.09,gold,1.35)
   beam((u+s*.43,front+.46,1.19),(u+s*.43,front+.46,1.68),.018,dark)
  box(x,y,h,6.73,4.14,.86,roof,.89,.45)
  for i in range(2):box(x,y-.48,h+.55+i*.65,5.17-i*.57,2.64-i*.33,.76,roof,.86,.27)
  for i in range(-2,3):box(x+i*.87,y-.47,h+1.14,.71,.99,.43,light)
 elif k==1:
  for side in [-1,1]:box(x+side*2.04,y,.06,2.44,3.98,1.73,'b09d8b')
  for i in range(4):box(x,front+.53-i*.17,.01,3.94-i*.33,.35,.08+i*.089,'a59586')
  for s in [-1,1]:
   for dx in [1.32,2.85]:
    u=x+dx*s
    cyl(u,front+.23,0,.19,h,'c8b699')
    for z in [.21,3.59]:box(u,front+.23,z,.51,.51,.36,'afa697')
   pennant(x+s*2.03,front+.33,3.97,'31496a')
  box(x,front+.27,3.96,6.62,.79,.33,stone)
  gable(x,front+.16,4.27,5.4,1.08,1.12,'aea395')
  archway(x,front+.28,1.81,.94,'c7bca9')
  box(x,y-.35,4.,2.34,2.5,3.86,'cab699')
  for z in [5.51,7.77]:box(x,y-.35,z,2.69,2.81,.22,stone)
  box(x,y-.35,7.97,2.89,2.96,1.92,roof,.14,.14)
  clockface(x,y+1.08,6.72,.91)
  gem(x,y-.35,10.,.21,gold)
  for side in [-1,1]:planter(x+side*4.58,y+1.36,2.)
 elif k==2:
  # Raised nave and transept, retaining the existing cross.
  box(x,y,h-.05,3.36,4.1,2.16,'c6b89e')
  gable(x,y,h+2.07,3.94,4.6,2.32,roof)
  box(x,y,h,7.12,2.34,1.62,roof,.91,.04)
  u=x-2.36
  cyl(u,y-.31,h,1.04,2.54,'bdb299',1,8)
  cyl(u,y-.31,h+2.54,1.32,3.74,roof,.05,8)
  gem(u,y-.31,h+6.32,.19,gold)
  archway(x,front+.19,1.98,1.,stone)
  for s in [-1,1]:
   for dx in [1.36,2.95]:box(x+s*dx,front+.21,0,.38,.72,4.34,stone,.68,.29)
   archway(x+s*2.14,front+.18,3.38,.54,stone)
   for j in [-1,0,1]:box(x+s*2.14+j*.28,front+.17,1.81,.24,.11,1.67-.12*abs(j),['57848d','ffbe58','467395'][j+1])
   planter(x+s*4.38,y+1.58,2.02)
  for i in range(10):
   a=i*pi/5
   gem(x+.64*cos(a),front+.29,5.28+.64*sin(a),.237,['3c7797',light][i%2])
  gem(x,front+.31,5.28,.34,light)
  beam((x,front+.43,6.34),(x,front+.43,7.88),.083,gold)
  beam((x-.45,front+.43,7.31),(x+.45,front+.43,7.31),.077,gold)
 elif k==3:
  gable(x,front+.18,2.06,2.17,1.39,.76,'733f38')
  for u in [-1,1]:
   box(x+u*1.42,y+.99,h+.29,1.26,1.28,1.11,oak)
   box(x+u*1.42,y+1.66,h+.45,.76,.12,.76,light)
   gable(x+u*1.42,y+1.03,h+1.36,1.65,1.49,.78,roof)
  box(x,y,2.37,6.89,4.39,1.74,'ac805c')
  for z in [2.28,3.98]:box(x,y,z,7.1,4.52,.23,dark)
  for j in range(-3,4):
   u=x+j*.94
   box(u,y+2.24,2.67,.66,.08,.93,light)
   box(u,y+2.31,2.67,.056,.06,.93,dark)
   box(u,y+2.31,3.12,.66,.06,.063,dark)
  for sign in (-1,1):
   sill(x+sign*1.88,y+2.28,2.45,'b95736')
   pot(x-4.55+sign*.91,y+1.79,.13,.95,cream)
  canopy(x-4.46,y-.54,2.63,2.26,1.86,'763940')
  box(x-4.48,y+.19,.01,2.34,3.58,.12,oak)
  box(x-4.55,y+.73,.86,1.72,.79,.16,oak)
  for s in [-1,1]:
   box(x-4.55+.62*s,y+.73,.1,.15,.57,.79,dark)
   box(x-4.55,y+.73+s*.68,.13,1.68,.3,.44,oak)
  box(x+1.91,y-.67,h,.91,.94,3.4,'937564')
  box(x+1.91,y-.67,h+3.38,1.16,1.13,.26,dark)
  box(x+1.91,y-.67,h+3.64,.72,.72,.015,'292537')
  anchor('InnFlue')
  for i in range(7):
   z=.15+.29*(i//3)
   beam((x+4.12+i%3*.33,y-.42,z),(x+4.12+i%3*.33,y+.87,z),.153,oak)
  beam((x+2.8,front,2.91),(x+4.12,front,2.91),.083,dark)
  with moving('ShopSignInn',x+3.61,front,2.91):
   box(0,0,-1.15,.97,.16,1.13,dark)
   cyl(-.03,.14,-.92,.23,.49,gold)
   gem(.22,.13,-.67,.15,cream)
   gem(-.03,.15,-.39,.235,cream)
 elif k==4:
  gable(x,y+.7,h-.06,3.88,3.57,2.76,roof)
  for s in [-1,1]:
   pennant(x+2.11*s,front+.36,3.97,'772f40')
   beam((x+s*.79,y+2.54,4.5),(x-s*.79,y+2.54,5.93),.095,'a6b0bd')
   box(x+s*.74,y+2.54,4.54,.56,.14,.1,gold)
  gem(x,y+2.62,5.21,.49,'853345')
  box(x-4.49,y+.87,.28,2.08,.22,1.97,dark)
  for j in range(5):box(x-5.22+j*.36,y+1.,.79+j%2*.47,.304,.06,.61,'dac499')
  for u in [x+4.11,x+4.99]:
   cyl(u,y+.38,0,.115,2.27,oak)
   box(u,y+.38,1.45,1.12,.21,.18,dark)
   gem(u,y+.38,1.71,.41,'906448')
   gem(u,y+.38,2.27,.23,'c7a375')
  archway(x,front+.16,2.,1.16,stone)
 elif k==5:
  box(x,y,h,7.04,4.22,1.56,roof,.73,.11)
  box(x-3.63,y-.41,0,1.67,1.54,6.91,'625655',.67,.67)
  for z in [4.6,5.99,6.85]:box(x-3.63,y-.41,z,1.52,1.51,.22,'373242')
  box(x-3.63,y-.41,7.08,1.17,1.12,.02,'2c2732')
  box(x-4.29,y+.33,0,2.14,1.77,.67,stone)
  box(x-4.29,y+.17,.68,2.04,1.24,1.32,'4c4143')
  archway(x-4.29,y+.96,1.13,.74,stone)
  box(x-4.29,y+1.,.72,1.23,.12,.58,'f48936')
  for j in range(7):gem(x-4.83+j*.17,y+1.21,.81,.19,light)
  box(x+4.41,y+.17,2.78,2.72,3.78,.24,roof)
  for s in [-1,1]:cyl(x+4.41+s*1.1,y+1.83,0,.093,2.78,oak)
  barrel(x+4.83,y+1.33)
  box(x+3.89,y+1.48,0,.89,.76,.75,oak)
  box(x+3.89,y+1.48,.76,1.27,.62,.34,'474857',.65,.95)
  box(x+3.89,y+1.48,1.1,1.35,.67,.13,'909798')
  for j in range(6):box(x-2.76+j%3*.43,front+.31,.12+.17*(j//3),.41,.48,.16,'52515c')
 elif k==6:
  for dx in [-1.69,1.69]:
   gable(x+dx,y,h,3.55,4.23,1.47,roof)
   box(x+dx,y,h+1.43,.2,4.34,.14,dark)
   for j in range(4):box(x+dx,y-1.42+j*.79,h+1.5,.57,.53,.26,oak)
  for s in [-1,1]:
   u=x+4.42*s
   for dx in [-.91,.91]:cyl(u+dx,y-.53,0,.077,2.83,oak)
   for z in [.46,2.76]:beam((u-.91,y-.53,z),(u+.91,y-.53,z),.09,dark)
   for j in range(-4,5):
    l=1.84-.35*(abs(j)==3)-.19*cos(j*2.)
    box(u+j*.176,y-.52,2.56-l,.18,.09,l,'99503a' if s<0 else 'b37d4c')
    beam((u+j*.176,y-.52,2.56),(u+j*.176,y-.52,2.76),.023,cream)
   barrel(u,y+1.37,1.18)
   cyl(u,y+1.37,1.11,.39,.02,'4e6959')
   crate(u+s*.87,y+.32)
  for s in [-1,1]:
   for i in [-1,1]:cyl(x+s*2+i*.64,front+.51,0,.05,2.37,oak)
   beam((x+s*2-.73,front+.51,2.36),(x+s*2+.73,front+.51,2.36),.06,oak)
   for j in [-1,1]:beam((x+s*2+j*.24,front+.51,2.01),(x+s*2+j*.4,front+.51,2.36),.024,'ccb783')
 elif k==7:
  u=x+1.18
  cyl(u,y,h-.51,1.97,1.98,'547774',.89,10)
  for j in range(4):cyl(u,y,h+1.42+j*.48,2.14-.41*j,.53,roof,.72,10)
  for i in range(16):
   a=i*pi/8;b=(i+1)*pi/8
   beam((u+1.19*cos(a),y,h+3.75+.76*sin(a)),(u+1.19*cos(b),y,h+3.75+.76*sin(b)),.064,gold)
  gem(u,y,h+3.75,.41,'54ffed')
  box(x-4.31,y-.45,0,2.11,2.65,.46,stone)
  box(x-4.31,y-.45,.47,1.97,2.46,1.49,'578789')
  gable(x-4.31,y-.45,1.95,2.25,2.73,1.23,'599c97')
  for j in range(5):
   v=y-1.72+j*.64
   for s in [-1,1]:beam((x-4.31+s*1.1,v,1.91),(x-4.31,v,3.19),.044,gold)
  planter(x-4.31,y+1.55,2.49)
  for j in range(3):
   u=x+4.39+.65*cos(j*2.1);v=y+.56+.72*sin(j*2.1)
   cyl(u,v,0,.37,.71,'936046',1.24)
   tree(u,v,.63,1)
  gem(x,front+.43,3.36,.48,'54ffed')
  cyl(x,front+.43,3.68,.17,.54,teal)

def gate(x,y):
 for side in [-1,1]:
  u=x+side*2.72
  cyl(u,y,0,1.38,4.7,'5d5364',1,8)
  for z in [.2,3.7,4.68]:cyl(u,y,z,1.55,.28,stone,1,8)
  if side<0:
   cyl(u,y,4.96,1.65,3.61,teal,.03,8)
   gem(u,y,8.64,.18,gold)
  else:
   cyl(u,y,4.96,1.33,1.13,stone,1,8)
   for j in range(8):box(u+1.18*cos(j*pi/4),y+1.18*sin(j*pi/4),6.08,.53,.53,.66,stone)
   cyl(u,y,6.07,.077,2.11,dark)
   pennant(u,y,8.18,'9c3d42')
  for dx in [-.57,0,.57]:box(u+dx,y+1.32,3.87,.17,.16,.65,light)

  box(u,y+1.35,1.6,.88,.13,2.21,'a32739');box(u,y+1.44,2.03,.15,.08,1.52,gold)
 box(x,y,0,4,.9,4.14,'433e54')
 for i in range(13):
  a=i*pi/12
  gem(x+1.61*cos(a),y+.98,2.46+1.54*sin(a),.118,'86eaff')
 for side in [-1,1]:
  box(x+side*1.56,y+.98,0,.18,.14,2.39,'475063')
  for i in range(5):gem(x+side*1.56,y+1.1,.37+i*.41,.081,gold)
 box(x,y+.51,0,2.92,.17,2.32,'54ffed')
 for j in range(17):
  a=pi*j/16
  box(x+1.58*cos(a),y+.62,2.25+1.56*sin(a),.48,.61,.51,stone)
  box(x+1.35*cos(a),y+.49,2.15,.29,.19,.21+1.34*sin(a),'54ffed')
 for i in [-1,1]:box(x+1.61*i,y+.62,0,.44,.64,2.4,stone)
 for i in range(-3,4):box(x+i*.55,y,4.12,.33,.92,.51,stone)
 for j in range(3):box(x,y+1+j*.53,0,3.57,.58,.42-.12*j,stone)
# Split flat work at every control line on both axes. Road faces, gutters
# and adjoining beds then share the same break points even on short spans.
def cuts(lo,hi,axis):
 return [lo]+[a for a in axis if lo+.001<a<hi-.001]+[hi]

def paving(left,top,right,bottom,z,color):
 xs=cuts(left,right,columns)
 ys=cuts(top,bottom,row_cuts)
 for x,u in zip(xs,xs[1:]):
  for y,v in zip(ys,ys[1:]):
   i=len(V)
   V.extend([(x,-v,z),(u,-v,z),(u,-y,z),(x,-y,z)])
   F.append((i,i+1,i+2,i+3));C.append(color)

def bed(left,right,top,bottom,seed):
 # Two matching contours with clipped corners. The stone cap and its
 # vertical face share vertices in plan, including across street turns.
 rng=random.Random(seed)
 mid=(top+bottom)*.5
 def contour(d,z):
  a,b=left+d,right-d
  t,h=top+d,bottom-d
  r=.25-.58*d
  line=cuts(left+.25,right-.25,columns)
  return ([(a,-(h-r),z)]+[(u,-h,z) for u in line]+[(b,-(h-r),z),(b,-(t+r),z)]
          +[(u,-t,z) for u in reversed(line)]+[(a,-(t+r),z)])
 shapes=[contour(d,z) for d,z in [(0,.018),(0,.128),(.031,.158),(.163,.158),(.18,.108)]]
 for row,(outer,inner) in enumerate(zip(shapes,shapes[1:])):
  for j in range(len(outer)):
   i=len(V)
   V.extend([outer[j-1],outer[j],inner[j],inner[j-1]])
   F.append((i,i+1,i+2,i+3))
   C.append(['655e55','b6a48b','998b78','726655'][row])
 paving(left+.17,top+.17,right-.17,bottom-.17,.112,'475637')
 # Loose clusters, with a second low layer of leaves under the flowers.
 palette=[('bd5347','ffcb66'),('ba667d','edd6ac'),('ecb857','f3e5c3')][seed%3]
 clipped=seed%3!=0 and right-left>2.8
 if clipped:
  hedge((left+right)*.5,top+.39,right-left-.88,.37,.45 if seed%2 else .33)
 n=max(3,round((right-left-.8)*2.65))
 for j in range(n):
  x=left+.45+(right-left-.9)*j/(n-1)+rng.uniform(-.082,.082)
  y=mid+.17*sin(j*1.72)+rng.uniform(-.061,.061)
  if clipped:y=mid+.19+.044*sin(j*1.72)
  r=rng.uniform(.146,.218)
  gem(x,y,.156,r,'5c783a' if j%3 else '708745')
  if j%5==1:continue
  for k in range(2 if j%3 else 3):
   a=2.4*k+j
   u=x+.104*cos(a);v=y+.103*sin(a)
   z=.15+r+rng.uniform(-.017,.043)
   cyl(u,v,z,.053,.048,palette[j%2],1.53,6)
   cyl(u,v,z+.048,.033,.019,'f1b951',.68,5)

# The pairs are the exact edges of adjoining streets, in route coordinates.
avenues=[(x+.5-(1.705 if x in (30,59) else 1.225),x+.5+(1.705 if x in (30,59) else 1.225)) for x in (4,9,23,30,38,52,59,67,81,84)]
box(45,25,-.39,260,210,.32,'65734b')
for l,r in avenues:
 paving(l,1.32,r,41.91,.004,'948778' if r-l>3 else '756e68')
for y in [2,12,16,26,30,40]:
 main=y in [12,26,40]
 width=3.13 if main else 2.36
 paving(avenues[0][0],y+.5-width/2,avenues[-1][1],y+.5+width/2,.014,('8c7c70' if y==40 else '948778') if main else '756e68')
# Draw borders after laying out the house walks. End caps share the street
# grid with the gutter, so a curved street still has a clean dropped kerb.
curb_gaps={}
def crossing(edge,at,radius):
 curb_gaps.setdefault(edge,[]).append((at-radius,at+radius))

def curb(edge,start,end,side,horizontal):
 def strip(lo,hi,inset,width,z,tint):
  a=edge+side*inset
  b=a+side*width
  if horizontal:paving(lo,min(a,b),hi,max(a,b),z,tint)
  else:paving(min(a,b),lo,max(a,b),hi,z,tint)
 def run(lo,hi):
  if hi-lo<.25:return
  strip(lo,hi,0,.146,.032,'726655')
  strip(lo,hi,.146,.044,.033,'afa18c')
  for u in [lo,hi-.101]:strip(u,u+.101,0,.19,.034,'998b78')
 for a,b in sorted(curb_gaps.get(edge,[])):
  if b<=start or a>=end:continue
  run(start,a)
  start=max(start,b)
 run(start,end)

def street_borders():
 for l,r in avenues:
  for a,sign in [(l,1),(r,-1)]:
   for top,bottom in [(3.68,10.935),(17.68,24.935),(31.68,38.935)]:
    curb(a,top,bottom,sign,False)
 crossing(1.32,45,2.38)
 crossing(24.935,35.32,.56)
 for y in [2,12,16,26,30,40]:
  width=3.13 if y in [12,26,40] else 2.36
  for sign in (-1,1):
   if (sign==1 and y in [12,26]) or (sign==-1 and y in [16,30]):continue
   v=round(y+.5+sign*width/2,3)
   if v==1.32:
    curb(v,avenues[0][0],avenues[-1][1],1,True)
    continue
   for (_,a),(b,_) in zip(avenues,avenues[1:]):
    if sign>0 and y==40 and any(a<u<b for u in [16,45,74]):continue
    curb(v,a,b,-sign,True)
 curb(59.69,2.5,86.5,-1,True)

# A continuous paved apron around each island prevents wedges of bare
# ground at the flared entrances to the market, temple and gate.
for y in (14,28):
 for j,((_,a),(b,_)) in enumerate(zip(avenues,avenues[1:])):
  paving(a,y+.065,b,y+1.32,.011,'756e68')
  spans=[(a,b)]
  if y==14 and j==1:spans=[(a,12.55),(20.87,b)]
  if y==14 and j==7:spans=[(a,71.22),(74.82,b)]
  if j==4:spans=[] if y==28 else [(a,43.52),(46.48,b)]
  for left,right in spans:
   if right-left>1.55:bed(left+.06,right-.06,y+.105,y+1.28,y*10+j)
# Flush stone inlays, sharing the street deformation and its existing materials.
def tessera(points,tint,z=.055):
 first=len(V)
 V.extend((x,-y,z) for x,y in points)
 face=tuple(range(first,len(V)))
 if sum(a*d-b*c for (a,b),(c,d) in zip(points,points[1:]+points[:1]))>0:face=face[::-1]
 F.append(face);C.append(tint)

def rose(x,y,r,shade):
 for j in range(8):
  a=j*pi/4
  tip=r if j%2==0 else .63*r
  def point(u,v):return x+u*cos(a)-v*sin(a),y+u*sin(a)+v*cos(a)
  for s,tint in [(-1,shade),(1,'b49d84')]:
   tessera([(x,y),point(.27*r,s*.11*r),point(tip,0)],tint)

def arcade_border(x,y,w,d,k):
 # Market lozenges, sanctuary rosettes and the crossed steel of the guild.
 accent=['91493b','546766','4c5968'][k]
 for s in (-1,1):
  u=x+s*(w/2-.84)
  if k==0:
   for j in range(-2,3):
    v=y+j*.61
    tessera([(u-.31,v),(u,v-.28),(u+.31,v),(u,v+.28)],accent if j%2 else 'b49d84')
  elif k==1:
   rose(u-s*.52,y,.94,accent)
  else:
   for t in (-1,1):
    tessera([(u-.58,y-.84*t),(u-.34,y-.72*t),(u+.52,y+.85*t),(u+.31,y+.72*t)],accent)
  for j in range(-4,5):
   a=x+j*(w-3.4)/9
   b=y+s*(d/2-.48)
   paving(a-.26,b-.067,a+.26,b+.067,.054,accent if j%2 else 'b49d84')

def civic_border(x,y,w,d):
 gate=y>20
 accent='546766' if gate else '4c5968'
 def point(i,r):
  return x+r*w*.52*cos(i*pi/24),y+r*d*.59*sin(i*pi/24)
 for j in range(48):
  tessera([point(j+.04,.85),point(j+.96,.85),point(j+.96,.66),point(j+.04,.66)],
          (accent if j%3 else '71605a') if gate else (accent if j%2 else '88644c'))
  if j%2==0:
   tessera([point(j+.18,.755),point(j+.5,.837),point(j+.82,.755),point(j+.5,.67)],'b49d84',.062)
 for s in (-1,1):
  u=x+s*w*.184
  if gate:rose(u,y,1.21,accent)
  else:
   for i in [-1,0,1]:
    a=u+i*.31
    tessera([(a-.12,y+.43),(a-.12,y-.23),(a,y-.69+.32*abs(i)),(a+.12,y-.23),(a+.12,y+.43)],accent)
# Forecourts: civic flags on the stone, market apron and workshop planking.
for x,y,w,d in [(45,27.65,14.4,6.4),(45,12.31,9.7,3.98),(74,12.31,8.35,3.6),(16,12.49,11.44,4.31),(74,40.46,8.23,3.58)]:
 if x==45:
  # Concentric paving bands on the civic square and portal forecourt.
  def oval(radius,height):
   return [(x+radius*w*.52*cos(j*pi/24),-y-radius*d*.59*sin(j*pi/24),height) for j in range(48)]
  civic_border(x,y,w,d)
  for radius,tint in [(.94,'71605a'),(.88,'b49d84'),(.56,'88644c')]:
   outer,inner=oval(radius,.044),oval(radius-.018,.044)
   for j in range(48):
    k=len(V)
    V.extend([outer[j-1],inner[j-1],inner[j],outer[j]])
    F.append((k,k+1,k+2,k+3));C.append(tint)
 else:
  box(x,y,-.022,w,d,.062,'a49682')
  arcade_border(x,y,w,d,0 if x==16 else 1 if y<20 else 2)
 for s in [-1,1]:
  if x==45:continue
  box(x+s*(w*.5-.27),y,.042,.16,d-.29,.01,'71605a')
  box(x,y+s*(d*.5-.27),.042,w-.41,.16,.01,'71605a')
 if x==45:
  for i in range(24):
   a=i*pi/12
   beam((x+1.16*cos(a),y+.38+1.16*sin(a),.045),(x+1.16*cos(a+pi/12),y+.38+1.16*sin(a+pi/12),.045),.049,'88644c')
  for i in [-1,0,1]:
   box(x+i*.46,y+.42+.12*abs(i),.046,.34,1.32-.33*abs(i),.009,'795b46')
# Widen the pedestrian links marked by TownMap.openSquares.
for x,y,w,d in [(16.5,13.89,8.35,1.52),(16.5,15,4.98,1.37),(73,14.57,3.55,3.12),(74,42.57,7.45,2.84),(74,44.94,3.58,2.58)]:
 paving(x-w/2,y-d/2,x+w/2,y+d/2,.035 if d<2 else .031,'948778' if x==73 else '8c7c70')
for x,y in [(16,23),(74,23),(16,37),(45,37)]:
 for side in [-1,1]:
  for j in range(14):box(x+side*4.29,y-1.68+j*.27,-.031,2.52,.252,.059,oak if j%3 else '755443')
store('Promenades')
for x in [26.5,55.5]:
 for y in [9,23,37]:
  # Mortar stays below the setts. Trim alternating rows to the same
  # edges so the path never protrudes into either adjoining avenue.
  l=x-1.775;r=x+2.295
  paving(l-.15,y-.72,r+.15,y+.72,.019,'5e584e')
  for row in range(4):
   edges=[l]+[l+.34*(row%2)+j*.68 for j in range(7) if .05<.34*(row%2)+j*.68<r-l-.05]+[r]
   for j,(a,b) in enumerate(zip(edges,edges[1:])):
    v=y-.598+row*.301
    paving(a+.012,v,r if b==r else b-.012,v+.277,.032,['918676','a59781','8e816e','a19583'][(j*19+row*7+j*row)%4])
  for side in [-1,1]:
   v=y+.66*side
   paving(l,v-.051,r,v+.051,.036,'b6a48b')
  paving(l,y+.72,r,y+1.935,.013,'756e68')
  bed(l+.04,r-.04,y+.76,y+1.89,int(x+y))
  fy=y-2.67
  district=int(y/14)+(3 if x>40 else 0)
  if district in [0,4]:
   cyl(x,fy,-.046,2.26,.084,'a49682',1,8)
   for i in range(8):
    a=pi*i/4
    cyl(x+1.76*cos(a),fy+1.76*sin(a),.039,.176,.3,stone)
    gem(x+1.76*cos(a),fy+1.76*sin(a),.41,.174,gold)
  elif district in [1,5]:
   for i in range(7):
    a=i*pi/6
    gem(x+1.64*cos(a),fy-1.64*sin(a),.27,.44,'496447')
  elif district==3:
   box(x,fy-1.66,0,3.68,.37,1.97,stone)
   archway(x,fy-1.39,1.52,1.26,'af9b86')
   gem(x,fy-1.38,1.26,.41,gold)
  else:
   for s in [-1,1]:planter(x+.28+s*1.88,fy,.59)
  # Keep the rim in the same local coordinates as the Godot water and jets.
  px,py,sx,sy,sz,style=plan['fountains'][district]
  assert abs(x-px)<.001 and abs(fy-py)<.001
  start=len(V)
  cyl(x,fy,0,1.52,.17,stone,1.04,32)
  cyl(x,fy,.17,1.47,.16,'276472',1,32)
  def lip(rad,h,r,tint):
   rings([[(x+(rad+r*cos(t*pi/4))*cos(k*pi/20),-fy+(rad+r*cos(t*pi/4))*sin(k*pi/20),h+r*sin(t*pi/4)) for k in range(40)] for t in range(9)],tint)
  lip(1.46,.344,.129,[cream,stone,oak,stone,cream,teal][district])
  lip(1.55,.252,.038,gold if district in [0,3,4] else dark)
  if style=="lilies":
   for i in range(9):
    u=x+(.38+.083*i)*cos(2.4*i);v=fy+(.38+.083*i)*sin(2.4*i)
    cyl(u,v,.406,.19+.06*(i%3),.023,'4e7754',1.,9)
    if i%3==0:
     for j in range(5):gem(u+.083*cos(j*1.257),v+.083*sin(j*1.257),.487,.098,'da9da4')
     gem(u,v,.55,.062,'dfa553')
  elif style=="wall":
   beam((x,fy-1.94,1.31),(x,fy-1.46,1.31),.125,'88644c')
   beam((x,fy-1.48,1.31),(x,fy-1.39,1.31),.088,dark)
  elif style=="bowl":
   cyl(x,fy,.39,.33,.13,'756e68',.72,8)
   cyl(x,fy,.52,.112,.12,'88644c',.67,8)
  else:
   cyl(x,fy,.3,.407,.69,cream,.46,24)
   for z,r in [(.48,.374),(.831,.256),(1.004,.306)]:lip(r,z,.052,gold)
   cyl(x,fy,.96,.246,.266,cream,2.52,32)
   lip(.605,1.219,.053,gold)
   cyl(x,fy,1.221,.105,.134,gold,.78,24)
   if district==4:
    # The civic fountain carries the same three towers as the magistrate seal.
    for i in [-1,0,1]:
     h=.87-.22*abs(i)
     cyl(x+.28*i,fy,1.23,.14,h,stone,1,7)
     cyl(x+.28*i,fy,1.23+h,.19,.39,teal,.03,7)
  V[start:]=[(x+(u-x)*sx,-fy+(v+fy)*sy,z*sz) for u,v,z in V[start:]]
  rigid.append((start,len(V),x,fy))
  for sign in [-1,1]:
   if sign==1 or district in [0,5]:garden_tree(x+sign*1.52,y-4.34,.68 if district==0 and sign<0 else 1.)
   if sign==-1 or district in [1,3]:garden_tree(x+.25+sign*1.42,y+1.33)
   lantern(x+sign*2.267,y-1.11,1)
   bench=len(V)
   for k in range(7):
    box(x+sign*1.24,y-1.263+.062*k,.526,1.24,.057,.032,dark if k%2 else oak)
   for z in [.45,.78]:box(x+sign*1.24,y-1.07,z,1.25,.32,.11,oak)
   for dx in [-.42,.42]:box(x+sign*1.24+dx,y-1.07,0,.1,.18,.8,dark)
   rigid.append((bench,len(V),x+sign*1.24,y-1.07))
   if district in (1,3,5):
    # Armrests and a flowering urn on the garden side of the seat.
    for side in (-1,1):
     u=x+sign*1.24+side*.55
     box(u,y-1.11,.54,.076,.31,.16,oak)
     box(u,y-1.1,.69,.1,.4,.056,dark)
    pot(x+sign*2.02,y-1.55,0,.92,cream if district==3 else 'ba667d')
   # Low ground cover around the taller flowers.
   for j in range(5+district):
    u=x+.25+sign*random.uniform(.11,1.71)
    v=y+random.uniform(1.04,1.57)
    leaf=random.choice(['5c783a','708745','496447','527849'])
    cyl(u,v,.106,.114,.125,leaf,.39,5)
store('Gardens')
# Keep entrances on their saved street addresses. Recess each facade into
# its own parcel and join it to the street with a flush stone threshold.
setbacks=[.47,.76,1.04,.58,.40,0.,.31,0.,0.]

def annex(x,y,w,d,h,roof,wall):
 box(x,y,0,w,d,.38,stone)
 box(x,y,.38,w,d,h-.38,wall)
 for s in [-1,1]:
  box(x+s*(w/2-.08),y,.37,.17,d+.08,h-.37,dark)
  for j in range(3):
   v=y+(j-1)*d*.28
   box(x+s*w/2,v,h*.43,.08,.51,.89,dark)
   box(x+s*(w/2+.055),v,h*.43+.09,.045,.36,.68,light)
 box(x,y,h-.12,w+.27,d+.29,.22,dark)
 gable(x,y,h+.09,w+.47,d+.52,w*.39,roof)

def precinct(x,y,k):
 back=y-3.63
 if k==0:
  # Merchant sheds leave a loading court behind the market.
  paving(x-5.31,y-4.92,x+5.25,y-1.6,.013,'997f65')
  for j,tint in enumerate(['985040','657248','b87b4b']):
   u=x-3.87+j*2.39
   canopy(u,back,2.13,2.32,1.76,tint)
   for s in [-1,1]:cyl(u+s*.99,back-.81,0,.063,2.32,oak)
   crate(u-.39,back+.13)
   barrel(u+.46,back)
  for i in range(3):crate(x+3.46+i%2*.85,back+.35*(i//2),.77*(i//2))
 elif k==1:
  # Twin archive wings and an enclosed council chamber.
  for s in [-1,1]:
   u=x+s*3.48
   annex(u,y-1.84,2.31,5.08,3.15,ward_roofs[k],'c3b39e')
   archway(u,y+.79,1.88,.72,'c8b699')
   pennant(u,y+.89,2.34,'31496a')
  box(x,back,.02,5.,1.89,3.29,'bfae97')
  box(x,back,3.31,5.23,2.19,1.27,ward_roofs[k],.78,.09)
 elif k==2:
  # A high chancel terminates the nave. The gardens flank the apse.
  cyl(x,y-2.85,0,1.89,5.38,'bdb299',1,10)
  cyl(x,y-2.85,5.38,2.04,2.11,teal,.18,10)
  for s in [-1,1]:
   for i in range(3):tree(x+s*(2.5+.96*i),back-.27,.8+.11*i,1)
   box(x+s*3.61,y-4.83,0,3.26,.19,.52,stone)
   hedge(x+s*3.61,y-2.99,2.88,.51,.73)
 elif k==3:
  annex(x-1.91,y-2.63,2.63,3.82,3.37,ward_roofs[k],'bd966c')
  paving(x-.24,y-4.99,x+4.41,y-1.91,.013,'997f65')
  for i in range(4):barrel(x+.41+i*.87,back-.36,.91)
  tree(x+4.53,back,1.03,2)
 elif k==4:
  # Archery lane, straw butts and a small armoury.
  annex(x-3.7,y-2.25,2.49,4.27,2.57,'594456','90765c')
  paving(x-2.,y-4.97,x+5.,y-2.07,.009,'997f65')
  for i in range(3):
   u=x+.46+i*1.77
   for s in [-1,1]:beam((u+s*.45,back-.42,0),(u,back-.42,1.64),.075,oak)
   for j,c in enumerate(['af8854','e7d2ab','974748','e7d2ab','974748']):
    beam((u,back-.42+j*.04,1.29),(u,back-.37+j*.04,1.29),.67-j*.132,c)
 elif k==5:
  annex(x+2.06,back+.46,3.22,2.97,2.51,'454555','705e54')
  for i in range(3):
   for j in range(3-i):
    u=x-3.8+j*.42+i*.21
    beam((u,back-.99,.2+i*.34),(u,back+1.12,.2+i*.34),.211,oak)
  for i in range(5):gem(x-1.71+cos(i*2.4)*.52,back+sin(i*2.4)*.63,.37,.54,'38363a')
 elif k==6:
  for i in range(3):
   u=x-3.91+i*2.12
   for s in [-1,1]:box(u+s*.89,back,0,.09,.1,2.22,dark)
   beam((u-.96,back,2.12),(u+.96,back,2.12),.066,oak)
   box(u,back,.53,1.3,.12,1.59,['93593a','b88052','885039'][i],1.22)
  for j in range(2):
   cyl(x+2.44+j*1.89,back,0,.76,.86,oak,1.08)
   cyl(x+2.44+j*1.89,back,.86,.72,.03,'46655d')
 elif k==7:
  # Offset, glazed growing house with a herb parterre.
  box(x+2.31,back,0,4.15,2.22,.42,stone)
  box(x+2.31,back,.42,4.04,2.18,1.57,'507f7a')
  for i in range(7):
   u=x+.43+i*.625
   box(u,back,1.99,.6,2.36,.96,'65a5a0',1,.04)
   for s in [-1,1]:beam((u-.3,back+s*1.18,2.),(u-.3,back,2.98),.047,dark)
  for j in range(3):planter(x-2.6,back+(j-1)*.81,4.)
 else:
  # Guard galleries connect the two portal towers to the rear keep.
  for s in [-1,1]:
   u=x+s*2.72
   box(u,y-2.52,0,1.72,3.71,2.15,'625e69')
   for j in range(4):box(u+s*.68,y-1.59-j*.84,2.15,.42,.49,.59,stone)
  box(x,y-4.21,0,7.23,.69,2.36,'5d5364')
  for i in range(9):box(x-3.32+i*.83,y-4.21,2.36,.52,.71,.55,stone)


for row in range(3):
 for col,x in enumerate([16,45,74]):
  kind=[[0,1,2],[7,8,3],[6,5,4]][row][col]
  site=9+14*row
  y=site-setbacks[kind]
  state=random.getstate()
  random.seed(5400+kind)
  precinct(x,site,kind)
  if kind==8:gate(x,y)
  else:house(x,y,6.35,3.79,3.35 if kind in [0,5,6] else 4.19,ward_roofs[kind],kind)
  if setbacks[kind]:
   paving(x-3.42,y+1.82,x+3.42,site+2.05,.021,'a49682' if kind in [1,2] else '8c7c70')
  for sign in [-1,1]:
   if kind in [2,8]:garden_tree(x+4.45*sign,y-.35)
   lantern(x+sign*3.74,site+2.28)
  if kind==0:
   for side in [-1,1]:
    for j in range(4):gem(x+side*(1.15+j*.32),y+2.35,.65,.18,['d43c28','8aa244','d99024','aa3847'][j])
    box(x+side*1.66,y+2.35,.09,1.71,.66,.49,oak)
  # Work surfaces are tucked into the recess between the window and sidewalk.
  if kind in [2,4,7]:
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
  if kind in [0,4,6,7]:
   u=x-2.37
   front_y=y+1.97
   beam((u,front_y,2.88),(u-.86,front_y,2.88),.069,dark)
   with moving('ShopSign'+str(kind),u-.45,front_y,2.89):
    for dx in [-.22,.22]:beam((dx,0,0),(dx,0,-.32),.031,gold)
    box(0,0,-.86,.82,.16,.61,dark)
    gem(0,.13,-.57,.221,ward_roofs[kind])
  if kind in [2,3,7]:
   ivy(x-3.1,y+(2.32 if kind==3 else 2.04),3.97,2.91 if kind!=7 else 1.53,1)
  if kind!=8:workshop(x,y,3.35 if kind in [0,5,6] else 4.19,ward_roofs[kind],kind)
  store('Ward'+str(kind))
  random.setstate(state)
def market_hall(x,y):
 # A covered cloth exchange. The two aisles face an open loading yard.
 box(x,y,-.04,5.04,6.83,.07,'997f65')
 for j,color in enumerate(['913c36','637453','af6537']):
  cx=x+[-1.11,1.05,-1.02][j];cy=y+[-1.96,-1.21,1.48][j]
  canopy(cx,cy,2.38,1.98,2.04,color)
  for s in [-1,1]:
   cyl(cx+s*.87,cy-.89,0,.079,2.55,oak)
  box(cx,cy+.58,.03,1.82,.73,.75,oak)
  box(cx,cy+.58,.78,1.96,.81,.09,'a57e59')
  if j==0:
   for i,c in enumerate(['875347','91713e','486b6b','70455a']):
    beam((cx-.65+i*.42,cy+.23,1.04),(cx-.65+i*.42,cy+.92,1.04),.19,c)
    box(cx-.65+i*.42,cy+.98,.46,.37,.056,.58,c)
  else:
   for i in range(3):
    u=cx-.58+i*.54
    cyl(u,cy+.58,.87,.19,.23,'8c6542',1.31)
    for k in range(6):
     gem(u+.14*cos(k*2.4),cy+.58+.14*sin(k*2.4),1.11+.015*k,.119,['bb5742','d7a64e','8b994b'][(i+j)%3])
 crate(x+1.43,y+1.68)
 barrel(x+.68,y+1.98)
 barrel(x+1.59,y+2.64,.72)

def cloister(x,y):
 # A cloister with a covered gallery and a walled herb garden.
 box(x,y,-.05,4.84,6.92,.071,'997f65')
 for dy in [-2.27,-1.24]:
  for dx in [-1.04,1.04]:archway(x+dx,y+dy,1.72,1.04,'c4b397')
 box(x,y-1.77,2.82,4.72,1.59,.23,cream)
 gable(x,y-1.77,3.04,4.88,1.78,1.36,'526675')
 for s in [-1,1]:
  box(x+s*2.14,y+1.02,.01,.28,4.84,.58,stone)
  box(x+s*2.14,y+1.02,.59,.36,4.86,.11,cream)
  ivy(x+s*2.08,y-1.04,2.96,2.42,-s)
  for j in range(7):
   v=y-.63+j*.61
   gem(x+s*1.63,v,.48,.46,'405c40' if j%2 else '527849')
   gem(x+s*1.69,v,.84,.127,'d6c6ab' if j%3 else '9c739e')
  tree(x+s*1.37,y+.45,.86,1)
  planter(x+s*1.49,y+3.16,1.34)
 cyl(x,y+1.24,.02,.67,.23,stone,1,8)
 cyl(x,y+1.24,.25,.32,1.14,cream,.71,8)
 cyl(x,y+1.24,1.39,.33,.28,'ab946a',1.83,10)
 gem(x,y+1.24,1.74,.22,'71a89d')

def hoop(center,a,b,r,tint,n=16):
 # A pair of local axes defines the plane of a wheel, dial or metal band.
 def pt(i):
  t=2*pi*i/n
  return tuple(c+u*cos(t)+v*sin(t) for c,u,v in zip(center,a,b))
 for j in range(n):beam(pt(j),pt(j+1),r,tint)

def handcart(x,y):
 # Two iron-shod wheels, a low slatted bed and shafts resting on a prop.
 first=len(V)
 beam((x-.81,y,.45),(x+.81,y,.45),.074,dark)
 for s in (-1,1):
  u=x+s*.69
  hoop((u,y,.45),(0,.39,0),(0,0,.39),.057,'48444a',12)
  for j in range(4):
   a=j*pi/4
   beam((u,y+.39*cos(a),.45+.39*sin(a)),(u,y-.39*cos(a),.45-.39*sin(a)),.034,oak)
  beam((u-.09,y,.45),(u+.09,y,.45),.104,dark)
  beam((x+s*.43,y-.73,.51),(x+s*.43,y+1.62,.75),.057,oak)
  box(x+s*.43,y+.79,0,.08,.08,.63,dark)
  for j in range(2):box(x+s*.53,y,.62+.19*j,.09,1.52,.15,oak)
 for j in range(6):box(x,y-.62+.25*j,.51,1.08,.24,.1,'af8656')
 box(x,y-.74,.58,1.05,.08,.36,oak)
 for i in range(3):
  u=x+(i-1)*.178
  beam((u,y-.54,.74),(u,y+.52,.74),.151,['915858','486b6b',cream][i])
  beam((u,y+.24,.74),(u,y+.32,.74),.163,dark)
 rigid.append((first,len(V),x,y))

def pail(x,y,z):
 cyl(x,y,z,.192,.41,oak,1.31,9)
 for h in (.06,.35):cyl(x,y,z+h,.214+.12*h,.045,dark,1,9)
 cyl(x,y,z+.414,.212,.013,'324d54',1,9)
 for j in range(6):
  def handle(i):return (x+.26*cos(i*pi/6),y,z+.37+.26*sin(i*pi/6))
  beam(handle(j),handle(j+1),.019,dark)

def guild_stone(x,y):
 # The guild badge and upright blade face the approach from the canal.
 first=len(V)
 for z,r,h,c in [(0,.87,.19,'685f60'),(.19,.73,.16,'b2a08c'),(.35,.57,.97,stone),(1.32,.68,.14,'b2a08c')]:
  cyl(x,y,z,r,h,c,1,8)
 box(x,y+.52,.56,.58,.1,.56,'48444a',1.22)
 for i in (-1,0,1):box(x+i*.14,y+.58,.66,.065,.044,.36-.08*abs(i),'ab946a')
 box(x,y,1.46,.24,.13,1.17,'c1d9e3',1.73)
 box(x,y+.075,1.46,.065,.048,1.17,'52617b')
 for s in (-1,1):
  beam((x,y,2.61),(x+s*.58,y,2.49),.091,'ab946a')
  gem(x+s*.58,y,2.49,.108,'ab946a')
 cyl(x,y,2.62,.082,.48,dark,1,8)
 gem(x,y,3.14,.166,'ab946a')
 rigid.append((first,len(V),x,y))

def well_court(x,y):
 box(x,y,-.06,5.06,6.44,.085,'997f65')
 dwelling(x-.3,y-1.9,3.68,1.96,2.79,1)
 u=x-.74;v=y+1.54
 cyl(u,v,0,.89,.73,stone,1,12)
 cyl(u,v,.73,.79,.02,'324d54',1,12)
 for j in range(12):
  a=j*pi/6
  beam((u+.82*cos(a),v+.82*sin(a),.79),(u+.82*cos(a+pi/6),v+.82*sin(a+pi/6),.79),.126,'b2a08c')
 for s in [-1,1]:box(u+s*.84,v,0,.14,.17,2.26,oak)
 beam((u-.98,v,1.69),(u+.98,v,1.69),.096,dark)
 beam((u,v,1.69),(u,v,.76),.027,'b58e59')
 gable(u,v,2.21,2.32,1.59,.78,'735248')
 pail(x+.53,y+1.69,.035)
 pail(x-.26,y+2.77,.035)
 barrel(x+1.57,y+2.04,.71)
 box(x+1.77,y+2.92,0,.12,.12,2.19,oak)
 beam((x+1.77,y+2.92,2.16),(x+1.22,y-.96,2.53),.025,dark)
 for j,c in enumerate([cream,'915858','b9ab8a']):
  box(x+1.39+j*.11,y+.18+j*.81,1.42+.14*j,.08,.72,.99-j*.22,c)

def freight(x,y):
 box(x,y,-.042,5.12,6.74,.08,'8c7c70')
 for i in range(12):
  box(x,y-3+i*.31,.039,4.67,.29,.076,'755443' if i%3 else oak)
 for dx in [-2,0,2]:
  for dy in [-2.83,.28]:box(x+dx,y+dy,0,.18,.18,2.62,dark)
 gable(x,y-1.27,2.6,4.75,3.69,1.16,'49545a')
 for i in range(4):
  for j in range(1+i%3):crate(x-1.64+i*.9,y-.42,.13+j*.77)
 for j in range(3):barrel(x-1.82+j*.82,y+1.39)
 handcart(x-.64,y+2.52)
 for j in range(5):
  dx=1.+(j%3)*.33+.14*(j//3)
  beam((x+dx,y+1.,.19+.27*(j//3)),(x+dx,y+2.97,.19+.27*(j//3)),.16,'906442')


for x,y,build in [(34.5,7.53,market_hall),(63.5,7.53,cloister),(34.5,21.54,well_court),(34.5,35.53,freight)]:
 state=random.getstate()
 build(x,y)
 random.setstate(state)
store('Courts')
for y in [6,10,20,24,34,38]:
 for x in [.52,34.5,63.5,88]:
  if x==34.5 or (x==63.5 and y<12):continue
  dwelling(x+random.uniform(-.17,.17),y-.09,4.18,2.30,random.uniform(2.55,4.53),int(x/29)+int(y/14))
 for x in [7.05,83.]:
  tree(x,y,.76,1)
  for s in [-1,1]:
   for i in [-1,0,1]:
    gem(x+.27*i,y+s*.79,.19,.228,'496447')
    gem(x+.27*i,y+s*.79,.39,.09,'d89451' if i else 'd9b7a3')
 store('Homes'+str(y))
# Breaks in the gardens line up with the routes to each of the seven bridges.
bridges=[4,16,30,45,59,74,84]
for y in [14.94,28.94,43.3]:
 for x in range(12,81,3):
  if x in [24,30,39,51,54,60,66,69] or (y>42 and min(abs(x-b-.5) for b in bridges)<1.9):continue
  if y<42 and abs(x-45)<6:continue
  if y<16 and (13<=x<=21 or 71<=x<=75):continue
  if y>42 and 70<=x<=78:continue
  if y<42:
   if (x+int(y))%4==0:
    # Underplant the low end of the island without a second wooden box.
    for j in range(6):
     for side in (-1,1):
      gem(x+(j-2.5)*.212,y-.25+side*.21,.19,.082,random.choice(['5c783a','708745','496447']))
   elif (x+int(y))%5!=0:
    tree(x+random.uniform(-.115,.115),y-.25,random.uniform(.61,.79),1 if x%2 else 2)
   continue
  if (x+int(y))%4==0:planter(x,y,1.65)
  elif (x+int(y))%5!=0:tree(x+random.uniform(-.18,.18),y-.07,random.uniform(.61,.89))
def railing(a,b,v):
 # Follow the bend of the quay between consecutive uprights.
 segments=math.ceil((b-a)/1.07)
 for j in range(segments+1):
  u=a+j*(b-a)/segments
  cyl(u,v,.24,.055,.65,'48444a',1,7)
  if j==segments:break
  for z,r in [(.48,.027),(.88,.057)]:
   beam((u,v,z),(a+(j+1)*(b-a)/segments,v,z),r,dark)

def water_steps(x,width):
 # Shallow water-access stairs outside the walking grid, below the coping.
 for j in range(5):
  h=.304-j*.086
  box(x,48.68+.289*j,-.23,width,.297,h+.23,'a49682' if j<3 else '786d61')
 for s in (-1,1):
  u=x+s*(width*.5+.11)
  for j in range(3):
   box(u,48.65+j*.49,-.23,.26,.49,.79-.13*j,'857d76')
   box(u,48.65+j*.49,.56-.13*j,.31,.49,.069,'b2a08c')
  for j in [0,1]:cyl(u,48.65+j,.56-j*.26,.045,.58,'48444a')
  beam((u,48.65,1.14),(u,49.65,.88),.054,dark)
  railing(x-2.61,u,48.35) if s<0 else railing(u,x+2.61,48.35)
  box(x+s*.38,48.03,.01,.74,.38,.15,'857d76')

def armillary(x):
 # The embankment follows the river; the instrument has an undistorted frame.
 y=48.79
 for j in range(-3,4):
  depth=1.61-.084*j*j
  box(x+j*.48,48.28+depth*.5,-.21,.477,depth,.53,'857d76')
  box(x+j*.48,48.28+depth*.5,.32,.479,depth,.075,'b2a08c')
 for s in (-1,1):
  for j in (0,1):
   u=x+s*(1.59-.23*j)
   v=48.35+.64*j
   cyl(u,v,.39,.145,.49,stone,1,8)
   cyl(u,v,.88,.168,.093,'b2a08c',1,8)
  beam((x+s*1.59,48.35,.86),(x+s*1.36,48.99,.86),.059,dark)
 first=len(V)
 for z,r,h,c,k in [(.39,.8,.14,'685f60',1),(.53,.61,.52,stone,.68),(1.05,.51,.12,'ab946a',1)]:
  cyl(x,y,z,r,h,c,k,10)
 centre=(x,y,2.14)
 bronze='ab946a'
 patina='486b6b'
 hoop(centre,(1.,0,0),(0,0,1.),.074,patina,24)
 hoop(centre,(.78,0,.37),(0,.86,0),.059,bronze,20)
 hoop(centre,(-.31,0,.65),(0,.72,0),.048,patina,20)
 beam((x+.48,y,1.13),(x-.48,y,3.15),.049,bronze)
 gem(*centre,.31,gold)
 gem(x-.48,y,3.15,.128,bronze)
 for j in range(8):
  a=j*pi/4
  gem(x+cos(a),y,2.14+sin(a),.089,bronze)
 rigid.append((first,len(V),x,y))

def net_rack(x,y):
 # Two lengths of net, weighted along the bottom edge.
 for s in (-1,1):cyl(x+s*.83,y,0,.068,1.55,oak)
 beam((x-.98,y,1.41),(x+.98,y,1.41),.066,dark)
 for j in range(9):
  u=x+(j-4)*.175
  beam((u,y,1.42),(u-.18,y+.19,.42),.016,'b49468')
  if j%2==0:gem(u-.18,y+.19,.42,.061,'48444a')
 for j in range(1,6):
  v=y+.19*j/5
  beam((x-.7-.036*j,v,1.42-.2*j),(x+.7-.036*j,v,1.42-.2*j),.015,'b49468')


guild_stone(77.29,44.38)
paving(75.69,43.72,78.35,45.34,.023,'8c7c70')
net_rack(20.3,48.18)
pail(21.54,48.01,.015)
pail(78.13,48.03,.015)
# Continuous quays and open bridge mouths, with cut stone facings below the rail.
# The water uses a cross-stream UV from bank to bank, including the bends
# outside the street map. Both the quay and the natural banks share this line.
def river_section(x):
 t=max(-x-13.,x-103.,0.)
 bend=t*t/(t+6.)
 center=50.5+shift(plan['river'],x)+sin(.123*bend)*4.6+sin(.39*bend)*.63
 width=2.175+min(1.,t/9.)*(1.17+.54*sin(t*.29)+.17*cos(t*.85))
 return center,width

def river_strip():
 mesh=bpy.data.meshes.new('Watercourse')
 verts=[];faces=[]
 for x in range(-85,176):
  center,width=river_section(x)
  k=len(verts)
  verts.extend([(x,-center-width,-.052),(x,-center+width,-.052)])
  if k:faces.append((k-2,k,k+1,k-1))
 mesh.from_pydata(verts,[],faces)
 mesh.materials.append(mat('318696'))
 uv=mesh.uv_layers.new()
 for loop in mesh.loops:
  uv.data[loop.index].uv=(0.,loop.vertex_index%2)
 mesh.update()
 sc.collection.objects.link(bpy.data.objects.new(mesh.name,mesh))
river_strip()

for side in [-1,1]:
 v=50.5+side*2.15
 box(45,v,-.24,85,.27,.39,'685f60')
 for j in range(86):
  x=2.5+j*.99
  if min(abs(x-b-.5) for b in bridges)<1.63:continue
  box(x,v,-.14,.975,.35,.37,'857d76' if j%3 else '786d61')
  box(x,v,.23,.98,.44,.085,'aa9c88')
for y in [46,54,58]:
 box(44.5,y+.5,-.04,84,2.38,.064,'948778' if y!=58 else '756e68')
for x in bridges:
 stone_arch=x in [30,45,59]
 box(x+.5,50,-.031,2.22,19,.063,'8c7c70')
 for j in range(16):
  box(x+.5,48.1+j*.32,.043,2.63 if stone_arch else 2.33,.305,.066,'a49682' if stone_arch else oak)
 for side in [-1,1]:
  u=x+.5+side*(1.34 if stone_arch else 1.17)
  if stone_arch:
   for j in range(5):
    box(u,48.5+j,.04,.32,.94,.33,stone)
    box(u,48.5+j,.8,.39,.99,.14,'b49d84')
    for a in [-.25,.25]:cyl(u,48.5+j+a,.35,.083,.46,'655a57',1,7)
   for v in [48,53]:
    box(u,v,.01,.51,.51,1.12,stone)
    box(u,v,1.13,.62,.62,.15,'b49d84')
    if x==45:gem(u,v,1.46,.24,gold)
  else:
   beam((u,48,.85),(u,53,.85),.065,dark)
   for z in range(48,54):cyl(u,z,.1,.076,.79,dark)
   for z in [48,50]:beam((u,z,.25),(u,z+2,.84),.063,oak)
  lantern(x+.5+side*1.54,47.87,2)
for i,(left,right) in enumerate(zip(bridges,bridges[1:])):
 mid=(left+right)*.5+.5
 for x in range(left+3,right-1,2):
  if x%3!=0 and not 71<=x<=77:tree(x,44.22,random.uniform(.76,1.04))
  if (x+left)%3!=0:tree(x,56.57,random.uniform(.69,.86))
  else:planter(x,56.73,1.51)
 if i in [0,1,4]:
  # Short loading jetties in the non-walkable strip between bridges.
  for j in range(8):box(mid-1.4+j*.4,48.91,.24,.374,2.28,.13,oak)
  for s in [-1,1]:
   cyl(mid+s*1.56,49.94,-.13,.126,.99,dark)
   beam((mid+s*1.56,49.94,.76),(mid+s*1.56,48.04,.67),.038,'b49468')
  for j in range(3):box(mid,47.81+j*.17,.03,1.87,.21,.115*j+.095,oak)
  barrel(mid-1.,47.95,.74)
  crate(mid+1.14,48.03,.37)
 else:
  railing(mid-2.6,mid+2.6,52.65)
  if i==3:armillary(mid)
  else:water_steps(mid,1.94 if i==2 else 1.31)
 for x in [mid+1.62,mid-1.64] if i%2 else [mid]:
  for z in [.37,.73]:box(x,53.27,z,2,.29,.12,oak)
  for a in [-.8,.8]:box(x+a,53.27,0,.13,.21,.76,dark)
 # The oarlocks, seats and cargo all follow the hull, not the shore.
 if i in (0,1,4):
  with moving('Skiff'+str(i),mid,50.96,-.065):
   ends=[(-1.75,.13),(-1.19,.51),(-.32,.61),(.89,.56),(1.54,.34),(1.84,.045)]
   for side in (-1,1):
    for (a,w),(b,r) in zip(ends,ends[1:]):
     for j in range(3):
      def chine(u,d,k):
       return (u,side*d*(.53+.16*k),-.22+.204*k+.15*(u/1.84)**4)
      corners=[chine(a,w,j),chine(b,r,j),chine(b,r,j+1),chine(a,w,j+1)]
      solid(corners,[(u,v-side*.047,h) for u,v,h in corners],['472f27','825136',['527165','944c3c','42546c'][i%3]][j])
     beam(chine(a,w,3),chine(b,r,3),.053,'ba8c59')
   box(0,0,.01,2.84,.67,.085,oak)
   for u in (-.96,.21,.97):box(u,0,.265,.29,.95,.077,'b18858')
   for u in (-1.75,1.82):box(u,0,.09,.11,.21,.51,dark)
   beam((-1.26,-.36,.41),(.83,.27,.39),.045,'ce9c62')
   box(-1.29,-.36,.37,.45,.18,.07,'af8056')
   if i==4:
    barrel(-.43,0,.56)
   elif i==0:box(.61,0,.105,.48,.56,.45,'936046')
# Fishing tackle rests on a fork at the edge of the landing.
beam((22.75,49.49,.38),(22.75,49.49,1.21),.056,oak)
beam((23.04,49.31,.99),(21.05,50.86,1.92),.033,'b38a58')
beam((21.05,50.86,1.92),(21.05,50.86,.03),.009,'cdbb94')
gem(21.05,50.86,.01,.078,'b74830')
# Dockside travelling hoist. The hanging load follows a trolley on this rail.
box(68.32,49.57,.34,.19,.24,2.77,dark)
box(67.92,49.82,2.88,.97,2.89,.16,oak)
beam((68.32,49.57,1.52),(68.32,50.81,2.91),.101,dark)
for v in [48.52,51.12]:box(67.81,v,2.82,.81,.11,.26,'423a38')
with moving('DockLoad',67.81,49.02,.37):
 crate(0,0,0)
 for s in (-1,1):
  beam((s*.35,0,.72),(0,0,1.01),.026,'cbaf81')
with moving('DockCable',67.81,49.02,2.78):
 beam((0,0,0),(0,0,-1),.024,'d5b992')
with moving('DockPulley',67.81,49.02,2.78):
 beam((-.12,0,0),(.12,0,0),.142,'464043')
store('RiverGardens')
# Eroded shelves, rushes and scattered river stones beyond the sluices.
for x in range(-85,175):
 if -6<=x<96:continue
 for side in (-1,1):
  def bank(u,offset,h):
   center,width=river_section(u)
   jitter=.12*sin(2.31*u+side) if u<-9 or u>99 else 0.
   return (u,-center-side*(width+offset+jitter),h)
  for inner,outer,low,high,tint in [(-.18,.16,-.091,.008,'786d61'),(.16,.59,.008,-.064,'536342')]:
   k=len(V)
   V.extend([bank(x,inner,low),bank(x+1,inner,low),bank(x+1,outer,high),bank(x,outer,high)])
   face=(k,k+1,k+2,k+3)
   F.append(face if side<0 else face[::-1]);C.append(tint)
  if not (-32<x<-14 or 104<x<124):continue
  if (x+side)%5==0:
   for j in range(3):
    u,v,_=bank(x+.28*j,.13*cos(j),0)
    cyl(u,-v,-.09,.24-.045*j,.31-.047*j,'857d76',.63,6)
  elif (x-side)%4==0:
   for j in range(7):
    u,v,_=bank(x+.108*j,.12+.14*sin(j*4.),0)
    beam((u,-v,-.061),(u+.092*sin(j),-v+.077*cos(j),.25+.119*sin(j*2.7)),.024,'65734b')

# Outer routes cross the entire terrain. Reserve the same corridors when
# planting the woodland, including the junction north of the gate.
def flank(side,y):
 return 45+side*(56.2+1.72*sin(y*.097)+.58*cos(y*.27))
def trunk(y):
 t=max(0.,-y-25.)
 return 45+4.8*sin(t*.097)*(1.-math.exp(-t*.14))
def link(x):return -16.-2.4*sin((x-45)*.097)
def highway(points,r,z):
 for (x,y),(u,v) in zip(points,points[1:]):
  k=len(V)
  if abs(v-y)>abs(u-x):
   V.extend([(x-r,-y,z),(x+r,-y,z),(u+r,-v,z),(u-r,-v,z)])
  else:
   V.extend([(x,-y-r,z),(u,-v-r,z),(u,-v+r,z),(x,-y+r,z)])
  face=(k,k+1,k+2,k+3)
  F.append(face[::-1] if v-y>abs(u-x) else face)
  C.append('997f65')
highway([(trunk(y),y) for y in range(-80,-7,2)],1.89,-.026)
# Join the centreline of each flanking road without leaving a stub.
def junction(side):
 u=flank(side,-16.)
 for _ in range(4):u=flank(side,link(u))
 return u
highway([(x,link(x)) for x in [junction(-1),*range(-8,100,2),junction(1)]],1.08,-.039)
# Transition from wheel tracks to dressed stone before the arch.
paving(43.11,-9.,46.89,1.56,.006,'948778')
for s in (-1,1):
 for j in range(10):
  box(45+s*1.95,-8.29+j*.99,-.045,.16,.958,.14,'b49d84')
 for y in (-10.5,-20.5,-28.5):
  cyl(trunk(y)+s*2.35,y,-.09,.22,.82,'857d76',.77,8)

for j in range(244):
 x=random.uniform(-27,117);y=random.uniform(-25,83)
 if -9<x<100 and -7<y<67:continue
 r=random.uniform(1,3)
 shade=random.choice(['285a48','335047','467454'])
 if -16<x<107 and -9<y<74:continue
 if min(abs(x-flank(s,y)) for s in (-1,1))<r+1.6:continue
 if y<0 and abs(x-trunk(y))<r+2.5:continue
 if -15<x<105 and abs(y-link(x))<r+1.8:continue
 center,width=river_section(x)
 if abs(y-center)<width+1.1*r:continue
 cyl(x,y,0,r,2.45*r,shade,.02,7)
 for t in [.27,.58]:
  cyl(x,y,r*t,r*(1.11-t*.34),r*(2.45-t),C[-1],.015,9)
 cyl(x,y,r*.115,1.19*r,.22*r,C[-1],.766,11)
# Pilgrims' road along the outer curtain with a watch post and milestones.
outskirt_state=random.getstate()
for side in [-1,1]:
 def edge(t):return flank(side,t)
 for y in range(-80,130,2):
  if 46<=y<=52:continue
  points=[(edge(y)-1.04,-y,-.048),(edge(y)+1.04,-y,-.048),(edge(y+2)+1.04,-y-2,-.048),(edge(y+2)-1.04,-y-2,-.048)]
  points.reverse()
  solid([(u,v,h-.08) for u,v,h in points],points,'997f65')
  if -30<y<88 and y%12==0:cyl(edge(y)+1.37*side,y,0,.24,.82,stone,.72,6)
 for j in range(20):
  z=46.2+j*.4
  box(edge(z),z,-.077,2.21,.393,.16,oak)
  if j%4==0:
   for s in [-1,1]:cyl(edge(z)+s*1.04,z,-.12,.091,.82,dark)
 for j in range(7):
  y=5+j*8
  if abs(y-50)<6:continue
  u=edge(y)+side*4.74
  cyl(u,y,-.18,3.54,1.82,'536342',.31,9)
  tree(u,y,1.75,1)
  tree(u+1.66,y+1.54,1.37,1)
 u=edge(40)+side*2.7
 cyl(u,40,0,1.56,5.61,'796e68',.72,8)
 cyl(u,40,5.6,1.46,1.19,oak,1,8)
 cyl(u,40,6.79,1.83,2.54,'495765',.035,8)
store('Hills')
random.setstate(outskirt_state)

for y in [-3,63]:
 # Clusters of attached cottages alternate with orchards and small yards.
 orchards={-3:{2,7,27,42,47,62,82},63:{-3,17,32,37,57,72,77,92}}[y]
 for x in range(-3,96,5):
  if y==-3 and x in (42,47):
   u=41.37 if x==42 else 48.63
   tree(u,-1.58,.89,2)
   tree(u+(.64 if x==42 else -.64),-.53,.65,1)
  elif x in orchards:
   tree(x-.84,y+.21,1.23,2 if x%2 else 3)
   tree(x+1.11,y-.51,.89,1)
  else:
   inset=(.78 if x in (12,22,52,67,87) else .08)*(1 if y<0 else -1)
   front=0 if y<0 else pi
   lean={12:-.09,22:.085,52:-.073,67:.11,87:-.095}.get(x,0.)
   dwelling(x,y+inset,4.45,3.54,random.uniform(2.56,4.82),int(x/22),front+lean)
 store('Fringe'+str(y))
for x in [-4,94]:
 for y in range(2,62,5):
  if y in [47,52]:continue
  if y in ([12,32,37] if x<0 else [7,22,42]):
   tree(x,y,1.17,2)
   tree(x+1.05,y-1.6,.79,1)
  else:
   front=pi*.5 if x<0 else -pi*.5
   u=x+(1 if x<0 else -1)*(1.32 if y in (17,27,57) else .65)
   dwelling(u,y,4.12,3.96,random.uniform(2.52,4.89),int(y/15),front)
 store('Boundary'+str(x))

# Join each actual step to its nearest street. The landing belongs to the
# rigid house, while the destination belongs to the deformed street grid.
def ground_xy(x,y):
 u,v,_=plot(x,-y,0.)
 return Vector((u,-v))
def walk_strip(a,b,width,level=-.016):
 delta=b-a
 if delta.length<.05:return
 side=Vector((-delta.y,delta.x)).normalized()
 along=delta.normalized()
 def slab(start,end,r,h,tint):
  k=len(V)
  for pt in (start+side*r,end+side*r,end-side*r,start-side*r):V.append((pt.x,-pt.y,h))
  F.append((k,k+1,k+2,k+3));C.append(tint)
 # A continuous gravel bed runs below the paving, even at a junction.
 slab(a-along*.11,b+along*.11,width*.54,level-.006,'726655')
 n=max(1,round(delta.length/.408))
 for j in range(n):
  slab(a+delta*(j/n)+along*.013,a+delta*((j+1)/n)-along*.013,width*.5,level,'8c7c70' if j%3 else '948778')

def front_walk(x,y,facing,depth):
 axis=ground_xy(x+2,y)-ground_xy(x-2,y)
 angle=facing-math.atan2(axis.y,axis.x)
 direction=Vector((sin(angle),cos(angle)))
 start=ground_xy(x,y)+direction*(depth*.5+.61)
 if y<0 or y>61:
  edge=1.51 if y<0 else 59.46
  turn=Vector((start.x,start.y+direction.y*.61))
  end=ground_xy(max(3.55,min(85.44,x)),edge)
  if x<3 or x>86:
   walk_strip(start,turn,1.04)
   walk_strip(turn,Vector((end.x,turn.y)),.92)
   start=Vector((end.x,turn.y))
  crossing(1.32 if y<0 else 59.69,max(3.55,min(85.44,x)),.72)
  walk_strip(start,end,1.04)
 elif x<0 or x>90:
  # Enter the lane between paired cottages instead of cutting through them.
  west=x<0
  gap={7:8,12:12,22:22,27:26,37:36,42:40}.get(round(y),y)
  street=3.56 if west else 85.46
  if y>42:
   gap=58.46
   street=3.06 if west else 85.92
  # Houses in the second row share the front row's exit to the avenue.
  if gap in (8,12,22,26,36,40):
   street=.52 if west else 88.
  if street in (3.56,85.46):crossing(avenues[0][0] if west else avenues[-1][1],gap,.57)
  end=ground_xy(street,gap)
  bend=Vector((start.x,end.y))
  walk_strip(start,bend,.84)
  walk_strip(bend,end,.84)
 elif 30<x<40:
  # Clear the well and its roof posts, then leave beside the wash line.
  elbow=ground_xy(35.32,21.62)
  walk_strip(start,elbow,.82,.039)
  walk_strip(elbow,ground_xy(35.32,25.12),.82,.039)
 else:
  gap=round(y)+2
  if round(y)%14==10 and 5<x<80:
   walk_strip(start,ground_xy(x,gap),1.)
  else:
   street=3.54 if x<5 else (85.48 if x>80 else 66.53)
   crossing(avenues[0][0] if x<5 else avenues[-1][1] if x>80 else avenues[7][0],gap,.59)
   bend=ground_xy(x,gap)
   walk_strip(start,bend,.87)
   walk_strip(bend,ground_xy(street,gap),.84)
for lot in entrances:front_walk(*lot)
store('GardenPaths',local=True)
street_borders()
store('Curbs')

# The curtain wall is outside the playable grid. Water enters under twin
# sluices and the central Abyss portal remains the only expedition entrance.
def tower(x,y,roof):
 cyl(x,y,-.15,2.1,4.84,'6c6870',.91,10)
 for h in [.26,3.8,4.58]:cyl(x,y,h,2.09,.28,stone,1,10)
 for j in range(10):
  a=j*pi/5
  box(x+1.91*cos(a),y+1.91*sin(a),4.76,.49,.5,.68,stone)
  if j%2==1:box(x+1.91*cos(a),y+1.91*sin(a),2.42,.21,.21,.83,light)
 if roof:
  cyl(x,y,4.85,1.98,3.71,'4c5968',.045,10)
  gem(x,y,8.57,.196,gold)
 else:
  cyl(x,y,4.84,.086,2.64,dark)
  pennant(x,y,7.37,'8d3b39')

for x in [-7.3,97.3]:
 for y,d in [(20.67,54.1),(60.26,14.61)]:
  box(x,y,-.12,1.13,d,3.08,'6c6870')
  box(x,y,2.91,1.39,d,.29,stone)
 for i in range(56):
  v=-6.1+i*1.32
  if abs(v-50.5)>3.:box(x,v,3.18,1.19,.67,.67,stone)
 for y in [-6.4,19.,46.7,54.3,67.]:
  tower(x,y,y!=19.)
 box(x,50.5,2.41,1.16,6.53,1.12,stone)
for y in [-6.4,67.]:
 for a,b in ([(-7,40.71),(49.29,97)] if y<0 else [(-7,97)]):
  box((a+b)*.5,y,-.12,b-a,1.11,3.06,'6c6870')
  box((a+b)*.5,y,2.91,b-a,1.27,.28,stone)
  for i in range(77):
   u=-5+i*1.32
   if a<u<b:box(u,y,3.18,.71,1.14,.67,stone)
 for x in ([16,74] if y<0 else [16,45,74]):tower(x,y,x==45)
def north_gate():
 # A through arch with open, iron-bound leaves against the reveals.
 x,y=45.,-6.4
 for s in (-1,1):
  u=x+s*4.29
  tower(u,y,True)
  box(x+s*2.36,y,-.09,.64,2.56,3.21,'857d76')
  box(x+s*2.36,y,2.88,.85,2.82,.29,'b49d84')
  box(x+s*1.99,y+1.17,.03,.13,2.46,2.79,oak)
  for z in (.31,1.37,2.53):box(x+s*1.99,y+1.17,z,.18,2.5,.117,'48444a')
  pennant(u,y+2.17,4.51,'31496a')
  lantern(x+s*2.85,-2.61,0)
 for i in range(15):
  a=i*pi/15;b=(i+1)*pi/15
  # The barrel vault rises from the imposts to the walk above.
  def wedge(v):
   return [(x+2.06*cos(t),-v,3.11+1.61*sin(t)) for t in (a,b)]+[(x+2.06*cos(t),-v,4.93) for t in (b,a)]
  solid(wedge(y+1.11),wedge(y-1.11),'6c6870')
  for sign in [-1,1]:
   v=y+sign*1.15
   beam((x+2.12*cos(a),v,3.11+1.68*sin(a)),(x+2.12*cos(b),v,3.11+1.68*sin(b)),.206,'b49d84' if i%2 else stone)
 box(x,y,4.91,5.47,2.61,.28,'857d76')
 for j in range(-2,3):
  for s in (-1,1):box(x+j*.99,y+s*1.07,5.19,.58,.47,.63,stone)
 # Three towers, matching the civic seal in the paving by the magistrate.
 box(x,y+1.41,4.42,1.05,.17,1.16,'31496a',1.22)
 for j in (-1,0,1):box(x+j*.29,y+1.52,4.64,.18,.061,.71-.2*abs(j),gold)
north_gate()
store('Ramparts')

def export(path):
 bpy.ops.export_scene.gltf(filepath=os.path.join(os.path.abspath(os.environ.get('DCCAG_CITY_OUT','game') if path in ('Capital','Lanterns') else 'game'),path+'.glb'),export_format='GLB',export_animations=False,export_cameras=False,export_lights=False)
if '--lamps-only' in sys.argv:
 for obj in list(sc.objects):sc.collection.objects.unlink(obj)
 city_pass=False
 exec(Path('lamplighter.py').read_text())
 sys.exit(0)
export('Capital')
if '--city-only' in sys.argv:sys.exit(0)
city_pass=False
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
