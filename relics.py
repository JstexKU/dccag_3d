"""Portable dungeon objects; origin and cell bounds match the original kit."""
box(0,0,.015,1.14,.86,.514,dark)
for s in sides:
 for j in range(4):
  box(0,s*.422,.057+.115*j,1.152,.046,.111,[oak,'924d32','98543a',oak][j])
  box(.565*s,0,.057+.115*j,.056,.884,.111,oak)
 for y in [-.45,.45]:
  box(s*.502,y,.03,.105,.052,.494,steel)
  for z in [.117,.339,.461]:gem(s*.5,y*1.065,z,.029,gold)
 box(0,s*.455,.478,1.18,.055,.051,gold)
 beam((s*.58,-.16,.33),(s*.58,.16,.33),.044,gold)
 for j in range(18):
  def handle(i):return (s*.59,.15*cos(i*pi/18),.33-.145*sin(i*pi/18))
  beam(handle(j),handle(j+1),.027,steel)
# Barrel-vaulted lid with end caps, straps, hinges and lock escutcheon.
def rim(x,r):
 return [(x,r*cos(j*pi/32),.536+.66*r*sin(j*pi/32)) for j in range(33)]
solid(rim(-.582,.452),rim(.582,.452),oak)
for j in range(1,10):
 a=j*pi/10
 beam((-.58,.452*cos(a),.536+.298*sin(a)),(.58,.452*cos(a),.536+.298*sin(a)),.008,dark)
for x in [-.5,0,.5]:
 solid(rim(x-.048,.475),rim(x+.048,.475),steel)
 for j in range(7):
  a=(j+.5)*pi/7
  gem(x,.475*cos(a),.536+.314*sin(a),.024,gold)
box(0,.485,.318,.24,.055,.259,gold)
box(0,.517,.342,.185,.028,.216,steel)
gem(0,.54,.474,.068,light)
box(0,.541,.36,.044,.024,.069,black,.6)
save('chest')
for j in range(6):
 y=.71-.282*j
 h=.091+j*.149
 box(0,y,0,1.68,.288,h,stone)
 box(0,y+.116,h-.053,1.67,.074,.054,cream)
 for s in sides:
  box(s*.777,y,0,.147,.289,h+.089,steel)
  gem(s*.777,y,h+.085,.046,mint if j in [0,5] else gold)
save('stairs')
cyl(0,0,0,.39,.66,stone,1,24)
for z,r in [(.02,.59),(.14,.46),(.53,.465),(.779,.78)]:cyl(0,0,z,r,.092,gold,.96,24)
cyl(0,0,.61,.49,.21,cream,1.56,24)
cyl(0,0,.815,.691,.042,mint,1,32)
for k in range(12):
 a=k*pi/6
 beam((.391*cos(a),.391*sin(a),.16),(.391*cos(a),.391*sin(a),.59),.051,cream)
 gem(.733*cos(a),.733*sin(a),.867,.056,ice)
for s in sides:
 sweep((.52*s,0,.84),(.37*s,0,1.23),(.07*s,0,1.19),.065,gold,.42)
gem(0,0,1.227,.165,ice)
save('shrine')
for j in range(16):
 a=j*pi/8
 def stave(z,r):
  return [(r*d*cos(t),r*d*sin(t),z) for d,t in [(1,a),(1,a+.386),(.86,a+.386),(.86,a)]]
 rings([stave(z,r) for z,r in [(0,.401),(.12,.43),(.49,.466),(.84,.43),(.97,.401)]],oak if j%3 else '9b5938',False)
for z,r in [(.09,.444),(.43,.48),(.791,.451)]:
 cyl(0,0,z,r,.078,steel,1,32)
 for j in range(8):gem(r*cos(j*pi/4),r*sin(j*pi/4),z+.036,.023,gold)
cyl(0,0,.907,.372,.042,oak,1,24)
for j in range(-2,3):
 y=.124*j;w=(.37**2-y*y)**.5
 beam((-w,y,.949),(w,y,.949),.006,dark)
cyl(.13,.062,.944,.048,.03,dark,1,12)
save('barrel')
