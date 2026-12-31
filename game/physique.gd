extends RefCounted

# Height, width, chest depth, shoulder socket, hip socket, arm, leg, head.
# Each profile is absolute so changing outfits never compounds a previous fit.
const PROFILES={
 "human":[[1.02,1.02,1.02,.276,.108,1.03,1.,1.16],[.98,.97,1.,.258,.11,.96,.98,1.19]],
 "elf":[[1.09,.92,.95,.262,.101,.95,.95,1.14],[1.055,.90,.93,.251,.104,.92,.94,1.16]],
 "dwarf":[[.835,1.32,1.14,.284,.117,1.12,1.10,1.15],[.815,1.26,1.10,.275,.119,1.07,1.09,1.17]],
 "beastman":[[1.045,1.09,1.06,.286,.115,1.06,1.04,1.15],[1.,1.02,1.02,.269,.111,1.,1.,1.17]],
 "demonkin":[[1.065,1.02,1.,.282,.105,1.04,.98,1.13],[1.025,.955,.96,.255,.108,.96,.97,1.16]],
 "dragonkin":[[1.125,1.07,1.10,.293,.119,1.08,1.07,1.11],[1.085,1.,1.06,.277,.115,1.02,1.03,1.14]],
 "olongr":[[1.22,1.29,1.17,.327,.134,1.12,1.12,1.08],[1.16,1.22,1.13,.318,.132,1.09,1.09,1.11]]
}
# Half stride, clearance, forward inclination, lateral sway.
const WALK={
 "human":[.29,.15,.059,.055],"elf":[.30,.13,.032,.033],
 "dwarf":[.245,.126,.075,.091],"beastman":[.302,.18,.137,.054],
 "demonkin":[.294,.158,.047,.047],"dragonkin":[.276,.166,.11,.069],
 "olongr":[.25,.108,.065,.097]}
# Cranium, vertical rib cage and leg ratios in the original Walker rig.
# The shorter neck-to-crown distance leaves room for crests and large collars.
const BUILD={
 "human":[.796,1.105,1.085], "elf":[.752,1.095,1.13],
 "dwarf":[.861,1.125,1.035], "beastman":[.856,1.065,1.09],
 "demonkin":[.789,1.107,1.107], "dragonkin":[.835,1.09,1.061],
 "olongr":[.806,1.112,1.036]}
# Fit the mesh once on import. The Walker joints also carry weapons, cups
# and shoulder plates, so scaling their transforms would shrink those too.
const HAND_SIZE={
 "human":.74,"elf":.69,"dwarf":.78,"beastman":.75,
 "demonkin":.72,"dragonkin":.76,"olongr":.77}

const WeaponFit=preload("res://weapon_fit.gd")
const Wardrobe=preload("res://wardrobe.gd")

static func fit_arm_mesh(key:String,source:Mesh) -> Mesh:
 var scale=Vector3.ONE
 if key.begins_with("grip_"):
  var race=key.trim_prefix("grip_").left(-1)
  scale*=HAND_SIZE.get(race,1.)
 elif key.begins_with("sleeve_") or key.begins_with("rock_arm"):
  scale=Vector3(.90,1.,.90)
 elif key=="vambrace" or key.begins_with("cuff_") or key.begins_with("rock_bracer"):
  var radius=.85 if key=="cuff_olongr" or key.begins_with("rock_bracer") else .81
  scale=Vector3(radius,1.,radius)
 elif key=="item_shield" or key.begins_with("item_guard_"):
  # Preserve coverage in XY. Only thin the grip, board and boss.
  scale=WeaponFit.section("shield")
 elif key.begins_with("item_"):
  var kind=key.trim_prefix("item_")
  var job=kind.left(-1)
  if Wardrobe.WEAPONS.has(job) and kind.right(1) in ["1","2","3","4"]:
   kind=Wardrobe.WEAPONS[job][int(kind.right(1))-1]
  scale=WeaponFit.section(kind)
 if scale==Vector3.ONE:return source

 # The grips are centred on the shaft. Taper only the transverse axes
 # of the other pieces, keeping their full length between sockets.
 var fitted=ArrayMesh.new()
 var transform=Transform3D.IDENTITY.scaled(scale)
 for i in source.get_surface_count():
  var data=source.surface_get_arrays(i)
  data[Mesh.ARRAY_VERTEX]=transform*data[Mesh.ARRAY_VERTEX]
  if scale.x!=scale.y or scale.z!=scale.y:
   var normals=data[Mesh.ARRAY_NORMAL]
   for j in normals.size():normals[j]=(normals[j]/scale).normalized()
   data[Mesh.ARRAY_NORMAL]=normals
  fitted.add_surface_from_arrays(source.surface_get_primitive_type(i),data)
  fitted.surface_set_material(i,source.surface_get_material(i))
 return fitted

static func fit(a,race,sex,job,index):
 var p=PROFILES[race][int(sex)]
 a.physique=race+str(int(sex))
 a.gait=WALK[race]
 a.size=p[0]*(.86+index%4*.04 if job=="civil" else 1.)
 a.width=p[1]
 a.root.scale=Vector3(a.width,1,1)*a.size
 var build=BUILD[race]
 var skull=p[7]*build[0]
 var trunk=build[1]
 var legs=build[2]
 a.Spine.position.y=.78*legs
 a.Head.position.y=.621
 a.Head.scale=Vector3(skull,skull/trunk,skull/p[2])
 # Coat and its bib follow the rib cage. Counter-scale head and shoulders to
 # avoid stretching the muzzle, fingers or weapons when the chest is deep.
 a.Spine.scale=Vector3(1.,trunk,p[2])
 a.body.scale.z=1./p[2]
 a.tail.scale.z=1./p[2]
 for side in ["L","R"]:
  var sign_x=-1 if side=="L" else 1
  var arm=a["Sleeve"+side]
  arm.position.x=sign_x*p[3]
  arm.scale=Vector3(p[5],1.045/trunk,p[5]/p[2])
  var leg=a["Thigh"+side]
  leg.position.x=sign_x*p[4]
  leg.position.y=.78*legs
  leg.scale=Vector3(p[6],legs,p[6])
