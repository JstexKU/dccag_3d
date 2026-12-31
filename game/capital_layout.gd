extends RefCounted

# Go keeps route addresses. Only presentation converts them to ground positions.
static var plan=JSON.parse_string(FileAccess.get_file_as_string("res://capital_layout.json"))

static var quarters=plan.quarters.values()

static func shift(axis:Array,t:float)->float:
 var i=axis.bsearch_custom(t,func(k,v):return k[0]<v)
 if i==0 or i==axis.size():return 0.
 var a=axis[i-1]
 var b=axis[i]
 return lerpf(a[1],b[1],inverse_lerp(a[0],b[0],t))

static func ground(p:Vector2)->Vector2:
 var offset=Vector2(0,shift(plan.river,p.x)*shift(plan.river_weight,p.y))
 for quarter in quarters:
  var width=quarter.width
  if p.x<=width.front()[0] or p.x>=width.back()[0]:continue
  var rows=quarter.streets
  var i=rows.bsearch_custom(p.y,func(k,v):return k[0]<v)
  if i==0 or i==rows.size():continue
  var a=rows[i-1]
  var b=rows[i]
  var delta=Vector2(a[1],a[2]).lerp(Vector2(b[1],b[2]),inverse_lerp(a[0],b[0],p.y))
  offset+=delta*shift(width,p.x)
 return p+offset

static func place(p:Vector3)->Vector3:
 var q=ground(Vector2(p.x,p.z))
 return Vector3(q.x,p.y,q.y)
