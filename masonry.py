"""Render a 4x2 orthographic modular masonry atlas for the dungeon."""
import bpy as b, random, math, os
from mathutils import Vector
random.seed(27)
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.render.engine='CYCLES'
s.cycles.samples=6
s.cycles.use_denoising=False
s.render.resolution_x=1024
s.render.resolution_y=512
s.render.resolution_percentage=100
s.render.film_transparent=True
s.world=b.data.worlds.new("Midnight")
s.world.color=(.20,.24,.42)
materials={}
def block(x,y,z,w,d,h,c,edge=.035):
 b.ops.mesh.primitive_cube_add(size=1,location=(X+x,Y+y,z))
 o=b.context.object
 o.dimensions=(w,d,h)
 b.ops.object.transform_apply(location=False,rotation=False,scale=True)
 if c not in materials:
  m=b.data.materials.new(str(c))
  m.diffuse_color=(*c,1)
  m.use_nodes=True
  m.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value=(*c,1)
  materials[c]=m
 o.data.materials.append(materials[c])
 md=o.modifiers.new("Chipped edges","BEVEL")
 md.width=edge
 md.segments=1
 return o
def rock(v):
 return (.16*v,.20*v,.30*v)
for i in range(8):
 X=(i%4-1.5)*2.6
 Y=(.5-i//4)*2.6/.8
 if i<4:
  block(0,0,-.12,2,2,.17,rock(.22))
  for j in range(3):
   for k in range(3):
    block((j-1)*.666,(k-1)*.666,0,.664,.664,.11,rock(random.uniform(.52,1.08)),.026).rotation_euler.z=random.uniform(-.026,.026)
  for j in range(10):
   block(random.uniform(-.86,.86),random.uniform(-.86,.86),.065,.08,.04,.03,rock(.35),.01).rotation_euler.z=random.random()*6
 elif i<7:
  Y-=.42
  block(0,0,.53,1.96,1.93,1.05,rock(.24))
  for j in range(3):
   n=2+j%2
   for k in range(n):
    block((k+.5)*2/n-1,0,.19+j*.37,2/n-.01,2,.36,rock(random.uniform(.66,1.22)))
  for k in (-.5,.5):
   block(k,0,1.20,.99,2,.17,rock(1.3))
  if i==5:
   block(0,-.98,.60,.48,.21,1.2,rock(1.4))
   block(0,-.96,1.18,.66,.28,.22,rock(1.8))
  if i==6:
   block(0,-1,.54,.22,.25,.68,(.16,.06,.025))
   block(0,-1,.9,.42,.34,.17,(.8,.34,.04))
 else:
  Y-=.28
  block(0,0,.47,1.48,1,.9,(.38,.1,.028),.12)
  for x in [-.58,.58]:block(x,0,.48,.15,1.06,.96,(.94,.5,.08))
  block(0,-.51,.55,1.52,.07,.10,(.97,.45,.04))
  block(0,-.57,.5,.26,.1,.29,(1,.7,.13))
b.ops.object.camera_add(location=(0,-12,16))
s.camera=b.context.object
s.camera.rotation_euler=(math.atan(.75),0,0)
s.camera.data.type='ORTHO'
s.camera.data.ortho_scale=10.4
b.ops.object.light_add(type='SUN',location=(1,-2,6))
o=b.context.object
o.rotation_euler=(.45,-.58,-.3)
o.data.energy=3
o.data.angle=.13
s.render.filepath=os.path.abspath('game/stone.png')
b.ops.wm.save_as_mainfile(filepath=os.path.abspath('Masonry.blend'))
b.ops.render.render(write_still=True)
