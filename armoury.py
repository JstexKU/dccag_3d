"""Equipment built in wrist, ankle and chest space. Dimensions in rig units."""
livery='3d82a6'
def gauntlet(race,side):
 # Keep the inside of the fist on the same axis for all grips.
 start=len(C)
 gloves(side)
 hide,guard,inlay={
  'human':('835038',steel,gold),'elf':('685350','448279','c4e7a5'),
  'dwarf':('743629','91503e','ffca74'),'beastman':('564350','7e778c','e2c99e'),
  'demonkin':('432340','6a3166','fa7797'),'dragonkin':('a44726','d57034','ffca75'),
  'olongr':('455469','62748c',mint)}[race]
 for n in range(start,len(C)):
  if C[n]==oak:C[n]=hide
  if C[n]=='be7342':C[n]=guard
 for j in range(4):
  z=.065-.042*j
  if race in ['dragonkin','beastman','demonkin']:
   sweep((-side*.072,.03,z-.013),(-side*.087,-.023,z-.014),(-side*.033,-.046,z-.02),.017,cream if race!='demonkin' else black,.032,.7,.1,10,14)
  if race in ['dwarf','olongr']:
   box(side*.08,-.027,z-.019,.065,.09,.04,guard,.84,.83)
  else:
   sweep((side*.034,-.062,z),(side*.104,-.055,z),(side*.089,.024,z),.023,guard,.61,.8,.07,10,16)
  # Rolled edge of each finger plate, outside the grip axis.
  sweep((side*.065,-.054,z+.012),(side*.124,-.031,z+.014),(side*.094,.005,z+.012),.006,inlay,.77,.94,steps=9,n=12)
  oval(side*.105,-.027,z,.01,.009,.009,inlay)
 # Cupped metacarpal shield sits over the back of the hand.
 for k in range(3):
  z=.045-k*.05
  sweep((side*.091,-.019,z),(side*.118,-.138,z-.013),(-side*.029,-.112,z-.031),.038,guard if k!=1 else shade(guard,1.26),.64,.72,.16)
 if race=='beastman':
  for j in range(7):
   z=.072-.023*j
   sweep((side*.033,-.078,z),(side*.054,-.157,z),(-side*.02,-.159,z-.037),.024,'b4a2a3' if j%2 else guard,.04,.69)
 elif race=='dragonkin':
  for n in range(3):
   sweep((.04*side,-.11,.042-.046*n),(.062*side,-.151,.06-.046*n),(.071*side,-.185,.08-.046*n),.028,inlay,.03)
 elif race=='elf':
  for s in sides:sweep((0,-.116,-.062),(s*.058,-.134,.006),(0,-.118,.069),.012,inlay,.19)
 else:
  gem(.026*side,-.126,0,.033,inlay)

def boot(race):
 # Distinct heel and forefoot profiles. The toe stays above the same contact plane.
 paw=race in ['beastman','dragonkin']
 broad=race in ['olongr','dwarf']
 w=.134 if broad else .113 if paw else .099
 tint={'beastman':'827589','dragonkin':'bb592f','olongr':'56647c','dwarf':'8f4830','elf':'476451','demonkin':'653656'}[race]
 trim={'elf':'bedaa1','demonkin':'e681a7','olongr':'bbc6ce'}.get(race,gold)
 loft([(-.362,.85*w,.097,0,.025),(-.28,w*.85,.105,0,-.017),(-.192,1.06*w,.121,0,-.021),(-.088,w*1.14,.135,0,-.005),(.009,w*.84,.098,0,0)],tint if broad else dark,n=40)
 loft([(-.418,.86*w,.141,0,.054),(-.409,w,.16,0,.055),(-.378,w,.163,0,.057),(-.37,.96*w,.151,0,.059)],'251a2d',n=40)
 loft([(-.383,w,.162,0,.057),(-.349,w,.163,0,.054),(-.289,w*.89,.131,0,.023),(-.242,w*.76,.089,0,0)],tint,n=40)
 for z,r in [(-.274,.99),(-.124,1.17)]:
  loft([(z,w*r,.13,0,-.012),(z+.013,w*r+.009,.139,0,-.012),(z+.043,w*r,.132,0,-.012)],livery,n=32)
  cyl(0,-.012,z+.039,.133,.012,trim,1,18)
  box(0,.122,z+.004,.047,.021,.036,trim)
 for s in sides:
  for k in range(4):
   a=(.23+.62*k)*s
   gem(w*1.04*sin(a),.128*cos(a)-.012,-.248,.012,trim)
 if paw:
  for i in [-1,0,1]:
   x=.072*i
   y=.224-.029*abs(i)
   oval(x,y-.05,-.356,.054,.083,.059,tint,7)
   sweep((x,y-.012,-.351),(x*1.19,y+.072,-.347),(x*1.22,y+.097,-.408),.034,bone,.043,.74,.1)
  for n in range(3):
   if race=='dragonkin':
    sweep((0,.091,-.205+n*.053),(0,.167,-.201+n*.053),(0,.144,-.265+n*.053),.069,tint if n!=1 else shade(tint,1.22),.09,.61)
   else:
    for side in sides:
     x=side*(.018+n*.033)
     sweep((x,.084,-.057),(x*1.39,.141,-.031),(x*1.53,.129,-.143+.013*n),.033,'d9c9b8' if n%2 else 'bba9ad',.04)
 elif broad:
  for i in range(3):
   y=.212-.041*i
   sweep((-w*.88,y-.044,-.345+.023*i),(0,y+.112,-.312+.025*i),(w*.88,y-.044,-.345+.023*i),.042,steel if i!=1 else trim,.91,.86)
  for s in sides:
   tablet([(s*.012,-.235),(s*.102,-.159),(s*.12,-.036),(s*.012,-.022)],lambda x,z:.152-.42*abs(x),.067,tint)
  if race=='dwarf':
   tablet([(-.108,-.052),(-.086,.026),(.086,.026),(.108,-.052),(0,-.158)],.161,.094,steel)
   for s in sides:beam((s*.083,.165,-.035),(0,.165,-.112),.012,trim)
   gem(0,.165,-.042,.042,trim)
 else:
  for i in sides:
   sweep((i*.065,.123,-.33),(i*.046,.309,-.411),(0,.296,-.331),.062,tint,.061,.74)
   for k in range(3):
    z=-.158+k*.056
    sweep((0,.127,z-.078),(i*.112,.152,z),(i*.136,.008,z+.077),.031,livery if k==1 else tint,.035,.67)
   sweep((0,.138,-.228),(i*.097,.147,-.129),(i*.128,.045,.009),.014,trim,.29)
  gem(0,.142,-.104,.026,trim)

def kite():
 # Curved boss, a continuous rolled rim and a reverse grip.
 grip(0,0,-.163,.165)
 for z in [-.113,.113]:beam((0,0,z),(0,.202,z),.033,steel)
 def point(u,v,offset=0):
  w=.012+.314*(1-(1-v)**1.17)**.71
  return u*w,.232-.092*u*u*(.3+.7*v)+offset,-.46+.822*v-.089*u*u*v
 for k in range(32):
  a=k/16-1;b=(k+1)/16-1
  for j in range(32):
   t=j/32;u=(j+1)/32
   col=gold if k in [0,31] or j in [0,31] else ('b97d3c' if k in [1,30] or j in [1,30] else '374d73')
   for d in [0,-.046]:
    p=[point(a,t,d),point(b,t,d),point(b,u,d),point(a,u,d)]
    facet(p if d==0 else p[::-1],col if d==0 else '673e34')
   if k==0 or k==31:
    q=a if k==0 else b
    facet([point(q,t),point(q,t,-.046),point(q,u,-.046),point(q,u)],gold)
   if j==0 or j==31:
    q=t if j==0 else u
    facet([point(a,q),point(b,q),point(b,q,-.046),point(a,q,-.046)],gold)
 for side in sides:
  arc([point(side,j/32,-.022) for j in range(33)],.026,gold)
  for j in range(6):oval(*point(side*.89,.19+j*.146),.019,.025,.018,edge,7)
  for k in range(3):
   sweep((0,.228,-.043*k),(side*.123,.247,.184-.063*k),(side*(.258-.031*k),.182,.215-.076*k),.027,edge if k==1 else gold,.07,.63)
  beam((0,.229,-.344),(side*.119,.219,-.1),.012,gold)
 oval(0,.227,.029,.109,.054,.111,steel)
 loop(0,.261,.029,.086,.016,gold,32)
 gem(0,.283,.029,.071,mint)

def knuckle(claw):
 # Grip with a curved bridge in front of the fingers.
 grip(0,0,-.112,.117,.042)
 for s in sides:
  sweep((0,0,s*.089),(0,.148,s*.151),(0,.132,s*.079),.032,steel,.95)
 sweep((0,.111,-.114),(0,.169,0),(0,.111,.114),.051,gold,.99)
 for i in [-1,0,1]:
  z=.073*i
  oval(0,.151,z,.055,.041,.039,steel)
  if claw:
   sweep((0,.161,z),(0,.374,z+.022),(0,.439-.043*abs(i),z+.14),.036,edge,.035,.56,.05,22,18)
  else:gem(0,.187,z,.032,gold)

def insignia(job,cloth,trim):
 # Emblems and piping share the shoulder pivot. Preserve clearance at the neck.
 if job in [0,1,5]:
  for i in sides:
   for n in range(3):
    z=.043-n*.046
    sweep((0,.203,z-.062),(i*.107,.223,z),(i*.183,.061,z+.072),.019,trim if n!=1 else edge,.49,.79)
  if job==5:
   for s in sides:
    sweep((0,.199,.028),(s*.047,.224,.098),(s*.114,.129,.153),.033,edge,.035,.68)
   gem(0,.222,.035,.045,mint)
  elif job==0:
   tablet([(-.087,.052),(0,.105),(.087,.052),(.06,-.061),(0,-.116),(-.06,-.061)],.222,.096,steel)
   gem(0,.219,.006,.052,trim)
 elif job in [2,6]:
  for i in sides:
   for n in range(3):
    x=i*(.069+.018*n)
    sweep((x,.048,.048-.038*n),(x*1.67,.156,.015-.047*n),(x*1.27,.147,-.093-.052*n),.046,shade(cloth,1.31 if n==0 else .91),.02,.52)
  arc([(0,.127,.057),(0,.177,-.016),(0,.154,-.148)],.012,trim)
 elif job in [3,4,9]:
  for i in sides:
   sweep((0,.163,-.126),(i*.114,.18,-.086),(i*.149,.048,.019),.023,trim,.4,.7)
  loop(0,.16,-.023,.053,.011,trim)
  gem(0,.166,-.023,.039,ice if job!=9 else violet)
 elif job==7:
  for i in range(7):
   a=-1.24+i*.41
   oval(.159*sin(a),.156*cos(a),-.051+.019*cos(a*2),.035,.035,.037,'542831' if i%2 else trim,6)
 elif job==8:
  for j in range(4):
   sweep((.02,.119,.052),(.14,.211,.09),(.163-.05*j,.146,-.119),.035,cloth if j%2 else trim,.03,.69)

def harness(job,cloth,trim):
 if job in [0,1,5]:
  # Raised keel and two bevels frame the centre of the cuirass.
  tablet([(-.096,.451),(0,.501),(.096,.451),(.062,.276),(0,.201),(-.062,.276)],.291,.101,steel)
  for i in sides:
   sweep((0,.29,.221),(i*.071,.322,.371),(i*.087,.278,.449),.013,trim,.85)
  gem(0,.299,.373,.059,mint if job==5 else trim)
  for i in sides:
   for k in range(3):
    x=.161+.034*k
    sweep((i*x,.18,.093),(i*(x+.061),.201,-.047),(i*(x+.051),.102,-.163+.032*k),.038,steel if k!=1 else trim,.61,.58)
 elif job in [2,6,8]:
  # Scabbard strap, frame buckle and belt pockets.
  sweep((-.201,.152,.478),(-.097,.349,.281),(.181,.153,.102),.041,'633b30',.86,.51)
  for x in [-.092,-.041]:
   beam((x,.253,.34),(x+.043,.254,.281),.01,trim)
  for z in [.029,.058]:
   sweep((-.101,.233,z),(-.17,.239,z-.009),(-.238,.182,z-.014),.012,trim,.72)
 elif job in [3,4,9]:
  for i in sides:
   sweep((i*.19,.156,.521),(i*.158,.336,.333),(0,.268,.24),.012,trim,.76)
   for k in range(4):
    a=k*.28
    oval(i*.152*sin(a),.259-.022*a,.246+.149*a*a,.017,.021,.022,trim,6)
  gem(0,.264,.216,.043,ice if job!=9 else violet)

def skull(tone,kind):
 oval(0,-.031,1.596,.327,.303,.294,tone)
 loft([(1.259,.114,.098,0,.137),(1.281,.178,.121,0,.147),(1.34,.213,.129,0,.122),(1.453,.213,.159,0,.089),(1.548,.26,.206,0,.053)],tone)
 oval(0,.253,1.354,.162,.043,.051,'281a29')
 for side in sides:
  sweep((side*.269,.029,1.488),(side*.24,.214,1.249),(side*.073,.263,1.28),.049,tone,.62)
  sweep((side*.071,.249,1.421),(side*.293,.278,1.485),(side*.297,.074,1.501),.062,tone,.49)
  oval(side*.127,.256,1.561,.117,.086,.099,'1b1326')
  sweep((side*.022,.287,1.611),(side*.141,.371,1.65),(side*.27,.172,1.659),.034,tone,.19)
  for k in range(3):
   x=side*(.026+.049*k)
   y=.303-.009*k
   oval(x,y,1.382,.023,.027,.039,tone,6)
   oval(x,y-.009,1.312,.022,.021,.027,tone,6)
  tip((side*.025,.238,1.441),(0,.315,1.504),.024,'2d1f2c')
 if kind==22:
  cyl(0,0,1.673,.424,.032,'664432',.97,32)
  oval(0,.313,1.761,.117,.082,.107,gold)
  oval(0,.371,1.761,.087,.038,.077,light)
 if kind==12:
  for s in sides:
   sweep((s*.197,.149,1.775),(s*.317,.076,1.952),(s*.276,-.035,2.067),.039,'476445',.33)
   for k in range(3):
    sweep((s*.276,.088,1.848),(s*(.337+.047*k),.048,1.86+.044*k),(s*(.497-.044*k),-.024,1.882+.071*k),.049,'83ac48',.022,.51)

def goblin(c,orc):
 # Flattened bridge, fleshy nostrils, cheek ridges, inner ear folds and jaw.
 oval(0,.159,1.347,.217,.138,.119,shade(c,.91))
 sweep((0,.243,1.616),(0,.353,1.455),(0,.403,1.483),.059,c,.66,1.16,.19)
 for i in sides:
  oval(i*.05,.334,1.48,.045,.052,.034,shade(c,1.07))
  oval(i*.045,.373,1.467,.021,.016,.014,'332334')
  sweep((i*.043,.311,1.614),(i*.199,.293,1.74),(i*.306,.09,1.692),.041,shade(c,1.16),.24)
  sweep((i*.099,.286,1.49),(i*.219,.277,1.521),(i*.29,.087,1.449),.032,shade(c,1.17),.31)
  sweep((i*.259,.066,1.658),(i*.445,.031,1.733),(i*.639,-.11,1.79),.038,shade(c,1.16),.024)
  sweep((i*.246,.096,1.533),(i*.438,.066,1.569),(i*.583,-.065,1.739),.027,shade(c,.78),.02)
  if i<0:loop(-.414,.012,1.556,.064,.013,gold,20)
 if not orc:
  for i in range(4):
   sweep((-.105+.061*i,.039,1.821),(-.173+.064*i,-.126,1.974),(-.167+.062*i,-.291,1.93),.052,'445023',.018)

def marauder(orc):
 loft([(.739,.309,.251,0,0),(.87,.309,.262,0,.013),(1.068,.357,.33,0,.019),(1.241,.369,.309,0,.028),(1.297,.284,.272,0,.019)],'704033' if orc else '455635')
 for s in sides:
  sweep((s*.294,.171,1.308),(s*.153,.455,1.09),(-s*.208,.216,.804),.046,'382938',.78,.74)
  for j in range(3):
   x=s*(.166+.052*j)
   sweep((x,.291-.033*j,1.135),(x*1.12,.308-.024*j,1.063),(x,.221-.022*j,.924),.041,steel if orc else oak,.42,.69)
 oval(0,.356,1.069,.075,.033,.077,gold)
 gem(0,.383,1.069,.047,red)
