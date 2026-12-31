extends "res://hall_upgrades.gd"

# Accent, masonry or plaster, floor, structural timber.
const PALETTES=[
 ["944437","99816b","82776c","674937"],["38597e","b6ae9c","928d88","473336"],
 ["458493","ada69d","8b9099","635049"],["76343e","866656","715449","513531"],
 ["833848","796962","725143","483033"],["995337","4f4d54","585762","443334"],
 ["486050","ab8b6a","906747","614132"],["494178","514e6e","58536a","423043"],
 ["347889","515b71","606779","473946"]]
var moving=[]

func group(parent,kind,x,y,z):
 var node=Node3D.new()
 parent.add_child(node)
 node.position=Vector3(x,y,z)
 moving.append([kind,node,node.position])
 return node

func build(parent,n,ranks):
 rng.seed=417+n
 levels=ranks
 level=int(levels[n])
 accent=PALETTES[n][0]
 rock=PALETTES[n][1]
 floor_tint=PALETTES[n][2]
 timber=PALETTES[n][3]
 # Finishes approach their mature colours gradually, even after the last module.
 if level>0 and n in [TEMPLE,INN,SMITH,TAILOR]:
  var maturity=level/(level+7.)
  timber=Color(timber).lerp(Color("342428"),maturity)
  floor_tint=Color(floor_tint).lerp(Color({TEMPLE:"787e89",INN:"664038",SMITH:"383d4b",TAILOR:"664637"}[n]),maturity)
 venue=n
 deck(n)
 if n!=0:
  for side in [-1,1]:
   var length=[0,3,2,2,3,4,2,3,4][n]+(1 if side<0 and n!=2 else 0)
   for i in length:
    var h=3.12-i*.68
    box(side*8.33,h*.5,-4.+i,.39,h,.98,shade(rock))
    box(side*8.33,h,-4.+i,.54,.15,1.,timber)
   post(side*8.3,-4.4,3.54,n in [1,2,5,8])
 call(["market","council","temple","inn","guild","forge","tailor","laboratory","gates"][n],parent)
 finish_room(n)
 improvements(n)
 bake(parent)

func candles(x,y,z,count):
 # One pool per candlestick, regardless of the number of wicks.
 fx("votive",x+.09*(count-1),y+.32,z,1.12+.14*count,"ffba65")
 for j in count:
  var h=.23+.17*(j%3)
  var a=x+j*.18
  pot(a,y+.05,z,.19,.09,BRASS,1)
  pot(a,y+h*.5,z,.105,h,PAPER)
  fx("candle",a,y+h,z,.33)

func kiln(x,z,smith):
 var c="59525a" if smith else "86756a"
 box(x,2.13,z-.43,1.73,4.35,1.08,c)
 for j in 3:box(x,3.17+j*.57,z-.43,1.99,.16,1.24,IRON if smith else OAK)
 box(x,1.23,z,3.14,2.47,1.1,INK)
 for side in [-1,1]:
  for j in 5:box(x+side*1.29,.26+j*.51,z+.46,.59,.48,.98,shade(c))
 arch(x,z+.78,1.1,1.17,c)
 box(x,2.53,z+.37,3.53,.21,1.36,DARK if not smith else IRON)
 box(x,.24,z+.72,3.36,.48,1.43,c)
 for i in 16:
  oval(x+rng.randf_range(-.95,.95),.54,z+rng.randf_range(.67,1.21),.34,.19,.35,["b4422e","f87e35",IRON][i%3],2 if i%3!=2 else 0)
 fx("forge" if smith else "hearth",x,.56,z+1.01,2.18)

func inn(parent):
 wall(-2.2,12.4,3.35,false)
 wall(6.23,4.26,2.32,false)
 kiln(-5.28,-3.65,false)
 shelf(1.02,4.53)
 for x in [-3.34,3.55]:
  post(x,-4.,3.45)
  lamp(x,1.75,-3.69)
 for i in 7:box(6.8,(i+1)*.164,-1.23-i*.423,2.09,.32,.46,timber)
 beam(Vector3(5.83,1.,-1.),Vector3(5.83,2.19,-3.97),.13,PINE)
 for i in [0,3,6]:pot(5.83,.64+i*.18,-1.2-i*.43,.108,1.,OAK)
 barrel(4.6,-3.1,1.26)
 barrel(4.18,-1.96,.79)
 barrel(-7.48,-2.16)
 desk(0,-.96,5.75,.84)
 box(0,.47,-.74,5.42,.84,.24,timber)
 for x in [-2.4,-1.2,0,1.2,2.4]:box(x,.45,-.58,.11,.82,.1,PINE)
 for i in 5:bottle(-2.41+i*.38,1.,-1.,[HERB,RED][i%2],.91)
 candles(1.92,1.,-.92,1+mini(level,2))
 for side in [-1,1]:
  var x=side*5.35
  if side<0:
   pot(x,.46,.3,.44,.92,OAK)
   pot(x,.91,.3,2.38,.16,PINE)
  else:desk(x,.3,2.42,1.7,.99)
  for sign_x in [-1,1]:
   var seat=x+sign_x*1.55
   desk(seat,.3,.74,.83,.62)
   box(seat+sign_x*.37,.91,.3,.1,.78,.85,timber)
   pot(x+sign_x*.89,1.,.31,.48,.056,PAPER)
   hoop(x+sign_x*.89,1.038,.31,.47,PINE,false,0)
   if side==1 and sign_x==1:continue
   for k in 3:
    oval(x+sign_x*.78,1.072,.22+k*.095,.102,.079,.084,[RED,HERB,"d4a25a"][k])
  if side<0:
   pot(x,1.086,-.12,.51,.19,OAK)
   pot(x,1.188,-.12,.44,.02,"c97d44")
   fx("steam",x,1.19,-.12,.81)
  candles(x,1.,.46,1)
 # A curtained wing conceals the service passage beside the musicians.
 for x in [-8.35,-7.12]:post(x,2.38,3.18)
 beam(Vector3(-8.4,3.14,2.38),Vector3(-7.07,3.14,2.38),.14,PINE)
 for fold in 11:
  box(-8.31+.115*fold,1.56,2.38+.055*cos(fold*2.),.14,3.05,.1,shade(accent,.065))
 rug(-5.44,2.93,3.65,2.14,"633941")
 if level>0:
  banner(-2.27,3.28,-3.86,1.13,1.92,accent)
  barrel(7.89,1.21,.82)
  if level>=2:barrel(7.94,2.01,.62)
  if level>=4:barrel(7.89,1.21,.57,.94)
 if level>=3:
  hoop(0,3.94,-2.33,2.23,BRASS)
  for x in [-.94,.94]:candles(x,3.91,-2.33,2)

func rack(x,z,count):
 for side in [-1,1]:box(x+side*1.14,1.,z,.14,2.,.36,OAK)
 for y in [.24,1.39]:box(x,y,z,2.44,.19,.32,timber)
 for i in count:
  var a=x+(i-(count-1)*.5)*.51
  var h=1.28+i*.16
  pot(a,h*.5+.2,z+.19,.088,h,PINE)
  if i%2==0:
   box(a,h*.5+.28,z+.19,.14,h,.08,STEEL,Vector3.ZERO,1)
   box(a,h+.23,z+.19,.46,.075,.096,BRASS,Vector3.ZERO,1)
   pot(a,h+.45,z+.19,.11,.41,DARK)
  else:box(a+.09,h+.14,z+.19,.46,.28,.13,STEEL,Vector3(0,0,.17),1)

func dummy(x,z,heavy):
 var c=STEEL if heavy else "904e32"
 pot(x,.13,z,1.,.26,timber)
 pot(x,1.,z,.21,1.72,OAK)
 box(x,1.61,z,1.46,.17,.22,PINE)
 oval(x,1.31,z,.91,1.04,.57,c,int(heavy))
 pot(x,1.01,z,.75,.19,DARK)
 box(x,1.04,z+.38,.21,.17,.05,BRASS,Vector3.ZERO,1)
 for side in [-1,1]:
  oval(x+side*.49,1.62,z,.46,.32,.54,c,int(heavy))
  box(x+side*.24,1.43,z+.24,.071,.63,.084,DARK,Vector3(0,0,-side*.27))
 oval(x,2.,z,.53,.61,.53,IRON if heavy else PINE,int(heavy))
 if heavy:box(x,2.,z+.24,.47,.093,.09,INK)

func forge(parent):
 wall(-5.3,6.1,2.82)
 wall(3.,10.4,3.54)
 kiln(-5.38,-3.39,true)
 box(.45,2.45,-4.,3.84,.17,.22,OAK)
 for i in 5:
  var a=-.97+i*.68
  pot(a,1.97,-3.89,.082,.95,PINE)
  box(a,2.39,-3.79,.44,.28,.32,IRON if i%2 else STEEL,Vector3.ZERO,1)
  hoop(a,2.72,-3.89,.27,BRASS,true)
 for i in 8:
  oval(-5.53+rng.randf_range(-.81,.81),.027,-1.62+rng.randf_range(-.34,.34),.62,.035,.28,shade(IRON))
 for i in 6:
  for j in 5+i%3:hoop(-2.87+i*.41,3.21-j*.21,-3.89,.28,IRON,j%2==0)
 rack(5.85,-3.27,3+mini(level,1))
 dummy(3.43,-3.07,true)
 desk(5.97,-.99,3.49,1.16)
 lamp(7.43,1.,-1.29)
 for i in 6+mini(level,3):
  box(4.79+(i%3)*.51,1.09+int(i/3)*.18,-.9,.47,.16,.29,shade(STEEL),Vector3.ZERO,1)
 barrel(-3.67,.04,1.15)
 pot(-3.67,1.32,.04,.86,.04,"58848f",1)
 fx("steam",-3.67,1.32,.04,1.61)
 for i in 19:oval(-6.98+rng.randf_range(-.59,.62),.13,-1.+rng.randf_range(-.43,.46),.32,.32,.29,shade(INK))
 # Raised working floor gives the dwarf a level strike without scaling him.
 box(-.23,.085,-2.62,2.52,.17,1.97,rock)
 for k in 6:
  box(-1.28+.42*k,.245,-2.56,.401,.15,1.63,shade(timber))
 box(-.23,.21,-3.39,2.58,.22,.11,IRON,Vector3.ZERO,1)
 for side in [-1,1]:box(-.23+side*1.22,.21,-2.56,.12,.22,1.69,IRON,Vector3.ZERO,1)
 pot(0,.35,-1.13,1.34,.69,timber)
 for y in [.16,.58,.77,1.13]:box(0,y,-1.13,1.51,.13,.69,IRON,Vector3.ZERO,1)
 box(0,.91,-1.13,.77,.48,.61,IRON,Vector3.ZERO,1)
 box(0,1.21,-1.13,1.59,.07,.63,STEEL,Vector3.ZERO,1)
 box(-.71,1.26,-1.13,.87,.046,.16,OAK)
 fx("strike",STRIKE.x,STRIKE.y,STRIKE.z,1.83,"ffad4e")
 desk(-5.7,.14,2.13,.93,.64)
 for j in 2:box(6.7+j*.19,1.08,-.84,.073,.089,.83,IRON,Vector3(0,.24-j*.48,0),1)
 if level>=1:
  dummy(7.29,2.83,true)
  lamp(2.42,1.76,-3.72)
 if level>=2:rack(-6.55,2.63,mini(4,level))
 if level>=3:banner(1.95,3.52,-3.98,.91,1.32,accent)
 bake(parent)
 box(.14,0,0,1.29,.061,.16,"ff7236",Vector3.ZERO,2)
 bake(group(parent,"billet",0,1.29,-1.13))
 for i in 3:oval(0,.14+i*.16,0,1.75-i*.16,.23,.82,shade(OAK))
 bake(group(parent,"bellows",-5.73,.65,.14))
 for side in [-1,1]:box(7.+side*.27,.49,1.03,.12,.98,.44,timber)
 piece(1,Vector3(7.,.94,1.03),Vector3(1.,.35,1.),STEEL,0,Vector3(0,0,PI*.5))
 beam(Vector3(6.49,.94,1.03),Vector3(7.52,.94,1.03),.12,IRON,1)

func scales(x,y,z):
 pot(x,y+.05,z,.46,.1,BRASS,1)
 pot(x,y+.45,z,.064,.95,BRASS,1)
 box(x,y+.83,z,1.13,.064,.062,BRASS,Vector3(0,0,.08),1)
 for side in [-1,1]:
  var a=x+.49*side
  pot(a,y+.39+.04*side,z,.39,.069,BRASS,1)
  for b in [-1,1]:beam(Vector3(a,y+.82+.04*side,z),Vector3(a+.17*b,y+.39+.04*side,z),.02,PAPER)

func laboratory(parent):
 wall(-5.56,5.63,3.43,false)
 wall(5.95,4.91,3.19,false)
 wall(.43,6.22,2.23)
 arch(.2,-4.,1.47,2.66,rock,true)
 shelf(-5.56,4.48)
 shelf(5.99,3.66)
 for i in 4:bundle(-3.21+i*.44,3.03,-3.46)
 desk(0,-1.,4.79,.98)
 scales(-1.61,1.,-1.)
 page(1.71,1.,-1.,-.14)
 pot(MORTAR.x,1.16,MORTAR.z,.51,.32,rock)
 pot(MORTAR.x,1.32,MORTAR.z,.41,.018,HERB)
 hoop(MORTAR.x,1.329,MORTAR.z,.56,rock,false,0)
 for j in 6:
  oval(.84+.21*cos(j*2.1),1.032,-1.+.17*sin(j),.13,.052,.11,shade(HERB))
 desk(-5.79,-.67,4.1,1.63)
 for j in 7:bottle(-7.31+j*.45,1.,-.22,[HERB,RED,BRASS][j%3],.71)
 oval(-6.54,1.76,-.81,1.02,1.21,1.02,"84c8e3",3)
 oval(-6.54,1.54,-.81,.9,.72,.9,"398e91",2)
 pot(-6.54,2.42,-.81,.21,.61,BRASS,1)
 beam(Vector3(-6.54,2.72,-.81),Vector3(-5.54,2.33,-.81),.14,"aae8e8",3)
 for i in 6:hoop(-5.54,2.29-i*.12,-.81,.52,BRASS)
 bottle(-5.54,1.,-.81,"5fd1a8",1.56)
 fx("bubble",-6.54,1.31,-.81,1.11,"acfbed")
 fx("magic",-6.54,1.,-.81,.61)
 pot(5.43,.28,.27,2.45,.54,rock)
 fx("magic",5.43,.56,1.,1.37)
 oval(5.43,1.22,.27,1.98,1.46,1.98,IRON,1)
 hoop(5.43,1.65,.27,2.,BRASS)
 pot(5.43,1.68,.27,1.67,.061,"4ab4a1",2)
 fx("steam",5.43,1.69,.27,2.31)
 fx("bubble",5.43,1.71,.27,2.76,"99ffe6")
 for i in 3:bundle(7.32,2.91-i*.46,-3.32)
 bake(parent)
 oval(0,0,0,.13,.16,.13,"58ffd4",2)
 bake(group(parent,"drop",-6.54,2.72,-.81))
 for sign_y in [-1,1]:piece(3,Vector3(0,.26*sign_y,0),Vector3(.71,.55,.71),"8cdcdc",2,Vector3(0,0,PI if sign_y<0 else 0.))
 bake(group(parent,"crystal",5.43,2.94,.27))
 for i in 2:piece(4,Vector3.ZERO,Vector3.ONE*(1.46+i*.5),BRASS,1,Vector3(i*1.47,0,.34))
 bake(group(parent,"orbit",5.43,2.94,.27))

func produce(x,y,z,c):
 pot(x,y+.13,z,.85,.25,OAK)
 for j in 3:hoop(x,y+.1*j+.08,z,.91,PINE,false,0)
 for j in 14:
  var r=rng.randf_range(.04,.31)
  var a=2.4*j
  oval(x+r*cos(a),y+.49-r*.64,z+r*sin(a),.24,.24,.25,shade(c,.18))

func market(parent):
 desk(0,-1.,4.67,1.)
 scales(1.34,1.,-1.)
 lamp(2.03,1.,-1.16)
 produce(-1.48,1.,-1.,RED)
 for j in 3:oval(-.87+j*.31,1.14,-1.,.28,.27,.68,shade("bd8344"))
 for i in 3:
  var x=[-5.64,.12,5.63][i]
  var z=[-2.61,-4.04,-3.36][i]
  var w=[4.63,5.11,4.27][i]
  var h=[3.04,3.54,2.86][i]
  var c=[HERB,accent,"c08b4b"][i]
  for side in [-1,1]:
   post(x+side*(w*.5-.23),z,h)
   lamp(x+side*(w*.5-.23),1.71,z+.26)
  box(x,h,z,w+.32,.16,.17,timber)
  if i!=1:
   desk(x,z+1.28,w-.3,1.43)
   var panel=(w-.6)/3.
   for j in 3:
    var px=x+(j-1)*panel
    box(px,.44,z+1.94,panel-.035,.78,.08,timber)
    box(px,.44,z+2.,panel-.14,.09,.055,PINE,Vector3(0,0,.4 if j%2 else -.4))
   for j in 3:produce(x-1.42+j*1.14,1.,z+1.39,[RED,"dda453",HERB][(i+j)%3])
   for j in 3:bundle(x+.89+j*.43,h-.12,z+.17)
  bake(parent)
  for j in 12:
   var a=w*((j+.5)/12.-.5)
   var color=c if j%4<2 else PAPER
   box(a,-.06*cos(j*PI),.22,w/12.+.018,.16,2.37,color,Vector3(.32,0,0))
   oval(a,-.47,1.34,w/11.,.43,.17,color)
  # A painted hanging shop sign and a pennant at the windward corner.
  box(-w*.37,-.92,1.38,.74,.54,.11,timber)
  if i==0:oval(-w*.37,-.92,1.46,.39,.35,.08,RED)
  elif i==1:box(-w*.37,-.92,1.46,.31,.31,.08,BRASS,Vector3(0,0,.785))
  else:oval(-w*.37,-.92,1.46,.55,.24,.08,BRASS)
  for b in [-1,1]:box(-w*.37+b*.24,-.58,1.38,.038,.34,.045,IRON)
  pot(w*.41,.64,-.42,.051,1.12,OAK)
  for k in 6:box(w*.41+.064*k,1.05,-.42,.068,.37-.056*k,.05,c)
  bake(group(parent,"wind",x,h+.2,z))
  if i==2:
   box(0,0,0,w-.12,.13,1.57,"807268",Vector3(.12,0,0))
   bake(group(parent,"cover",x,1.56,z+1.24))
 for i in 3:crate(-7.52,.83*i,.29,.82)
 barrel(7.23,-.33,1.06)
 for j in 4:
  var x=3.49+(j%2)*.75
  var z=-.65+int(j/2)*.73
  oval(x,.46,z,.75,.97,.72,PAPER)
  pot(x,.92,z,.31,.16,OAK)
  oval(x,1.04,z,.38,.23,.33,PINE)
 for x in [-7.82,7.77]:
  for j in 13:
   oval(x+rng.randf_range(-.43,.41),rng.randf_range(.18,.63),-4.+rng.randf(),.72,.87,.79,shade(HERB,.28))
 desk(-5.84,2.13,2.52,1.41,.78)
 for z in [1.32,2.94]:
  hoop(-5.84,.61,z,1.26,OAK,true,0)
  for j in 5:box(-5.84,.61,z,1.14,.051,.064,PINE,Vector3(0,0,j*PI/5.))
 for i in 2:crate(-6.48+i*.91,.78,2.,.81)
 for i in 4:pot(6.+i*.39,.27,2.,.75,.51-i*.067,"daaa59")
 bottle(6.7,.53,2.,OAK,1.64)

func chart(x,z,y):
 box(x,y+.029,z,3.14,.048,1.89,PAPER)
 for side in [-1,1]:beam(Vector3(x+1.53*side,y+.1,z-.99),Vector3(x+1.53*side,y+.1,z+.99),.16,PINE)
 for j in 10:
  var a=x+(j-4)*.26
  var b=z+.52*sin(j*.64)
  box(a,y+.062,b,.29,.018,.05,RED,Vector3(0,-.8*cos(j*.64),0))
  if j%3==0:
   pot(a,y+.21,b,.035,.28,IRON)
   box(a+.11,y+.33,b,.22,.17,.04,accent)
 for j in 3:oval(x-.48+j*.51,y+.053,z-.43,.72,.03,.43,HERB)

func council(parent):
 wall(-5.93,5.,3.69)
 wall(5.89,5.,3.69)
 wall(0,6.73,3.97)
 arch(0,-3.95,1.63,2.14,rock,true)
 for side in [-1,1]:
  post(side*3.23,-3.91,4.,true)
  banner(side*2.39,3.98,-3.74,1.07,2.67,accent)
 shelf(-5.91,4.,true)
 desk(-5.63,-.61,4.12,1.64)
 chart(-5.63,-.61,1.)
 for i in 3:crate(-7.46,i*.73,1.21,.73)
 desk(0,-1.,4.64,1.06)
 for i in 3:page(-1.53+i*.63,1.,-1.,rng.randf_range(-.24,.24))
 page(INK_POINT.x,1.,-1.13)
 pot(.86,1.13,-1.,.23,.26,INK)
 hoop(.86,1.26,-1.,.24,BRASS)
 pot(1.13,1.028,-.81,.22,.056,RED)
 pot(1.13,1.134,-.81,.083,.167,BRASS,1)
 oval(1.13,1.23,-.81,.17,.13,.17,DARK)
 candles(1.69,1.,-1.,2)
 banner(5.83,3.72,-4.,2.34,2.51,accent)
 desk(5.76,-.44,4.,3.43,.83)
 box(5.76,.86,-.44,3.74,.092,3.15,"657763")
 for i in 9:
  var x=4.57+(i%3)*1.17
  var z=-1.52+int(i/3)*1.08
  var rank=int(levels[i])
  var h=.36+.98*rank/(rank+4.)
  if rank>0:
   box(x,.93,z,.94,.06,.94,BRASS,Vector3.ZERO,1)
  if rank>=3:
   var y=1.38+h
   pot(x,y,z,.041,.54,IRON,1)
   box(x+.124,y+.16,z,.25,.16,.04,PALETTES[i][0])
  if rank>=5:
   for side in [-1,1]:
    box(x+side*.21,1.08+h*.49,z+.35,.105,.17,.04,"ecc684",Vector3.ZERO,2)
  box(x,.89+h*.5,z,.68,h,.69,PAPER)
  piece(3,Vector3(x,1.1+h,z),Vector3(.99,.52,.99),PALETTES[i][0])
  box(x,1.06,z+.35,.19,.3,.04,OAK)
 for i in 4:
  beam(Vector3(-6.44+i*.22,1.12,-.04),Vector3(-6.44+i*.22,1.12,.34),.18,PAPER)
 lamp(3.21,1.87,-3.59)
 lamp(-3.21,1.87,-3.59)

func temple(parent):
 wall(0,4.87,3.54)
 arch(0,-4.,1.89,2.77,rock,true)
 for side in [-1,1]:
  wall(side*5.49,5.94,2.91)
  arch(side*5.44,-4.,1.41,2.32,rock,true)
  for x in [2.54,7.77]:
   post(side*x,-3.89,4.12,true)
   pot(side*x,2.04,-3.62,.48,3.98,rock)
   for y in [.31,3.79]:pot(side*x,y,-3.62,.73,.22,BRASS,1)
  box(side*5.43,.16,-2.61,4.2,.32,1.29,rock)
  box(side*5.43,.58,-2.89,3.18,.72,.69,rock)
  candles(side*5.43-.45,.96,-2.81,3+mini(level,3))
  pot(side*5.43,.97,-2.54,.41,.09,BRASS,1)
  pot(side*5.43,1.11,-2.54,.096,.23,BRASS,1)
  oval(side*5.43,1.24,-2.54,.54,.24,.54,IRON,1)
  hoop(side*5.43,1.31,-2.54,.54,BRASS)
  fx("steam",side*5.43,1.33,-2.54,1.92)
  lamp(side*2.52,1.46,-3.31)
  for j in 3:
   var z=-.87+j*1.78
   var x=side*5.63
   desk(x,z,3.96,.68,.59)
   box(x,.87,z+.31,3.98,.65,.14,timber,Vector3(.1,0,0))
   box(x,1.21,z+.35,4.12,.12,.17,PINE)
   for b in [-1,1]:
    box(x+1.94*b,.69,z,.17,1.32,.81,timber)
    oval(x+1.94*b,1.34,z+.23,.23,.33,.23,BRASS)
   if level>0:box(x,.62,z-.045,3.7,.095,.47,accent)
  if level>=2:banner(side*3.35,3.63,-3.66,1.12,2.36,accent)
 box(0,.15,-1.23,4.86,.31,1.23,rock)
 box(0,.6,-1.19,3.64,.77,.94,rock)
 box(0,1.04,-1.19,4.04,.18,1.09,PAPER)
 box(0,.65,-.64,1.28,.96,.08,accent)
 hoop(0,.68,-.567,.63,BRASS,true)
 for side in [-1,1]:
  page(side*.61,1.13,-1.23,-side*.12)
  candles(side*1.33-.14,1.13,-1.19,2)
  if level>=3:
   pot(side*2.33,.68,-1.14,.26,1.36,BRASS,1)
   fx("magic",side*2.33,1.38,-1.14,.93)
 hoop(0,1.142,-1.37,.59,BRASS)
 fx("ritual",0,1.43,-1.14,2.38,"8ffff1")

func board(x,z,w):
 box(x,2.,z,w,2.47,.26,timber)
 box(x,2.,z+.14,w-.34,2.12,.04,OAK)
 for i in 12:
  var a=x+(i%6-2.5)*(w-.68)/6.+rng.randf_range(-.11,.11)
  var y=1.57+int(i/6)*.91+rng.randf_range(-.14,.14)
  box(a,y,z+.2,.48,.69,.041,shade(PAPER),Vector3(0,0,rng.randf_range(-.23,.23)))
  oval(a,y+.23,z+.24,.09,.09,.08,RED)
  for j in 3:box(a,y-.075*j,z+.23,.28,.018,.02,DARK)

func guild(parent):
 wall(-4.89,6.99,3.49,false)
 wall(3.43,9.82,3.12,false)
 board(-5.4,-3.99,5.2)
 rack(5.35,-3.28,4)
 for side in [-1,1]:
  banner(2.43*side,3.42,-3.97,1.43,2.39,accent)
  lamp(3.12*side,1.49,-3.48)
 desk(0,-1.49,4.57,1.38)
 page(-1.,1.,-1.42,.34)
 page(-.58,1.05,-1.42,-.19)
 pot(.94,1.12,-1.53,.22,.24,INK)
 beam(Vector3(.94,1.16,-1.53),Vector3(1.13,1.63,-1.53),.046,PAPER)
 for i in 3:
  beam(Vector3(-1.91+i*.22,1.11,-1.95),Vector3(-1.91+i*.22,1.11,-1.18),.17,PAPER)
  beam(Vector3(-1.91+i*.22,1.11,-1.62),Vector3(-1.91+i*.22,1.11,-1.52),.19,RED)
 candles(1.42,1.,-1.46,2)
 for side in [-1,1]:
  for j in 3:beam(Vector3(side*.43,2.38,-3.78),Vector3(side*(1.12-j*.21),3.29,-3.83+j*.17),.095,PAPER)
 oval(0,2.51,-3.73,.91,1.12,.68,OAK)
 desk(-5.35,.49,3.72,2.03)
 chart(-5.35,.49,1.)
 candles(-6.97,1.,.04,2)
 training_mat(5.36,.5)
 dummy(7.84,.5,false)
 crate(-7.53,0.,2.77)
 barrel(-7.61,3.81,.69)

func tailor(parent):
 wall(-5.61,5.44,3.41,false)
 wall(2.82,11.31,3.09,false)
 arch(-.68,-3.93,1.46,1.89,timber,true)
 for j in 3:
  box(5.87,.42+j*.92,-3.72,4.12,.13,.86,timber)
  for k in 4:
   for layer in 3:
    box(4.44+k*.97,.57+j*.92+layer*.17,-3.72,.84,.16,.66,shade([HERB,RED,OAK,PAPER][(j+k)%4]))
 for x in [3.8,7.94]:box(x,1.45,-3.72,.15,2.91,.73,OAK)
 for j in 2:dummy(4.09+j*2.67,-1.58,false)
 desk(0,-1.,4.57,1.11)
 box(.55,1.03,-1.,1.67,.054,.94,accent,Vector3(0,.1,0))
 for i in 12:
  box(SEAM.x+(i-3)*.094,SEAM.y,SEAM.z,.061,.014,.019,PAPER)
 for i in 3:
  box(1.78,1.055+i*.11,-1.,.57,.108,.82,shade(OAK),Vector3(0,i*.16,0))
 for j in 4:
  var x=-1.87+j*.31
  pot(x,1.18,-.89,.23,.34,[RED,HERB,PAPER,OAK][j])
  for y in [1.046,1.36]:pot(x,y,-.89,.27,.046,PINE)
  beam(Vector3(x,1.34,-.9),Vector3(x-.17,1.68,-.9),.024,STEEL,1)
 for side in [-1,1]:
  hoop(.63+side*.12,1.12,-.67,.24,STEEL)
  box(.63-side*.058,1.12,-1.05,.049,.043,.68,STEEL,Vector3(0,side*.37,0),1)
 desk(-5.65,-.33,4.,1.56)
 lamp(-4.04,1.,-.66)
 for i in 6:
  var c=[HERB,PAPER,RED,OAK,accent,"c99a61"][i]
  var x=-7.19+i*.49
  beam(Vector3(x,1.25,-.97),Vector3(x,1.25,.31),.48,c)
  beam(Vector3(x,1.25,.29),Vector3(x,1.25,.38),.19,PINE)
 for x in [-7.64,-3.72]:post(x,-3.36,3.36)
 for y in [.41,3.18]:box(-5.69,y,-3.36,4.16,.11,.14,PINE)
 for i in 6:
  var a=-7.23+i*.59
  beam(Vector3(a,3.18,-3.36),Vector3(a,2.71,-3.38),.059,PAPER)
 barrel(6.01,1.13)
 pot(6.01,1.14,1.13,.77,.051,"584542")
 lamp(2.41,1.68,-3.53)
 if level>=1:dummy(7.63,1.36,false)
 if level>=2:
  desk(-6.43,2.41,2.6,.93)
  for j in 4:
   box(-6.43,1.06,2.1+j*.17,1.89,.08,.134,OAK)
   box(-5.59,1.11,2.1+j*.17,.23,.043,.15,BRASS,Vector3.ZERO,1)
 if level>=3:banner(2.54,3.11,-3.94,1.46,2.74,accent)
 bake(parent)
 for i in range(-7,8):
  var h=1.71+.34*cos(i*.83)
  box(i*.21,-h*.5,.054*cos(i),.22,h,.096,shade("a3603e",.048))
 bake(group(parent,"cloth",-5.68,2.83,-3.21))

func gates(parent):
 for side in [-1,1]:
  wall(side*5.48,5.84,3.22)
  for i in 6:box(side*(3.11+i*.94),3.54,-4.47,.62,.66,.68,shade(rock))
  post(side*2.66,-3.68,4.49,true)
  banner(side*3.72,3.44,-3.99,1.41,2.41,accent)
  lamp(side*2.66,2.32,-3.26)
  fx("torch",side*7.77,2.64,-3.98,.97)
  pot(side*7.77,2.17,-3.98,.15,1.,OAK)
  pot(side*5.73,.22,.59,1.51,.44,rock)
  pot(side*5.73,.81,.59,.65,.98,IRON,1)
  oval(side*5.73,1.37,.59,1.43,.67,1.43,IRON,1)
  hoop(side*5.73,1.53,.59,1.53,BRASS)
  fx("brazier",side*5.73,1.64,.59,1.67)
 for i in 3:box(0,.09+i*.18,-3.95,5.42-i*.34,.18,1.59-i*.25,rock)
 arch(0,-4.01,2.29,2.17,rock)
 hoop(0,2.39,-3.91,4.25,BRASS,true)
 fx("portal",0,2.39,-3.85,4.41,"5ad4d7")
 fx("bubble",0,1.02,-3.61,3.54,"68e3e1")
 desk(0,-1.06,4.21,.97)
 box(0,1.042,-1.13,1.46,.079,.81,DARK)
 for side in [-1,1]:
  page(.336*side,1.082,-1.13)
  box(.69*side,1.09,-1.13,.052,.04,.79,BRASS,Vector3.ZERO,1)
 box(0,1.116,-1.05,.05,.028,.94,RED)
 pot(-1.12,1.11,-1.16,.41,.21,IRON,1)
 pot(-1.12,1.22,-1.16,.36,.025,RED)
 for i in 3:pot(-1.67,1.03+i*.059,-1.16,.29,.056,BRASS,1)
 candles(1.39,1.,-1.,2)
 rack(6.13,-3.21,4)
 board(-5.98,-3.95,3.64)
 desk(-5.86,-2.03,3.95,2.)
 chart(-5.86,-2.03,1.)
 for i in 4:crate(6.92+(i%2)*.91,int(i/2)*.86,-1.26)
 bake(parent)
 for i in 15:
  var angle=i*TAU/15.
  var x=1.85*cos(angle)
  var y=1.85*sin(angle)
  for side in [-1,1]:box(x+.054*side,y,.01,.051,.23,.07,"94e9e9",Vector3(0,0,side*.43),2)
 bake(group(parent,"runes",0,2.39,-3.77))

# Tool coordinates are relative to the grip. The hammer strikes along +Z
# in its local frame, the writing and piercing tools work along -Y.
const STRIKE=Vector3(.22,1.321,-1.13)
const INK_POINT=Vector3(.19,1.045,-1.22)
const SEAM=Vector3(.22,1.064,-1.25)
const MORTAR=Vector3(.37,1.32,-1.22)
func hand_tool(n,parent):
 match n:
  5:
   pot(0,.17,0,.065,.75,OAK)
   pot(0,-.17,0,.088,.054,BRASS,1)
   box(0,.48,0,.21,.19,.38,IRON,Vector3.ZERO,1)
   box(0,.48,.166,.22,.21,.068,STEEL,Vector3.ZERO,1)
   box(0,.48,-.224,.17,.13,.099,STEEL,Vector3.ZERO,1)
   pot(0,.595,0,.092,.057,PINE)
  7:
   pot(0,-.11,0,.091,.55,PINE)
   oval(0,-.36,0,.146,.14,.146,rock)
   pot(0,.14,0,.123,.068,BRASS,1)
  6:
   pot(0,0,0,.092,.24,OAK)
   pot(0,-.116,0,.105,.05,BRASS,1)
   beam(Vector3(0,-.14,0),Vector3(0,-.36,0),.033,STEEL,1)
  1:
   pot(0,.05,0,.032,.79,OAK)
   pot(0,-.365,0,.032,.05,INK)
   for i in 7:
    var w=.093*sin((i+.6)*PI/7.6)
    for side in [-1,1]:
     var base=Vector3(0,.1+i*.054,0)
     beam(base,base+Vector3(w*side,.074,0),.053,accent if i<5 else BRASS)
 bake(parent)

func ceremony_prop(n,j):
 match n:
  2: # Stemmed cup and two ring handles.
   pot(0,-.17,0,.32,.052,BRASS,1)
   pot(0,-.065,0,.079,.19,BRASS,1)
   oval(0,.068,0,.44,.234,.44,BRASS,1)
   hoop(0,.15,0,.45,PAPER)
   pot(0,.153,0,.38,.012,"70c2cb",2)
   for side in [-1,1]:hoop(side*.218,.044,0,.17,BRASS,true)
  4:
   if j==-1:
    box(0,0,0,.69,.031,.45,PAPER)
    for x in [-.334,.334]:
     beam(Vector3(x,0,-.25),Vector3(x,0,.25),.095,PINE)
    for k in 4:box(-.058,.02,-.132+k*.074,.341,.012,.02,OAK)
    pot(.19,.035,.109,.123,.039,RED)
   else:
    pot(0,-.28,0,.044,.78,OAK)
    pot(0,-.644,0,.052,.064,BRASS,1)
    oval(0,.114,0,.079,.079,.079,BRASS,1)
  8:
   if j==-1:
    pot(0,-.061,0,.083,.23,OAK)
    pot(0,-.184,0,.166,.064,BRASS,1)
    oval(0,.074,0,.145,.12,.145,RED)
   else:
    pot(0,1.09,0,.071,2.18,OAK)
    for y in [.08,1.93,2.11]:pot(0,y,0,.107,.099,BRASS,1)
    piece(3,Vector3(0,2.42,0),Vector3(.229,.51,.229),STEEL,1)
    box(0,2.15,0,.33,.06,.076,IRON,Vector3.ZERO,1)
    for k in 5:box(.084+k*.053,1.93,0,.059,.325-k*.058,.033,accent)
