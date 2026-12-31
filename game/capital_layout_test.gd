extends SceneTree
const Layout=preload("res://capital_layout.gd")

func _initialize():
 assert(Layout.plan.fountains.size()==6)
 var sites=[]
 for f in Layout.plan.fountains:
  assert(f.size()==6 and f[2]>0 and f[3]>0 and f[4]>0)
  assert(f[5] in ["tiers","bowl","wall","lilies","towers"])
  var site=Layout.ground(Vector2(f[0],f[1]))
  assert(not sites.has(site))
  sites.append(site)
 var profiles=[Layout.plan.river,Layout.plan.river_weight]
 for quarter in Layout.quarters:
  profiles.append_array([quarter.width,quarter.streets])
 for axis in profiles:
  for end in [axis.front(),axis.back()]:
   for value in end.slice(1):assert(value==0)
  for j in range(1,axis.size()):
   assert(axis[j][0]>axis[j-1][0])
 # Neither the north-south avenues nor the gate square can drift sideways.
 for y in range(2,60):
  for x in [30,31,59,60]:
   assert(is_equal_approx(Layout.ground(Vector2(x,y)).x,x))
 for x in range(4,86):
  assert(is_equal_approx(Layout.ground(Vector2(x,26)).y,26.))
 for x in range(38,53):
  for y in range(5,32):
   assert(Layout.ground(Vector2(x,y))==Vector2(x,y))
 # A reversed cell would flip the winding of the pavement and cross routes.
 for y in range(2,60):
  for x in range(4,86):
   var a=Layout.ground(Vector2(x,y))
   var b=Layout.ground(Vector2(x+1,y))
   var c=Layout.ground(Vector2(x+1,y+1))
   var d=Layout.ground(Vector2(x,y+1))
   for pair in [[b-a,d-a],[b-a,c-b],[c-d,c-b],[c-d,d-a]]:
    assert(pair[0].cross(pair[1])>.1,str([x,y,pair]))
 # The expedition cutscene shares the gate with the town.
 assert(Layout.ground(Vector2(45,25))==Vector2(45,25))
 for x in [4,16,30,45,59,74,84]:
  var north=Layout.ground(Vector2(x+.5,48))
  var south=Layout.ground(Vector2(x+.5,53))
  assert((south-north).is_equal_approx(Vector2(0,5)))
  assert(is_equal_approx(Layout.ground(Vector2(x+1.5,48)).y,north.y))
  assert(is_equal_approx(Layout.ground(Vector2(x-.5,48)).y,north.y))
 print("Layout PASS · 4756 cells, gate and 7 bridges")
 quit()
