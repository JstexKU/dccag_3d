"""Editable gate, hearth, archival end panel and funerary reliefs."""
from pathlib import Path
exec(Path("capital.py").read_text().split("def house(")[0])
iron='352e41'; bronze='a66942'; basalt='52485a'
# Front-facing varnished panels on the ends of book stacks.
box(0,.035,.01,1.58,.11,2.32,dark)
for x in [-.67,.67]:
 box(x,.113,.09,.12,.12,2.23,oak)
 for z in [.12,2.17]:box(x,.127,z,.18,.16,.08,gold)
for z in [.16,1.16,2.16]:box(0,.12,z,1.28,.13,.083,bronze)
for z in [.69,1.69]:
 box(0,.099,z-.405,1.09,.058,.8,oak)
 for s in [-1,1]:
  for t in [-1,1]:beam((s*.37,.151,z),(0,.151,z+t*.36),.022,gold)
 gem(0,.143,z,.092,teal)
store('endcap')
# Recessed tomb with a gilded death mask, crossed staves and votive lights.
box(0,.035,.03,1.42,.09,2.19,basalt)
for s in [-1,1]:
 box(.61*s,.115,.12,.13,.18,1.84,stone)
 for z in [.16,1.91]:box(.61*s,.125,z,.18,.21,.103,bronze)
 beam((.35*s,.153,.65),(-.35*s,.153,1.3),.038,gold)
 box(s*.5,.249,.49,.11,.095,.17,cream)
 gem(s*.5,.25,.69,.044,light)
for z in [.12,.4,2.02]:box(0,.137,z,1.54,.297,.105,stone)
box(0,.15,1.32,.37,.11,.18,cream)
gem(0,.22,1.63,.285,'d2bca2')
for s in [-1,1]:gem(.101*s,.433,1.636,.073,iron)
for j in range(5):box((j-2)*.057,.267,1.347,.045,.089,.129,'dfc697')
for i in range(13):
 a=i*pi/12
 gem(.43*cos(a),.171,1.56+.425*sin(a),.036,gold)
store('ossuary')
# Raised seal across the eastbound passage, two-sided at every camera angle.
for s in [-1,1]:
 for z,r,h,c in [(0,.21,.14,basalt),(.14,.155,1.13,iron),(1.27,.196,.1,gold),(1.37,.169,.27,bronze)]:
  cyl(0,s*.77,z,r,h,c,.8 if z>1.3 else 1,16)
 gem(0,s*.77,1.67,.092,light)
 for end in [-1,1]:beam((0,s*.77,.88+.42*end),(0,s*.386,.88+.197*end),.042,bronze)
for r,c,w in [(.42,gold,.04),(.338,light,.016)]:
 for j in range(24):
  a=j*pi/12;b=(j+1)*pi/12
  beam((0,r*cos(a),.88+r*sin(a)),(0,r*cos(b),.88+r*sin(b)),w,c)
for s in [-1,1]:
 for t in [-1,1]:beam((0,.18*s,.88),(0,0,.88+.33*t),.028,light)
gem(0,0,.88,.113,'d53639')
store('runegate')
for j in range(14):
 a=2*pi*j/14
 gem(.48*sin(a),.48*cos(a),.116,.13,random.choice([stone,basalt,'706270']))
for z in [.16,.34]:
 for d in [-.135,.135]:
  beam((-.36,d,z),(.36,d,z),.086,dark) if z<.2 else beam((d,-.36,z),(d,.36,z),.086,oak)
for j in range(9):
 a=2*pi*j/9
 gem(.24*sin(a),.24*cos(a),.35,.067,light)
store('hearth')
bpy.ops.export_scene.gltf(filepath=os.path.abspath('game/Passages.glb'),export_format='GLB',export_animations=False)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('Passages.blend'),compress=True)
