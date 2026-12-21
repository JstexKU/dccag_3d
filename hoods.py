"""Tailored open-front shells. Build via blender -b --factory-startup -P hoods.py."""
from pathlib import Path
exec(Path('atelier.py').read_text().split('pigments={}')[0])
# half-width, depth at brow, nape, top, opening, forehead height, jaw
profiles={
 'human':(.348,.326,.385,.515,.222,.346,.224),
 'elf':(.351,.329,.396,.598,.218,.348,.218),
 'dwarf':(.351,.336,.401,.510,.233,.35,.271),
 'beastman':(.363,.347,.345,.513,.256,.351,.271),
 'demonkin':(.344,.328,.405,.593,.215,.347,.220),
 'dragonkin':(.37,.359,.413,.556,.267,.38,.285),
 'olongr':(.39,.362,.355,.545,.285,.388,.292)}
cloth='3d82a6';lining='1b1a2c';welt='283549';piping='e4a452';leaf='b8d3e2'
def spline(rows,t):
 k=min(len(rows)-2,int(t));u=t-k
 a,b,c,d=[rows[max(0,min(i,len(rows)-1))] for i in [k-1,k,k+1,k+2]]
 return [v+.5*u*(w-x+u*(2*x-5*v+4*w-y+u*(3*(v-w)+y-x))) for x,v,w,y in zip(a,b,c,d)]
def hood(r,style):
 w,front,back,top,mouth,brow,jaw=profiles[r]
 deep=style=='cowl';forest=style=='leaves'
 if r in ["elf","demonkin"]:top-=.045
 if deep:front+=.038;back+=.043;brow-=.012;top+=.046
 if forest:top+=.025;brow+=.012
 # width, opening, forward edge, rear reach, height. Continue past the
 # apex of the opening as a closed ring, rounding down to the centre seam.
 rows=[
 (.402,.025,.298,.324,-.188),(.374,.128,.302,.328,-.121),
 (w-.015,jaw,.242,.31,-.023),(w-.014,mouth+.014,.211,back*.89,.101),
 (w-.012,mouth,.231,back,.207),(w-.009,mouth*.83,front-.039,back,.293),
 (w-.01,mouth*.49,front-.008,back,brow-.024),
 (w-.014,0.,front+.008,back,brow),
 (w*.85,0.,front-.018,back-.032,brow+(top-brow)*.36),
 (w*.63,0.,front-.10,back-.106,brow+(top-brow)*.74),
 (w*.35,0.,front-.228,back-.16,brow+(top-brow)*.93),
 (w*.175,0.,-.012,.182,top-.010),
 (.012,0.,-.082,.106,top)]
 def point(t,u):
  width,gap,lip,nape,h=spline(rows,t)
  gap=max(0.,gap) if t<7 else 0.
  a=math.asin(gap/width)
  angle=a+u*(pi-a)
  q=(1-cos(angle))/(1+cos(a))-(1-cos(a))/(1+cos(a))
  x=width*sin(angle)
  y=lip-q*(lip+nape)
  # Bias the seam toward the back and gather the lower edge around the neck.
  rise=max(0.,1-t/3.3)
  h+=rise*(.088*sin(angle)**2+.035*q+.018*sin(3*angle+.3))
  h+=.008*sin(angle)**2*math.exp(-((t-6.7)/1.23)**2)
  h+=.017*math.exp(-((t-7)/1.07)**2)*(1-u)**13
  drape=.012*math.exp(-((t-2)/2.8)**2)+.004*math.exp(-((t-5)/2.8)**2)
  fold=drape*(sin(9*angle+t*.55)+.55*sin(14*angle-t*.29))*sin(angle)
  x+=fold*sin(angle);y+=fold*cos(angle)
  # Temple release: gather the cloth against the base of ears and horns.
  if r in ['elf','beastman','demonkin','dragonkin','olongr']:
   at={'elf':3.7,'beastman':7.6,'demonkin':6.,'dragonkin':5.4,'olongr':6.2}[r]
   gather=math.exp(-((t-at)/1.15)**2-((angle-1.68)/.44)**2)
   x-=.033*gather
   h+=.022*gather
  if t>8:
   y-= (.091 if deep else .052)*min(1,(t-8)/3)
  # Angled folds run from the throat to the nape.
  g=math.exp(-((t-3.1)/3.3)**2)*sin(angle)**2
  pleat=.008*g*sin(2.4*t+angle*3.4)
  x+=pleat*sin(angle)
  y+=pleat*cos(angle)
  h+=.017*math.exp(-((t-11.9)/1.48)**2)
  return (x,-y,h)
 n=78;sub=6;last=12*sub
 def face(ids,color):
  smooth.add(len(F));F.append(ids);C.append(color)
 # Shared seam at centre back and over the brow.
 rows_idx=[]
 for j in range(last+1):
  ring=[]
  for k in range(2*n+1):
   if k==2*n and j>=7*sub:
    ring.append(ring[0]);continue
   x,y,z=point(j/sub,min(k,2*n-k)/n)
   ring.append(len(V));V.append((x if k<=n else -x,y,z))
  rows_idx.append(ring)
 for j in range(last):
  for k in range(2*n):
   v,w2=rows_idx[j:j+2]
   face((v[k],v[k+1],w2[k+1],w2[k]),cloth)
 face(tuple(rows_idx[-1][:-1]),cloth)
 obj=store('mill_'+style+'_'+r)
 # Form a narrow turned hem, flat braid and lining from the actual boundary.
 edge=[rows_idx[j][0] for j in range(7*sub+1)]+[rows_idx[j][-1] for j in reversed(range(7*sub))]
 mesh=obj.data
 for c in (lining,welt,piping,leaf):mesh.materials.append(mat(c))
 solidify=obj.modifiers.new('Wool lining','SOLIDIFY')
 solidify.thickness=.019
 solidify.offset=-1.
 solidify.material_offset=1
 solidify.material_offset_rim=2
 bpy.context.view_layer.objects.active=obj
 bpy.ops.object.modifier_apply(modifier=solidify.name)
 # Swept piping follows the entire face opening without separated side tubes.
 path=[obj.data.vertices[i].co.copy() for i in edge]
 sections=[]
 for i,p in enumerate(path):
  t=(path[min(len(path)-1,i+1)]-path[max(0,i-1)]).normalized()
  out=Vector((p.x*.78,-.34,.05)).normalized()
  cross=t.cross(out).normalized()
  out=cross.cross(t).normalized()
  sections.append([p+out*(.006+.012*cos(2*pi*k/16))+cross*.014*sin(2*pi*k/16) for k in range(16)])
 start=len(C);rings(sections,welt)
 for j in range(len(path)-1):
  for k in [0,1,2,14,15]:C[start+1+16*j+k]=piping if not forest else leaf
 # Crossover scarf. Different folds remain above the breastplate.
 for s in sides:
  for i in range(3 if deep else 2):
   z=-.108-.038*i+s*.014
   sweep((s*.326,.063,.029-.028*i),(s*.302,.339,z+.038),(-s*.129,.302,z-.062),.055,cloth if i==0 else welt,.64,.65,.14,steps=24,n=24)
  if forest:
   for j in range(3):
    x,y,z=point(3.1+.36*j,0.)
    sweep((s*x,-y,z),(s*(x+.042),-y+.012,z+.046),(s*(x+.056),-y-.023,z+.095),.025,leaf,.04,.47,steps=12,n=14)
 if deep:
  gem(.112,.328,-.153,.038,piping)
  gem(.112,.354,-.153,.024,'63efdb')
 detail=store('binding')
 bpy.ops.object.select_all(action='DESELECT')
 for o in [obj,detail]:o.select_set(True)
 bpy.context.view_layer.objects.active=obj
 bpy.ops.object.join()
 return obj
for i,r in enumerate(profiles):
 for j,style in enumerate(['hood','cowl','leaves']):
  hood(r,style).location=(1.35*i,1.35*j,0)
bpy.ops.export_scene.gltf(filepath=os.path.abspath('game/Hoods.glb'),export_format='GLB',export_animations=False)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('Hoods.blend'),compress=True)
