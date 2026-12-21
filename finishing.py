"""Continuous cloth, hairstyle silhouettes and race-specific details in local pose."""
def cloth_shell(drape,tint,piping):
 # Two sampled surfaces joined only around the silhouette.
 cols,rows=64,24
 stride=cols+1
 offset=(rows+1)*stride
 start=len(V)
 for side in [0,1]:
  for j in range(rows+1):
   for i in range(cols+1):
    x,y,z=drape(i*2/cols-1,j/rows)
    V.append((x,-y+side*.009,z))
 for j in range(rows):
  for i in range(cols):
   p=start+j*stride+i
   q=[p,p+1,p+stride+1,p+stride]
   color=piping if i in (0,cols-1) or j>=rows-2 else tint
   smooth.update([len(F),len(F)+1])
   F.extend([q[::-1],[k+offset for k in q]])
   C.extend([color,color])
   for edge,boundary in enumerate([j==0,i==cols-1,j==rows-1,i==0]):
    if boundary:
     a,b=q[edge],q[(edge+1)%4]
     F.append([a,b,b+offset,a+offset])
     C.append(piping)

def fringe(race,f,hair):
 # Keep each fringe above the eyes. Strands wrap the temple towards the ear.
 def lock(a,b,c,r,dye):
  sweep(a,b,c,r,shade(hair,dye),.036,.76,.21,18,28)
  def offset(v,t):
   x,y,z=v
   return x+.12*r,y+r*t,z+.11*r
  sweep(offset(a,.39),offset(b,.92),offset(c,.05),r*.115,shade(hair,1.34*dye),.021,.69,steps=15,n=12)
 if race=='human':
  for j in range(7):
   t=j/6
   if f:
    lock((.125-.06*t,.067,.46),(.04-.269*t,.309-.105*t,.472-.094*t),(-.079-.178*t,.227-.113*t,.266-.092*t),.072-.017*t,1.13-.29*t)
   else:
    lock((.063-.122*t,.042,.448),(.163-.397*t,.203,.574-.038*t),(.195-.436*t,.179-.046*abs(2*t-1),.333+.051*sin(t*5)),.073,.92+.21*(j%2))
  for j in range(3):
   lock((.109,.073,.433),(.211,.19,.425-j*.04),(.261,.081,.224-j*.042),.047,1.12-.13*j)
 elif race=='elf':
  for s in sides:
   for j in range(5):
    u=j/4
    lock((s*.023,.081-.043*u,.479),(s*(.19+.114*u),.245-.042*u,.438+.059*u),(s*(.26+.021*u),.082-.178*u,.14+.197*u),.068-.018*u,1.16-.24*u)
   for k in range(3):
    lock((s*.184,.102,.382),(s*.23,.202,.24),(s*(.208+.017*k),.121,.044-.023*k),.029,.89+.12*k)
   gem(s*.194,.204,.322,.022,gold)
  lock((0,.109,.491),(-.027,.255,.388),(.012,.242,.261),.045,1.18)
 else:
  for s in sides:
   for j in range(5):
    u=j/4
    lock((s*.121,.014,.457),(s*(.217-.17*u),.235,.443+.049*u),(s*(.243-.221*u),.163+.084*u,.265+.023*sin(j)),.058,.84+.24*(j%2))
  lock((.032,.137,.464),(-.071,.243,.375),(.019,.253,.227),.062,1.05)

def belt(job,tone,metal):
 # Strapped pouch on the waist, outside the cloak.
 x=-.202 if job in [2,6,8] else .202
 leather='66373a' if job not in [3,4,9] else tone
 box(x,.159,.048,.118,.089,.126,leather,.99,.92)
 box(x,.204,.113,.121,.023,.064,shade(leather,1.24),.91)
 box(x,.217,.079,.023,.011,.078,'42273a')
 gem(x,.228,.114,.016,metal)
 for s in sides:
  beam((x+s*.047,.189,.074),(x+s*.047,.181,.18),.007,metal)

def tail_skin(sample,count,steps,tint):
 # Rings run clockwise around Blender +Y, including a finite tip cap.
 start=len(C)
 rings([sample(t/steps)[::-1] for t in range(steps+1)],tint(0))
 for j in range(steps):
  a=start+1+j*count
  C[a:a+count]=[tint(j)]*count
 C[-1]=tint(steps-1)
