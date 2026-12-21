"""Small-scale sculpting for the party, civilians and their profession kits."""
def heritage(race,f,skin,hair):
 if race=='human':
  # Sideburns follow the cheek, shorter wisps at the opposite temple.
  for s in sides:
   for n in range(4):
    x=s*(.198+.014*n)
    sweep((x,.045,.324),(x*1.173,.176,.198),(x*1.06,.116,.119-.018*n if f else .16-.016*n),.031,shade(hair,1.22 if n%2 else .81),.024,.57)
  if f:
   for n in range(5):gem(.24,.079,.238-.025*n,.017,gold)
  else:
   for s in sides:
    for k in range(7):
     x=k*.024;y=.143-.0016*k*k
     sweep((s*x,y,.004),(s*x,y+.032,-.054),(s*x*.79,y-.072,-.092+.007*k),.023,shade(hair,.89 if k%2 else 1.12),.033)
 elif race=='elf':
  for s in sides:
   for k in range(3):
    x=.268+k*.035
    sweep((s*x,.029-.018*k,.151+.017*k),(s*(x+.021),.049-.02*k,.216+.012*k),(s*(x+.108),-.035-.017*k,.268+.021*k),.014,gold,.021,.63)
   if f or s<0:
    loop(s*.278,.027,.093,.037,.006,gold)
    gem(s*.278,.03,.046,.026,mint)
 elif race=='dwarf':
  if f:
   for s in sides:
    for k in range(3):
     cyl(s*.237,.152,.073-k*.011,.072,.009,gold if k!=1 else steel,1,20)
    gem(s*.237,.223,.066,.015,mint)
  else:
   for s in sides:
    sweep((s*.044,.243,.227),(s*.122,.269,.274),(s*.209,.14,.223),.025,shade(hair,.73),.15,.62)
    for k in range(4):
     x=.119+.009*k
     sweep((s*x,.236,.241),(s*(x+.029),.231,.266),(s*(x+.053),.142,.243+.009*k),.012,shade(hair,1.28),.018)
 elif race=='beastman':
  for s in sides:
   for k in range(5):
    x=.118+.021*k
    sweep((s*x,.166,.133-.022*k),(s*(x+.102),.243,.053-.021*k),(s*(x+.133),.139,-.043-.027*k),.045,shade(skin,1.18 if k%2 else .87),.037,.51)
   for k in range(3):
    sweep((s*.091,.349,.089-.011*k),(s*.206,.42,.083-.021*k),(s*.314,.362,.105-.045*k),.004,cream,.048,n=10)
  loop(-.212,.042,.41,.048,.009,gold)
 elif race=='demonkin':
  for s in sides:
   for k in range(3):
    a=.082*k
    sweep((s*(.213+a*.78),-.085-a,.296+a*.7),(s*(.33+a*.35),-.017-a,.324+a),(s*(.358+a*.14),-.134-a*.41,.351+a),.018,gold,.63)
   for k in range(3):gem(s*(.154+.017*k),.19-.018*k,.113+.011*k,.011,'fa93cb')
 elif race=='dragonkin':
  for s in sides:
   for k in range(6):
    x=.108+.012*k
    sweep((s*x,.389-.036*k,.122),(s*(x+.067),.376-.036*k,.133),(s*(x+.096),.282-.042*k,.094-.009*k),.037,shade(skin,.81 if k%2 else 1.31),.019,.48)
   for k in range(3):
    sweep((s*.233,.02,.133-.039*k),(s*.391,-.021,.151-.048*k),(s*.454,-.251,.228-.104*k),.058,shade(skin,1.22 if k%2 else .82),.02,.52)
 elif race=='olongr':
  seam='ffa754' if f else mint
  slab='807590' if f else '52657a'
  for s in sides:
   for k in range(3):
    x=.056+.078*k
    mineral(s*x,.19-.022*k,-.152+.02*k,.067,.202-.022*k,s*.022,shade(slab,.78+.11*k))
   pts=[(s*x,.297-.34*x,z) for x,z in [(.068,.311),(.113,.292),(.116,.266),(.161,.253)]]
   arc(pts,.006,seam)
   beam(pts[1],(s*.17,.239,.324),.004,seam)
 else:raise ValueError(race)

def regalia(job,cloth,trim):
 # Fixed to the coat, clear of the mobile forearm and of the rear vent.
 def tassel(x,y,h,tint):
  for n in range(5):
   sweep((x,y,h),(x+.012*(n-2),y+.033,h-.044),(x+.023*(n-2),y+.008,h-.119+.01*abs(n-2)),.015,tint,.19)
  cyl(x,y,h-.024,.029,.03,gold,1,16)
 def phial(x,y,tint):
  oval(x,y,.067,.04,.044,.061,tint)
  cyl(x,y,.111,.022,.038,gold,1,16)
  cyl(x,y,.145,.017,.016,oak)
 def buckle(x,y,tint):
  box(x,y,.017,.143,.081,.133,dark,.91,1.)
  box(x,y+.011,.083,.15,.092,.057,tint,.87,.9)
  gem(x,y+.057,.083,.019,gold)
 if job=='tank':
  for s in sides:
   for k in range(3):
    x=.043+.058*k
    tablet([(s*(x-.033),.107),(s*(x+.033),.107),(s*(x+.023),-.072),(s*x,-.128),(s*(x-.029),-.058)],lambda x,z:.261-.49*x*x,.047,steel)
    gem(s*x,.264-.49*x*x,.073,.014,gold)
 elif job=='warrior':
  for s in sides:
   for j in range(6):
    x=.033+j*.035
    sweep((s*x,.222-.014*j,.516),(s*x*1.32,.293-.017*j,.464),(s*x*1.31,.221-.012*j,.37+.009*j),.045,cream if j%2 else 'b8865d',.02,.64)
 elif job=='rogue':
  buckle(.156,.174,'815537')
  for i in range(3):phial(-.081-.05*i,.237-.022*i,'8ac56b' if i%2 else 'b05679')
 elif job=='mage':
  for s in sides:
   beam((s*.087,.219,.146),(s*.129,.279,-.089),.008,gold)
   loop(s*.129,.279,-.119,.046,.007,gold)
   gem(s*.129,.279,-.119,.031,ice)
 elif job=='cleric':
  for i in range(13):
   x=(i-6)*.031
   oval(x,.281-1.6*x*x,.011+.096*(x/.186)**2,.019,.019,.019,cream)
  box(0,.285,-.13,.027,.019,.15,gold)
  box(0,.285,-.057,.103,.019,.026,gold)
 elif job=='paladin':
  for s in sides:
   for k in range(4):
    sweep((s*.014,.289,.302-k*.026),(s*.162,.27,.325-k*.026),(s*(.263-.029*k),.154+.018*k,.443-k*.059),.026,edge if k%2 else gold,.022,.57)
 elif job=='ranger':
  buckle(-.133,.203,'466345')
  for j in range(4):
   x=.37+j*.047;z=.71+j*.034
   for s in sides:tip((x-.017,-.36,z-.071),(x+s*.031,-.36,z+.034),.024,red)
 elif job=='monk':
  for s in sides:
   loop(s*.069,.264,.098,.053,.014,red)
   tassel(s*.079,.269,.056,'b72924')
 elif job=='bard':
  for n in range(6):
   x=.04+n*.03
   cyl(x,.254-.009*n,-.101+.02*n,.017,.232-.02*n,cream,1,10)
   cyl(x,.254-.009*n,.083,.019,.013,gold,1,10)
  tassel(-.135,.227,.128,red)
 elif job=='warlock':
  for s in sides:
   for i in range(3):
    x=.053+.049*i
    sweep((s*x,.24-.013*i,.127),(s*x*1.33,.294-.014*i,.026),(s*x,.291-.021*i,-.153+.038*i),.037,bone,.03)
  gem(0,.28,.093,.047,violet)
 elif job=='civil':buckle(.132,.195,oak)
 else:raise ValueError(job)
