"""Surface relief in the local space of each monster's articulated parts."""
finishes={}
def relief(j,m,c):
 # Base, highlight, shadow. Never remap eyes, steel or insets by mesh alone.
 finish=[4,12,13,14,14,3,3,12,3,1,7,15,13,6,6,12,14,3,8,13,9,16,13,1,9,9,5,16,15,14,3,5,3,6,8,1,3,9][j]
 shades=[shade(c,k) for k in (1,.64,1.32,.57,1.38,.83,1.16)]
 finishes[m]=dict.fromkeys(shades,finish)
 finishes[m].update({oak:6,steel:5,gold:5,bone:12 if j==15 else 13})
 deep,bright=shades[5:]
 part()
 if j in [0,5,8,9,17,32]:
  # Shingled flanks following the ellipsoid; alternate rows offset half a scale.
  accent=['c28e80','b1cd59','ffab42','ab91b9','cde745','ff8a36'][[0,5,8,9,17,32].index(j)]
  for s in sides:
   for row in range(5):
    for k in range(7):
     a=.68+.28*row
     y=.47-.144*k-.069*(row%2)
     r=(1-(y/.702)**2)**.5
     x=s*.42*r*sin(a);z=.49+.39*r*cos(a)
     col=accent if (2*k+row)%9==3 else (bright if (k+row)%3 else deep)
     if j==0:
      for d in [-1,1]:
       sweep((x*.92,y,z),(x*1.25,y-.09,z+.048*d),(x*1.15,y-.232,z-.084+.04*d),.043,col,.016,.59,steps=9,n=12)
     else:
      sweep((x*.92,y+.048,z),(x*1.34,y-.051,z+.058),(x*1.09,y-.143,z-.046),.075,col,.05,.65,steps=10,n=16)
   # Raised dorsal seam over the layered scales.
   for k in range(7):
    y=.41-k*.136
    z=.49+.39*max(.001,1-(y/.702)**2)**.5
    sweep((.046*s,y,z-.029),(.101*s,y-.044,z+.096),(.082*s,y-.155,z+.032),.041,bright if k%2 else deep,.02,.56)
   part('head')
   h=1.09 if j in [9,32] else .6
   for k in range(7):
    y=.49+.04*k
    x=s*.307*(1-((y-.676)/.36)**2)**.5
    sweep((x*.86,y,h-.05),(x*1.29,y-.04,h-.088),(x*1.16,y-.096,h-.16+.03*sin(k)),.052,bright if k%2 else deep,.02,.61)
   part()
 elif j in [21,27]:
  for s in sides:
   for k in range(7):
    a=.24+k*.18
    x=.535*s*sin(a);z=.658+.536*cos(a)
    sweep((x*.64,.034,z-.134),(x*1.48,-.339,z+.194),(x*.59,-.759,z-.189),.044,'62ebff' if j==27 and k%3==0 else bright if k%2 else deep,.36,.63)
   for k in range(6):
    a=.42+k*.18
    sweep((.45*s*sin(a),-.25,.658+.46*cos(a)),(.66*s*sin(a),-.24,.658+.61*cos(a)),(.62*s*sin(a),-.33,.658+.57*cos(a)),.044,bright,.04,.57)
   for key in rig:
    if key.startswith('foot') and key.endswith('L' if s<0 else 'R'):
     part(key)
     y=rig[key][0][1]
     x=s*(.89-.42*y*y)
     h=.766-.31*abs(y)
     sweep((x*.81,y*1.41,h-.081),(x,y*1.54,h+.164),(x*1.11,y*1.66,h-.161),.093,bright,.34)
   part()
 elif j in [14,33]:
  for s in sides:
   for j0 in range(3):
    x=s*(.146+.027*j0)
    sweep((x,.263,1.124),(x+s*.119,.398,.955),(x+s*.098,.21,.492+.068*j0),.043,bright if j0%2 else deep,.051,.66)
  for k in range(16):
   a=k*pi/8
   sweep((.29*cos(a),.28*sin(a),.93),(.556*cos(a+.12),.525*sin(a+.12),.41),(.83*cos(a),.77*sin(a),.028),.071,bright if k%3 else deep,.07)
 elif j in [3,15]:
  if j==15:
   part('cap')
   for k in range(24):
    a=k*pi/12
    oval(.548*cos(a),.548*sin(a),.94,.047,.047,.035,cream)
  else:
   # Small islands of trapped air sit flush with the gel.
   for x,y,r in [(.41,.234,.049),(.467,.217,.022),(.374,.285,.014),(-.28,-.38,.034),(-.24,-.39,.018),(-.18,.27,.021)]:
    z=.34+.496*(1-(x/.681)**2-(y/.6)**2)**.5
    oval(x,y,z-.009,r,r,.71*r,'67ffce')
    oval(x-.22*r,y+.26*r,z-.009+.54*r,.31*r,.24*r,.25*r,ice)
 elif j in [16,29]:
  for k in range(6):
   part('tendril'+str(k))
   a=k*pi/3
   for n in range(8):
    t=.26+.088*n
    r=1.17*t-.501*t*t
    # Outer chitin ridge mirrors the suckers without crossing the adjacent arm.
    if n%2==0:
     z=.08+.38*t+.54*t*t
     def back(d,h):
      return ((r+d)*cos(a),(r+d)*sin(a),z+h)
     sweep(back(.071,-.046),back(.194,.006),back(.181,.082),.048,bright if j==16 else 'ba659d',.045,.72)
    # Inward-facing suckers on each moving tentacle.
    p=Vector((r*cos(a),r*sin(a),.08+.38*t+.54*t*t))
    normal=Vector((-cos(a),-sin(a),0))
    tangent=Vector((-sin(a),cos(a),0))
    def lip(i):
     u=i*pi/8
     return p+.132*normal+.041*(tangent*cos(u)+Vector((0,0,sin(u))))
    for idx in range(16):beam(lip(idx),lip(idx+1),.012,bright)
    beam(p+.091*normal,p+.132*normal,.034,deep)
    # A recessed central cup sits inside the raised suction rim.
    center=p+.13*normal
    oval(*center,.027,.027,.027,shade(c,.52),7)
    z=.08+.38*t+.54*t*t
    sweep(((r-.115)*cos(a),(r-.115)*sin(a),z),((r+.02)*cos(a)-.24*sin(a),(r+.02)*sin(a)+.24*cos(a),z),((r+.123)*cos(a),(r+.123)*sin(a),z),.026,bright if n%2 else deep,.77,n=12)
 elif j in [18,19]:
  for s in sides:
   if j==18:part('pageL' if s<0 else 'pageR')
   x=.524 if j==18 else .336
   y=.122 if j==18 else .062
   for z in [.594,1.041]:
    gem((x-.017)*s,y,z,.026,gold)
   for h in [.578,1.068]:
    for k in range(7):
     beam(((x-.043-k*.018)*s,y,h),((x-.06-k*.018)*s,y,h+.011*sin(k)),.007,gold)
   for k in range(12):
    z=.561+.049*k
    beam((x*s,y,z),((x-.034)*s,y,z+.016),.009,gold if k%3 else oak)
 else:
  for s in sides:
   name='L' if s<0 else 'R'
   part('arm'+name)
   size=.22 if j in [10,23,35] else .062 if j in [2,12,22] else .123
   armor=j in [2,12,22,26,31,34,36]
   # Folded rim connecting the fasteners at the moving shoulder.
   def rim(t):
    a=t*.56-.68
    return (s*(.364+(size+.074)*cos(a)),.189*sin(a),1.22 if armor else 1.24)
   for k in range(24):
    beam(rim(k/3),rim((k+1)/3),.015 if armor else .021,steel if armor else deep)
   for k in range(9):
    a=k*.56-.68
    x=s*(.364+(size+.074)*cos(a))
    y=.189*sin(a)
    if armor:
     oval(x,y,1.22,.034,.034,.034,gold if j!=31 else ice)
    elif j in [11,13,20,24,25,28,37]:
     sweep((x*.89,y,1.27),(x*1.16,y*1.29,1.17),(x*1.14,y*1.32,.889-.061*cos(a)),.067,bright if k%2 else deep,.032,.53)
    else:
     oval(x,y,1.236,.058,.048,.045+.035*(k%2),bright if k%3 else deep)
   # A flexible second layer under the upper rim follows each arm.
   for n in range(5):
    u=n*1.35+.37
    x,y,z=rim(u)
    if armor:
     sweep((x*.92,y*.93,z+.027),(x*1.06,y*1.08,z-.031),(x*.948,y*.8,z-.112),.047,steel if n%2 else deep,.27,.68)
    elif j in [11,13,20,24,25,28,37]:
     sweep((x,y,z),(x*1.27,y*1.23,z-.103),(x*1.18,y*1.17,z-.276),.023,gold if n==2 else bright,.02,.5)
    else:
     sweep((x*.91,y*.96,z),(x*1.08,y*1.08,z+.091),(x*1.09,y*1.18,z-.053),.041,bright,.14,.67)
   if j in [1,4,6,7,23,30]:
    part('head')
    for k in range(6):
     a=.07+.18*k
     oval(.301*s*cos(a),.303*sin(a),1.495+.016*sin(k*2),.026,.022,.019,deep if k%2 else bright)
 part()
