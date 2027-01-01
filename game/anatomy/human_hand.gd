extends RefCounted
const Cage=preload("res://anatomy/human_hand_data.gd")

const Stone=preload("res://anatomy/olongr_hand.gd")
const Rig=preload("res://anatomy/hand_rig.gd")

# Nail beds in the open cage. Use the same vertices and weights as the
# distal phalanx so the highlight stays attached through the entire grip.
const BEDS=[Vector3(.432,-1.794,-.018),Vector3(.128,-1.915,-.04),
 Vector3(-.193,-1.813,-.022),Vector3(-.442,-1.547,-.016),Vector3(.879,-.964,.328)]

# Distal tips and their first ring in the baked Studio cage. Keep the
# existing skin weights and vertex order for the exported skeleton.
const TIPS=[371,515,640,760,823]
const RIMS=[[270,274,316,357,389,391],[411,432,439,440,496,526],
 [532,535,568,624,649],[664,670,700,743,771],[774,777,780,793,816,826]]

# Shared bind-space coordinates, independent of side, hand size and grip.
# Negative U avoids the eyelid channel in the bare skin material.
static var back_and_finger=PackedVector2Array()
static var pattern=PackedVector2Array()

static func glove_pattern():
 if not pattern.is_empty():return
 var digit=-1
 for i in Cage.OPEN.size()/3:
  var x=Cage.OPEN[3*i]*.0001
  var t=-Cage.OPEN[3*i+1]*.0001
  var z=Cage.OPEN[3*i+2]*.0001
  if i==Cage.STARTS[digit+1]:digit+=1
  var along=0.
  if digit>=0:
   var start=-Rig.CENTRES[digit][0].y
   var tip=-Cage.OPEN[TIPS[digit]*3+1]*.0001
   along=clampf(inverse_lerp(start,tip,t),0.,1.)
  var back=smoothstep(.008,.127,-z)
  if digit==4:back=smoothstep(.0,.08,x-.47*t-.309)
  back_and_finger.append(Vector2(-back,along))
  pattern.append(Vector2(x,t))

static func build(g,s,closed,starts):
 starts.assign(Cage.STARTS)
 var p=g.p
 var a=p.palm
 var points=Cage.OPEN
 var flush=p.skin.lerp(Color("bd654c").srgb_to_linear(),.136)
 var scale=Rig.fit(p,s)
 var demon=p.race=="demonkin"
 var beast=p.race=="beastman"
 var dragon=p.race=="dragonkin"
 var stone=p.race=="olongr"
 var fitted=stone or dragon or beast or p.elf or p.race=="dwarf" or demon
 var digit=-1
 var nail=p.skin.lerp(Color("ebc6b6").srgb_to_linear(),.39)
 if demon or beast or dragon:nail=p.shade.darkened(.42)
 if stone:
  flush=p.skin
  nail=p.skin.lerp(p.hair,.24).lerp(p.light,.32)
 for i in range(0,points.size(),3):
  var x=points[i]*.0001
  var y=points[i+1]*.0001
  var z=points[i+2]*.0001
  var t=-Cage.OPEN[i+1]*.0001
  # The source includes a little forearm. Bury its cap within the wrist.
  var cuff=1.-smoothstep(-.26,.196,t)
  var root=1.-smoothstep(-.29,-.044,t)
  var shape=1.+.139*cuff-.392*root
  if p.race=="dwarf":shape+=.105*cuff*(1.-root)
  if not beast and not stone:
   # Blend the radial and ulnar borders independently into the thenar pad.
   var transition=(1.-root)*(1.-smoothstep(.015,.39,t))
   x=lerpf(x,clampf(x,-.307,.327),transition*.78)
   z*=1.+.067*transition
  var pos=Rig.rest_point(Vector3(x*shape,y,z*shape),p)*scale
  pos.y-=.153*root*a
  g.vertices.append(pos)
  g.uv.append(Vector2.ZERO)
  g.normals.append(Vector3.ZERO)
  var pad=smoothstep(.03,.231,Cage.OPEN[i+2]*.0001)
  var color=p.skin.lerp(flush,.57*pad+.33*smoothstep(.8,1.67,t))
  if fitted:
   if i==3*Cage.STARTS[digit+1]:digit+=1
   if digit>=0:
    var offset=Vector3(x,y,z)-BEDS[digit]
    var axes=Vector3(.046,.082,.084) if digit==4 else Vector3(.094,.099,.048)
    color=color.lerp(nail,1.-smoothstep(.48,1.18,(offset/axes).length()))
  if beast:
   var fur=smoothstep(-.04,.14,-z)*(1.-smoothstep(.72,1.71,t))
   color=color.lerp(p.hair,fur*.38)
  if (demon or beast or dragon) and digit>=0:
   var id=i/3
   var tip=id==TIPS[digit]
   if tip or id in RIMS[digit]:
    var reach=[.123,.133,.119,.099,.098][digit]
    if dragon:reach*=1.22
    if beast:reach*=[1.17,.82,1.,1.12][p.ear]
    var axis=Vector3(.34,-.94,0.) if digit==4 else Vector3.DOWN
    var bed=Vector3.RIGHT if digit==4 else Vector3.FORWARD
    # The pad stays rounded under a dark dorsal ridge. Turn only the
    # free point towards the palm, in the thumb's own plane.
    var dorsal=(Vector3(x,y,z)-BEDS[digit]).dot(bed)
    var ridge=smoothstep(-.097,-.038,dorsal)
    var offset=axis*reach+bed*(-.022 if digit!=4 else .012) if tip else (axis*.034+bed*.021)*ridge
    g.vertices[id]+=offset*scale
    color=color.lerp(nail,1. if tip else .23+.77*ridge)
  if stone:color=Stone.facet(g,scale,Vector3(x,y,z),digit,color)
  g.colours.append(color)
 var triangles=Cage.TRIANGLES
 if stone:
  Stone.relief(g,scale,starts)
  triangles=Stone.layout
 if closed:
  var amounts=closed if closed is Array else [1.,1.,1.,1.,1.]
  Rig.new(p,s).deform(g.vertices,amounts)
 preload("res://anatomy/indexed_surface.gd").build_faces(g,triangles,s<0)
 if stone:Stone.planes(g)
 if fitted:
  # Carry the radial forearm normals over the wrist in the rest pose.
  for i in starts[0]:
   var pos=g.vertices[i]
   var weight=1.-smoothstep(.035,.31,absf(pos.y)/a)
   if weight==0.:continue
   var radial=Vector3(pos.x,0.,pos.z).normalized()
   weight*=smoothstep(.35,.82,g.normals[i].dot(radial))
   g.normals[i]=g.normals[i].lerp(radial,weight).normalized()
 if dragon:
  glove_pattern()
  g.uv=back_and_finger.duplicate()
  return g.finish(pattern)
 return g.finish()
