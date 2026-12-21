"""Small facial forms in the head joint's local frame."""
def auricle(s,skin):
 # Helix curls toward the cheek at the lower end.
 def ear(t):
  return (s*(.249+.043*cos(t)+.011*sin(t)),.035+.013*cos(t),.133+.078*sin(t))
 oval(s*.26,.044,.135,.031,.013,.055,shade(skin,.64))
 for k in range(8):
  t=-1.52+k*.624
  sweep(ear(t),ear(t+.312),ear(t+.624),.012,shade(skin,1.09),1,.86,.04,steps=6,n=12)
 sweep((s*.25,.048,.095),(s*.279,.076,.133),(s*.252,.048,.17),.009,skin,.38)
 oval(s*.242,.054,.116,.013,.012,.02,skin)

def lips(shape,skin,f):
 # Contours share the same mouth corners and fold into the cheek.
 for s in sides:
  def p(x,z,d):return (s*x,shape(x,z)+d,z)
  sweep(p(0,.044,.005),p(.022,.058,.013),p(.069,.051,.001),.009,shade(skin,.82),.11,.76)
  sweep(p(0,.027,.005),p(.037,.026,.015),p(.068,.05,.001),.011 if f else .009,skin,.09,.75)
  sweep(p(0,.038,.015),p(.041,.032,.02),p(.07,.053,.001),.006,'3a192c',.41,.84)
  sweep(p(.003,.027,.016),p(.016,.027,.018),p(.032,.032,.015),.0035,shade(skin,1.25),.18)
  sweep(p(0,.01,.002),p(.023,.011,.003),p(.039,.02,.001),.004,shade(skin,.72),.2)

def muzzle():
 oval(0,.313,.021,.113,.083,.051,'b09b91')
 for s in sides:
  oval(s*.051,.338,.076,.081,.071,.053,cream)
  sweep((0,.41,.044),(s*.056,.412,.009),(s*.127,.326,.047),.01,'271829',.29)
  sweep((s*.012,.419,.126),(s*.048,.451,.15),(s*.063,.397,.12),.009,'43354b',.34)
  for j in range(3):
   oval(s*(.055+.021*j),.408-.005*j,.073+.015*(j%2),.005,.004,.005,'7c6059')
 sweep((0,.414,.11),(0,.412,.069),(0,.41,.044),.006,'2e2031',.84)

def drake_inlays(length,width,skin):
 for s in sides:
  for i in range(6):
   y=(.223+.05*i)*length
   z=[.221,.199,.182,.174,.166,.174][i]
   x=s*width*(.096-.004*i)
   sweep((x,y-.025,z-.019),(x*1.14,y,z+.012),(x*.87,y+.041,z-.019),.023,shade(skin,1.13 if i%2 else .86),.27,.55)
  sweep((s*width*.071,.528*length,.159),(s*width*.107,.556*length,.198),(s*width*.137,.49*length,.144),.012,shade(skin,1.28),.48)
  for i in range(4):
   y=(.22+i*.056)*length
   x=s*width*(.156-i*.01)
   sweep((x,y,.039),(x*1.08,y+.03,-.013),(x*.66,y+.055,-.032),.019,'c68449',.15,.62)

def brow_band(pos,base,trim,thickness):
 # Continuous rolled edges, recessed central stripe, closed end caps.
 profile=[(-.65,-.69),(-.39,-.96),(.27,-1),(.73,-.94),(.88,-.77),(.82,-.63),(.76,-.57),(.89,-.39),(1,0),(.89,.39),(.76,.57),(.82,.63),(.88,.77),(.73,.94),(.27,1),(-.39,.96),(-.65,.69)]
 sections=[]
 for k in range(81):
  row=[]
  for d,h in profile:
   x,y,z=pos(k/40-1,.039*h,d*thickness)
   row.append((x,-y,z))
  sections.append(row)
 start=len(C)
 rings(sections,base)
 for k in range(80):
  for j in (2,3,4,11,12,13):
   C[start+1+k*len(profile)+j]=trim
