extends "res://joinery.gd"

# Inlays stay below the actors. Build in the last static batch of each room.
func ring_floor(x,z,r,width,c,y=.018,segments=32):
 for i in segments:
  var a=TAU*i/segments
  box(x+r*sin(a),y,z+r*cos(a),2.*(r+width*.5)*tan(PI/segments),.008,width,c,Vector3(0,a,0))

func training_mat(x,z):
 pot(x,.012,z,4.35,.02,"574147")
 ring_floor(x,z,1.92,.082,"c29971",.027)
 ring_floor(x,z,1.53,.042,"9e7260",.027)
 for side in [-1,1]:box(x+side*.87,.028,z,.09,.008,.91,PAPER)

func truss(x,w,y,rise):
 var peak=Vector3(x,y+rise,-4.)
 box(x,y,-4.,w,.24,.31,timber)
 box(x,y+rise*.5,-4.,.23,rise,.23,timber)
 for side in [-1,1]:
  var end=x+side*w*.5
  beam(Vector3(end,y,-4.),peak,.29,timber)
  beam(Vector3(end,y-.94,-4.),Vector3(end-side*1.03,y,-4.),.19,timber)
  box(end,y-.72,-4.09,.22,1.63,.24,timber)
  for a in [end,x+side*w*.27]:
   box(a,y,-3.82,.16,.34,.08,IRON)
   oval(a,y,-3.76,.09,.09,.06,BRASS,1)

func finish_room(n):
 match n:
  0:
   # Central paving band joins the market lanes.
   ring_floor(0,2.1,1.75,.34,"625c59",.009,24)
   ring_floor(0,2.1,1.51,.1,"b09c7c")
   for i in 12:
    var a=i*PI/6.
    box(1.75*sin(a),.019,2.1+1.75*cos(a),.15,.009,.29,"a69277",Vector3(0,a,0))
   for side in [-1,1]:
    for i in 6:
     box(side*(2.25+i*.91),.009,2.1,.88,.009,.24,shade("625c59"))
    var last=Vector3(side*2.47,3.83,-4.)
    for j in range(1,11):
     var p=Vector3(side*(2.47+j*.53),3.83-.43*sin(j*.314)-j*.054,-4.+j*(.132 if side<0 else .064))
     beam(last,p,.045,DARK)
     if j%2:
      box(p.x,p.y-.17,p.z,.29,.29,.04,[RED,HERB,PAPER][j%3],Vector3(0,0,.785))
     last=p
  1:
   box(0,.01,2.12,4.69,.013,4.41,"444b5c")
   for j in 5:
    for k in 5:
     box((k-2)*.89,.02,2.12+(j-2)*.83,.863,.009,.804,shade(accent,.045))
   for side in [-1,1]:
    box(side*2.27,.022,2.12,.047,.01,4.3,BRASS)
    box(0,.022,2.12+side*2.13,4.49,.01,.047,BRASS)
    box(side*5.96,3.42,-4.12,4.65,.18,.35,timber)
   ring_floor(0,2.12,1.31,.085,BRASS,.032,8)
   # Three towers above a city gate on the magistrate's seal.
   box(0,.034,2.4,1.63,.005,.59,PAPER)
   for i in range(-1,2):
    var x=i*.65
    var z=1.48+abs(i)*.27
    box(x,.039,(z+2.66)*.5,.4,.004,2.66-z,PAPER)
    box(x,.043,z,.36,.003,.36,BRASS,Vector3(0,PI/4,0))
    box(x,.044,z+.32,.105,.003,.21,INK)
   box(0,.043,2.54,.35,.004,.35,accent)
   pot(0,.047,2.38,.35,.003,accent)
   for i in 15:box((i-7)*.44,3.86,-4.13,.21,.27,.25,rock)
  2:
   rug(0,1.97,3.63,5.44,accent)
   for side in [-1,1]:
    for j in 10:
     box(side*1.37,.039,-.32+j*.51,.21,.009,.21,PAPER,Vector3(0,PI/4,0))
    for j in 3:
     box(side*.41,.039,1.05+j*.93,.94,.009,.073,"88bdb5",Vector3(0,-side*.49,0))
    for x in [2.54,7.77]:
     var top=Vector3(side*x,4.09,-3.8)
     beam(top,top+Vector3(-side*1.19,-1.06,0),.24,rock)
     piece(3,top+Vector3(0,.37,0),Vector3(.66,.93,.66),rock)
     oval(side*x,4.96,-3.8,.21,.21,.21,BRASS,1)
  3:
   truss(.1,6.86,3.48,1.18)
   pot(0,.013,2.08,4.24,.019,accent)
   for i in 6:ring_floor(0,2.08,1.89-i*.105,.07,[PINE,"9f5950",PAPER][i%3],.03)
   for j in 10:
    var a=j*TAU/10.
    box(1.04*sin(a),.03,2.08+1.04*cos(a),.33,.012,.33,"b97755",Vector3(0,a+PI/4,0))
   beam(Vector3(-2.61,.26,-.3),Vector3(2.61,.26,-.3),.084,BRASS,1)
  4:
   truss(0,3.41,3.36,.98)
   ring_floor(0,2.,1.96,.088,DARK)
   ring_floor(0,2.,1.81,.045,BRASS)
   for j in 8:
    var a=j*PI/4
    var r=.91 if j%2==0 else .6
    for side in [-1,1]:
     box(sin(a)*r+side*.121*cos(a),.022+j*.002,2.+r*cos(a)-side*.121*sin(a),.088,.004,1.78*r,PAPER if side>0 else INK,Vector3(0,a-side*.16/r,0))
   pot(0,.039,2.,.61,.012,BRASS,1)
  5:
   for side in [-1,1]:
    for j in 3:
     var z=.09+j*1.54
     box(side*2.29,.013,z,.51,.018,1.49,INK)
     for k in 8:box(side*2.29,.029,z-.63+k*.18,.49,.013,.087,IRON,Vector3.ZERO,1)
     for a in [-1,1]:box(side*2.29+a*.248,.031,z,.061,.02,1.51,"946046",Vector3.ZERO,1)
    beam(Vector3(-5.38+side*1.59,2.68,-3.34),Vector3(-5.38+side*.76,3.67,-3.86),.32,IRON,1)
   for i in 4:
    box(-5.38,2.76+i*.22,-3.56-i*.12,3.-i*.39,.24,.81,shade("524952"))
   for x in [-2.13,2.86,7.72]:
    box(x,1.79,-4.11,.28,3.57,.23,IRON)
    for j in 6:oval(x,.28+j*.56,-3.97,.13,.13,.09,STEEL,1)
   fx("spill",-5.38,.053,-1.59,3.49,"ff7735")
  6:
   truss(-5.54,5.32,3.49,.87)
   for j in 5:
    for k in 6:
     var x=(k-2.5)*.72
     var z=.42+j*.79
     box(x,.016,z,.712,.024,.782,shade([accent,"81754f","875449",accent][(k+j*3)%4],.045))
     for i in 4:box(x-.26+i*.17,.034,z+.34,.09,.007,.024,PAPER)
   for side in [-1,1]:box(side*2.2,.018,2.,.11,.03,4.03,"d1b582")
  7:
   for i in 4:ring_floor(0,2.,[.59,1.36,1.83,1.96][i],.047,[BRASS,"71a5a2",BRASS,accent][i],.013)
   for i in 6:
    var a=i*PI/3
    box(.68*sin(a),.02+i*.002,2.+.68*cos(a),2.36,.004,.046,"85b6aa",Vector3(0,a,0))
    box(1.6*sin(a),.029,2.+1.6*cos(a),.24,.006,.24,BRASS,Vector3(0,a+PI/4,0))
   for x in [-2.46,2.87]:
    pot(x,1.91,-4.,.44,3.82,timber)
    for y in [.34,3.69]:pot(x,y,-4.,.68,.22,BRASS,1)
    piece(3,Vector3(x,4.21,-4.),Vector3(.56,.93,.56),"72b5b6",2)
   fx("spill",5.43,.05,.27,3.71,"549bb5")
  8:
   for side in [-1,1]:
    for j in 7:
     box(side*2.04,.012,-.11+j*.76,.37,.017,.73,shade(INK))
     box(side*2.04,.026,-.11+j*.76,.17,.008,.17,BRASS,Vector3(0,PI/4,0))
    for j in 3:
     box(side*.76,.023,1.32+j*1.12,1.62,.01,.13,"a18b68",Vector3(0,-side*.45,0))
    var x=side*2.66
    box(x,4.19,-3.81,1.27,.38,1.15,rock)
    for k in [-1,1]:box(x+k*.42,4.58,-3.81,.41,.54,1.,rock)
    for y in [.69,3.25,3.83]:box(x,y,-3.68,.72,.19,.74,IRON,Vector3.ZERO,1)
    fx("spill",side*5.73,.052,.59,3.87,"fc983d")
