extends "res://anatomy/humanoid_face.gd"

# Reshape the four original chin rings before meridian interpolation.
# The centre of the bottom fan remains at (0, .003, .271). Raise the
# underside towards the neck instead of leaving a horizontal shelf.
func refine_ring(loop):
 var row=loop[12].y
 if row<.15:
  var breadth=jaw*(.94 if female else .97)
  var square=p.v[3]==1
  var depth=.371 if female else .387
  var angle=(.016 if square else .0)+[0.,-.014,.012][p.v[10]]
  for k in loop.size():
   var j=absi(k-12)
   var point=loop[k]
   var side=signi(k-12)
   var u=j*PI/12.
   if row<.01:
    var radius=breadth*((.289 if female else .314)+angle)
    point.x=side*radius*sin(u)
    point.z=.267+.035*cos(u)
    point.y=.007+.012*sin(u)*sin(u)+.016*pow((1.-cos(u))*.5,2.)
   elif row<.05:
    var width=(.696 if female else .725)+angle
    var x=[0.,.137,.275,.43,.587,.735,.865,.966,1.,.945,.755,.423,0.][j]
    point.x=side*breadth*width*x
    point.y=[.036,.037,.039,.043,.049,.057,.066,.076,.085,.089,.084,.076,.068][j]
    var arc=[.018,.021,.027,.038,.054,.079,.124,.185,.238,.269,.304,.336,.348][j]
    point.z=depth-arc+(.017 if female else 0.)*smoothstep(4.,9.,j)
   elif row<.10:
    var weight=1.-smoothstep(7.,10.,j)
    var x=breadth*[0.,.12,.249,.39,.538,.683,.81,.903,.949,.91,.72,.39,0.][j]
    var y=[.076,.076,.078,.084,.094,.108,.122,.138,.152,.151,.16,.15,.14][j]
    var z=depth-[.0,.004,.015,.032,.056,.099,.164,.258,.33,.36,.4,.45,.46][j]
    point=point.lerp(Vector3(side*x,y,z),weight)
   else:
    # Ease the labiomental fold without moving the lip anchors above.
    var falloff=1.-smoothstep(.0,.63,absf(point.x)/jaw)
    point.z+=falloff*(.002 if female else .009)
   loop[k]=point
 return super.refine_ring(loop)

# The bony rim rises towards the outer third of the socket. Keep the
# temple fixed and soften the glabella. Surface projections then follow the new rim.
func landmark(point,meridian):
 var v=super.landmark(point,meridian)
 if meridian>=6:v=preload("res://anatomy/human_form.gd").temporal(v,meridian,self)
 if v.z<.18 or v.y<orbit+.025 or v.y>.66:return v
 var u=absf(v.x)/w
 var band=smoothstep(.04,.31,u)*(1.-smoothstep(.52,.86,u))
 var apex=orbit+(.080 if female else .071)+.018*smoothstep(.17,.61,u)
 var ridge=exp(-pow((v.y-apex)/.043,2.))
 var root=exp(-pow((v.y-.55)/.044,2.))*(1.-smoothstep(.05,.37,u))
 v.z+=(.008 if female else .013)*band*ridge-.005*root
 return v

const Features=preload("res://anatomy/facial_features.gd")

func brow(s,tilt,dark):
 Features.brow(self,s,tilt,dark)

func lips(s):
 Features.lips(self,s)

# Head-local preview direction, positive Y up. Fit the iris to the
# actual eye opening on each side instead of translating a flat disc.
var gaze=Vector2.ZERO

func looking(direction):
 gaze=direction.limit_length()
 build()
 return g.finish()

# Keep the iris at its natural radius while the lids travel over it. UV.x
# follows the existing export and studio convention. Only the two mobile
# lid boundaries use the forward displacement of the Blink morph.
func eye_tilt():
 return (.011 if female else .007)+[0.,.006,-.004,-.007][p.v[12]]

func eye(s):
 Features.eye(self,s,eye_tilt(),gaze)

func ear(s):
 Features.ear(self,s)

# On the refined human surface the nostrils are part of the skull.
func nostril(s):
 if contours[0].size()<15:
  super.nostril(s)
  return

func skull():
 var start=g.vertices.size()
 super.skull()
 if contours[0].size()<15:return
 var inner=shade.lerp(p.ink,.65)
 for i in range(start,g.vertices.size()):
  var v=g.vertices[i]
  if v.z<.339 or v.y<.25 or v.y>.291:continue
  var depth=preload("res://anatomy/human_form.gd").nostril_depth(absf(v.x)/(w*wing),v.y)
  g.colours[i]=g.colours[i].lerp(inner,smoothstep(.12,.79,depth))
