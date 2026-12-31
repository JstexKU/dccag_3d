extends RefCounted

const Form=preload("res://anatomy/human_form.gd")

# Shape the half-ring before reflection and the race's brow/nose landmarks.
# Keep the medial lip and eye anchors on their original meridians.
static func fit(v,i,j,f,rear_depth):
 var y=v.y
 var side=smoothstep(3.,8.,j)
 if j>=9:
  v=Form.occiput(i,j,v,f.w,rear_depth)
  # Mastoid narrows below the ear, then flares towards the parietal vault.
  var back=smoothstep(8.,11.,j)
  var nape=1.-smoothstep(.19,.51,v.y)
  v.x*=1.-.134*nape*back
  v.z+=.042*nape*back
  v.y+=.014*back*exp(-pow((v.y-.32)/.135,2.))
 if i<=11:
  # Recover individual breadth lost when the jaw reaches the skull limit.
  var width=clampf(f.p.jaw/f.w*1.126,.645,.957)
  var taper=1.-smoothstep(.18,.405,y)
  var angle=smoothstep(.04,.18,y)*taper
  v.x*=1.+(width*f.w/f.jaw-1.)*taper
  v.x*=1.+(-.018 if f.female else -.036)*angle*side
  # Round the mental eminence under the lower lip and carry its plane
  # around to the ascending ramus rather than widening the entire chin.
  var front=1.-smoothstep(2.,8.,j)
  if i<=3:
   v.z+=[-.018,-.015,.009,.021][i]*front
   v.y+=[.009,.007,.002,0.][i]*front
   v.x*=[1.06,1.04,.98,1.][i]
  if j>=4 and j<=8:
   v.z+=.021*angle*side
   v.y+=.022*side*exp(-pow((y-.188)/.127,2.))
  # Roll the underside back into the throat without moving the neck joint.
  var under=1.-smoothstep(.0,.109,y)
  v.z-=.028*under*(1.-smoothstep(1.,5.,j))
  v.y+=.005*under*smoothstep(0.,3.,j)*(1.-smoothstep(3.,5.,j))
  if f.female:v.x*=1.-.048*taper*smoothstep(.02,.104,y)*(1.-smoothstep(7.,10.,j))
 # Replace the ledge between bridge and cheeks with a rounded tip, a
 # distinct alar plane and a narrower bridge at the inner eye corners.
 if i>=6 and i<=14 and j<4:
  var breadth=clampf((f.wing-1.206)*.065,-.015,.019)
  var peak=f.tip-(.018 if f.female else .021)
  var root=.391 if f.female else .402
  var planes=[
   [.389,.389,.375,.362],
   [.414,.397,.391+breadth*.36,.366],
   [peak-(.015 if f.nose==1 else .009),peak-.032,.415+breadth,.368],
   [peak,peak-.022,.401+breadth,.369],
   [peak-.018,peak-.046,.381,.367],
   [lerpf(peak,root,.58),root-.012,.36,.354],
   [root+.004,root-.019,.35,.34],
   [root-.009,root-.027,.334,.322],
   [root,root-.013,.356,.346]]
  v.z=planes[i-6][j]
  if j in [1,2]:
   var nasal=smoothstep(.219,.264,y)*(1.-smoothstep(.338,.45,y))
   var target=f.w*alar_limit(f)*(.48 if j==1 else 1.)
   v.x=lerpf(v.x,target,nasal)
  if i==8 and j<2:v.y+=.004
  if i==9 and j<2:v.y+=.006
 # Turn the orbital rim down at the temples. The lip of the brow is
 # strongest over the inner half, fading into the zygomatic arch.
 if j<=7 and i>=12 and i<=17:
  var outer=smoothstep(3.,7.,j)
  var glabella=1.-smoothstep(0.,2.8,j)
  var shelf=exp(-pow((y-.561)/.055,2.))
  v.z-=shelf*((.015 if f.female else .022)+.023*outer+.01*glabella)
  v.y+=shelf*(.011*sin(j*.64)-.013*outer)
 if j>=3 and j<=7 and i>=4 and i<=13:
  var malar=exp(-pow((j-4.6)/1.8,2.))
  v.z+=malar*.013*exp(-pow((y-.264)/.113,2.))
  v.y-=.012*malar*exp(-pow((y-.324)/.073,2.))
 # Shallow temporal hollow above the cheek and a less planar forehead.
 if i>=14:
  var temple=exp(-pow((y-.627)/.108,2.))
  v.x*=1.-(.026*temple+.036*exp(-pow((y-.761)/.064,2.)))*side
  v.z+=.018*exp(-pow((y-.76)/.117,2.))*(1.-side)
  v.y-=.018*side*exp(-pow((y-.771)/.105,2.))
 return v

# Keep the entire alar fold medial to the tear duct, including the
# lip of the nostril. Presets retain distinct tips and bridge heights.
static func alar_limit(f):
 var corner=.412-(.209 if f.female else .204)
 # Allow for the subsequent widening of the midface at the alar base.
 return corner*[.924,.88,.949,.936][f.nose]

# Only the tightly bent nasal and eyelid rows need intermediate sections.
# Interpolate height monotonically so the attachment lookup stays ordered.
static func refine(sections,f):
 f.wing=alar_limit(f)/.222
 var result=[]
 for i in sections.size():
  if i in [7,8,9,10,11,14,15]:
   var ring=[]
   for j in sections[i].size():
    var a=sections[i-1][j]
    var b=sections[i][j]
    var v=a.cubic_interpolate(b,sections[i-2][j],sections[i+1][j],.5)
    v.y=(a.y+b.y)*.5
    ring.append(v)
   result.append(ring)
  result.append(sections[i])
 for ring in result:
  for j in range(18,31):
   var v=ring[j]
   var u=absf(v.x)/(f.w*f.wing)
   var tip_y=[.315,.322,.312,.307][f.nose]
   var bulb=exp(-pow((v.y-tip_y)/.041,2.)-pow(u/.155,2.))
   var alar=exp(-pow((v.y-.289)/.023,2.)-pow((u-.207)/.063,2.))
   var root=exp(-pow((v.y-.355)/.066,2.)-pow((u-.173)/.077,2.))
   v.z+=(.011 if f.nose==1 else .004)*bulb+.015*alar-.009*root
   v.y-=(.009 if f.nose==1 else .005)*bulb
   if f.female:
    # Blend the bridge into a shorter, rounder tip above the nostril rim.
    var tip=exp(-pow((v.y-.314)/.038,2.))
    v.z+=tip*(.012*exp(-pow((u-.128)/.08,2.))-.017*exp(-pow(u/.11,2.)))
    v.z+=.014*exp(-pow((v.y-.277)/.023,2.)-pow(u/.117,2.))+.005*alar
   else:
    # Round off the end of the dorsum while retaining the alar footprint.
    var tip=exp(-pow((v.y-.304)/.048,2.))
    var flank=exp(-pow((u-.139)/.078,2.))
    v.z+=tip*(.012*flank-.014*exp(-pow(u/.097,2.)))+.008*alar
    v.z+=.021*exp(-pow((v.y-.273)/.024,2.)-pow(u/.12,2.))
   ring[j]=v
 # Relax the cheek across neighbouring meridians and rings. Use height
 # weights because the nasal rings are much closer than the jaw rings.
 for pass_index in 2:
  var source=result.duplicate(true)
  for i in range(1,result.size()-1):
   for j in range(9,40):
    var v=source[i][j]
    var t=absf(v.x)/f.w
    var mask=smoothstep(.28,.59,t)*(1.-smoothstep(.92,1.04,t))
    mask*=smoothstep(.11,.28,v.y)*(1.-smoothstep(.389,.493,v.y))
    if mask<=0.:continue
    var lo=source[i-1][j]
    var hi=source[i+1][j]
    var horizontal=(source[i][j-1]+source[i][j+1])*.5
    var vertical=lo.lerp(hi,clampf((v.y-lo.y)/maxf(.001,hi.y-lo.y),0.,1.))
    var relaxed=horizontal.lerp(vertical,.64)
    v.x=lerpf(v.x,relaxed.x,.72*mask)
    v.z=lerpf(v.z,relaxed.z,.82*mask)
    result[i][j]=v
 for ring in result:
  for j in range(9,40):
   var v=ring[j]
   var x=absf(v.x)/f.w
   var cheek=exp(-pow((x-.72)/.243,2.)-pow((v.y-.367)/.104,2.))
   cheek*=smoothstep(.1,.24,v.y)*(1.-smoothstep(.389,.493,v.y))
   v.x*=1.-.042*cheek
   v.z-=.019*cheek
   # Carry both lips on the full oral mound, fading under the alae.
   var mouth=smoothstep(.04,.115,v.y)*exp(-pow(x/.413,2.)-pow((v.y-.19)/.084,2.))
   v.z+=(.024 if f.female else .033)*mouth
   # Blend the upper lip into the septum and the lower lip into the chin.
   var center=exp(-pow(x/.228,2.))
   v.z+=center*(.014*exp(-pow((v.y-.229)/.031,2.))*(1.-smoothstep(.243,.264,v.y))+.006*exp(-pow((v.y-.137)/.028,2.)))
   ring[j]=v
 if f.female:
  for ring in result:female_planes(ring,f.w)
 else:
  for ring in result:male_planes(ring,f.w)
 return result

# Work on the finished rings before the skin, lip and eyelid anchors
# sample them. Keep the hairline, nasal wings and ear roots in place.
static func male_planes(ring,width):
 for j in ring.size():
  var v=ring[j]
  var y=v.y
  var x=absf(v.x)/width
  var lateral=smoothstep(.40,.82,x)
  var front=smoothstep(.025,.294,v.z)
  # A wide mandibular body with a low angle and a broad chin pad.
  var jaw=1.-smoothstep(.136,.38,y)
  var angle=smoothstep(.0,.148,y)*jaw*lateral
  var chin=(1.-smoothstep(.01,.149,y))*front
  v.x*=1.+.071*angle+.085*chin
  v.y-=.021*angle+.007*chin
  v.z+=.019*chin+.019*angle*front
  # The masseter joins the cheek pad without a crease beneath the arch.
  var cheek=exp(-pow((x-.635)/.304,2.)-pow((y-.308)/.135,2.))
  var pad=cheek*smoothstep(.33,.56,x)*front*smoothstep(.167,.255,y)*(1.-smoothstep(.36,.456,y))
  v.z+=.031*pad
  v.x*=1.+.031*pad
  # Recede the forehead above paired superciliary arches, with a shallower
  # centre at the glabella. Leave the orbital floor at its original depth.
  var ridge=exp(-pow((y-.561-.021*x)/.058,2.))
  var arch=exp(-pow((x-.385)/.322,2.))
  var slope=smoothstep(.6,.77,y)*(1.-smoothstep(.77,.947,y))
  v.z+=front*(ridge*.024*arch*smoothstep(.31,.445,x)*(1.-smoothstep(.55,.78,x))-.026*slope)
  v.x*=1.+.027*smoothstep(.61,.819,y)*(1.-smoothstep(.843,.98,y))
  # Seat the globe under the ridge, easing back into the cheek below.
  var socket=exp(-pow((x-.418)/.215,2.)-pow((y-.473)/.052,2.))
  v.z-=.014*socket*front*smoothstep(.285,.39,x)*(1.-smoothstep(.405,.565,x))
  ring[j]=v

# Round the cheek pad into the mandibular angle without spreading the
# mouth or carrying the lower lid forward with it.
static func female_planes(ring,width):
 for j in ring.size():
  var v=ring[j]
  var x=absf(v.x)/width
  var y=v.y
  var front=smoothstep(.03,.277,v.z)
  var arch=exp(-pow((x-.556)/.415,2.)-pow((y-.281)/.173,2.))
  var pad=arch*front*smoothstep(.187,.555,x)
  pad*=smoothstep(.073,.247,y)*(1.-smoothstep(.328,.448,y))
  v.z+=.031*pad
  v.x*=1.+.034*pad
  # Retain breadth below the ears, then soften the turn into the chin.
  var side=smoothstep(.38,.805,x)
  var angle=smoothstep(.008,.182,y)*(1.-smoothstep(.184,.433,y))*side
  v.x*=1.+.054*angle
  v.z+=.014*angle*front
  v.y-=.004*angle
  var chin=(1.-smoothstep(.034,.127,y))*front
  var curve=exp(-pow((y-.094)/.086,2.))*smoothstep(.21,.56,x)
  v.x*=1.+.034*curve
  v.y-=.016*curve
  v.y+=.025*smoothstep(.03,.369,x)*(1.-smoothstep(.01,.13,y))-.008*chin
  v.z-=.006*chin+.017*smoothstep(.08,.38,x)*chin
  var socket=exp(-pow((x-.42)/.139,2.)-pow((y-.468)/.055,2.))
  v.z-=.01*socket*front*smoothstep(.244,.36,x)*(1.-smoothstep(.47,.619,x))
  var mouth=exp(-pow(x/.31,2.)-pow((y-.188)/.065,2.))
  v.z+=.011*mouth*front
  # Ease the abrupt transition from the temples to the parietal vault.
  var vault=smoothstep(.605,.815,y)*(1.-smoothstep(.83,.988,y))
  v.x*=1.+.025*vault
  v.z-=.017*vault*front
  ring[j]=v
