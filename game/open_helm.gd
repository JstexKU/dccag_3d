extends RefCounted

# Head units, origin at the chin. The cheek pieces anchor below the
# horns and the forehead plate ends in front of the ears.
const Relief=preload("res://relief.gd")
const FULL=["great","armet","barbute"]
const PEAK=["bascinet","norman","shishak"]
static var molds={}

static func wear(a,p,kind,palette):
 var key=[p.race,kind]
 if not molds.has(key):molds[key]=forge(p.race,kind)
 a.Hat.mesh=molds[key]
 a.Hat.set_surface_override_material(0,Relief.paint(palette))
 a.Hat.transform=Transform3D.IDENTITY
 a.Hat.scale.x=p.skull/p.FRAME[p.race][6]
 a.temple.hide()
 a.diadem.hide()
 if a.has("reliefs"):a.reliefs.Hat.hide()

static func forge(race,kind):
 var m=Relief.new()
 var dragon=race=="dragonkin"
 var feline=race=="beastman"
 var mask=kind=="mask"
 var deep=kind in FULL
 var w={"dragonkin":.506,"beastman":.461,"demonkin":.436}[race]
 var depth=.568 if dragon else (.49 if feline else .464)
 var brow=.733 if dragon else (.694 if feline else .657)
 var rise=.158 if mask else (.37 if deep else .26)
 var last=[]
 for j in range(-10,11):
  var u=j/10.
  var t=absf(u)
  var x=w*sin(u*1.41)
  var z=depth*cos(u*1.41)
  var y=brow-.09*pow(t,4.)-.054*maxf(0.,1.-t*4.)
  var h=rise*(1.-.78*pow(t,1.65))
  if kind in PEAK:h+=.105*maxf(0.,1.-t*2.7)
  if kind=="sallet":h*=.8
  var ring=[]
  for k in [0.,.065,.51,.925,1.]:
   var arch=(.055 if not mask else .015)*sin(PI*k)
   var point=Vector3(x*(1.-.16*k*k),y+k*h,z+arch-.064*k*k)
   # Keep the outer flange in front of the roots of forward-curving horns.
   if race=="demonkin":point.z+=.072*t
   ring.append(point)
  if last:
   for i in range(1,5):
    m.quad(last[i-1],last[i],ring[i],ring[i-1],Relief.EDGE if i in [1,4] else Relief.BODY)
   for i in [0,4]:
    var inset=Vector3(0.,0.,-.039)
    m.quad(last[i],ring[i],ring[i]+inset,last[i]+inset,Relief.DARK)
   if deep:m.bar(last[2],ring[2],.009,Relief.EDGE)
  if j in [-7,-4,4,7]:m.bar(ring[2],ring[2]+Vector3.BACK*.019,.016,Relief.EDGE)
  last=ring
 for s in [-1.,1.]:
  var cheek=.185 if deep else (.395 if mask else .29)
  var lead=depth*.77
  var outline=[Vector3(s*w*.64,brow+.055,lead),Vector3(s*w*.98,brow-.034,.14),
   Vector3(s*w*.98,cheek+.11,.078),Vector3(s*w*(.79 if deep else .89),cheek,lead*.86),
   Vector3(s*w*.73,brow-.133,lead)]
  var boss=Vector3(s*w*1.025,(cheek+brow)*.5,lead*.8)
  for i in outline.size():
   m.triangle(outline[i-1],outline[i],boss,Relief.BODY)
   m.bar(outline[i-1],outline[i],.012,Relief.EDGE)
  m.horn(outline[1],Vector3(s*w*1.1,.52,-.316),Vector3(0,.485,-.555),.046,.048,Relief.DARK,.5,10,6)
  m.bar(boss,boss+Vector3(s*.014,0,.014),.018,Relief.EDGE)
 var center=brow+rise*.43
 if kind in PEAK or deep:
  var tip=brow-(.08 if dragon else .186)
  m.panel([-.062,center,0,center+.081,.062,center,.028,tip+.04,0,tip,-.028,tip+.04],depth+.05,.073)
 m.jewel(0,center,depth+(.044 if mask else .091),.049,.067)
 return m.finish()
