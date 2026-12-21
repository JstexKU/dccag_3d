exec(Path('goldsmith.py').read_text())
"""Surface patches and forged weapons for atelier.py. All coordinates in rig space."""
eye_colors=set()
def facet(points,color):
 start=len(V)
 V.extend((x,-y,z) for x,y,z in points)
 F.append(tuple(range(start,len(V))))
 C.append(color)

def gaze(side,center,z,width,depth,iris,style='hero',female=False):
 # A single curved, coloured corneal patch. Iris and highlight share the lid boundary.
 feral=style in ['fang','fire','wolf','cap','hunter']
 specter=style=='fire'
 slope=.021 if style=="wolf" else (.026 if feral else (.007 if female else .004))
 h=.047 if feral else (.054 if female or style=="soft" else .049)
 if style=='soft': h=.085
 if style=='cap': h=.062;slope=.037
 if style=='hunter': h=.055;slope=.032
 if style=='fire': h=.056;slope=.018
 def pos(u,v):
  x=center+width*u
  spread=max(.001,1-u*u)**(.46 if style=='soft' else .64)
  top=h*spread
  low=-h*spread*(.77 if not feral else .63)
  zz=z+slope*u+low+v*(top-low)
  return (side*x,depth(x,zz)+.006+.012*spread*sin(pi*v),zz)
 # Model the eyelid on the same curved projection as the eye.
 # Rounded lid margins follow the convex cornea all the way to the canthi.
 for upper in [True,False]:
  def edge(t):
   x,y,height=pos(t,.92 if upper else .047)
   return x,y+.002,height
  for i in range(12):
   t=i/6-1
   r=(.004 if upper else .002)+(.004 if upper else .0015)*sin(pi*(i+.5)/12)
   sweep(edge(t),edge(t+1/12),edge(t+1/6),r,'21162b',1,.84,0,steps=4,n=10)
 for a in range(36):
  u=(a+.5)/18-1
  for b in range(20):
   v=(b+.5)/20
   r=((u+.065)/.54)**2+((v-.59)/.76)**2
   ink='21162b'
   if v<.86 and v>.085 and abs(u)<.965:
    ink='f6e2cb' if not feral else 'ffc250'
    if specter:
     ink=iris if r<.9 else shade(iris,.67)
     if r<.31:ink='fcfff1'
    elif r<1.12:
     ink=iris if v<.52 else shade(iris,.62)
     if r>.94:ink=shade(iris,.42)
     elif v<.31 and r<.79:ink=shade(iris,1.26)
     if .37<v<.45 and .23<r<.6:ink=shade(iris,.85)
     if ((u+.065)/(.156 if style=='hunter' else .205 if feral else .335))**2+((v-.61)/.48)**2<1:ink='151028'
    if ((u+.1+.155*side)/.17)**2+((v-.642)/.174)**2<1:ink='fffdf3'
   if not specter and ((u-.142*side)/.081)**2+((v-.331)/.064)**2<1:ink='fffdf3'
   eye_colors.add(ink)
   pts=[pos(i/18-1,k/20) for i,k in [(a,b),(a+1,b),(a+1,b+1),(a,b+1)]]
   facet(pts if side==1 else pts[::-1],ink)
 # Return the corneal edge into the eye socket. The front rim shares
 # vertices with the coloured patch, even on steeply curved cheeks.
 if not hero:
  boundary=[pos(i/18-1,0) for i in range(37)]+[pos(1,i/20) for i in range(1,21)]+[pos(i/18-1,1) for i in range(35,-1,-1)]+[pos(-1,i/20) for i in range(19,0,-1)]
  for a,b in zip(boundary,boundary[1:]+boundary[:1]):
   def socket(p):
    return (.9*p[0]+.1*side*center,p[1]-.114,.9*p[2]+.1*z)
   facet([a,b,socket(b),socket(a)],'21162b')
 if style not in ['soft','fire','hunter']:
  def brow(u,off):
   x=center+width*u
   zz=z+h+.024+slope*u+.008*(1-u*u)+off
   return side*x,depth(x,zz)+.009,zz
  sweep(brow(-.84,.001),brow(.18,.012),brow(1.11,-.014),.011 if female else .016,'372030',.06,.68,.31)

def curved_face(y,z,a,b,h):
 return lambda x,t:y+b*max(.001,1-(x/a)**2-((t-z)/h)**2)**.5

def grip(x,y,lo,hi,r=.046):
 cyl(x,y,lo,r,hi-lo,'593143',1,24)
 for end in [lo,hi-.032]:cyl(x,y,end,r*1.27,.039,gold,1,20)
 binding(x,y,lo,hi,r)
 gem(x,y,lo,.075,gold)

def forged(x,y,z,length,w,curve=0):
 sword_mount(x,y,z,w)
 # Full-length tang enters the guard. Bevel, fuller, edge and tip share vertices.
 grip(x,y,z-.357,z+.012)
 cyl(x,y,z-.062,.086,.14,'373251',1,16)
 rows=[(-.04,.49),(.053,.62),(.117,1.1),(.172,.85),(.69,.77),(.82,.66),(1.,0.)]
 profile=[(-1,0),(-.74,-.59),(-.19,-1),(0,-.69),(.19,-1),(.74,-.59),(1,0),(.74,.59),(.19,1),(0,.69),(-.19,1),(-.74,.59)]
 colors=['effbff','8faccb','39466e','596688','c3e3ed','f6ffff','f6ffff','a6bed6','415376','334064','7591ae','e8faff']
 def pt(row,k):
  t,r=row
  u,v=profile[k%12]
  return x+curve*t*t+w*r*u,y+v*.046*r,z+t*length
 # More stations on the cutting edge preserve the curve and a defined ricasso.
 refined=[]
 for left,right in zip(rows,rows[1:]):
  steps=1+int((right[0]-left[0])*19)
  for j in range(steps):
   u=j/steps
   f=u*u*(3-2*u)
   refined.append((left[0]+u*(right[0]-left[0]),left[1]+f*(right[1]-left[1]) if right[1] else left[1]*(1-u)))
 rows=refined+[rows[-1]]
 for a,b in zip(rows,rows[1:]):
  for k in range(12):
   points=[pt(a,k),pt(a,k+1),pt(b,k+1),pt(b,k)]
   facet(points[::-1] if b[1] else points[:3][::-1],colors[k])
 for i in sides:
  sweep((x,y,z),(x+i*.121,y,z-.048),(x+i*.222,y,z+.064),.041,gold,.46,.95,.18)
  gem(x+i*.209,y,z+.05,.041,'efe29e')
  oval(x,y+i*.067,z,.071,.036,.078,gold)
  oval(x,y+i*.097,z,.043,.024,.052,'28baba')
  for sign in sides:
   sweep((x+sign*.046,y+i*.039,z+.021),(x+sign*.119,y+i*.051,z+.041),(x+sign*.131,y+i*.019,z+.117),.024,gold,.04)

  tip((x,y+i*.05,z+.11),(x,y+i*.029,z+.255*length),.018,gold)

def cleaver(x,y,z,lo,facing,double=False):
 # The shaft passes right through the socket. The blade root lies inside it.
 shaft=.058
 socket=.103
 root=.042
 assert root<shaft<socket
 cyl(x,y,lo,shaft,z+.195-lo,oak,1,22)
 grip(x,y,lo,lo+.405,.061)
 cyl(x,y,z-.179,socket,.355,'424764',1,24)
 for dz in [-.185,.127]:
  cyl(x,y,z+dz,.116,.058,gold,1,24)
 gem(x,y,z+.199,.087,'d6ebfb')
 for sign in ([1,-1] if double else [facing]):
  def pt(t,k):
   arc=sin(t*pi)
   edge_x=.312+.104*arc
   edge_z=z-.357+.632*t+.058*arc
   near_z=z-.127+.257*t
   u,v=[(0,-.064),(.32,-.059),(.79,-.041),(1,0),(.79,.041),(.32,.059),(0,.064)][k]
   return x+sign*(root*(1-u)+edge_x*u),y+v,near_z*(1-u)+edge_z*u
  for n in range(32):
   for k,h in enumerate(['4b5070','8895b1','ebfbff','ebfbff','91a9c5','474d6b','444a65']):
    a=n/32;b=(n+1)/32
    poly=[pt(a,k),pt(a,(k+1)%7),pt(b,(k+1)%7),pt(b,k)]
    facet(poly if sign<0 else poly[::-1],h)
  for t in [0,1]:
   cap=[pt(t,k) for k in range(7)]
   facet(cap if sign*(t-.5)<0 else cap[::-1],edge)
  for i in sides:
   oval(x+sign*.129,y+i*.053,z,.04,.021,.041,gold)
   for d in sides:
    sweep((x+sign*.146,y+i*.052,z),(x+sign*.245,y+i*.056,z+d*.036),(x+sign*.228,y+i*.052,z+d*.117),.015,gold,.13)

 if not double:tip((x,y,z),(x-facing*.25,y,z+.062),.088,steel,.13)
