"""Still studies using geometry dumped by game/vault_review.gd."""
import bpy,numpy as np,json
from mathutils import Vector
for b in [6,8,3,5]:
 bpy.ops.wm.read_factory_settings(use_empty=True)
 sc=bpy.context.scene
 def put(data,pos):
  o=bpy.data.objects.new('Vault',data);sc.collection.objects.link(o);o.location=pos;return o
 sc.world=bpy.data.worlds.new('Dusk');sc.world.color=(.12,.15,.235)
 sc.render.engine='CYCLES';sc.cycles.samples=6;sc.cycles.max_bounces=1;sc.cycles.use_denoising=True
 cam=put(bpy.data.cameras.new('Cam'),(3,-11,8))
 cam.data.type='ORTHO';cam.data.ortho_scale=11.6
 cam.rotation_euler=(Vector((0,2.4,1))-cam.location).to_track_quat('-Z','Y').to_euler()
 sc.camera=cam;sc.render.resolution_x=960;sc.render.resolution_y=540
 sun=put(bpy.data.lights.new('Sun','SUN'),(0,0,8))
 sun.rotation_euler=(.58,-.33,0);sun.data.energy=1.48;sun.data.color=(.86,.88,1)
 for x,y,z,r,g,bl in json.load(open('/tmp/vault%d.json'%b)):
  l=put(bpy.data.lights.new('Glow','POINT'),(x,y,z))
  l.data.energy=87;l.data.color=(r*r,g*g,bl*bl);l.data.shadow_soft_size=.28
 mats={}
 with open('/tmp/vault%d.bin'%b,'rb') as f:
  for line in iter(f.readline,b''):
   n,m,r,g,bl,em,tex=json.loads(line)
   v=np.fromfile(f,'f',3*n).reshape(-1,3)[:,[0,2,1]];v[:,1]*=-1
   if tex:uv=np.fromfile(f,'f',2*n).reshape(-1,2);uv[:,1]=1-uv[:,1]
   idx=(np.fromfile(f,'i',m) if m else np.arange(n)).reshape(-1,3)[:,::-1]
   mesh=bpy.data.meshes.new('Block');mesh.from_pydata(v.tolist(),[],idx.tolist());put(mesh,(0,0,0))
   key=(r,g,bl,em,tex)
   if key not in mats:
    ma=bpy.data.materials.new('Stone');mats[key]=ma;ma.use_nodes=True
    bs=ma.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value=(r**2.2,g**2.2,bl**2.2,1)
    if em:
     bs.inputs['Emission Color'].default_value=(r*r,g*g,bl*bl,1);bs.inputs['Emission Strength'].default_value=em*2
    if tex:
     node=ma.node_tree.nodes.new('ShaderNodeTexImage');node.image=bpy.data.images.load(tex)
     ma.node_tree.links.new(node.outputs[0],bs.inputs[0])
   mesh.materials.append(mats[key])
   if tex:mesh.uv_layers.new().data.foreach_set('uv',uv[idx.flatten()].flatten())
 sc.render.filepath='/tmp/vault%d.png'%b
 bpy.ops.render.render(write_still=True)
