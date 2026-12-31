"""Blender -b --factory-startup --python-exit-code 1 -P regalia.py"""
from pathlib import Path
exec(Path('atelier.py').read_text().split('pigments={}')[0])
base='637591';trim='e4a452';silver='b8d3e2';jewel='63efdb'
# A stamp is modelled in a local plane. Fold it around the band at each socket.
def cuff_band(z,r,h,tint,wall,bevel):
 # Follow the outer bevel, turn in at the lip and return along the lining.
 # The palm can rotate through the opening without meeting a filled disc.
 sections=[(0,r-wall),(0,r-bevel*.7),(bevel,r),(h-bevel,r),
           (h,r-bevel*.7),(h,r-wall),(0,r-wall)]
 loft([(z+t,w,w*.98,0,0) for t,w in sections],tint,n=36,sub=1,caps=False)

def stamp(r):
 if r=='human':
  outline=[(-.83,.76),(0,.57),(.83,.76),(.74,-.17),(0,-1),(-.74,-.17)]
 elif r=='elf':
  outline=[(-.39,-.55),(-.64,.18),(-.43,.67),(.31,1.52),(.53,.45),(.45,-.17),(0,-.96)]
 elif r=='dwarf':
  outline=[(-.94,.37),(-.57,.82),(.57,.82),(.94,.37),(.94,-.35),(.46,-.84),(-.46,-.84),(-.94,-.35)]
 elif r=='beastman':
  outline=[(-.95,.58),(0,.82),(.95,.58),(.73,-.17),(0,-1.23),(-.73,-.17)]
 elif r=='demonkin':
  outline=[(-1,1.28),(0,.41),(1,1.28),(.67,.03),(0,-1.17),(-.67,.03)]
 elif r=='dragonkin':
  outline=[(-.89,.16),(-.52,.62),(0,1.37),(.52,.62),(.89,.16),(.54,-.58),(0,-1),(-.54,-.58)]
 else:
  outline=[(-1,.52),(-.26,.91),(.84,.72),(1,-.28),(.21,-1),(-.83,-.63)]
 def relief(poly,y,c,d=.24):
  tablet(poly,y,d,c,.16)
 relief(outline,.18,trim,.59)
 relief([(x*.82,z*.82) for x,z in outline],.26,base)
 def stroke(a,b,c=trim,radius=.064):
  beam((a[0],.28,a[1]),(b[0],.28,b[1]),radius,c)
 if r=='human':
  stroke((0,-.62),(0,.68),silver,.096)
  stroke((-.47,.17),(.47,.17))
 elif r=='elf':
  sweep((0,.28,-.77),(-.39,.31,.16),(.27,.29,1.21),.085,silver,.19,steps=12,n=10)
  for i in [-1,1]:stroke((-.13,.0),(i*.39,.43),trim,.044)
 elif r=='dwarf':
  for i in [-1,1]:
   stroke((i*.56,.45),(0,-.17))
   stroke((i*.56,-.44),(0,.17),silver)
   gem(i*.72,.29,0,.112,trim)
 elif r=='beastman':
  for i in [-1,0,1]:
   x=i*.41
   sweep((x,.23,.47),(x,.57,-.19),(x*.8,.31,-1.34+.44*abs(i)),.174,silver,.025,.78,steps=9,n=10)
 elif r=='demonkin':
  for i in [-1,1]:
   sweep((0,.27,-.67),(i*.77,.36,.25),(i*.94,.22,1.2),.145,trim,.055,steps=10,n=10)
 elif r=='dragonkin':
  for j in range(3):
   z=.45-.36*j
   for i in [-1,1]:stroke((0,z-.28),(i*(.59-.09*j),z),silver if j==1 else trim)
 else:
  for i in [-1,1]:
   stroke((0,0),(i*.61,.42),jewel)
   stroke((0,0),(i*.43,-.54),jewel)
  mineral(0,.27,-.38,.29,1.01,.14,jewel)
 if r!='olongr':gem(0,.31,.19 if r!='dragonkin' else .62,.202,jewel)
def mount(r,x,y,z,w,h,angle=0,sign=1,embed=.045):
 start=len(V)
 stamp(r)
 for k in range(start,len(V)):
  u,v,t=V[k]
  u*=w
  depth=-v*w
  V[k]=(sign*(x+u*cos(angle)+depth*sin(angle)),-y+u*sin(angle)-depth*cos(angle),z+t*h)
 if sign<0:
  for j in range(len(F)-1,-1,-1):
   if min(F[j])<start:break
   F[j]=tuple(reversed(F[j]))
 # Recessed shank bridges the bevel to the structural band.
 beam((sign*x,y,z),(sign*(x-embed*sin(angle)),y-embed*cos(angle),z),w*.39,base)
# Collapse the relief's secondary tones to the four dye slots used by the game.
def save(key):
 for i,c in enumerate(C):
  if c not in (base,trim,silver,jewel):
   C[i]=jewel if int(c[2:4],16)>int(c[:2],16)*1.8 else (trim if int(c[:2],16)>int(c[4:],16) else base)
 obj=store(key)
 obj.location=((len(sc.objects)-1)%4*1.35,-int((len(sc.objects)-1)/4)*1.3,0)
for r in races:
 broad=r in ('olongr','dwarf')
 paw=r in ('dragonkin','beastman')
 for sign in sides:
  angle=.65
  mount(r,.352*sin(angle),.351*cos(angle),.365,.068,.084,angle,sign,.08)
 save('temple_'+r)
 # Two flanks of a gorget. The existing central sigil stays visible.
 for sign in sides:
  sweep((sign*.045,.322,.292),(sign*.19,.344,.32),(sign*.213,.167,.437),.026,base,.78,steps=12,n=12)
  sweep((sign*.052,.343,.285),(sign*.17,.351,.286),(sign*.211,.216,.397),.011,trim,.94,steps=12,n=10)
  mount(r,.137,.317,.307,.061,.092,.41,sign,.098)
 save('gorget_'+r)
 # Cuffs are on the forearm, leaving the grip pivot and knuckles untouched.
 radius=.144 if r=='olongr' else .121
 for i in range(2 if broad else 1):
  z=-.244+i*.067
  cuff_band(z,radius,.06,base,.014,.006)
  cuff_band(z+.044,radius+.004,.012,trim,.006,.0017)
 mount(r,0,radius+.005,-.186,.071,.091,0,1,.072)
 save('cuff_'+r)
 radius=.167 if broad else .144
 z=-.301 if paw else -.288
 loft([(z,radius*.94,.129,0,.005),(z+.015,radius,.15,0,.005),(z+.044,radius,.15,0,.005),(z+.053,radius*.91,.134,0,.005)],base,n=40)
 cyl(0,.005,z+.033,radius+.002,.011,trim,1,20)
 mount(r,0,.168,z+.022,.075,.061 if paw else .079,0,1,.075)
 save('instep_'+r)
exec(Path("millinery.py").read_text().split("for shape in sorted")[0])
for style in sorted(set(sum(patterns.values(),[]))-{'circlet','tiara','crown','wrap','ribbon','mask'}):
 millinery(style,True,True)
 obj=store('mill_'+style+'_elf')
 obj.location=((len(sc.objects)-1)%4*1.35,-int((len(sc.objects)-1)/4)*1.3,0)
for m in mats.values():m.use_backface_culling=True
bpy.ops.export_scene.gltf(filepath=os.path.abspath('game/Regalia.glb'),export_format='GLB',export_animations=False)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('Regalia.blend'),compress=True)
