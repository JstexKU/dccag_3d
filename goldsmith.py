"""Ornamental metalwork. Local +Y faces out, Z follows the handle."""
def binding(x,y,lo,hi,r):
 # Rolled end collars and crossed seams lock the leather at both ends.
 for z in [lo+.021,hi-.021]:
  for i in range(8):
   a=i*pi/4
   oval(x+1.23*r*cos(a),y+1.23*r*sin(a),z,.008,.008,.008,gold,6)
 # One helical leather ribbon. The inner return penetrates the wooden grip.
 turns=7
 step=(hi-lo-.056)/turns
 profile=[(-.47,.94),(-.47,1.025),(-.35,1.112),(-.25,1.122),(.32,1.084),(.48,1.046),(.48,.94)]
 rows=[]
 for j in range(32*turns+1):
  a=j*pi/16
  z=lo+.028+step*j/32
  rows.append([(x+r*d*cos(a),-y+r*d*sin(a),z+u*step) for u,d in profile])
 start=len(C)
 rings(rows,oak)
 for j in range(32*turns):
  for k,col in [(1,'593143'),(2,'d78a44'),(5,dark)]:
   C[start+1+j*len(profile)+k]=col
 for z in [lo+.023,hi-.029]:
  cyl(x,y,z,r*1.35,.012,steel,1,16)

def sword_mount(x,y,z,w):
 for s in sides:
  sweep((x,y+.018*s,z-.039),(x,y+.113*s,z-.015),(x,y+.073*s,z+.069),.044,steel,.31,.83)
  for k in range(3):
   u=.072+.032*k
   oval(x+s*u,y+.032,z-.013+.096*(k/4)**2,.013,.012,.013,gold)
 # Broad shoulders of the guard sink into the ricasso, even on narrow rapiers.
 for s in sides:
  sweep((x+s*.04,y,z-.013),(x+s*.16,y,z-.089),(x+s*.238,y,z+.087),.032,steel,.24,.68)
  for face in sides:
   sweep((x+s*.032,y+face*.032,z),(x+s*.138,y+face*.054,z-.045),(x+s*.21,y+face*.021,z+.049),.013,edge,.24,.63)
   sweep((x,y+face*.043,z+.031),(x+s*w*.55,y+face*.048,z+.074),(x+s*w*.7,y+face*.016,z+.143),.014,gold,.12)
 # Coin pommel on the tang with two inset faces.
 oval(x,y,z-.357,.086,.05,.077,steel)
 for face in sides:
  oval(x,y+face*.041,z-.357,.062,.025,.057,gold)
  gem(x,y+face*.061,z-.357,.036,'28baba')

def bow_back(h,s):
 # Same quadratic centreline as the limb, with a bright belly and a dark back.
 for sign in sides:
  rows=[]
  for j in range(41):
   t=.14+j*.83/40
   y=.326*t*(1-t)-.27*t*t
   z=h*s*(1.24*t*(1-t)+t*t)
   r=.054*(1-.56*t+.08*sin(pi*t))
   rows.append([(r*u,-y-sign*r*v,z) for u,v in [(-.39,.5),(-.35,.99),(0,1.16),(.35,.99),(.39,.5)]])
  rings(rows,rimsteel if sign==1 else oak)
 # Serving at the string nock.
 for k in range(3):cyl(0,-.27,s*(h-.066-.019*k)-.006,.015,.013,trim,1,10)

def staff_cage(low,high):
 for j in range(4):
  a=pi*.5*j
  def p(t,r):return (r*cos(a+t),r*sin(a+t),low+t*(high-low))
  sweep(p(0,.044),p(.5,.103),p(1,.044),.015,trim,.84,.72,.24,18,14)

def binding_spine():
 oval(-.195,.194,0,.041,.096,.3,oak)
 for k in range(-2,3):
  z=k*.099
  sweep((-.19,.124,z),(-.31,.184,z),(-.19,.269,z),.015,trim,.91)
 for j in range(7):
  y=.148+j*.015
  beam((.192,y,-.261),(.192,y,.261),.004,'b48a63')
 for s in sides:
  sweep((s*.19,.288,-.23),(s*.133,.315,0),(s*.19,.288,.23),.012,trim,.86)
  gem(s*.17,.3,0,.026,jewel)

def culet(group,n):
 # Distinct lamellar skirt, leather tabs and folded fabric around the waist.
 for s in sides:
  for j in range(3):
   x=s*(.038+j*.071)
   z=.15+.016*j
   def skin(a,b):return .272-a*a*.93+.08*(.15-b)
   if group=='heavy':
    verts=[(x-.039,z),(x+.039,z),(x+.034,z-.077),(x,z-.105),(x-.034,z-.077)]
    tablet(verts,skin,.074,stock if j!=1 else rimsteel)
    arc([(a,skin(a,b)+.002,b) for a,b in verts[2:]],.006,trim)
    gem(x,skin(x,z)+.002,z-.023,.012,trim)
   elif group=='medium':
    sweep((x,.212,z+.043),(x*1.15,skin(x,z)+.061,z-.012),(x*1.2,.213,z-.104),.031,oak,.77,.57)
    gem(x*1.08,skin(x,z)+.009,z-.011,.022,trim)
   else:
    sweep((x,.224,z+.047),(x*1.24,skin(x,z)+.068,z-.067),(x*1.15,.202,z-.17-.016*n),.027,stock,.43,.64)
    sweep((x,.235,z+.04),(x*1.24,skin(x,z)+.103,z-.067),(x*1.15,.21,z-.17-.016*n),.007,trim,.46)

def cuirass(group,n):
 # A rolled edge around a curved breastplate. Each strip runs from waist to clavicle.
 sections=[]
 for k in range(49):
  u=(k-24)/24
  x=u*.224
  top=.401+.089*abs(u)**1.4
  bottom=.099+.019*u*u
  row=[]
  for t,d in [(0,-.013),(.025,.002),(.065,.004),(.085,-.002),(.34,0),(.68,0),(.94,0),(.966,.009),(1,-.002),(.98,-.051),(.62,-.062),(.22,-.056),(.02,-.048)]:
   z=bottom+t*(top-bottom)
   y=.26-1.28*x*x+.011*sin(18*z)+d
   row.append((x,-y,z))
  sections.append(row)
 start=len(C)
 rings(sections,stock)
 for k in range(48):
  for j in [1,2,6,7]:C[start+1+13*k+j]=trim
 # Central setting and flared, recessed clasp.
 oval(0,.266,.336,.093,.055,.092,stock)
 for s in sides:
  for k in range(5):
   x=s*(.036+.035*k)
   z=.369+.022*k
   y=.286-1.42*x*x+.016*sin(z*18)
   oval(x,y-.027,z,.017,.041,.017,trim)
  for k in range(3):
   x=s*(.038+.071*k)
   sweep((x,.212-x*x,.164),(x,.217-x*x,.101),(x,.262-x*x,.113),.017,stock,.96)
  if group=='medium':
   for k in range(n):
    x=s*(.087+.021*k)
    z=.188+.031*k
    beam((x,.214-x*x,z),(x,.265,z),.01,trim)

def shin_guard():
 # Longitudinal channels support the overlapping ankle bands.
 for s in sides:
  sweep((s*.062,.096,-.038),(s*.14,.072,-.172),(s*.115,.033,-.237),.026,stock,.88)
  sweep((s*.074,.117,-.026),(s*.084,.157,-.121),(s*.041,.132,-.267),.021,stock,.86)
  for k in range(2):
   z=-.105-.098*k
   sweep((s*.106,.086,z),(s*.16,-.012,z-.008),(s*.076,-.086,z),.019,oak,.88)
   sweep((s*.076,-.086,z),(s*.06,-.12,z),(0,-.123,z),.018,oak,1.)
 oval(0,.135,-.051,.051,.035,.057,trim)
