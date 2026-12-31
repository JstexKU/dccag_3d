extends "res://hall_finish.gd"

# Only the four ranks supplied by the magistrate are independent.
# Construction stays bounded even when a campaign continues past level 99.
const TEMPLE=2
const INN=3
const SMITH=5
const TAILOR=6

func improvements(n):
 rng.seed=2741+n
 match n:
  TEMPLE:chapel_works()
  INN:inn_works()
  SMITH:foundry_works()
  TAILOR:loom_works()
  0:
   if levels[INN]>0:
    barrel(-3.89,1.49,.86)
    if levels[INN]>=2:barrel(-3.71,2.31,.68)
    if levels[INN]>=3:barrel(-3.89,1.49,.59,.98)
   if levels[TAILOR]>=2:
    for i in 4:
     beam(Vector3(-7.88+i*.23,2.52,.15),Vector3(-7.88+i*.23,2.52,.72),.22,[RED,HERB,PAPER,INK][i])
  4:
   if levels[SMITH]>0:
    for i in mini(3,levels[SMITH]):buckler(4.39+i*1.17,2.91,-3.96,.89,accent)
   if levels[TAILOR]>=2:banner(7.57,3.21,-3.89,.83,1.86,"344e67")
  7:
   if levels[TEMPLE]>0:
    box(7.49,.47,1.16,1.21,.94,.94,timber)
    box(7.49,.96,1.16,1.33,.12,1.,rock)
    for i in mini(3,levels[TEMPLE]):bottle(7.09+i*.41,1.03,1.16,"51b3ad")
    if levels[TEMPLE]>=3:
     box(7.49,.47,1.65,.53,.53,.05,"458493",Vector3(0,0,PI/4))
     hoop(7.49,.47,1.71,.39,BRASS,true)
  8:
   if levels[SMITH]>0:
    for i in mini(3,levels[SMITH]):buckler(5.04+i*1.13,2.84,-3.97,.91,accent)
   if levels[INN]>=2:
    barrel(-7.5,-.35,.93)
    barrel(-6.61,-.41,.7)

func buckler(x,y,z,d,c):
 oval(x,y,z,d,d,.19,c)
 hoop(x,y,z+.055,d,STEEL,true)
 oval(x,y,z+.13,d*.33,d*.33,.18,BRASS,1)
 for side in [-1,1]:
  box(x+side*d*.24,y,z+.107,d*.078,d*.56,.038,PAPER,Vector3(0,0,-side*.37))

func chapel_works():
 if level<1:return
 for side in [-1,1]:
  var x=side*5.63
  for i in 3:
   var z=-.87+i*1.78
   box(x,.92,z+.41,3.67,.43,.06,accent)
   if level>=2:
    for k in range(-2,3):
     box(x+k*.68,.935,z+.453,.24,.24,.039,"b19b76",Vector3(0,0,PI/4))
  if level>=3:
   for j in 7:
    var dx=(j-3)*.35
    var h=1.15+.35*level/(level+4.)-.24*abs(j-3)
    pot(x+dx,3.09+h*.5,-4.53,.29,h,"8495a0",1)
    pot(x+dx,3.09+h,-4.53,.33,.079,BRASS,1)
    pot(x+dx,3.14+h,-4.53,.23,.03,INK)
  if level>=5:
   beam(Vector3(side*2.54,4.21,-3.81),Vector3(side*4.1,3.02,-3.81),.24,rock)
  if level>=8:
   for j in 3:
    var z=-.88+j*1.78
    box(side*7.58,1.48,z,.32,.13,.34,BRASS)
    pot(side*7.58,1.66,z,.13,.29,PAPER)
    fx("candle",side*7.58,1.81,z,.42)

func inn_works():
 if level<1:return
 # Stitched seating and a copper beer engine.
 for table in [-5.35,5.35]:
  for side in [-1,1]:box(table+side*1.86,.98,.3,.087,.52,.73,accent)
 for j in mini(3,level):
  var x=-2.51+j*.42
  pot(x,1.28,-.69,.105,.56,BRASS,1)
  beam(Vector3(x,1.42,-.69),Vector3(x,1.42,-.39),.087,BRASS,1)
  oval(x,1.61,-.69,.15,.23,.15,DARK)
 if level>=2:
  arch(6.78,-4.02,1.04,2.39,timber)
  for j in range(-4,5):
   var h=1.07+sqrt(1.-pow(j*.21,2.))
   box(6.78+j*.213,1.31+h*.5,-4.03,.202,h,.13,shade(OAK))
  oval(7.34,2.04,-3.88,.18,.18,.16,BRASS,1)
  lamp(5.32,2.18,-3.87)
 if level>=3:
  for side in [-1,1]:
   beam(Vector3(0,4.52,-3.98),Vector3(side*.94,3.94,-2.33),.054,IRON,1)
 if level>=5:
  for side in [-1,1]:
   for i in 8:
    var x=side*(.22+i*.37)
    var h=.23+i*.09
    box(x,3.57-h*.5,-3.42,.39,h,.12,shade(accent),Vector3(0,0,side*.08))
    box(x,3.57-h,-3.42,.4,.06,.14,"cdab78")
  box(0,3.58,-3.47,6.1,.12,.17,timber)
 if level>=8:
  for i in 4:
   var x=-6.38+.71*i
   pot(x,2.87,-2.94,.39,.45,"b47849",1)
   hoop(x+.22,2.89,-2.94,.245,BRASS,true)

func foundry_works():
 if level<1:return
 for i in mini(3,level):buckler(4.54+1.23*i,3.03,-4.,1.02,accent)
 if level>=2:
  # Duct from the furnace hood into the high wall.
  beam(Vector3(-4.68,3.21,-3.78),Vector3(-2.2,3.21,-3.78),.4,"a86b48",1)
  for j in 4:
   var x=-4.5+.72*j
   beam(Vector3(x,3.21,-3.78),Vector3(x+.12,3.21,-3.78),.49,IRON,1)
 if level>=3:
  box(4.93,3.78,-4.,6.94,.32,.48,IRON)
  for x in [2.83,7.77]:
   beam(Vector3(x,3.39,-4.),Vector3(x+.76*signf(5.-x),3.81,-4.),.2,STEEL,1)
 if level>=5:
  # Hoist above the quenching tub.
  box(-3.65,3.72,-2.26,.27,.29,4.29,timber)
  beam(Vector3(-3.65,2.11,-4.),Vector3(-3.65,3.68,-1.59),.24,IRON,1)
  hoop(-3.65,3.52,-.37,.68,BRASS,true)
  for i in 6:hoop(-3.65,3.24-i*.173,-.37,.24,IRON,i%2==0)
  hoop(-3.65,2.14,-.37,.37,STEEL,true)
 if level>=8:
  for x in [2.82,7.72]:
   pot(x,4.04,-4.,.66,.47,IRON,1)
   fx("brazier",x,4.27,-4.,1.09)

func loom_works():
 if level<1:return
 for j in mini(3,level):
  var x=4.37+j*1.39
  var c=[HERB,RED,"425269"][j]
  beam(Vector3(x,3.41,-3.72),Vector3(x+1.06,3.41,-3.72),.55,c)
  beam(Vector3(x-.09,3.41,-3.72),Vector3(x+1.14,3.41,-3.72),.14,PINE)
 if level>=2:
  # The existing cutting bench becomes a loom, clear of the fabric buyers.
  for x in [-7.54,-5.32]:box(x,1.46,2.2,.12,1.08,.14,timber)
  beam(Vector3(-7.65,1.93,2.2),Vector3(-5.21,1.93,2.2),.21,OAK)
  for i in 21:
   var x=-7.35+i*.092
   beam(Vector3(x,1.92,2.27),Vector3(x,1.13,2.79),.036,PAPER)
  if level>=3:
   for j in 8:
    box(-6.43,1.16+j*.07,2.8-j*.046,1.86,.079,.053,[accent,accent,RED,PAPER][j%4],Vector3(-.57,0,0))
 if level>=5:
  for i in 2:
   var x=4.09+i*2.67
   var c=RED if i else "324c59"
   box(x,1.05,-1.86,1.05,1.59,.13,c)
   for side in [-1,1]:
    box(x+.47*side,1.12,-1.85,.074,1.57,.14,"b79b70")
   oval(x,1.67,-1.29,.21,.21,.1,BRASS,1)
 if level>=8:
  truss(5.79,4.73,3.85,.81)
  for x in [3.58,7.96]:lamp(x,2.44,-3.15)

func lamp(x,y,z):
 pot(x,y,z,.42,.12,IRON,1)
 pot(x,y+.28,z,.35,.47,"e2c283",3)
 for side in [-1,1]:box(x+.17*side,y+.28,z,.04,.48,.04,IRON)
 piece(3,Vector3(x,y+.61,z),Vector3(.58,.27,.58),IRON,1)
 fx("oil",x,y+.09,z,.77)
