"""Locks with a fluted cross section and three interwoven strands per plait."""
def dwarf_hair(f,hair):
 def lock(a,b,c,r,value,flat=.78):
  a,b,c=map(Vector,(a,b,c))
  rows=[]
  normal=(b-a).normalized().orthogonal().normalized()
  for j in range(25):
   t=j/24
   p=a.lerp(b,t).lerp(b.lerp(c,t),t)
   axis=(b-a).lerp(c-b,t).normalized()
   binormal=axis.cross(normal).normalized()
   normal=binormal.cross(axis)
   radius=r*(.75*(1-t)+.43*sin(pi*t)+.023)
   row=[]
   for n in range(32):
    v=n*pi/16
    x,y,z=p+radius*(1+.07*cos(5*v+2*t))*(normal*cos(v)+binormal*flat*sin(v))
    row.append((x,-y,z))
   rows.append(row)
  start=len(C)
  rings(rows[::-1],shade(hair,value))
  for j in range(24):
   for i in [3,11,22]:C[start+1+32*j+i]=shade(hair,value*1.25)
 def braid(x,y,z,length,w,s):
  for strand in range(3):
   rows=[]
   for j in range(81):
    t=j/80
    a=t*2.35*pi+strand*2*pi/3
    r=w*(1-.23*t)
    xx=x+.56*r*sin(a)
    yy=y+.32*r*sin(2*a)
    rows.append([(xx+.54*r*cos(i*pi/9),-yy+.48*r*sin(i*pi/9),z-length*t) for i in range(18)])
   rings(rows[::-1],shade(hair,[.77,1.21,.98][strand]))
   # A fine woven strand follows the outside of each rope.
   for j in range(0,80,2):
    def stitch(k):
     xx,yy,zz=rows[k][13]
     return xx,-yy,zz
    beam(stitch(j),stitch(j+2),w*.057,shade(hair,1.39))
  bottom=z-length
  cyl(x,y,bottom-.015,w*.86,.039,'995328',1,22)
  for t in [-.016,.016]:cyl(x,y,bottom+t,w*.9,.01,gold,1,22)
  for k in range(8):
   a=k*pi/4
   gem(x+.847*w*cos(a),y+.847*w*sin(a),bottom+.004,.007,gold)
  gem(x,y+.84*w,bottom+.005,.013,mint)
  for i in [-1,0,1]:
   lock((x+i*w*.28,y,bottom),(x+i*w*.49,y+.015,bottom-.048),(x+i*w*.64+s*.014,y+.008,bottom-.093+.022*abs(i)),.034,.92+.16*i)
 oval(0,-.055,.33,.287,.263,.192,hair)
 # Hairline sweeps back from a part to the nape.
 for j in range(-4,5):
  u=j*.25
  x=u*.224
  lock((x,.156-.089*u*u,.351-.052*u*u),(x*1.37+.053,.056,.684-.216*u*u),(x*.91-.035,-.295,.28-.086*u*u),.079,1.14 if j%2 else .93)
  lock((x,-.162,.395-.052*u*u),(x*1.29,-.395+.129*u*u,.259),(x*.84,-.237+.059*u*u,-.023+.061*u*u),.076,.79 if j%2 else 1.05)
 for s in sides:
  for j in range(3):
   lock((s*(.163+.021*j),.132,.36-.042*j),(s*.311,.116,.27-.048*j),(s*.231,.142,.065-.03*j),.055,1.15-.18*j)
  if f:
   lock((.037,.123,.45),(s*.16,.283,.377),(s*.26,.105,.208),.081,1.18)
   braid(s*.237,.152,.135,.306,.064,s)
  else:
   lock((s*.221,.107,.166),(s*.271,.177,.016),(s*.144,.211,-.151),.076,.84)
   for j in range(4):
    x=.042+j*.045
    lock((s*x,.158,.039),(s*x*1.34,.283,-.114),(s*x*.74,.238,-.258+.031*j),.074,.75+.12*j)
   braid(s*.131,.298,-.046,.125,.052,s)
   # Two banks of moustache hairs curl past the cheek.
   for j in range(3):
    lock((s*.014,.242,.053-j*.012),(s*.106,.341,.028-j*.048),(s*(.211-.013*j),.2,.104-j*.043),.038,1.26-.16*j)
 if not f:
  for j in range(-2,3):
   u=j*.5
   lock((u*.072,.203,.006),(u*.115,.355,-.143),(u*.065,.273,-.302+.06*u*u),.054,1.13 if j%2 else .92)
