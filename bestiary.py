"""Signature anatomy and regalia, authored in each monster's joint space."""
def signature(kind,tone):
 pale=shade(tone,1.38)
 ink=shade(tone,.57)
 def mask(color,point,metal):
  part('head')
  for s in sides:
   tablet([(s*.024,1.49),(s*.182,1.51),(s*.29,1.58),(s*.253,1.406),(s*.072,point),(0,point+.058)],lambda x,z:.383-.36*abs(x),.094,color)
   sweep((0,.365,1.484),(s*.182,.341,1.482),(s*.279,.239,1.56),.018,metal,.61)
   for k in range(3):
    x=s*(.033+.042*k)
    beam((x,.391-.36*abs(x),1.464),(x,.392-.36*abs(x),point+.096+.027*k),.009,ink)
 def crest(z,r,n,high,color):
  part('head')
  for i in range(n):
   a=2*pi*i/n
   def p(d,h):return (d*sin(a),d*cos(a),h)
   sweep(p(.72*r,z-.068),p(1.16*r,z+.13),p(1.24*r,z+high*(1 if i%2==0 else .6)),.067,color,.018,.72)
 def collar(color,stone):
  part()
  for s in sides:
   sweep((s*.302,.048,1.295),(s*.267,.363,1.269),(0,.375,1.082),.053,color,.57)
   for k in range(4):
    a=k*.19
    sweep((s*(.113+a*.29),.313-.21*a,1.205+.12*a),(s*(.18+a*.35),.382-.21*a,1.061+.14*a),(s*(.118+a*.48),.316-.22*a,.97+.25*a),.064,color,.027,.61)
  gem(0,.387,1.11,.102,stone)
 def mane(s,x,y,z,n,color):
  for i in range(n):
   h=z-i*.061
   sweep((s*x,y,h),(s*(x+.127),y+.113,h+.042),(s*(x+.191+.042*sin(i)),y-.049,h-.139),.071,color if i%2 else pale,.035,.67)
 def ventral(z,color):
  part('head')
  for s in sides:
   sweep((s*.018,.988,z+.139),(s*.176,1.058,z+.136),(s*.297,.799,z+.241),.043,color,.15)
   oval(s*.094,1.153,z-.055,.032,.026,.023,ink)
   for k in range(3):tip((s*(.04+k*.052),1.108-k*.025,z-.127),(s*(.039+k*.058),1.171-k*.016,z-.218-.021*k),.024,bone)
 def rosette(x,y,z,r,color):
  for n in range(6):
   a=n*pi/3
   sweep((x,y,z),(x+r*.7*cos(a),y+r*.22,z+r*.7*sin(a)),(x+r*cos(a),y,z+r*sin(a)),.3*r,color,.04,.62)
  gem(x,y+r*.17,z,r*.32,light)
 part()
 if kind=='rat':
  part('head')
  for s in sides:
   mane(s,.247,.698,.64,4,'885864')
   oval(.066*s,1.142,.498,.027,.034,.023,'cc8282')
   for k in range(3):
    x=s*(.12+.026*k)
    oval(x,1.13-.037*k,.473,.012,.014,.013,bone)
    sweep((x,1.13-.037*k,.466),(s*.34,1.3,.49),(s*.604,1.16-.11*k,.465+.066*k),.009,cream,.07,n=12)
 elif kind=='goblin':
  part('head')
  for i in range(3):
   sweep((.11,-.023,1.776),(.22+i*.056,-.12,2.067),(.16+.152*i,-.277,2.22-.045*i),.071,'ffb340' if i==1 else 'be4634',.035,.49)
  loop(.369,-.048,1.623,.067,.013,gold)
 elif kind=='skeleton':
  part('head')
  for s in sides:
   for i in range(4):
    sweep((s*.268,.106,1.737),(s*.45,.09,1.79+.056*i),(s*(.604-.054*i),-.043,1.834+.084*i),.058,bone,.03,.49)
  gem(0,.349,1.732,.064,red)
 elif kind=='slime':
  for k in range(13):
   x=.32*cos(k*2.4);y=.34*sin(k*2.4)
   z=.34+.496*max(0,1-(x/.681)**2-(y/.6)**2)**.5
   r=.027+.019*(k%3)
   oval(x,y,z-.013,r,r,r,ice if k%4==0 else '55e5ce')
  sweep((0,0,.736),(.026,.01,1.085),(.261,.017,1.036),.119,'4ce7c1',.047)
 elif kind=='drowned':
  collar('378a7c','f8d7a2')
  part('head')
  for s in sides:
   for i in range(5):sweep((s*.219,.024,1.68-.063*i),(s*.44,.032,1.78-.054*i),(s*.656,-.118,1.999-.146*i),.089,'46bba4' if i%2 else '2b635e',.02,.52)
 elif kind=='lizard':
  ventral(.6,pale)
  part()
  for i in range(8):
   y=.39-i*.127
   tip((0,y,.738-.22*y*y),(0,y-.123,1.133-.042*i),.102,'d0c03e')
 elif kind=='imp':
  part('head')
  for s in sides:
   ring_horn((s*.206,.033,1.691),(s*.571,-.116,1.884),(s*.487,.167,2.071),.091,'682337',bone)
   tip((s*.11,.269,1.419),(s*.136,.338,1.299),.044,bone)
 elif kind=='orc':
  mask('614036',1.276,gold)
  for s in sides:
   part('armL' if s<0 else 'armR')
   for k in range(3):tip((s*.457,.11-.12*k,1.337),(s*(.68+.037*k),.16-.14*k,1.58-.052*k),.085,bone)
 elif kind=='salamander':
  ventral(.6,'fdb030')
  part()
  for s in sides:
   for i in range(7):
    y=.32-.117*i
    sweep((s*.171,y,.71),(s*.24,y-.155,1.02),(s*.14,y-.217,1.22-.064*i),.087,light if i%2 else red,.015,.52)
 elif kind=='gargoyle':
  ventral(1.09,'aa98af')
  for s in sides:
   ring_horn((s*.217,.68,1.23),(s*.636,.486,1.473),(s*.533,.295,1.849),.125,'403752','ac93af')
   mane(s,.241,.642,1.123,3,steel)
 elif kind=='golem':
  for s in sides:
   for n in range(4):mineral(s*(.055+.079*n),.317-.013*n,.909,.087,.386-.047*n,s*.082,ice if n==0 else steel)
  mask('45648a',1.23,ice)
 elif kind=='phantom':
  part('head')
  for s in sides:
   for k in range(4):
    sweep((s*.227,-.086,1.749-.056*k),(s*.537,-.319,1.66-.191*k),(s*(.47+k*.089),-.49,1.1-.16*k),.08,pale if k%2 else '4298c0',.016,.53)
  gem(0,.29,1.766,.054,mint)
 elif kind=='sprout_skeleton':
  part('head')
  for s in sides:
   sweep((s*.127,0,1.866),(s*.269,0,2.142),(s*.475,.062,2.179),.071,'5f8739',.045,.5)
   rosette(s*.226,.219,1.828,.14,'e8a878')
 elif kind=='dryad':
  crest(1.78,.24,10,.381,'7fa849')
  for s in sides:rosette(s*.241,.191,1.654,.135,'e8859e')
  collar('52935b',mint)
 elif kind=='blight_ent':
  for s in sides:
   for k in range(5):
    sweep((s*.24,.125,.437),(s*.555,.268,.044),(s*(.83+.104*k),.11*k,.024),.108,ink if k%2 else pale,.05)
   part('branchL' if s<0 else 'branchR')
   for k in range(5):tip((s*.69,.09,1.55),(s*(.87+.09*k),.16,1.266+.131*k),.062,'80ae4c')
   part()
 elif kind=='sporling':
  part('cap')
  for i in range(10):
   a=i*pi/5
   oval(.316*cos(a),.316*sin(a),1.132,.068,.068,.044,cream)
  for s in sides:
   sweep((s*.103,-.063,1.141),(s*.157,0,1.408),(s*.257,0,1.439),.039,cream,.72)
   oval(s*.257,0,1.439,.146,.119,.084,red)
 elif kind=='tentacle':
  for k in range(6):
   part('tendril'+str(k))
   a=k*pi/3
   for i in range(7):
    t=(i+1)/8;r=1.17*t-.501*t*t+.095*min(1.,t*3)
    oval(r*cos(a),r*sin(a),.08+.38*t+.54*t*t,.056,.055,.048,'e873ae')
 elif kind=='toxic_basil':
  ventral(.6,'bbce3c')
  for s in sides:
   for i in range(6):
    sweep((s*.252,.58,.67-i*.039),(s*.518,.407,1.022-.094*i),(s*.712,.274,1.016-.131*i),.103,'e2ad36' if i%2 else '71a133',.027,.61)
 elif kind=='tome_book':
  for s in sides:
   part('pageL' if s<0 else 'pageR')
   for z in [.585,1.183]:
    beam((s*.057,.125,z),(s*.521,.125,z),.014,gold)
    gem(s*.479,.137,z,.046,red)
   for i in range(4):box(s*.289,.124,.653+.037*i,.29-.039*(i%3),.015,.013,ink)
   tip((s*.369,.084,.524),(s*.476,.103,.188),.071,red)
 elif kind=='scroll_mimic':
  for s in sides:
   part('rollerL' if s<0 else 'rollerR')
   for d in sides:
    beam((d*.387,0,.701+s*.416),(d*.492,0,.701+s*.416),.123,gold)
    gem(d*.496,0,.701+s*.416,.082,red)
  part()
  loop(.217,.074,.426,.097,.022,red)
  gem(.217,.079,.426,.08,red)
 elif kind=='archive_keeper':
  crest(1.751,.241,8,.308,gold)
  collar('bea776',violet)
  part('head')
  for s in sides:loop(s*.115,.303,1.557,.099,.011,gold)
  beam((-.024,.303,1.56),(.024,.303,1.56),.013,gold)
 elif kind=='obsidian_beetle':
  part('head')
  sweep((0,.861,.74),(0,1.236,.852),(0,1.207,1.277),.117,'2c2346',.018)
  for s in sides:
   sweep((s*.112,.867,.723),(s*.192,1.134,.768),(s*.275,1.198,.97),.082,'876de0',.012)
 elif kind=='miner_ghoul':
  part('head')
  for s in sides:
   oval(s*.132,.317,1.535,.113,.039,.096,'62543e')
   oval(s*.132,.35,1.535,.084,.017,.065,light)
   loop(s*.132,.355,1.535,.087,.016,gold)
  mask(steel,1.303,gold)
 elif kind=='deep_troll':
  part('head')
  for s in sides:
   mane(s,.228,.062,1.628,5,'443027')
   ring_horn((s*.147,.19,1.343),(s*.285,.48,1.399),(s*.264,.361,1.647),.086,'ba8e68',bone)
  loop(0,.369,1.418,.061,.014,gold)
 elif kind=='blood_cultist':
  mask('70132f',1.17,'ffba69')
  crest(1.8,.223,6,.265,'c52943')
  collar('912538',red)
 elif kind=='shadow_inquisitor':
  part('head')
  cyl(0,0,1.768,.251,.384,'322442',.52,24)
  cyl(0,0,1.825,.24,.055,gold,.96,24)
  sweep((.178,0,1.849),(.491,0,2.196),(.367,-.353,2.296),.098,'b04672',.02,.39)
  mask('392f44',1.192,'ca944b')
 elif kind=='fallen_crusader':
  mask(steel,1.28,gold)
  box(0,.344,1.489,.054,.047,.353,gold)
  for s in sides:
   for i in range(4):tip((s*.298,.028,1.744),(s*(.66-.08*i),.017,1.923+.082*i),.069,'b1b8c5')
 elif kind=='astral_weaver':
  for i in range(5):
   a=i*2*pi/5
   mineral(.195*sin(a),-.346+.195*cos(a),1.051,.109,.453,.124*sin(a),violet if i%2 else ice)
  part('head')
  for s in sides:
   for i in range(2):gem(s*(.057+.072*i),.968-i*.032,.762,.043,mint)
 elif kind=='chrono_phantom':
  part('head')
  loop(0,-.139,1.738,.564,.033,gold,48)
  for i in range(12):
   a=i*pi/6
   gem(.56*cos(a),-.139,1.738+.56*sin(a),.044,ice)
  beam((0,-.14,1.761),(0,-.14,2.31),.018,gold)
  collar('5396ca',gold)
 elif kind=='essence_devourer':
  part('maw')
  for i in range(16):
   a=i*pi/8
   tip((.413*cos(a),.412,.89+.413*sin(a)),(.59*cos(a),.384,.89+.59*sin(a)),.057,'ca75c9')
  oval(0,.423,.89,.113,.043,.144,'fa5f88')
  oval(0,.46,.89,.026,.014,.122,black)
 elif kind=='void_demon':
  part('head')
  for s in sides:
   ring_horn((s*.222,0,1.729),(s*.791,-.1,1.98),(s*.61,.173,2.358),.133,'301e43','ec77b1')
  collar('4f2459','f66fbd')
 elif kind=='death_knight':
  mask('30304e',1.218,ice)
  crest(1.776,.294,10,.301,steel)
  for s in sides:
   part('armL' if s<0 else 'armR')
   for i in range(3):tip((s*.42,.106-.084*i,1.302),(s*(.66+.043*i),.127-.1*i,1.57),.081,steel)
 elif kind=='dragon':
  ventral(1.09,gold)
  for s in sides:
   ring_horn((s*.237,.627,1.242),(s*.712,.176,1.47),(s*.594,.078,1.987),.123,'e19d38',bone)
   mane(s,.225,.514,1.151,4,'e25222')
  part()
  for k in range(6):
   z=.419+.105*k
   sweep((-.184,.421,z),(0,.711+.037*k,z-.113),(.184,.421,z),.063,gold,.89,.87)
 elif kind=='mini_boneblight':
  for s in sides:
   part('branchL' if s<0 else 'branchR')
   for j in range(3):
    rosette(s*(.46+.33*j),.262,2.01-.18*j,.178,'ffabb3')
   sweep((s*.63,0,1.51),(s*1.065,-.076,1.758),(s*1.264,0,2.305),.092,bone,.032)
 elif kind=='mini_executioner':
  mask('282338',1.159,red)
  part()
  for i in range(9):
   t=i/8
   loop(.44*t-.22,.365-.149*abs(t-.5),1.244-.182*sin(t*pi),.048,.013,steel,16)
  gem(0,.393,1.041,.103,red)
 elif kind=='mini_colossus':
  for s in sides:
   for i in range(4):
    mineral(s*(.183+.06*i),-.104,1.232,.189,.766-.104*i,s*(.317+.12*i),steel if i%2 else 'b79975')
  collar('77636a',light)
  mask('6d6271',1.236,gold)
 elif kind=='mini_reaver':
  part('head')
  for s in sides:
   mane(s,.241,.023,1.679,5,'8c2922')
   ring_horn((s*.206,.061,1.738),(s*.684,.031,1.97),(s*.711,-.092,2.272),.113,'872b29',gold)
  collar('832723',light)
 elif kind=='mini_stalker':
  mask('2b1d41',1.211,violet)
  part('head')
  for s in sides:
   for i in range(3):
    sweep((s*.227,.021,1.731-.059*i),(s*.357,-.121,2.074-.12*i),(s*.59,-.267,2.193-.161*i),.081,'784583' if i%2 else '402751',.02,.49)
 else:raise ValueError(kind)
 part()
