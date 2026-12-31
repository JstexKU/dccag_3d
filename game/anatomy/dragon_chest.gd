extends RefCounted

const Plates=preload("res://anatomy/dragon_shoulders.gd")

# Height, distance from sternum, half-width, half-height, upward slope.
const FRONT=[
 [.961,.38,.40,.122,.067],
 [.793,.39,.45,.197,.061],
 [.631,.37,.40,.16,.096],
 [.491,.33,.33,.134,.079],
 [.359,.24,.22,.099,.041]
]

static func build(g):
 var hull=Plates.surface(g)
 for side in [-1,1]:
  for i in FRONT.size():
   if g.p.female and i in [1,2]:continue
   var row=FRONT[i]
   var center=Vector3(side*g.breadth*row[1],g.length*row[0],0)
   var direction=Vector3(side*g.breadth*row[2],row[4],0)
   var height=row[3]
   if g.p.female and i==0:height*=.64
   Plates.scute(g,hull,center,direction,Vector3.UP*height,Vector3.BACK,g.skin.lerp(g.light,.21-.022*i),.063)
  for i in 3:
   var y=[.84,.68,.53][i] if not g.p.female else [.96,.49,.39][i]
   var normal=Vector3(side*.92,0,.39).normalized()
   var center=Vector3(side*g.breadth*.73,g.length*y,.12)
   var tangent=Vector3(side*.39,-.36,-.92)*(.19 if i==0 else .155)
   Plates.scute(g,hull,center,tangent,Vector3.UP*.094,normal,g.skin.lerp(g.light,.14),.063)
