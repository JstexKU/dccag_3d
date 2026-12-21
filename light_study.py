"""Still comparison from the editable city geometry, without HUD or game actors."""
import bpy,math,json
from mathutils import Vector
sc=bpy.context.scene
sun=next(o for o in sc.objects if o.type=='LIGHT')
for obj in sc.objects:
 if obj.type=='MESH' and obj.name.split('.')[0] not in ['Ward3','Ward8','Ward0','Ward7','Promenades','Homes20','Homes24','Homes6','Homes10','Pane','Standard'] and not obj.name.startswith(('Pane','Standard')):obj.hide_render=True
cam=sc.camera
target=Vector((16,-24,1.3))
cam.location=target+Vector((7,-21,23))
cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.ortho_scale=18.6
sc.render.resolution_x=1152;sc.render.resolution_y=648
sc.cycles.samples=9;sc.cycles.max_bounces=1
sc.render.use_persistent_data=True
points=[]
for x,y,k in json.load(open('game/streetlights.json')):
 if abs(x-17)>15 or abs(y-25)>14:continue
 l=bpy.data.lights.new('Brazier','SPOT');l.color=[(1,.46,.113),(1,.63,.235),(1,.39,.09)][k]
 l.spot_size=2.28;l.spot_blend=1.;l.use_custom_distance=True;l.cutoff_distance=4.8;l.shadow_soft_size=.32
 o=bpy.data.objects.new('Brazier',l);sc.collection.objects.link(o);o.location=(x,-y,2.25)
 points.append(l)
for obj in sc.objects:
 if obj.name.startswith('Pane'):obj.visible_shadow=False;obj.visible_diffuse=False
for name,level,shine,sky,beam in [('night',.45,1,(.025,.055,.17),(.22,.39,1)),('day',3.3,0,(.61,.71,.9),(1,.89,.73)),('dawn',1.25,.42,(.28,.21,.35),(1,.49,.21))]:
 for l in points:l.energy=shine*165
 sun.data.color=beam;sun.data.energy=level
 sun.rotation_euler=(1.33 if name=='dawn' else .59,-.41,.2)
 sc.world.color=sky
 for h in ['ffe5a0','ffbe58']:
  bs=bpy.data.materials[h].node_tree.nodes.get('Principled BSDF')
  bs.inputs['Base Color'].default_value=(.087,.188,.31,1)
  bs.inputs['Emission Color'].default_value=(1,.53,.144,1)
  bs.inputs["Emission Strength"].default_value=shine*(6 if h=="ffe5a0" else 1.25)
  bpy.data.materials[h].cycles.emission_sampling="NONE"
 sc.render.filepath='/tmp/quarter25-'+name+'.png'
 bpy.ops.render.render(write_still=True)
