"""Turned lamp standards. One linked mesh per design, common placement manifest."""
import json
iron='293044';bronze='9a5438';brass='b18450';verdigris='327071'
def lathe(profile,color,n=12):
 rings([[(r*cos(i*2*pi/n),r*sin(i*2*pi/n),z) for i in range(n)] for z,r in profile],color)
def standard(style):
 metal=[iron,verdigris,bronze][style]
 sides=[6,8,4][style]
 # Ribbed cast iron shaft with flared stone plinth.
 lathe([(-.075,.276),(.06,.274),(.1,.24),(.2,.216),(.24,.185)],stone,12)
 lathe([(.18,.193),(.26,.205),(.29,.169),(.43,.136),(.52,.111),(.61,.092),(1.58,.073),(1.76,.12),(1.81,.155),(1.91,.15)],metal)
 for z,r in [(.22,.208),(.48,.137),(.58,.12),(1.51,.1),(1.72,.131),(1.79,.154)]:
  lathe([(z,r*.84),(z+.012,r),(z+.042,r),(z+.064,r*.83)],brass,10)
 for j in range(6):
  a=j*pi/3
  beam((.09*cos(a),.09*sin(a),.59),(.072*cos(a),.072*sin(a),1.52),.013,bronze)
 lathe([(1.78,.108),(1.88,.21),(1.93,.303),(1.98,.292)],metal,2*sides)
 lathe([(1.936,.306),(1.963,.315),(1.982,.293)],brass,2*sides)
 for j in range(sides):
  a=j*2*pi/sides
  def pt(z,r,b=0):return (r*cos(a+b),r*sin(a+b),z)
  beam(pt(1.95,.245),pt(2.59,.334),.028,metal)
  for s in [-1,1]:
   beam(pt(2.32,.293),pt(2.09,.272,s*pi/sides),.012,brass)
  beam(pt(2.01,.264),pt(2.07,.264),.041,brass)
  # Curled brackets and scalloped ribs.
  points=[pt(1.56+.31*t/3,.093+.17*sin(t*pi/6)) for t in range(4)]
  for start,end in zip(points,points[1:]):beam(start,end,.019,metal)
  for s in [-1,1]:
   beam(pt(2.33,.291),pt(2.55,.309,s*pi/sides),.017,brass)
 lathe([(2.54,.34),(2.58,.413),(2.617,.42),(2.649,.372)],brass,sides*2)
 roof=[[(2.61,.39),(2.7,.28),(2.87,.12),(2.97,.057)],[(2.61,.39),(2.66,.35),(2.74,.336),(2.84,.274),(2.91,.167),(2.95,.067)],[(2.61,.395),(2.69,.251),(2.94,.118),(2.98,.055)]][style]
 lathe(roof,metal,sides*2)
 for j in range(sides):
  a=j*2*pi/sides
  for (z,r),(h,w) in zip(roof,roof[1:]):beam(pt(z,r),pt(h,w),.017,brass)
 lathe([(2.91,.086),(2.99,.1),(3.04,.066),(3.21,.006)],brass,10)
 for j in range(sides):
  a=(j+.5)*2*pi/sides
  beam(pt(2.611,.389),pt(2.523,.366),.019,bronze)
  beam(pt(2.49,.366),pt(2.54,.366),.038,brass)
 frame=store('Standard' +str(style))
 lathe([(1.97,.217),(2.03,.236),(2.12,.259),(2.26,.288),(2.39,.303),(2.52,.309),(2.566,.304)],'ffe5a0',sides)
 glass=store('Pane'+str(style))
 return frame,glass
# The map shows a whole fixture in a few pixels. Preserve its silhouette
# and glass opening, sharing the full-size pane with the street version.
def distant_standard(style):
 metal=[iron,verdigris,bronze][style]
 sides=[6,8,4][style]
 lathe([(-.075,.26),(.24,.21),(.49,.12),(1.72,.094),(1.95,.3)],metal,6)
 lathe([(2.56,.42),(2.7,.32),(3.13,.037)],metal,sides)
 return store('Distant'+str(style))

models=[standard(i) for i in range(3)]
distant=[distant_standard(i) for i in range(3)]
export('Lanterns')
if '--lamps-only' in sys.argv:sys.exit(0)
for ob in distant:sc.collection.objects.unlink(ob)
for pair in models:
 for ob in pair:sc.collection.objects.unlink(ob)
for x in [4.5,16.5,30.5,45.5,59.5,74.5,84.5]:
 for s in [-1,1]:lantern(x+s*1.54,53.21,2)
for y in [2,16,30,40]:
 for x in [10.96,22.07,36.98,51.99,65.94,79.97]:
  lantern(x,y+1.91,0)
for y in [12,26,40]:
 for x in [5.92,27.87,57.28,82.08]:
  lantern(x,y+1.9,1)
for x in [10,23,37,52,66,79]:
 for y in [45.14,59.94]:lantern(x,y,1)
assert len(set((x,y) for x,y,_ in lights))==len(lights)
Path('game/streetlights.json').write_text(json.dumps(lights,indent=1))
for k,(x,y,style) in enumerate(lights):
 for source in models[style]:
  instance=source.copy()
  sc.collection.objects.link(instance)
  instance.location=(x,-y,0)
