"""Interchangeable headgear. Front is +Y, brow datum at (0,.325,.35)."""
import json
patterns={
 'tank':['great','sallet','armet','bascinet'],
 'warrior':['norman','bascinet','barbute','shishak'],
 'paladin':['barbute','sallet','armet','crown'],
 'cleric':['mitre','coif','kettle','crown'],
 'ranger':['hood','mask','leaves','cowl'],
 'rogue':['hood','wrap','mask','circlet'],
 'mage':['wizard','circlet','tiara','cowl'],
 'warlock':['cowl','crown','mask','hood'],
 'monk':['wrap','ribbon','circlet','tiara'],
 'bard':['beret','mask','brim','crown']}
def millinery(style,split,elven=False):
 cloth='3d82a6';silk='a64776';hide='834934';plate='637591';trim='e4a452';silver='b8d3e2';stone='63efdb'
 metal=style in ['great','sallet','armet','barbute','norman','shishak','bascinet','kettle','coif']
 jewel=style in ['circlet','crown','tiara']
 soft=style in ['wrap','ribbon','mask']
 hood=style in ['hood','leaves','cowl']
 base=plate if metal or jewel else (silk if style in ['mitre','beret','ribbon'] else cloth)
 span=1.02 if split else pi-.005
 def pos(t,h,d=0):
  a=t*span
  return ((.331+d)*sin(a),(.325+d)*cos(a),.35+h+.018*sin(a)**2)
 brow_band(pos,base,trim,.034)
 # Interior sweatband and paired folded temple straps.
 for s in sides:
  sweep(pos(.26*s,0,-.013),pos(.46*s,-.013,-.089),pos(.72*s,.002,-.052),.037,hide,.89,.67)
  for k in range(4):
   gem(*pos(s*(.29+.18*k)/span,0,.033),.013,trim)
 if not (jewel or soft):
  # Horned variants arch over the sagittal line with an open temple on either side.
  w=.337 if elven else (.204 if split else .343)
  d=.33
  roof={
   'great':[(.535,.99),(.58,.91),(.598,.19)],
   'armet':[(.473,.94),(.58,.64),(.628,.13)],
   'sallet':[(.49,.93),(.559,.69),(.58,.19)],
   'shishak':[(.491,.86),(.553,.52),(.719,.09)],
   'norman':[(.457,.84),(.648,.09)],
   'bascinet':[(.483,.94),(.59,.62),(.694,.09)],
   'barbute':[(.48,.9),(.59,.53),(.621,.08)],
   'mitre':[(.545,1.02),(.731,.68),(.859,.055)],
   'wizard':[(.499,.84),(.697,.49),(.834,.24),(.875,.095)],
   'beret':[(.443,1.14),(.558,1.04),(.609,.42),(.611,.14)],
   'brim':[(.449,.97),(.576,.84),(.592,.15)]
  }.get(style,[(.486,.93),(.57,.62),(.618,.13)])
  def axis(z):
   t=max(0,z-.39)
   return (-.71*t*t if style=='wizard' else (.52*t if style=='beret' else 0),-.037-t*(.64 if hood or style=='sallet' else .17))
  first_ring=len(V)
  loft([(.34,w,d,0,-.018),(.386,w,d,0,-.029)]+[(z,w*r,d*r,*axis(z)) for z,r in roof],base,.006 if hood or style=='beret' else 0,n=56)
  if elven:
   # The open strap stops before each ear. Rolled edging rises above its root.
   for s in sides:
    sweep((s*.253,.215,.36),(s*.39,.04,.415),(s*.286,-.177,.412),.015,trim,.61,steps=15,n=12)
  if metal:
   for s in sides:
    # Rolled ribs run up the bowl, with rivets on the brow.
    # Follow the interpolated dome itself, including the narrower open variant.
    ridge=[(x,-y,z) for x,y,z in V[first_ring+42+s*5::56][:5*(len(roof)+1)+1]]
    arc(ridge,.013,trim)

   if style in ['norman','shishak','armet']:
    z=roof[-1][0];x,y=axis(z)
    cyl(x,y,z-.041,.049,.066,trim,.64,18)
    tip((x,y,z),(x,y-.048,z+.122),.036,silver)
   if style in ['great','armet','barbute','sallet','bascinet','norman']:
    # Narrow nose guard leaves the eye apertures open.
    tablet([(-.052,.368),(.052,.368),(.024,.274),(.018,.19),(0,.169),(-.018,.19),(-.024,.274)],.357,.066,plate)
   if style=='sallet':
    sweep((0,-.23,.452),(0,-.48,.445),(0,-.576,.257),.134,plate,.36,.63)
   if style=='great':
    for k in range(-3,4):
     x=k*w*.196
     y=.328*math.sqrt(1-(x/w)**2)-.048
     beam((x,y,.427),(x,y,.51),.012,trim)
  if style in ['wizard','brim','kettle']:
   width={'wizard':.492,'brim':.514,'kettle':.446}[style]
   # Curved brim, rolled edge. Clip each side over the ear roots.
   rows=[]
   for k in range(81):
    a=(k/40-1)*(1.02 if split else pi-.004)
    row=[]
    for r,h in [(.264,-.016),(width-.021,-.015),(width,0),(width-.012,.019),(.27,.022)]:
     z=.377+h+(r-.264)*(.29*sin(a)**2+.09*sin(3*a))
     row.append((r*sin(a),-r*cos(a),z))
    rows.append(row)
   first=len(C);rings(rows,base)
   for k in range(80):
    C[first+5*k+2]=trim
    C[first+5*k+3]=trim
  if style=='mitre':
   sweep((0,.306,.362),(0,.352,.586),(0,-.113,.85),.025,trim,.56)
   gem(0,.27,.54,.065,stone)
  if style=='wizard':
   sweep((-.106,-.084,.727),(-.174,-.135,.94),(-.394,-.166,.789),.072,base,.073)
  if style in ['brim','beret','armet']:
   # Asymmetric quill with swept barbs.
   def quill(t):return (.204+.321*t,.252-.41*t,.354+.625*t-.21*t*t)
   sweep(quill(0),(.368,.047,.667),quill(1),.019,trim,.19)
   for k in range(11):
    t=.14+.069*k
    x,y,z=quill(t)
    for s in sides:
     h=.094*sin(pi*t)
     sweep((x,y,z),(x+.033+s*h,y-.024,z+.062),(x+.051+s*h,y-.092,z+.097),.023,silk if s==1 else cloth,.065,.51,n=16,steps=9)
 if hood or style=='coif' or (metal and style!='kettle') or style=='mask':
  for s in sides:
   # Separate cheek panels, fixed at the front of the band.
   if style=='coif':
    sweep((s*.24,.215,.362),(s*.356,.147,.213),(s*.318,.149,.004),.077,plate,.89)
    for row in range(7):
     for col in range(3):
      x=s*(.247+.034*col+.032*sin(row*.36))
      z=.312-.044*row-.014*(col%2)
      y=.269-.012*col-.05*row/6
      loop(x,y,z,.029,.009,silver if (col+row)%2 else trim,12)
   elif metal or style=='mask':
    h=.09 if style in ['sallet','norman'] else .022
    tablet([(s*x,z) for x,z in [(.213,.373),(.315,.39),(.35,.152),(.282,h),(.233,h+.032),(.219,.185)]],lambda x,z:.463-.94*abs(x),.086,hide if style=='mask' else plate)
    sweep((s*.224,.262,.315),(s*.228,.265,.182),(s*.276,.205,h+.019),.012,trim,.73)
    if style=='mask':
     for i in range(3):
      sweep((s*.268,.197,.282),(s*.361,.162,.301+i*.026),(s*(.463-.051*i),.087,.299+i*.072),.032,hide if i!=1 else trim,.028,.48)
   else:
    sweep((s*.208,.233,.387),(s*.397,.173,.317),(s*.291,.096,-.059),.09,cloth,.93,.87)
    sweep((s*.144,.307,.353),(s*.332,.298,.277),(s*.269,.159,-.034),.024,trim,.71)
    if style=='leaves':
     for k in range(4):
      sweep((s*.283,.212,.31-k*.063),(s*.422,.161,.423-k*.082),(s*.47,.041,.396-k*.094),.041,cloth,.047,.53)
  if hood or style=='coif':
   # Draped nape, split at the temples. Ridges follow the fabric folds.
   for i in range(-5,6):
    a=i*.266
    x=.303*sin(a)
    y=-.05-.29*cos(a)
    sweep((x*.82,y*.8,.417),(x*1.14,y*1.13,.185),(x*1.1,y*1.03,-.065+.057*abs(i/5)),.083,base,.86,.81)
  if hood:
   sweep((0,-.158,.469),(0,-.536,.612),(0,-.565,.139 if style=='cowl' else .388),.129,cloth,.13)
   if style=='cowl':gem(0,-.565,.144,.048,trim)
 if soft:
  for k in [-1,1]:
   sweep(pos(.91*k,0),pos(.97*k,.11),pos(.39*k,.035),.041,base,.19,.68)
  if style!='mask':
   for k in range(2):
    sweep(pos(-.96,0),(-.395,.078,.266),(-.431-.083*k,-.236,.082-.13*k),.044,base,.34,.48)
 if jewel:
  for s in sides:
   for k in range(4 if style=='crown' else 2):
    a=.24+.206*k
    h=(.21 if style=='crown' else .142 if style=='tiara' else .075)-.026*k
    sweep(pos(s*a/span,.013),pos(s*(a+.19)/span,h*.46,.058),pos(s*(a+.26)/span,h),.028,trim,.04,.62)
    gem(*pos(s*a/span,.026,.032),.024,stone)
 if style=='tiara':
  for s in sides:
   sweep((0,.336,.359),(s*.141,.371,.48),(0,.331,.599),.018,silver,.46)
  gem(0,.344,.456,.077,stone)
 # Brooch socket is the same in all patterns.
 oval(0,.346,.356,.072,.054,.062,trim)
for shape in sorted(set(sum(patterns.values(),[]))):
 for opened in [False,True]:
  millinery(shape,opened)
  save('mill_'+shape+('_open' if opened else '_full'))
Path('game/millinery.json').write_text(json.dumps(patterns))
