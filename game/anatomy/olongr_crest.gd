extends RefCounted

const Stone=preload("res://anatomy/olongr_face.gd")

# The original bevelled prisms share a crown mesh. Keep their root faces
# buried in the skull, including narrow temples and the asymmetric crest.
static func prism(g,root,tip,radius,tint,twist,covered,hull=null,ports=false):
 var axis=(tip-root).normalized()
 # A chipped or low crest still needs a visible termination. Project on
 # the ray of growth so no tip is raised purely along the world Y axis.
 if hull==null:hull=g.mineral_shell
 var hit=hull.intersect_segment(root+axis*1.6,root)
 var clearance=.009 if covered else .046
 if not hit.is_empty() and (tip-hit.position).dot(axis)<clearance:
  tip=hit.position+axis*clearance
 # Cut the hood along the actual bevel axis, after projecting the tip.
 if ports:g.opening(root,tip,radius,twist)
 var x=axis.cross(Vector3.RIGHT).normalized()
 var z=x.cross(axis)
 var old=[]
 var prev=root
 for i in 3:
  var ring=[]
  var q=root.lerp(tip,[0.,.464,.788][i])
  for j in 6:
   var a=j*TAU/6.+twist
   var scale=radius*[.57,1.,.736][i]*(1.+.136*sin(j*3.76+twist))
   ring.append(q+scale*(x*sin(a)+z*cos(a)))
  var bevel=[]
  for j in ring.size():
   bevel.append(ring[j].lerp(ring[j-1],.103))
   bevel.append(ring[j].lerp(ring[(j+1)%ring.size()],.103))
  if old:
   var face=tint.lerp(g.skin,.379) if i==1 else tint.darkened(.043)
   g.link(old,bevel,q.lerp(prev,.5),face)
  else:g.cap(bevel,q,g.shade,-axis)
  prev=q
  old=bevel
 g.cap(old,tip,tint.lerp(g.light,.176),axis)

static func build(g,covered,ports=false):
 var p=g.p
 var cut=p.cut
 if cut==15:return
 var tall=[.234,.09,.401,.26][p.ear]*(.389 if covered else 1.)*[1.,.616,1.34,.901][p.v[14]]
 var count=5+2*(cut%4)
 var tint=p.hair.lerp(p.skin,.213)
 var w=Stone.breadth(p)
 if not g.mineral_shell:
  # Some editors request a crown by itself, before the head exists.
  var face=Stone.new(preload("res://anatomy/facets.gd").new(),p)
  face.skull()
  g.mineral_shell=face.shell
 var width=lerpf(1.,.67,(count-5.)/6.)
 for i in count:
  var u=2.*i/(count-1)-1.
  var edge=absf(u)
  var h=(.211+tall+.064*(cut/4))*(.811+.27*cos(4.54*i+cut))*(1.-.361*edge)
  var drift=u*(.161+.046*(cut%4))+.09*int(p.ear==3)
  if p.v[14]==3 and i==1:h*=.54
  # The leading row grows up from the brow and turns behind the ear.
  var root=Vector3(w*.658*u,.721-.139*u*u,.142-.123*u*u)
  var tip=Vector3(w*.917*u+drift,.823-.207*u*u+h,.051-.174*u*u-.17*edge)
  prism(g,root,tip,width*(.15-.04*edge),tint.lerp(p.skin,.32*edge),u,covered,g.mineral_shell,ports)
  var back=root-Vector3.BACK*.23
  var peak=Vector3(w*.929*u+drift*.816,.823-.207*u*u+h*.806,-.496-.174*u*u)
  prism(g,back,peak,width*(.166-.028*edge),tint.lerp(p.skin,.52),u+.44,covered,g.mineral_shell,ports)
 for s in [-1,1]:
  for i in 4:
   # The posterior fan passes behind the acoustic opening. Shorter lower
   # crystals leave the neck free when the chin lifts.
   var root=Vector3(s*w*.544,.648-.071*i,-.168)
   var tip=Vector3(s*w*(1.243-.077*i),.882-.158*i,-.552-.012*i)
   prism(g,root,tip,.129-.009*i,tint.lerp(p.skin,.362+.123*i),.18*i,covered,g.mineral_shell,ports)
