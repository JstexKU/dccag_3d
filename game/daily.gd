extends RefCounted

# Every shift follows a front street, a side lane and a residential street.
# Offsets are measured in world units. One game hour lasts 30 seconds.
const WATCH=53
const TRAVELLER=WATCH+2
const ACTOR_COUNT=TRAVELLER+1
const NORTH_X=45
const LANES=[[9.,23.],[38.,52.],[67.,81.]]
const JOBS=["торговец","писарь","лекарь","трактирщик","оруженосец","кузнец","кожевник","травник","страж"]
const LINES=["Утром выкладываем свежие припасы. Остальное ищите у Лейлы.","На новых знамёнах вышиты цвета городских кварталов.","Раненых принимаем и после заката.","После шести в зале собираются музыканты.","С утра тренируем выпады, вечером разбираем походы.","Проверяю закалку. За заказом загляните к Бранну.","Эта кожа пойдёт на ремни для ножен.","У фонтана растёт серебряная мята.","За стенами темнеет. Проверьте запас еды."]
const NAMES=["Мира","Торн","Ива","Норд","Ян","Эйра","Вель","Руна","Оскар","Лия","Дан","Финн","Лора","Гарт","Фая","Тиль","Орин","Рая","Лис","Дара","Род","Лана","Кай","Энни","Леон","Ника","Глен","Лета","Вик","Рина","Ким","Алла","Ральф","Ася","Грей","Эмма"]
func route(i,doors):
 var path=Curve3D.new()
 if i==TRAVELLER:
  # Enter from the country road and turn down the western archive wing.
  for p in [Vector2(45,-25),Vector2(45,2.52),Vector2(38.5,2.52),Vector2(38.5,12.6),Vector2(38.5,2.52),Vector2(45,2.52),Vector2(45,-25)]:
   path.add_point(Vector3(p.x,.035,p.y))
  return path
 if i>=WATCH:
  path.add_point(Vector3(NORTH_X+(-1.48 if i==WATCH else 1.48),.035,-1.03))
  return path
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
  if i>=45:
   # Start each closed circuit at a real bench or at the end of a jetty.
   # The two short spurs use the centre of the landing between the crates.
   if i<51:
    var seat=(west+east)*.5+(1.62 if (i-45)%2 else 0.)
    var q=Vector2(seat,south)
    points=[q,points[3],points[0],points[1],points[2],q]
   else:
    var dock=23.5 if i==51 else 67.
    var tip=Vector2(dock,49.34)
    var mouth=Vector2(dock,north)
    points=[tip,mouth,points[1],points[2],points[3],points[0],mouth,tip]
 for point in points:path.add_point(Vector3(point.x,.035,point.y))
 return path

func sample(a,i,hour):
 var path=a.path
 if i==TRAVELLER:
  var leg=fposmod(hour*30.+23.,90.)
  a.activity="Дома" if hour<5. or hour>=20. else "В пути"
  return path.sample_baked(path.get_baked_length()*leg/90.)
 if i>=WATCH:
  a.activity="Караул"
  return path.get_point_position(0)
 var length=path.get_baked_length()
 var elapsed=hour*30.
 if i>=45:
  var laps=maxi(1,roundi(720.*1.04/length))
  var period=720./laps
  var t=fposmod(elapsed+(i-51)*13.47,period)
  var stop=period*(.23 if i>=51 else .16)
  a.activity="Прогулка" if hour>=6 and hour<20 else "Дозор"
  a.rest=0.
  a.unload=0.
  if t<stop:
   a.rest=smoothstep(0.,.85,t)*(1.-smoothstep(stop-.85,stop,t))
   if i<51:
    a.activity="Отдых"
   else:
    a.activity="Рыбалка" if i==51 else "Разгрузка"
    if i==52:a.unload=t/stop
   return path.get_point_position(0)
  return path.sample_baked(length*(t-stop)/(period-stop))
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
 if job==0 and shift>=2:
  # The visitors move along the stalls, stopping to examine two displays.
  trip=(smoothstep(1.,3.,u)-smoothstep(6.,8.,u))*.68+1.57*(smoothstep(9.,11.,u)-smoothstep(14.,16.,u))
 a.activity="Работа"
 return path.sample_baked(length-trip*(.64 if shift<2 else 1.15))

func seat_legs(a,hand,weight):
 var thigh=a["Thigh"+hand]
 var knee=a["Knee"+hand]
 thigh.rotation.x=lerpf(thigh.rotation.x,-1.52,weight)
 knee.rotation.x=lerpf(knee.rotation.x,1.58,weight)

func waterfront_pose(a,i,t):
 if i>=51:
  var dock=23.5 if i==51 else 67.
  if absf(a.bank_point.x-dock)<.4 and a.bank_point.z<49.88:
   a.root.position.y+=.36*smoothstep(47.65,48.32,a.bank_point.z)
 if a.rest<=0.:return
 var look=0. if i<51 else (-.85 if i==51 else .69)
 a.root.rotation.y=lerp_angle(a.root.rotation.y,look,a.rest)
 if i<51:
  a.root.position.y=lerpf(a.root.position.y,.62-a.Spine.position.y*a.size,a.rest)
  for hand in ["L","R"]:seat_legs(a,hand,a.rest)
 elif i==52:exchange(a,t,false,a.rest)

func citizen(world,a,i,dt):
 if world.game.greeter==i and world.game.t<world.game.street_until and a.placed:
  a.delay+=dt/30.
  world.pose(a,a.root.position,dt)
  if i>=45 and a.has("bank_point"):waterfront_pose(a,i,world.game.t)
  a.root.rotation.y=lerp_angle(a.root.rotation.y,.27,minf(1,dt*9))
  a.SleeveL.rotation.x=-1.98+.29*sin(world.game.t*8)
  return
 var point=sample(a,i,fposmod(world.hour-a.delay,24.))
 if i>=45 and i<51:point.z=lerpf(point.z,53.42,a.rest)
 var p=world.Layout.place(point)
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
 if i>=WATCH:
  world.pose(a,p,dt)
  if i!=TRAVELLER:
   a.root.rotation.y=.27 if i==WATCH else -.27
   a.Head.rotation.y=.29*sin(world.game.t*.72+i)
  return
 if i>=45:
  p.y=a.root.position.y
  a.bank_point=point
 world.pose(a,p,dt)
 if i>=45:
  waterfront_pose(a,i,world.game.t)
  return
 if a.activity!="Работа" or a.amount>.08:return
 var job=(i-5)%9
 var t=world.game.t+i
 var beat=.5+.5*sin(t*(4.6 if job==5 else 1.94))
 var facing=.3*sin(t*.71) if job in [0,3,8] else PI+.25*sin(t*.63)
 if job==0 and i>=23:facing=PI+.26*sin(t*.68)
 a.root.rotation.y=lerp_angle(a.root.rotation.y,facing,minf(1.,dt*6.))
 a.Spine.rotation.x=[.12,.28,.09,.16,.15,.41,.32,.24,.0][job]*beat
 a.SleeveL.rotation.x=-.24-[.83,.56,.68,.94,1.26,1.77,.62,.75,.19][job]*beat
 a.ElbowL.rotation.x=-.48-.67*beat
 a.SleeveR.rotation.x=-.56 if job!=8 else -.18
 a.ElbowR.rotation.x=-.78-.41*cos(t*2.)
 a.Head.rotation.x=.18*beat
 a.Head.rotation.y=.35*cos(t*.85)

func line(i,activity):
 if i==TRAVELLER:return "Путник   ·   С северного тракта прямо к магистрату. А где тут таверна?"
 if i>=WATCH:return "Стражник   ·   За город собрались? У вас ещё незаконченные дела в подземелье!"
 if activity=="Рыбалка":return "Рыбак   ·   Тише, у сваи клюёт."
 if activity=="Разгрузка":return "Грузчик   ·   Осторожнее на сходнях. Доски ещё мокрые."
 if activity=="Отдых":return "Горожанин   ·   Отсюда хорошо видно лодки."
 if i in [23,32] and activity=="Работа":return "Покупатель   ·   К вечеру у Лейлы разбирают весь хлеб."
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
 if n==0:return 3 if hour>=8. and hour<18. else (1 if hour<6. or hour>=21. else 2)
 if n in [1,5,6]:return 1 if hour<7. or hour>=20. else 2
 if n==7:return 1 if hour>=6. and hour<11. else 2
 return 2

func guild(a,j,side,t,training):
 # Map readers pass the plan across the table. Only the east pair spars.
 if side<0 and j<4:
  a.root.position=Vector3(-5.36,.06,-1.13 if j==0 else 2.12)
  a.root.rotation.y=0. if j==0 else PI
  a.Spine.rotation.x=.24+.11*sin(t*1.63+j)
  a.Head.rotation.x=.26
  a.SleeveR.rotation.x=-1.05-.38*cos(t*2.7+j)
  a.ElbowR.rotation.x=-.19
  return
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
  if j==4:a.root.rotation.y=PI+.34
  a.Head.rotation.y=.35*sin(t*1.57+j)
  a.SleeveR.rotation.x=-.3-.72*maxf(0,sin(t*3.+j))
  a.ElbowR.rotation.x=-.88
  if j in [5,7]:
   var chat=smoothstep(.1,.9,fposmod(t,14.))*(1.-smoothstep(6.,7.,fposmod(t,14.)))
   a.root.rotation.y=lerp_angle(a.root.rotation.y,PI*.5 if j==5 else -PI*.5,chat)
   exchange(a,t,j==7,chat)

# Distances along the same passage in both directions. The nearest listener
# leaves first, so even a clock reversal mid-walk keeps the aisle clear.
var trio=preload("res://inn_trio.gd").new()
const STAGE=[Vector2(-5.38,3.49),Vector2(-4.23,2.26),Vector2(-6.55,2.93)]
const FACING=[1.04,1.72,1.52]
const WING=Vector2(-7.87,1.57)
const DELAY=[0.,1.24,2.58]
const PACE=1.65
var procession=0.
var performing=false

func show_time(world,count,dt):
 procession=move_toward(procession,5.65 if count==8 else 0.,dt*PACE)
 var ready=procession>=STAGE[0].x-WING.x+STAGE[0].y-WING.y
 if ready!=performing:
  performing=ready
  if ready:world.game.next_song()
  world.game.change_score()
 return 8 if procession>0. else count

func to_stage(world,a,j,dt):
 var index=j-5
 var goal=STAGE[index]
 var travel=procession-DELAY[index]
 var along=goal.x-WING.x
 if travel>=along+goal.y-WING.y:
  a.amount=0.
  return false
 if travel<=0.:
  a.root.visible=false
  a.placed=false
  return true
 var point=Vector3(WING.x+minf(along,travel),.065,WING.y+maxf(0.,travel-along))
 if not a.placed:a.root.rotation.y=PI*.5
 var previous=a.phase
 world.pose(a,point,dt)
 world.rooms.sound.footfall(world,a,previous)
 var settle=1.-smoothstep(0.,.56,along+goal.y-WING.y-travel)
 a.root.rotation.y=lerp_angle(a.root.rotation.y,FACING[index],settle)
 trio.play(a,index,world.game.song_beat(),settle)
 return true

func tavern(a,j,t,beat):
 if j<4:
  a.SleeveL.rotation.x=-.56-.41*maxf(0,sin(t*1.88+j))
  a.ElbowL.rotation.x=-.91
 else:
  var index=j-5
  var goal=STAGE[index]
  a.root.position=Vector3(goal.x,.065,goal.y)
  a.root.rotation.y=FACING[index]
  a.Spine.rotation=Vector3(.028,0.,.042*sin(beat*.5+j))
  a.Head.rotation=Vector3(.06,.09*sin(t*.71+j),0.)
  trio.play(a,index,beat,1.)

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


func workshop(world,a,n,j,phase):
 var rooms=world.rooms
 var t=world.game.t
 var effort=.5+.5*sin(phase)
 if j<0:
  var near=1.-smoothstep(.36,2.1,world.walk.length())
  a.Head.rotation.y=lerp_angle(a.Head.rotation.y,atan2(world.walk.x,2.23+world.walk.y),near)
  a.SleeveR.rotation.x-=.94*rooms.pulse
  a.Spine.rotation.x+=.23*rooms.pulse
  match n:
   0,3,6:
    a.SleeveL.rotation.x=-.93-.29*effort
    a.SleeveL.rotation.z=-.13+.28*cos(phase*1.39)
    a.Spine.rotation.y=.28*cos(phase*.89)
   5:
    a.SleeveL.rotation.x=-.83
    a.ElbowL.rotation.x=-.66
   7:
    a.SleeveL.rotation.x=-.63
    a.ElbowL.rotation.x=-.92
  if rooms.tool:rooms.work_pose(world,a,n)
  if n==2:rooms.service.offering(a,t,t-rooms.rite_at)
  if n==4:rooms.service.contract(a,t,.31*rooms.pulse)
  if n==8:rooms.service.register(a,t,rooms.gate_ready(world.game))
  return
 match n:
  2:
   a.root.rotation.y=PI
   var ritual=1.-smoothstep(.42,1.32,t-rooms.rite_at)
   effort=lerpf(.5+.5*cos(t*.81+j*2.8),1.,ritual)
   a.Spine.rotation.x=.1+.34*effort
   a.Head.rotation.x=.13+.33*effort
   rooms.service.pray(a,effort)
  8:
   var alert=.58 if rooms.gate_ready(world.game) else 0.
   rooms.service.guard(a,j,t,alert)
   var check=fposmod(t,16.)
   var salute=smoothstep(1.,2.,check)*(1.-smoothstep(7.,8.,check))*(1.-alert)
   a.Head.rotation.y=lerp_angle(a.Head.rotation.y,.71 if j==0 else -.71,salute)
   exchange(a,t-2.,j==1,salute,j==1)

# Each stop is outside the party lane. The two sides have independent shifts.
# Origin, destination, facing at destination, activity.
const STOPS={
 0:[[Vector2(3.96,3.54),Vector2(7.43,3.54),PI,"Доставка припасов"]],
 1:[[Vector2(-3.59,1.76),Vector2(-5.65,.91),PI,"Изучает карту"],
    [Vector2(3.65,2.38),Vector2(5.86,1.98),PI,"Осматривает макет"]],
 3:[[Vector2(3.94,2.74),Vector2(6.96,2.54),PI,"Обслуживает стол"]],
 5:[[Vector2(-3.7,2.39),Vector2(-4.91,1.24),PI,"Проверяет меха"],
    [Vector2(3.71,1.83),Vector2(5.76,.39),PI,"Осматривает заготовки"]],
 6:[[Vector2(-3.69,2.23),Vector2(-4.97,1.17),PI,"Выбирает ткань"],
    [Vector2(3.76,2.08),Vector2(4.21,-.54),PI,"Осматривает доспех"]],
 7:[[Vector2(-3.76,2.14),Vector2(-5.68,.92),PI,"Сверяет реактивы"],
    [Vector2(3.73,2.71),Vector2(5.38,1.99),PI,"Наблюдает за опытом"]]
}

func visit(world,a,n,j,dt):
 var carrier=n==0 or n==3
 var stop=STOPS[n][0 if carrier else j]
 var start=stop[0]
 var end=stop[1]
 var direction=end-start
 var t=world.game.t
 var travel=direction.length()/(1.32 if carrier else 1.53)
 var wait=3. if carrier else 5.3+.41*n
 var period=2.*(travel+wait)
 var u=fposmod(t+j*4.73+n*.81,period)
 var back=u>=travel+wait
 var leg=u-(travel+wait if back else 0.)
 var distance=smoothstep(0.,travel,leg)
 var point=start.lerp(end,1.-distance if back else distance)
 var yaw=atan2(direction.x,direction.y)+(PI if back else 0.)
 var face=stop[2] if not back or carrier else atan2(-start.x,-2.-start.y)
 var rest=smoothstep(travel-.16,travel+.44,leg)*(1.-smoothstep(travel+wait-.52,travel+wait,leg))
 var active=smoothstep(travel+.17,travel+.79,leg)*(1.-smoothstep(travel+wait-.86,travel+wait-.32,leg))
 # Turn towards the next leg before the first step, without sliding on the spot.
 yaw=lerp_angle(yaw,face,smoothstep(travel-.16,travel+.44,leg))
 yaw=lerp_angle(yaw,atan2(direction.x,direction.y)+(0. if back else PI),smoothstep(travel+wait-.52,travel+wait,leg))
 if not a.placed:a.amount=0.
 var previous=a.phase
 world.pose(a,Vector3(point.x,a.root.position.y,point.y),dt)
 world.rooms.sound.footfall(world,a,previous)
 a.root.rotation.y=yaw
 a.activity=("Ждёт мастера" if back and not carrier else stop[3]) if rest>.5 else "Идёт"
 if carrier:
  a.Head.rotation.x+=.21*active
  if n==0 and back:
   var greeting=active*(1.-world.rooms.pulse)
   var merchant=world.actors[5]
   exchange(merchant,t,false,greeting)
   merchant.Head.rotation.y+=.51*greeting
   a.Head.rotation.y+=.53*greeting
   a.Head.rotation.x+=.16*greeting*sin(t*4.2)
  world.rooms.service.carry(a,j,t)
  return
 var beat=.5+.5*sin(t*2.7+j)
 var nearby=1.-smoothstep(1.,2.34,world.walk.distance_to(point))
 var look=atan2(world.walk.x-point.x,world.walk.y-point.y)
 a.Head.rotation.y+=active*nearby*clampf(angle_difference(yaw,look),-.69,.69)
 if back:
  a.Head.rotation.x+=active*(.08+.11*beat)
  a.SleeveL.rotation.x-=active*(.28+.57*beat)
  a.ElbowL.rotation.x-=active*.61
 else:
  a.Spine.rotation.x+=active*(.14+.16*beat)
  a.Head.rotation.x+=active*(.31 if n!=6 or j==0 else -.06)
  a.SleeveR.rotation.x-=active*(.72+.41*beat)
  a.ElbowR.rotation.x-=active*(.33 if n==1 else .76)
  if n==5 or n==6:
   a.SleeveL.rotation.x-=active*.66
   a.ElbowL.rotation.x-=active*.84

# Alternate a short gesture and a listening nod. Keep the occupied hand free.
func exchange(a,t,second,weight,left=true):
 var u=fposmod(t+(3. if second else 0.),6.)
 var reply=smoothstep(.15,.55,u)*(1.-smoothstep(1.7,2.29,u))*weight
 var nod=smoothstep(3.82,4.14,u)*(1.-smoothstep(4.14,4.49,u))*weight
 a.Head.rotation.x+=.22*nod
 a.Head.rotation.y+=.13*reply*sin(4.*u)
 var hand="L" if left else "R"
 a["Sleeve"+hand].rotation.x-=reply*(.47+.17*sin(5.*u))
 a["Elbow"+hand].rotation.x-=reply*.54
