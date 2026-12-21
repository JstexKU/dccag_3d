"""Equipment in local grip, shoulder, shin and brow coordinates."""
# Dedicated paint slots: substrate, trim, elemental inlay, suffix stone, forge edge.
stock,trim,inlay,jewel,rimsteel='637591','e4a452','63efdb','d8598e','b8d3e2'

def relic(job,n):
 if job in ['tank','paladin','warrior','rogue','bard','warlock'] and not (n==3 and job in ['tank','paladin','warrior']) and not (job=='bard' and n==2) and not (job=='warlock' and n!=3):
  span,width,bend={
   'warrior':[(1.28,.116,0),(1.36,.097,0),None,(1.02,.148,.204)],
   'tank':[(.74,.116,0),(.98,.101,0),None,(1.16,.144,0)],
   'paladin':[(1.03,.095,0),(1.15,.095,.044),None,(1.19,.126,0)],
   'rogue':[(.53,.095,.104),(.67,.05,0),(.65,.105,.047),(.79,.08,-.059)],
   'bard':[(1.03,.043,0),None,(1.19,.049,0),(1.23,.058,.066)],
   'warlock':[None,None,(.589,.126,.041),None]}[job][n-1]
  forged(0,0,.172,span,width,bend)
  for s in sides:
   if job=='bard':
    sweep((0,0,-.139),(s*.312,.142,.017),(s*.174,0,.212),.024,trim,.84)
    loop(0,.026,.172,.159,.014,trim,28)
   if job=='warrior' and n==2:
    beam((0,0,.167),(s*.326,0,.298),.038,trim)
    gem(s*.326,0,.298,.05,jewel)
   if job=='paladin' or n==4:
    for k in range(3):
     sweep((s*.083,0,.162),(s*.194,.004,.191),(s*(.278-.064*k),0,.317+.046*k),.032,trim if k!=1 else rimsteel,.038,.61)
   if job=='rogue' and n==3:
    for k in range(6):
     t=.21+.074*k
     tip((s*.063+bend*t*t,0,.172+t*span),(s*.134+bend*t*t,0,.13+t*span),.038,rimsteel)
   oval(0,s*.109,.172,.034,.023,.041,jewel)
  for k in range(1,5):
   t=.157+k*.109
   oval(bend*t*t,.033,.172+span*t,width*.167,.016,.034,inlay)
 elif job=='warrior':
  cleaver(0,0,.767,-.196,1,True)
  for s in sides:
   sweep((0,0,.69),(s*.209,.079,.823),(s*.348,.005,.98),.029,inlay,.23)
  gem(0,0,.98,.081,jewel)
 elif job in ['cleric','tank','paladin']:
  grip(0,0,-.185,.198,.061)
  staff_cage(.2,.62)
  cyl(0,0,.113,.053,.822,stock,1.15,24)
  for z in [.21,.6,.87]:cyl(0,0,z,.083,.045,trim,1,24)
  if n==2:
   box(0,0,.645,.667,.335,.329,stock)
   for s in sides:
    box(s*.292,0,.62,.107,.373,.38,trim)
    box(s*.351,0,.661,.037,.31,.3,rimsteel)
    loop(0,s*.166,.812,.117,.02,trim,28)
    gem(0,s*.163,.812,.104,inlay)
  elif n==1:
   cyl(0,0,.583,.094,.454,oak,1.77,24)
   for k in range(3):cyl(0,0,.621+k*.168,.12+.026*k,.062,stock,1.03,20)
  else:
   oval(0,0,.839,.167,.167,.214,stock)
   for k in range(6 if job=='cleric' else 10):
    t=k*pi/(3 if job=='cleric' else 5)
    def p(r,z):return (r*cos(t),r*sin(t),z)
    if job=='cleric':
     sweep(p(.068,.666),p(.383,.799),p(.078,1.021),.069,rimsteel,.59,.63)
    else:tip(p(.086,.814),p(.327,.899+.058*(k%2)),.081,trim if job=='paladin' else rimsteel)
   gem(0,.158,.847,.069,inlay)
  gem(0,0,1.001 if n==2 else 1.045,.076,jewel)
 elif job=='ranger':
  grip(0,0,-.144,.144)
  h=[.748,.84,1.03,.928][n-1]
  for s in sides:
   bow_back(h,s)
   sweep((0,0,0),(0,.163,s*h*.62),(0,-.27,s*h),.054,stock,.44,1,.08)
   sweep((0,0,s*.11),(0,.074,s*h*.49),(0,-.079,s*h*.72),.061,trim,.34)
   for k in range(4):
    t=.857+.031*k
    y=.326*t*(1-t)-.27*t*t
    z=s*h*(1.24*t*(1-t)+t*t)
    beam((-.034,y,z),(.034,y,z),.012,trim)
   gem(0,-.27,s*h,.05,jewel)
   if n in [2,4]:
    sweep((0,0,s*.15),(0,.33,s*.42),(0,-.27,s*h),.036,rimsteel,.37)
   if n==4:
    for k in range(4):tip((0,.042,s*(.184+k*.068)),(0,.259-k*.026,s*(.291+k*.086)),.046,trim)
   gem(0,.068,s*.264,.049,inlay)
  beam((0,-.27,-h),(0,-.27,h),.009,inlay)
 elif job=='monk':
  knuckle(n==3)
  if n in [2,4]:
   for k in ([-1,0,1] if n==4 else [0]):
    sweep((0,.141,k*.075),(0,.493,k*.094),(0,.726-.134*abs(k),k*.149),.071,bone if n==2 else rimsteel,.014,.47)
  for k in [-1,0,1]:gem(.044,.152,k*.073,.026,inlay if k else jewel)
 elif job=='bard':
  grip(0,0,-.144,.144)
  beam((0,0,-.4),(0,0,.527),.052,oak)
  oval(0,0,-.385,.232,.149,.297,stock)
  oval(0,.139,-.358,.085,.023,.096,black)
  loop(0,.148,-.358,.086,.011,trim,32)
  box(0,0,-.58,.242,.261,.048,trim)
  for k in range(5):
   x=(k-2)*.019
   beam((x,.137,-.548),(x,.048,.464),.005,inlay)
   beam((0,0,.276+k*.052),(.118*(-1)**k,0,.276+k*.052),.021,trim)
  gem(0,0,.533,.061,jewel)
 elif job=='warlock' and n in [2,4]:
  grip(0,0,-.139,.139)
  for z in [-.12,.12]:beam((0,0,z),(0,.17,z),.032,trim)
  binding_spine()
  box(0,.193,-.288,.388,.135,.576,cream)
  for y in [.129,.267]:box(0,y,-.302,.434,.047,.604,stock)
  for s in sides:
   for q in sides:box(s*.174,.29,q*.255-.035,.087,.032,.072,trim)
   if n==4:ring_horn((s*.162,.235,.239),(s*.349,.173,.298),(s*.273,.317,.532),.069,ink22,bone)
  loop(0,.294,0,.142,.022,trim,36)
  gem(0,.292,0,.116,inlay)
  oval(0,.391,0,.027,.02,.067,jewel)
 else:
  grip(0,0,-.184,.174,.059)
  staff_cage(.235,.687)
  staff_cage(-.57,-.19)
  cyl(0,0,-.628,.049,1.538,stock,1.14,24)
  for z in [-.61,.21,.681,.816]:cyl(0,0,z,.077,.054,trim,1,24)
  gem(0,0,-.622,.082,jewel)
  if n==1 and job=='mage':
   sweep((0,0,.794),(-.231,0,1.143),(.117,0,1.083),.079,stock,.44)
   gem(.045,0,.96,.095,inlay)
  elif n==1:
   oval(0,0,.994,.178,.117,.157,bone)
   for s in sides:
    gem(s*.075,.107,1,.054,inlay)
    tip((s*.094,0,1.057),(s*.252,0,1.29),.076,bone)
  else:
   if n!=3:loop(0,0,1.093,.218,.035,trim,44)
   for s in sides:
    sweep((0,0,.69),(s*.314,0,.987),(s*.199,0,1.284),.06,trim,.081)
    if n==4:
     for k in range(3):tip((s*.179,0,1.011+.061*k),(s*(.444-.066*k),0,1.218+.08*k),.062,rimsteel)
   if n==3:mineral(0,0,.843,.154,.567,.028,inlay)
   else:gem(0,0,1.055,.186,inlay)
   cyl(0,0,.804,.048,.237,trim)
 save('item_'+job+str(n))

def escutcheon(job,n):
 if n==2:kite()
 else:
  grip(0,0,-.163,.165)
  for z in [-.113,.113]:beam((0,0,z),(0,.228,z),.039,steel)
  if n==1:
   oval(0,.181,0,.308,.085,.308,stock)
   loop(0,.181,0,.297,.029,trim,48)
  else:
   width=.354 if job=='tank' else .313
   pts=[(-width,.393),(0,.468),(width,.393),(width,-.351),(0,-.465),(-width,-.351)] if n==3 else [(0,.471),(.374,.286),(.308,-.164),(0,-.506),(-.308,-.164),(-.374,.286)]
   tablet(pts,.222,.103,stock)
   arc([(x,.21,z) for x,z in pts+[pts[0]]],.027,trim)
  for i in range(8):
   a=i*pi/4
   beam((0,.26,0),(.213*cos(a),.219,.213*sin(a)),.015,trim)
  oval(0,.248,0,.117,.061,.117,rimsteel)
 if job=='paladin':
  for i in range(12):
   t=i*pi/6
   tip((.077*cos(t),.27,.077*sin(t)),(.262*cos(t),.224,.262*sin(t)),.03,trim)
 else:
  for s in sides:beam((0,.279,-.128),(s*.17,.239,.133),.026,trim)
 for j in range(8):
  a=j*pi/4
  x=.093*cos(a)
  z=.093*sin(a)
  beam((x,.235,z),(x,.294,z),.015,trim)
  gem(x,.293,z,.017,rimsteel)
 gem(0,.301,0,.073,inlay)
 save('item_guard_'+job+str(n))
ink22='493149'
for vocation in classes[:-1]:
 for form in range(1,5):
  relic(vocation,form)
  if vocation in ['tank','paladin']:escutcheon(vocation,form)

def vestment(group,n):
 cuirass(group,n)
 culet(group,n)
 heavy=group=='heavy'
 magic=group=='light'
 def front(x,z):return .286-1.42*x*x+.016*sin(z*18)
 # Overlap the underlying coat at the sternum. Leave the collar and waist visible.
 for s in sides:
  for k in range(5):
   x=s*(.036+.035*k)
   z=.369+.022*k
   y=front(x,z)
   beam((x,y-.091,z),(x,y+.009,z),.01,trim)
   gem(x,y+.009,z,.012,jewel if k==0 else trim)
  if n==1:
   for j in range(3):
    beam((s*.026,.266,.196+.059*j),(s*.184,.219,.242+.059*j),.014,stock)
    gem(s*.17,.239,.237+.059*j,.017,trim)
  elif n==2:
   tablet([(s*.012,.192),(s*.202,.301),(s*.232,.466),(s*.041,.381)],front,.093,stock)
   for j in range(3):
    sweep((0,.284,.221+.047*j),(s*.129,.302,.27+.047*j),(s*.21,.19,.382+.036*j),.017,trim,.61)
  elif n==3:
   for j in range(3):
    for k in range(3):
     x=s*(.033+.067*k)
     z=.209+.069*j+.027*k
     tablet([(x-.04,z+.039),(x+.04,z+.039),(x+.034,z-.022),(x,z-.063),(x-.034,z-.022)],lambda a,b:.313-a*a*1.52+.011*j,.09,stock if (j+k)%2 else rimsteel)
  else:
   for k in range(5):
    sweep((0,.287,.288-.025*k),(s*.187,.341,.373-.032*k),(s*(.299-.019*k),.13,.561-.065*k),.047,trim if k%2 else stock,.017,.54)
  if magic:
   for k in range(n):
    x=s*(.083+.033*k)
    sweep((x,.223,.181),(x,.309,-.052),(x*1.34,.274,-.34+.055*k),.029,stock,.56,.58)
    gem(x*1.34,.274,-.34+.055*k,.028,trim)
  if heavy and n>1:
   for k in range(n-1):
    x=s*(.12+.05*k)
    tablet([(x-.039,.142),(x+.039,.142),(x+.047,-.048),(x,-.159),(x-.047,-.051)],lambda a,b:.265-.79*a*a,.07,stock)
    gem(x,.27-.79*x*x,.059,.015,trim)
  if group=='medium':
   sweep((0,.257,.152),(s*.189,.312,.227),(s*.241,.111,.52),.029,oak,.87)
   for k in range(n):gem(s*(.087+.021*k),.263,.188+.031*k,.016,trim)
 loop(0,.307,.336,.074,.016,trim,28)
 gem(0,.32,.336,.069,jewel)
 for s in sides:gem(s*.067,.312,.329,.024,inlay)
 for s in sides:
  for k in range(4):
   x=s*(.036+.035*k)
   z=.213+.026*k
   y=front(x,z)
   beam((x,y-.087,z),(x,y+.01,z),.009,trim)
 save('bib_' +group+str(n))
 for s in sides:
  r=(.217 if heavy else .161)+n*.009
  for k in range(n):
   z=.044-k*.052
   loft([(z-.064,r,.95*r,0,0),(z-.03,r*1.03,r,0,0),(z+.026,r*.92,r*.92,0,0),(z+.104,r*.37,r*.38,0,0)],stock,.008 if magic else 0,n=40)
   cyl(0,0,z-.045,r*1.04,.016,trim,1,24)
   for pin in range(7):
    a=pin*.42-.51
    gem(s*r*1.024*sin(a),r*cos(a),z-.038,.013,trim)
   r-=.008
  if n==2:
   for k in range(5):gem(s*(.073+.024*k),r*(.94-.096*k),.018,.021,trim)
  if n>=3:
   for k in range(n-1):
    x=s*(.127+.027*k)
    sweep((x,.077-.06*k,.038),(x*1.46,.079-.066*k,.099),(s*(.264+.049*k),-.074*k,.266-.019*k if heavy else .182-.056*k),.061,trim if k==1 else rimsteel,.029,.66)
  gem(0,r+.011,.024,.044,inlay)
  save('pauldron_'+group+str(n)+('L' if s<0 else 'R'))
 shin_guard()
 # A pointed sabaton plate, flanked by successive bands.
 for k in range(n):
  z=-.21+.047*k
  sweep((-.119,.025,z),(0,.243,z-.097),(.119,.025,z),.02,trim,.95)
 tablet([(-.097,.022),(.097,.022),(.086,-.091),(0,-.141-.017*n),(-.086,-.091)],lambda x,z:.163-.51*abs(x),.094,stock)
 for s in sides:
  arc([(s*.074,.128,.004),(s*.066,.131,-.065),(0,.164,-.122-.017*n)],.008,trim)
 gem(0,.164,-.051,.039,jewel)
 save('greave_'+group+str(n))
for group in ['heavy','medium','light']:
 for n in range(1,5):vestment(group,n)
for n in range(1,5):
 for s in sides:
  if n==1:
   sweep((0,0,0),(s*.044,.034,.057),(s*.121,-.023,.041),.017,trim,.16)
  else:
   for k in range(n-1):
    sweep((0,0,.002),(s*.12,.028,.072-k*.027),(s*(.159-.024*k),-.044,.063+.046*k),.034,trim if k%2==0 else stock,.026,.55)
  if n==4:tip((0,0,.023),(s*.042,0,.213),.047,rimsteel)
 gem(0,.026,.019,.042,inlay)
 for s in sides:
  sweep((0,.027,.046),(s*.047,.048,.036),(s*.037,.041,.002),.008,trim,.51,steps=9,n=12)
 save('diadem_' +str(n))

# Removable badges fastened to the central stone on the breastplate.
for symbol in ["titan","vampirism","mana","fury"]:
 loop(0,.348,.337,.089,.014,trim,28)
 gem(0,.356,.337,.069,jewel)
 for k in range(6):
  a=k*pi/3
  beam((.09*cos(a),.348,.337+.09*sin(a)),(.052*cos(a),.384,.337+.052*sin(a)),.009,trim)
 for s in sides:
  if symbol=="titan":
   tablet([(s*.035,.35),(s*.128,.424),(s*.185,.418),(s*.139,.298),(s*.066,.266)],lambda x,z:.372-.44*abs(x),.059,rimsteel)
   beam((s*.049,.361,.324),(s*.132,.317,.384),.014,trim)
  elif symbol=="vampirism":
   for i in range(3):
    sweep((s*.034,.356,.351),(s*.109,.357,.417-i*.046),(s*(.211-.034*i),.283,.419-.066*i),.031,jewel,.026,.55)
   tip((s*.046,.34,.294),(s*.037,.363,.205),.021,bone)
  elif symbol=="mana":
   for k in range(3):
    x=s*(.033+.041*k)
    sweep((0,.348,.348),(x,.373,.419),(x*1.41,.295,.496-.023*k),.029,jewel,.025,.61)
   sweep((0,.348,.291),(s*.071,.354,.24),(0,.311,.176),.013,trim,.33)
  else:
   for k in range(3):
    x=s*(.042+.043*k)
    sweep((x,.345,.317),(s*.123,.362,.36),(x*1.42,.308,.494-.032*k),.033,jewel,.036,.52)
    tip((x,.344,.339),(x*1.27,.298,.225),.02,trim)
 save("badge_"+symbol)
