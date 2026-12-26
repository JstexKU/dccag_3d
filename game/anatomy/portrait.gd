extends "res://anatomy/facets.gd"
# The origin is at the chin. Hair, ears and horns share the same cranial landmarks.
var p
var dragon
var beast
var stone
var dwarf
var demon
var skin
var light
var shade
var ink
var hair
var w
var snout
var socket

func _init(design):
 p=design
 dragon=p.race=="dragonkin"
 beast=p.race=="beastman"
 stone=p.race=="olongr"
 dwarf=p.race=="dwarf"
 demon=p.race=="demonkin"
 skin=p.skin
 light=p.light
 shade=p.shade
 ink=p.ink
 hair=p.hair
 if dwarf and p.beard==1:
  hair=hair.lerp([hair,Color("d9d4c8").srgb_to_linear(),Color("914232").srgb_to_linear(),Color("cedcef").srgb_to_linear()][p.v[5]],.48)
 w=p.skull
 snout=(.927 if dragon else [.704,.524,.726,.548][p.ear])*[1.,.945,1.043,1.07][p.v[11]]
 socket=.52 if dragon else (.49 if beast else .478)

func head():
 if p.shared_anatomy:
  var face=preload("res://anatomy/elf_face.gd") if p.elf else preload("res://anatomy/humanoid_face.gd")
  face.new(self,p).build()
  return finish()
 var j=p.jaw
 var q=.078 if dragon else (.045 if beast else 0.)
 # Narrow chin, angle of mandible, zygomatic arch, orbital recess, brow and vault.
 loft([[0.,j*.49,.14,.204+q],[.057,j*.78,.24,.125+q],[.144,j,.307,.041+q],
  [.262,w*.929,.393,-.03+q],[.37,w*1.013,.435,-.055+q],[socket,w*.971,.426,-.077+q],
  [socket+.088,w*1.014,.455,-.062+q],[.705,w*.996,.448,-.065],
  [.849,w*.86,.395,-.075],[.948,w*.57,.276,-.07],[1.,w*.225,.104,-.055]],
  [shade,skin,skin,skin,skin,shade.lerp(skin,.6),skin,skin,skin,skin,skin],16,.72 if stone or dwarf else .857)
 # Paint the exposed face before adding eyes, teeth and hair.
 if p.v[5]==3 and (stone or beast or dragon):
  for i in vertices.size():
   var v=vertices[i]
   if v.z<.02:continue
   if beast and absf(v.y-socket)<.13 and absf(v.x)>.08:
    colours[i]=skin.lerp(ink,.78)
   elif stone and v.y>.14:
    colours[i]=skin.lerp(Color("ad4831").srgb_to_linear(),.35+.32*sin(28.*v.y+12.*v.x))
   elif dragon and v.y>.29 and v.y<.85 and absf(v.x)>.07:
    colours[i]=light.lerp(hair,.63) if i%7<2 else shade
 if beast or dragon:muzzle()
 else:human_features()
 for s in [-1,1]:
  orbit(s,q)
  if dragon:plates(s)
  elif stone:crags(s)
  else:ear(s)
  if beast:ruff(s)
  if demon:lock(Vector3(.255*s,.333,.304),Vector3(.34*s,.374,.249),Vector3(.33*s,.434,.153),.04,shade)
  if p.v[5]!=0:marks(s)
 return finish()

func orbit(s,q):
 var shape=p.v[12]
 var large=dragon or beast or stone
 var y=socket
 var a=w*(.505 if dragon else .412)
 var b=(.116 if large else (.097 if not p.female else .101))*w/.39
 var h=(.041 if large else (.031 if not p.female else .035))*[1.,1.,.76,1.22][shape]
 var z=.381+q-(.007 if dragon else 0.)
 var slant=(.037 if dragon else (.015 if demon or beast else .004))+[0.,.016,-.009,-.007][shape]
 var sockets=ink if stone else shade.lerp(ink,.55)
 var white=p.eye.darkened(.32) if large or demon else Color("d8caba").srgb_to_linear()
 var pupil=ink if not stone else p.eye.lightened(.5)
 var center=Vector3(a*s,y,z)
 var right=Vector3(s,slant/b,-.34 if not dragon else -.47)
 var up=Vector3.UP
 var dark=hair.darkened(.5).lerp(ink,.4)
 zone=Vector2(1.,y)
 for n in 2:
  var k=1.27 if n==0 else 1.
  var pts=[]
  for t in [[-1.,-.16],[-.50,.88],[.28,1.],[1.,.15],[.58,-.58],[-.16,-.87]]:
   pts.append(center+right*t[0]*b*k+up*t[1]*h*k+Vector3.BACK*(n*.006-.014*absf(t[0])))
  shield(pts,center+Vector3.BACK*(.009+n*.01),sockets if n==0 else white)
 for n in 2:
  var radius=h*(1.043 if n==0 else (.185 if dragon or demon or p.feline else .425))
  var height=h*(.968 if n==0 else (.804 if dragon or demon or p.feline else .487))
  var anchor=center+Vector3.BACK*(.021+.006*n)
  var ring=[]
  for k in 10:ring.append(anchor+right*radius*sin(k*TAU/10)+up*height*cos(k*TAU/10))
  shield(ring,anchor+Vector3.BACK*.003,p.eye if n==0 else pupil)
 var glint=center+Vector3.BACK*.033+up*h*.43-right*.012*s
 shield([glint-Vector3.RIGHT*.009,glint+up*.009,glint+Vector3.RIGHT*.009,glint-up*.009],glint+Vector3.BACK*.002,Color.WHITE)
 zone=Vector2.ZERO
 # The brow and cheek planes converge at the temple.
 var root=Vector3(s*.044,y+.077,z+.018)
 var apex=Vector3(s*(a+.037),y+.085+slant,z-.007)
 var end=Vector3(s*w*.957,y+.065+slant,.165+q)
 var thick=.068 if dwarf or large else (.033 if p.female else .048)
 sweep([root,apex,end],[thick*.69,thick,.021],skin if not stone else light,.83,6,Vector3.BACK)
 if not large:
  sweep([root+Vector3(.008*s,.002,.029),apex+Vector3(0.,-.005,thick*.82),Vector3(s*w*.81,y+.049+slant,.271+q)],
   [thick*.397,thick*.455,.005],dark,.64,5)
 var cheek=Vector3(s*w*.65,.35,.328+q)
 shield([Vector3(s*.093,.393,.362+q),Vector3(s*w*.78,.427,.284+q),Vector3(s*w*.997,.353,.108+q),
  Vector3(s*w*.8,.245,.201+q),Vector3(s*.156,.261,.335+q)],cheek,skin.lerp(light,.13 if not stone else .5))
 if p.age or dwarf:
  lock(Vector3(s*.154,y-.068,z-.011),Vector3(s*.224,y-.084,.351+q),Vector3(s*.315,y-.044,.282+q),.009,shade)

func human_features():
 var nose=p.v[11]
 var b=(.099 if dwarf else (.063 if p.female else .074))*[1.,.79,1.29,1.03][nose]
 var tip=.5+(.06 if dwarf else 0.)+(.034 if nose==3 else 0.)-(.024 if p.female else 0.)
 loft([[.258,b*.44,.054,.375],[.289,b,.5*(tip-.316),.5*(tip+.316)],
  [.327,b*.741,.5*(tip-.318),.5*(tip+.318)],[.415,b*.565,.092+.024*int(nose==3),.375],
  [.52,b*.64,.059,.353],[.603,b*1.07,.041,.354]],skin,8,.761)
 for s in [-1,1]:
  var x=s*b*.72
  oval(Vector3(x,.284,.394),Vector3(.038,.03,.046),skin,7)
  shield([Vector3(x,.268,.442),Vector3(x+s*.022,.27,.427),Vector3(x-s*.015,.259,.425)],Vector3(x,.262,.438),shade.darkened(.35))
  if p.age>0:
   lock(Vector3(x,.28,.414),Vector3(.112*s,.209,.347),Vector3(.15*s,.102,.329),.007*p.age,shade)
 var lip=skin.lerp(Color("983d42").srgb_to_linear(),.54 if p.female else .24)
 if stone:lip=shade
 var span=.155 if dwarf or stone else .125
 var h=.174
 for s in [-1,1]:
  var l=Vector3(span*s,h,.332)
  var m=Vector3(0,h,.391)
  var r=Vector3(s*.052,h+.009,.39)
  shield([m,Vector3(0,h+.016,.375),Vector3(.04*s,h+.033,.372),l],r,lip)
  shield([m,l,Vector3(.037*s,h-.034,.371),Vector3(0,h-.031,.366)],Vector3(.036*s,h-.016,.39),lip.lerp(light,.25))
  sweep([m+Vector3.BACK*.004,r+Vector3(0,-.006,.003),l],[.005,.006,.003],ink,.77,4)
 if p.age==2:
  for i in 2:
   sweep([Vector3(-.171,.653+i*.044,.35),Vector3(.0,.646+i*.044,.39),Vector3(.167,.655+i*.044,.353)],[.002,.007,.002],shade,.54,4)

func muzzle():
 var x=(.219 if dragon else (.175 if p.feline else .152))*[1.,.846,1.13,1.][p.v[11]]
 var front=snout
 var lower=light if not dragon else light.lerp(skin,.35)
 # Independent jaw hinge and undercut between upper and lower arcades.
 sweep([Vector3(0,.224,.061),Vector3(0,.164,.339),Vector3(0,.17,front-.087),Vector3(0,.195,front-.018)],
  [p.jaw,p.jaw*.855,x*.916,x*.651],lower,.566,10,Vector3.UP)
 sweep([Vector3(0,.255,.241),Vector3(0,.231,front-.102),Vector3(0,.236,front-.024)],
  [p.jaw*1.05,x*1.015,x*.822],ink,.182,10,Vector3.UP)
 sweep([Vector3(0,.345,.149),Vector3(0,.356,.395),Vector3(0,.326,front-.093),Vector3(0,.345,front)],
  [w*.808,x*1.21,x,x*.904],skin,.682,10,Vector3.UP)
 for s in [-1,1]:
  if beast:
   oval(Vector3(s*x*.453,.285,front-.026),Vector3(x*.682,.087,.08),light)
   for i in 3:oval(Vector3(s*(.055+i*.024),.301-.016*i,front+.05-.012*i),Vector3.ONE*.008,shade,5)
  else:
   oval(Vector3(s*x*.66,.405,front-.036),Vector3(.059,.045,.052),shade,7)
   oval(Vector3(s*x*.69,.424,front-.009),Vector3(.036,.024,.036),ink,6)
   sweep([Vector3(s*x,.266,front-.104),Vector3(s*x*.93,.168,front-.079)],[.025,.003],Color("f8eaca").srgb_to_linear(),1.,6)
   for i in 3:lock(Vector3(.13*s,.163,.296+.102*i),Vector3(.166*s,.068,.271+.102*i),Vector3(.156*s,.032,.17+.111*i),.071,lower)
 if beast:
  loft([[.276,.021,.022,front+.039],[.346,.105,.067,front+.024],[.387,.09,.049,front+.009]],ink,8,.756)

func plates(s):
 for i in 3:
  var x=w*s
  var a=Vector3(x*.72,.284+i*.109,.354-.044*i)
  var b=Vector3(x*1.09,.292+i*.147,.021)
  var c=Vector3(x*(1.231+i*.044),.184+i*.196,-.285-i*.06)
  lock(a,b,c,.127-i*.012,light.lerp(skin,.36+i*.16),.628,Vector3.RIGHT)
 for i in 3:lock(Vector3(s*.123,.373,.319+.12*i),Vector3(s*.133,.527-.023*i,.355+.12*i),Vector3(s*.09,.492-.028*i,.21+.115*i),.077,skin.lerp(light,.26),.64,Vector3.UP)

func crags(s):
 for i in 3:
  var y=.046+.125*i
  shield([Vector3(s*.051,y,.367),Vector3(s*.172,y+.138,.382),Vector3(s*w*.943,y+.195,.169),
   Vector3(s*w*.874,y+.055,.186),Vector3(s*.19,y-.017,.323)],Vector3(s*.26,y+.05,.347),skin.lerp(light,.43 if i==1 else .126))
 var vein=hair.lerp(p.eye,.52)
 sweep([Vector3(s*.09,.76,.378),Vector3(s*.146,.642,.369),Vector3(s*.108,.605,.405),Vector3(s*.17,.552,.398)],[.004,.012,.007,.004],vein,.48,5)

func ear(s):
 if beast:
  var tall=[.43,.326,.537,.312][p.ear]*[1.,.817,1.124,.962 if s==1 else .628][p.v[14]]
  var reach=[.122,.185,.098,.208][p.ear]
  var a=Vector3(s*w*.396,.787,.154)
  var b=Vector3(s*(w+.067),.711,.062)
  var c=Vector3(s*(w+reach),.847+tall,-.045)
  var m=Vector3(s*w*.942,.912,.149)
  shield([a,b,c],m,skin)
  shield([a,b,c],Vector3(w*s*.914,.892,-.246),shade,Vector3.FORWARD)
  shield([a.lerp(m,.26),b.lerp(m,.26),c.lerp(m,.238)],m+Vector3.BACK*.009,shade.lerp(ink,.42))
  lock(b,m,c,.041,hair)
  if p.ear==3:lock(c-Vector3.UP*.097,c,c+Vector3(.059*s,.157,-.025),.044,hair)
  return
 var reach=.118
 var lift=.065
 if demon:reach=.228;lift=.143
 elif dwarf:reach=.144;lift=.069
 var tip=Vector3(s*(w+reach),.482+lift,-.092)
 var root=Vector3(s*w*.831,.356,-.008)
 var lobe=Vector3(s*(w+.039),.31,.044)
 var upper=Vector3(s*w*.872,.549,.049)
 var rim=Vector3(s*(w+reach*.911),.431+lift,.008) if not demon else tip.lerp(lobe,.26)
 var loop=[root,lobe,rim,tip,upper] if demon else [root,lobe,Vector3(s*(w+.104),.401,.037),tip,Vector3(s*(w+.054),.573,.018),upper]
 var c=Vector3(s*(w+.042),.447,.086)
 shield(loop,c,skin)
 shield(loop,c-Vector3.BACK*.181,shade,Vector3.FORWARD)
 var inner=[]
 for a in loop:inner.append(a.lerp(c,.31)+Vector3.BACK*.005)
 shield(inner,c+Vector3.BACK*.008,shade)
 sweep([lobe,Vector3(s*(w+.052),.453,.109),tip],[.032,.023,.002],light,.59,6)

func ruff(s):
 for i in 4:
  var a=Vector3(s*w*.755,.452-i*.085,.196)
  lock(a,a+Vector3(s*.176,-.04,-.125),a+Vector3(s*(.267-.048*i),-.125-i*.036,-.338),.112,skin if i<2 else light,.69,Vector3.RIGHT)

func marks(s):
 var mark=p.v[5]
 if dwarf:return
 if stone or dragon or beast:
  if mark==3:return
  for i in 3:
   var a=Vector3(s*(.16+.053*i),.723,.369-.026*i)
   lock(a,a+Vector3(s*.057,.058,-.025),a+Vector3(s*.107,.075,-.094),.031 if mark!=2 else .017,hair if stone else shade)
  return
 if demon and mark==2:
  var ember=Color("ff993d").srgb_to_linear()
  for i in 3:
   var base=Vector3(s*(.139+.044*i),.335,.385-.019*i)
   lock(base,base+Vector3(.028*s,.052,.004),base+Vector3(.019*s,.109-.019*i,-.012),.023,ember)
  return
 var col=shade if mark==1 else skin.lerp(Color("913733").srgb_to_linear(),.59)
 for i in 3:
  var a=Vector3(s*(.137+.048*i),.361+.008*(i%2),.38-.016*i)
  if mark==1:oval(a,Vector3.ONE*(.005+i*.001),col,5)
  else:lock(a,a+Vector3(s*.021,-.039,-.005),a+Vector3(s*.03,-.104+.019*i,-.041),.016,col)

func crown(covered=false,armored=false):
 if p.shared_anatomy:
  var hair_type=preload("res://anatomy/elf_hair.gd") if p.elf else preload("res://anatomy/humanoid_hair.gd")
  var style=hair_type.new(self,p)
  if p.elf:style.armored=armored
  if not covered:style.build()
  if p.beard in [2,3] or (p.beard==0 and p.age>0 and not p.elf):style.beard()
  return null if vertices.is_empty() else finish()
 if dragon or demon:horns(covered)
 if dragon or stone:
  spires(covered)
 elif p.cut!=15:
  locks(covered)
 if p.beard!=1 and (dwarf or p.beard!=0 or p.age>0):whiskers()
 if vertices.is_empty():return null
 return finish()

func horns(covered):
 var style=p.ear
 var base=hair if dragon else Color("42303a").srgb_to_linear()
 var end=base.lerp(Color("d4b28b").srgb_to_linear(),.65 if dragon else .31)
 var scale=[1.,.71,1.18,1.][p.v[14]]*(.79 if covered else 1.)
 for s in [-1,1]:
  var origin=Vector3(s*w*.796,.803,.167 if demon else .033)
  var path=[origin]
  var radii=[.131]
  var colors=[skin]
  var points=[
   [[.159,.062,-.064],[.298,.091,-.225],[.38,.006,-.392],[.435,-.149,-.405],[.472,-.215,-.268],[.46,-.156,-.113]],
   [[.101,.062,-.117],[.19,.126,-.326],[.3,.19,-.453],[.395,.247,-.594],[.419,.341,-.698],[.425,.425,-.757]],
   [[.054,.116,-.037],[.115,.233,-.09],[.091,.342,-.158],[.04,.418,-.183],[.031,.528,-.156],[.057,.601,-.132]],
   [[.107,.046,-.093],[.226,.075,-.222],[.27,.086,-.412],[.213,.138,-.68],[.147,.203,-.882],[.07,.277,-1.03]]][(style+int(dragon))%4]
  for i in points.size():
   var a=points[i]
   if p.v[14]==3 and s==1 and i==3:break
   path.append(origin+Vector3(s*a[0],a[1],a[2])*scale)
   radii.append([.151,.13,.099,.075,.038,.004][i]*sqrt(scale))
   colors.append(base.lerp(end,(i/5.)**2))
  sweep(path,radii,colors,.91,9,Vector3.UP)
  for i in range(1,mini(4,path.size()-1)):
   sweep([path[i].lerp(path[i-1],.18),path[i],path[i].lerp(path[i+1],.16)],
    [radii[i],radii[i]*1.09,radii[i]*.93],base.lerp(end,.29),.91,9,Vector3.UP)

func spires(covered):
 var cut=p.cut
 if stone:loft([[.743,w*.979,.444,-.056],[.9,w*.816,.383,-.108],[1.031,w*.383,.178,-.127]],shade,10,.68)
 if cut==15:return
 var tall=[.234,.09,.401,.26][p.ear]*(.389 if covered else 1.)*[1.,.616,1.34,.901][p.v[14]]
 var count=5+2*(cut%4)
 for i in count:
  var u=2.*i/(count-1)-1.
  var x=u*w*.941
  var base=Vector3(x,.898-.221*u*u,.094-.19*u*u)
  var spread=u*(.115+.063*(cut%4))+.09*int(p.ear==3)
  var length=(tall+.093*(cut/4))*(.866+.253*cos(i*4.+cut))*(1.-absf(u)*.46)
  var end=base+Vector3(spread,.149+length,-.332-(.273 if dragon else .039)-.089*(cut%3))
  if p.v[14]==3 and i==1:end=base.lerp(end,.655)
  var tint=hair.lerp(skin,.48 if dragon else .182)
  sweep([base,base.lerp(end,.44)+Vector3.UP*.1,base.lerp(end,.783),end],[.119,.133,.079,.004],[shade,tint,tint.lightened(.08),tint],1.,5,Vector3.UP)
 for s in [-1,1]:
  for i in 3:
   var a=Vector3(s*w*.833,.595-i*.065,-.123)
   lock(a,a+Vector3(s*.163,.085,-.205),a+Vector3(s*.162,-.153,-.485),.146,shade.lerp(hair,i*.157),.526,Vector3.RIGHT)

func braid(start,delta,radius):
 for i in 7:
  var a=start+delta*i/7.
  var b=start+delta*(i+1)/7.
  var x=Vector3.RIGHT*(1. if i%2 else -1.)*radius*.54
  var r=radius*(1.-.051*i)
  sweep([a-x,a.lerp(b,.453),b+x],[r*.71,r,r*.65],hair.lerp(ink,.133*(i%2)),.742,6)
 var tip=start+delta
 sweep([tip,tip+Vector3.DOWN*.06],[radius*.76,radius*.665],p.seam,.855,7)
 lock(tip+Vector3.DOWN*.039,tip+Vector3.DOWN*.134,tip+Vector3(.028,-.243,.01),radius*.835,hair)

func locks(covered):
 var cut=p.cut
 var short=cut in [1,3,7,10] or (cut==0 and (beast or not p.female))
 var long_hair=(not short and cut not in [2,5,6,11,13]) and not covered
 var length=.212 if short or covered else (1.09 if long_hair else .463)
 var dark=hair.lerp(ink,.255)
 var shine=hair.lerp(Color("dec4a5").srgb_to_linear(),.073)
 var recess=.041*p.age
 loft([[.581,w*.978,.316,-.203],[.745+recess,w*1.082,.481,-.086],
  [.914,w*.956,.423,-.098],[1.025,w*.609,.296,-.102],[1.06,w*.182,.117,-.098]],dark,14)
 # Large grouped locks sit behind the ears. Preserve the full ear root.
 for i in 11:
  var t=(i-5)*.259
  var u=sin(t)
  var z=-cos(t)
  var x=u*(w+.034)
  var j=float(i%3)
  var root=Vector3(.5*x,.952,.29*z-.137)
  var m=Vector3(x*1.038,.674,.472*z-.131)
  var fall=Vector3(x*(1.12-.33*j)+.097*sin(3*i),.494-length*(.66+.172*j),.451*z-.03+.132*sin(i*1.74))
  var color=[hair,dark,hair,shine][i%4]
  sweep([root,m,fall.lerp(m,.414)+Vector3(.027*cos(i),0.,-.055),fall],[.099,.137,.103,.005],color,.667,7,Vector3(u,0,z))
 if covered:return
 for s in [-1,1]:
  var side=Vector3(s*w,.697,.166)
  if cut not in [7,10] and not (cut==14 and s==1):
   lock(side+Vector3(-s*.114,.215,-.024),side+Vector3(s*.071,-.034,.095),side+Vector3(-s*.054,-(.343 if short else .601),.062),.099,hair,.71,Vector3.RIGHT)
  if cut==5:braid(Vector3(w*s*.95,.42,-.237),Vector3(s*.063,-.818,.455),.106)
  if cut==12:
   for j in 6:
    var t=(j+.37)*.3
    oval(Vector3(w*s*sin(t),.877-.1*sin(t),.442*cos(t)-.05),Vector3(.086,.098,.094),hair.lerp(dark,(j%2)*.752),6)
 if cut==2 or (dwarf and p.female and cut==0):braid(Vector3(0,.691,-.506),Vector3(0,-1.168,-.147),.143)
 if dwarf and p.female and p.ear>0:
  for s in [-1,1]:
   if p.ear==3 and s==1:continue
   braid(Vector3(s*w*.859,.545,.09),Vector3(.037*s,-.894,.303),.094 if p.ear==1 else .135)
 if cut==6:oval(Vector3(0,.948,-.538),Vector3(.261,.239,.257),hair,10)
 if cut==4:
  for s in [-1,1]:
   for i in 4:
    var a=Vector3(w*.67*s,.822,-.22+i*.099)
    lock(a,a+Vector3(s*(.299+.044*i),-.295,.058),a+Vector3(.197*s,-1.035+i*.105,.195),.169,hair.lerp(dark,i*.16))
 if cut==11:
  for i in 6:lock(Vector3(0,.924,-.419),Vector3(.04*sin(i),1.145,-1.),Vector3(.134*sin(i),-.115+.084*i,-.79+.085*cos(i)),.152,hair)
 var fringe=.115 if cut==9 else (.054 if cut==8 else 0.)
 for i in 7:
  var u=(i-3)/3.
  var a=w*u
  var drift=.179 if cut in [3,10,14] else (.008 if cut==9 else -.155+.05*u)
  var low=.705-.062*u*u+.091*sin(4*i+1)+recess-fringe
  if cut==3 or short:low+=.063
  if cut==4 or cut==14:low-=.094*u
  var crest=.225 if cut==7 else (.018 if cut==1 else .064)
  var root=Vector3(a*.61-drift*.88,.962+crest*(1.-u*u),-.251)
  var mid=Vector3(a*.828-drift*.453,.963-.158*u*u+crest+.023*sin(i*4.),.153-.119*u*u)
  var next=Vector3(a*.96+drift*.135,.852-.111*u*u,.404-.165*u*u+.029*sin(4*i))
  var tip=Vector3(a+drift,low,.446-.179*pow(u+drift,2))
  sweep([root,mid,next,tip],[.098,.124,.106,.007],[dark,hair,shine if i%3==0 else hair,hair],.652,7)
 if cut in [0,4,8,13,14] and not short:
  for s in [-1,1]:
   for i in 3:
    var a=Vector3(s*(.19+i*.045),.942-i*.03,.223-.121*i)
    var b=Vector3(s*(w+.092+.032*i),.498,.231-.22*i)
    var end=Vector3(s*(w-.094+.067*i),.168-.131*i-(.128 if cut!=13 else 0.),.219-.137*i)
    lock(a,b,end,.09,hair.lerp(shine,.459 if i==1 else .159),.67,Vector3.RIGHT)
 if cut==7:
  for i in 5:lock(Vector3(0,.9,.245-.169*i),Vector3(0,1.338,.27-.16*i),Vector3(0,1.303,.042-.186*i),.141,hair)
 if cut==8:
  for s in [-1,1]:
   for i in 3:
    var a=Vector3(w*s,.639,-.12*i)
    sweep([a,a+Vector3(.128*s,-.394,.166),a+Vector3(.035*s,-.709,.324),a+Vector3(.136*s,-.998,.387)],[.108,.125,.095,.006],hair,.728,7,Vector3.RIGHT)

func whiskers():
 var length=(.621 if dwarf else .328)*(.682 if p.beard==2 else 1.)*[1.,1.16,.89,1.07][p.ear]
 var color=hair
 if dwarf:color=hair.lerp([hair,Color("d9d4c8").srgb_to_linear(),Color("914232").srgb_to_linear(),Color("cedcef").srgb_to_linear()][p.v[5]],.48)
 loft([[-length*.713,w*.324,.116,.375],[-length*.351,w*.748,.257,.244],[.035,w*.973,.325,.098],[.147,w*.873,.246,.136]],color.darkened(.21),12)
 for i in 9:
  var u=(i-4.)/4.
  var x=w*.905*u
  var a=Vector3(x,.126+.247*u*u,.373-.267*u*u)
  var b=Vector3(x*1.096,-.09,.575-.231*u*u)
  var end=Vector3(x*(.26 if p.beard==2 else .714),-length*(1.-.589*u*u+.147*cos(i*3.)),.41-.146*u*u)
  if dwarf:
   if p.ear==1:end.x*=.614
   if p.ear==2:end.x*=1.294
   if p.ear==3:end.x+=.152
  lock(a,b,end,.102,color if i%3 else color.darkened(.212),.734)
 for s in [-1,1]:
  lock(Vector3(s*.008,.231,.41),Vector3(s*.154,.243,.53),Vector3(s*.367,.058,.396),.088,color)
  if p.beard==3:braid(Vector3(.171*s,.05,.444),Vector3(s*.061,-length,.116),.078)
