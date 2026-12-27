extends RefCounted

# Every shift follows a front street, a side lane and a residential street.
# Offsets are measured in world units. One game hour lasts 30 seconds.
const LANES=[[9.,23.],[38.,52.],[67.,81.]]
const JOBS=["торговец","писарь","лекарь","трактирщик","оруженосец","кузнец","кожевник","травник","страж"]
const LINES=["Утром выкладываем свежие припасы. Остальное ищите у Лейлы.","На новых знамёнах вышиты цвета городских кварталов.","Раненых принимаем и после заката.","После шести в зале собираются музыканты.","С утра тренируем выпады, вечером разбираем походы.","Проверяю закалку. За заказом загляните к Бранну.","Эта кожа пойдёт на ремни для ножен.","У фонтана растёт серебряная мята.","За стенами темнеет. Проверьте запас еды."]
const NAMES=["Мира","Торн","Ива","Норд","Ян","Эйра","Вель","Руна","Оскар","Лия","Дан","Финн","Лора","Гарт","Фая","Тиль","Орин","Рая","Лис","Дара","Род","Лана","Кай","Энни","Леон","Ника","Глен","Лета","Вик","Рина","Ким","Алла","Ральф","Ася","Грей","Эмма"]
func route(i,doors):
 var path=Curve3D.new()
 var job=(i-5)%9
 var shift=(i-5)/9
 var side=-1 if shift%2==0 else 1
 var door=doors[job]
 var lane=LANES[roundi((door.x-16)/29.)][shift%2]+.35+.32*(shift/2)
 var y=door.y+2.12
 var home=Vector2(door.x+side*3.29,y-10.06)
 var station=Vector2(door.x+side*(1.44 if shift<2 else 3.24),y)
 var points=[home,Vector2(lane,home.y),Vector2(lane,y),station]
 if i>=41:
  var west=[4.5,23.5,52.5,67.5,4.5,16.5,30.5,45.5,59.5,74.5,16.5,59.5][i-41]
  var east=[23.5,38.5,67.5,84.5,16.5,30.5,45.5,59.5,74.5,84.5,45.5,84.5][i-41]
  var north=3. if i<45 else (40.9 if i<51 else 46.5)
  var south=40.9 if i<45 else (54.65 if i<51 else 58.55)
  points=[Vector2(west,north),Vector2(east,north),Vector2(east,south),Vector2(west,south),Vector2(west,north)]
 for point in points:path.add_point(Vector3(point.x,.035,point.y))
 return path

func sample(a,i,hour):
 var path=a.path
 var length=path.get_baked_length()
 var elapsed=hour*30.
 if i>=41:
  var laps=roundi(720.*(1.14+.09*(i%4))/length)
  a.activity="Дозор" if i<45 or hour<6 or hour>=20 else "Прогулка"
  return path.sample_baked(fposmod(i*13.47+elapsed*laps*length/720.,length))
 var shift=(i-5)/9
 var job=(i-5)%9
 var start=[6.,7.,8.,9.][shift]+job*.064
 var finish=[16.,17.,18.,19.][shift]+job*.057
 if job==3:
  start+=2.
  finish+=3.
 var speed=1.27+.11*(i%4)
 var distance=minf((hour-start)*30.,(finish-hour)*30.)*speed
 a.activity="Дома"
 if distance<0:return path.get_point_position(0)
 if distance<length:
  a.activity="На смену" if hour<(start+finish)*.5 else "Домой"
  return path.sample_baked(distance)
 # Short trips along the counter, with both ends stationary during the work gestures.
 var u=fposmod((distance-length)/speed,17.)
 var trip=smoothstep(7.,8.4,u)-smoothstep(12.,13.4,u)
 a.activity="Работа"
 return path.sample_baked(length-trip*(.64 if shift<2 else 1.15))

func citizen(world,a,i,dt):
 if world.game.greeter==i and world.game.t<world.game.street_until and a.placed:
  a.delay+=dt/30.
  world.pose(a,a.root.position,dt)
  a.root.rotation.y=lerp_angle(a.root.rotation.y,.27,minf(1,dt*9))
  a.SleeveL.rotation.x=-1.98+.29*sin(world.game.t*8)
  return
 var p=sample(a,i,fposmod(world.hour-a.delay,24.))
 a.root.visible=a.activity!="Дома"
 if not a.root.visible:
  a.placed=false
  return
 # Workers step back towards the shop while the party passes the counter.
 if a.activity=="Работа":
  var room=0.
  for slot in world.march:
   var delta=world.actors[slot].root.position-p
   room=maxf(room,1.-smoothstep(.85,2.,Vector2(delta.x,delta.z).length()))
  p.z-=1.36*room
 if p.distance_to(a.root.position)>2:a.placed=false
 world.pose(a,p,dt)
 if a.activity!="Работа" or a.amount>.08:return
 var job=(i-5)%9
 var t=world.game.t+i
 var beat=.5+.5*sin(t*(4.6 if job==5 else 1.94))
 var facing=.3*sin(t*.71) if job in [0,3,8] else PI+.25*sin(t*.63)
 a.root.rotation.y=lerp_angle(a.root.rotation.y,facing,minf(1.,dt*6.))
 a.Spine.rotation.x=[.12,.28,.09,.16,.15,.41,.32,.24,.0][job]*beat
 a.SleeveL.rotation.x=-.24-[.83,.56,.68,.94,1.26,1.77,.62,.75,.19][job]*beat
 a.ElbowL.rotation.x=-.48-.67*beat
 a.SleeveR.rotation.x=-.56 if job!=8 else -.18
 a.ElbowR.rotation.x=-.78-.41*cos(t*2.)
 a.Head.rotation.x=.18*beat
 a.Head.rotation.y=.35*cos(t*.85)

func line(i,activity):
 if i>=41:return "Дозорный   ·   Все семь мостов открыты." if activity=="Дозор" else "Горожанин   ·   Здесь у реки хорошо встречать закат."
 var job=(i-5)%9
 var msg=LINES[job]
 if activity=="На смену":msg="Спешу на работу. Загляните попозже!"
 if activity=="Домой":msg="Смена окончена. Пожалуй, загляну к Марте."
 return NAMES[i-5]+"  ·  "+JOBS[job]+"   /   "+msg

func guests(n,hour):
 if n==3:
  if hour>=18. or hour<1.:return 8
  if hour>=11.:return 4
  return 2
 if n==4:return 10 if hour>=6. and hour<21. else 4
 return 2

func guild(a,j,side,t,training):
 # The centre aisle is always clear. Sparring partners face along each side ring.
 var x=side*5.36
 if j<4:
  var attacker=j<2
  var turn=fposmod(t+(.71 if side<0 else 0.)+(0. if attacker else 2.),4.)
  var lunge=smoothstep(.35,.68,turn)-smoothstep(.76,1.22,turn) if training else 0.
  var parry=smoothstep(2.16,2.52,turn)-smoothstep(2.87,3.22,turn) if training else 0.
  var sign_z=1. if attacker else -1.
  a.root.position=Vector3(x,.06,.5-sign_z*(1.46-.61*lunge+.16*parry))
  a.root.rotation.y=0. if attacker else PI
  a.Spine.rotation=Vector3(.32*lunge-.14*parry,.31*parry-.36*lunge,0)
  a.SleeveL.rotation.x=-.48-1.09*lunge-.68*parry
  a.ElbowL.rotation.x=-.78+.61*lunge-.47*parry
  a.SleeveR.rotation.x=-.36-.93*parry
  a.ThighL.rotation.x=-.12-.63*lunge
  a.KneeL.rotation.x=.24+.39*lunge
  a.ThighR.rotation.x=.38*lunge
  a.KneeR.rotation.x=.18
 else:
  var rank=(j-4)/2
  a.root.position=Vector3(side*[3.68,6.99,5.35][rank],.06,[-1.85,-1.81,3.61][rank])
  a.root.rotation.y=[side*.57,-side*.64,PI][rank]
  a.Head.rotation.y=.35*sin(t*1.57+j)
  a.SleeveR.rotation.x=-.3-.72*maxf(0,sin(t*3.+j))
  a.ElbowR.rotation.x=-.88

func tavern(a,j,t):
 if j<4:
  var sip=smoothstep(.1,.23,fposmod(t*.14+j*.32,1.))-smoothstep(.36,.52,fposmod(t*.14+j*.32,1.))
  a.Spine.rotation.x=.18-.28*sip
  a.Head.rotation.x=-.23*sip
  a.SleeveL.rotation.x=-.61-.43*sip
  a.ElbowL.rotation.x=-.82-1.05*sip
  a.wristL.rotation.x=-a.SleeveL.rotation.x-a.ElbowL.rotation.x-.53*sip
  a.SleeveR.rotation.x=-.41-.56*maxf(0,sin(t*1.88+j))*(1.-sip)
 elif j==5:
  a.root.position=Vector3(-5.41,.07,2.64)
  a.root.rotation.y=PI+.18
  a.Spine.rotation.z=.12*sin(t*TAU*112./120.)
  a.SleeveL.rotation.x=-.83
  a.ElbowL.rotation.x=-.85
  a.SleeveR.rotation.x=-.49-.36*sin(t*TAU*112./60.)
  a.ElbowR.rotation.x=-.88
 else:
  a.root.position=Vector3(-4.37 if j==6 else -6.6,.06,3.5)
  a.root.rotation.y=-2.21 if j==6 else 2.21
  var clap=.5+.5*cos(t*TAU*112./60.)
  a.Spine.rotation.z=.12*sin(t*TAU*112./120.+j)
  for hand in ["L","R"]:
   a["Sleeve"+hand].rotation.x=-1.05
   a["Sleeve"+hand].rotation.z=(1 if hand=="L" else -1)*(.46*clap-.23)
   a["Elbow"+hand].rotation.x=-.84

func companion(a,n,i,t):
 var u=.5+.5*sin(t*(1.32+i*.17)+i*2.7)
 var side=-1 if i%2 else 1
 a.root.rotation.y=PI+.36*side
 a.Head.rotation.y=.25*sin(t*.92+i)
 a.Spine.rotation.x=.06
 match n:
  0,1: # Bargain or consult a clerk.
   a.root.rotation.y=-side*1.42 if i<=2 else PI+.66*side
   a.SleeveR.rotation.x=-.39-.79*u
   a.ElbowR.rotation.x=-.82
   a.Head.rotation.x=.24*u
  2: # Bow in front of the altar.
   a.Head.rotation.x=.22+.24*u
   a.Spine.rotation.x=.16+.31*u
   a.SleeveR.rotation.x=-.67
   a.ElbowR.rotation.x=-1.34
  3: # Follow the music or talk in pairs.
   a.root.rotation.y=-1.37 if i%2 else 1.37
   a.Spine.rotation.z=.09*sin(t*TAU*112./120.+i)
   a.SleeveR.rotation.x=-.42-.63*u
   a.Head.rotation.x=.13*sin(t*TAU*112./120.)
  4:
   a.root.rotation.y=side*1.99
   a.Head.rotation.y=.33*sin(t*1.57)
   a.SleeveR.rotation.x=-.31-.7*u
  5,6: # Inspect the edge or check a vambrace.
   a.Head.rotation.x=.2+.23*u
   a.SleeveL.rotation.x=-.68-.24*u
   a.ElbowL.rotation.x=-.77
   a.wristL.rotation.x=.51+.49*u
   a.SleeveR.rotation.x=-.46-.18*u
  7:
   a.Head.rotation.x=-.12+.36*u
   a.Spine.rotation.x=.27*u
   a.ElbowR.rotation.x=-1.09
  8:
   a.root.rotation.y=PI+side*(.44+.4*u)
   a.SleeveL.rotation.x=-.62-.25*u
   a.ElbowL.rotation.x=-.79
