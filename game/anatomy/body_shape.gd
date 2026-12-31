extends RefCounted

# Presets are offsets from each race's adult frame. No change to joint lengths.
# muscle, softness, shoulder, waist, pelvis, seat, definition
const MEN=[
 [0,0,0,0,0,0,0],[-.08,-.05,-.05,-.05,-.04,-.04,-.16],
 [.02,-.04,.01,-.05,0,0,.17],[.08,-.025,.04,-.04,.01,.05,.31],
 [.125,0,.06,0,.03,.08,.42],[.105,.075,.07,.07,.06,.09,.08],
 [.015,.095,.025,.08,.055,.06,-.31]]
const WOMEN=[
 [0,0,0,0,0,0,0],[-.075,-.04,-.055,-.05,-.06,-.04,-.1],
 [-.025,-.045,-.02,-.06,-.02,0,.04],[.075,-.025,.04,-.035,.01,.06,.33],
 [.13,0,.06,.01,.035,.075,.47],[0,.015,0,-.074,.08,.115,0],
 [0,.08,.015,0,.095,.15,-.15],[.03,.095,.035,.08,.06,.07,-.32]]
const NAMES=[["Исходное","Худощавое","Подтянутое","Атлетическое","Мускулистое","Массивное","Плотное"],
 ["Исходное","Миниатюрное","Стройное","Атлетическое","Мускулистое","С изгибами","Пышное","Плотное"]]

static func assign(v,job,sex,seed_value):
 var group=[1,2,3,5,6,7 if sex else 6]
 if job in ["tank","warrior","paladin"]:group=[3,4,5,6]
 elif job in ["ranger","monk","rogue"]:group=[1,2,3,4]
 elif job in ["mage","warlock","bard"]:group=[1,2,5,6]
 v[16]=group[posmod(seed_value,group.size())]
 v[17]=[0,2,3,0,4,1,5][posmod(seed_value/11,7)] if sex else 0
 v[18]=posmod(seed_value/19,4) if sex else 0
 v[19]=posmod(seed_value/31,5)

const OFFSET=[0.,-1.,1.]
const BUST_CENTER=[0.,-.056,.079,.014]
const BUST_WIDTH=[.56,.46,.61,.55]
const BUST_HEIGHT=[0.,.024,-.012,-.052]

static func delta(i:int)->float:
 return OFFSET[i]

static func build(p):
 var v=p.v
 var b=(WOMEN if p.female else MEN)[mini(v[16],7 if p.female else 6)]
 p.muscle=clampf(p.muscle+b[0],.82,1.24)
 p.mass=clampf(p.mass+b[1]+.045*delta(v[21]),.86,1.26)
 p.relief=clampf((.54 if p.female else .8)+b[6]+(p.muscle-1.)*1.6+.32*delta(v[20])-(p.mass-1.)*1.3-.08*p.age,.14,1.55)
 p.seat=b[5]+delta(v[26])*.085
 p.thigh=b[0]*.37+.074*delta(v[27])
 return b

# Displace existing section loops before triangulation and normal generation.
static func bell(t:float)->float:
 var w:=maxf(0.,1.-t*t)
 return w*w

static func trunk(p,q:Vector3,u:float,v:float,length:float)->Vector3:
 var t:=q.y/length
 if t<-.13 or t>1.05:return q
 var side:=absf(u)
 var strength:float=p.relief*(.65 if p.race=="olongr" else 1.)
 var ridge:=bell((side-.46)/.51)
 var ribs:=bell((t-.69)/.33)
 q.x*=1.+.055*delta(p.v[23])*ribs
 if v>0.:
  var chest:=bell((t-.73)/.188)
  if p.female:
   var style:int=p.v[18]
   var offset=BUST_CENTER[style]
   var curve=bell((side-.44-offset)/BUST_WIDTH[style])
   q.z+=p.bust*chest*v*(.16*curve-.08*bell(side/.29))
   q.y+=chest*v*curve*(BUST_HEIGHT[style]-.092*(p.bust-.22))
  else:
   q.z+=strength*v*(.058*chest*ridge-.014*bell(side/.16)*ribs)
  var abdomen=bell((t-.412)/.234)
  var blocks=bell((side-.26)/.298)*(.7+.3*cos((t-.438)*46.))
  q.z+=strength*v*abdomen*(.034*blocks+.02*bell((side-.77)/.24)-.009*bell(side/.13))
  q.z+=strength*v*.021*bell((t-.926+.041*side)/.065)*ridge
 else:
  var blade=bell((t-.795)/.21)*bell((side-.56)/.42)
  q.z+=v*strength*(.041*blade-.018*bell(side/.18)*ribs)
  q.z+=v*bell((t-.033)/.19)*(.05+p.seat*.56)*ridge
 return q

# Local limb bulges vanish before either joint. The palm socket stays fixed.
static func limb(q:Vector3,x:float,z:float,radius:float,p,length:float,part:int)->Vector3:
 var t:=-q.y/length
 var gain:float=p.relief*radius
 if part==0:
  q.z+=gain*z*.098*bell((t-(.54 if z>0 else .42))/.31)
  q.x+=gain*x*.066*bell((t-.108)/.24)
 elif part==1:
  q.x+=gain*x*.073*bell((t-.32)/.31)
  q.z+=gain*z*.051*bell((t-.42)/.33)
 else:
  q.z+=gain*minf(0.,z)*.114*bell((t-.365)/.32)
  q.x+=gain*x*.056*bell((t-.39)/.33)
 return q

# Frame width already contributes to limb circumference. Saturate only
# the excess when several breadth controls are raised together.
static func soften_gain(value:float,threshold:float,allowance:float)->float:
 var excess:=maxf(0.,value-threshold)
 return value-excess+excess/(1.+excess/allowance)
