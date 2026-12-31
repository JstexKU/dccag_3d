extends RefCounted

const Form=preload("res://anatomy/human_form.gd")
const WIDTH=[.96,.86,1.08,1.]

# Work on the 24 original meridians after the orbital and nasal accents.
# The shared surface sampler then sees the same shape as the exported skin.
static func shape(loop,row,f,rear_depth):
 var breadth=clampf(f.p.jaw/f.w*1.29,.53,.84)*f.w
 for k in loop.size():
  var j=absi(k-12)
  var v=loop[k]
  var side=signf(v.x)
  v.x=absf(v.x)
  if j>=9:
   v=Form.occiput(row,j,v,f.w,rear_depth)
   var nape=smoothstep(8.,11.,j)*(1.-smoothstep(.18,.49,v.y))
   v.x*=1.-.16*nape
   v.z+=.049*nape
   v.y+=.015*nape*smoothstep(.15,.295,v.y)
  if j>=3 and j<=8:
   var y=v.y
   var plane=Form.cheek_plane(v,j,f)
   var crest=exp(-pow((y-.382)/.082,2.)-pow((j-5.6)/1.6,2.))
   var hollow=exp(-pow((y-.258)/.105,2.)-pow((j-5.4)/1.48,2.))
   v=v.lerp(plane,.93)
   v.x+=.006*crest
   v.z+=.005*crest-(.005 if f.female else .009)*hollow
   v.x-=.012*exp(-pow((y-.33)/.103,2.))*smoothstep(4.,7.,j)
  v=Form.temporal(v,j,f)
  if row<=10:
   var low=1.-smoothstep(.125,.375,v.y)
   v.x*=lerpf(1.,breadth/f.jaw,low)
  if row<=3:
   var front=1.-smoothstep(2.,8.,j)
   v.z+=[-.025,-.012,.003,.008][row]*front
   v.x*=[.82,.85,.94,1.][row]
   v.y+=.016*smoothstep(3.,7.,j)*(1.-smoothstep(7.,10.,j))
   v=Form.chin_floor(v,f)
  if row<9:
   v.y+=.017*exp(-pow((v.y-.155)/.083,2.)-pow((j-7.)/1.94,2.))
  if row>=14:
   # The temple recedes above the outer brow. Keep the horn seat stable.
   var temple=exp(-pow((v.y-.612)/.088,2.))*smoothstep(4.,8.,j)
   v.x*=1.-.036*temple
   v.z-=.014*temple
   v.x*=1.-.029*exp(-pow((v.y-.754)/.083,2.))*smoothstep(4.,8.,j)
   v.z-=.013*exp(-pow((v.y-.562)/.064,2.))*(1.-smoothstep(3.,7.,j))
  v=muzzle(v,row,j,f)
  loop[k]=Vector3(v.x*side,v.y,v.z)

# Reserve the first two meridians for the recess and outer ala. Blend
# the nasal width back into the existing orbital rim.
static func muzzle(v,row,j,f):
 if j>3 or row<3 or row>12:return v
 var u=absf(v.x)/f.w
 var mouth=exp(-pow(u/.35,2.)-pow((v.y-.183)/.065,2.))
 v.z+=(.008 if f.female else .013)*mouth
 if row<6 or j>2:return v
 var width=WIDTH[f.nose]
 var weight=1.-smoothstep(8.,12.,row)
 v.x=lerpf(v.x,f.w*[0.,.122,.211][j]*width,weight)
 var lift=[0.,.006,-.003,-.006][f.nose]
 var z=f.tip-.017
 var ridge=[.432,.421,.434,.45][f.nose]-(.012 if f.female else 0.)
 if row<=10:
  var y=[.25,.269,.285,.302,.323][row-6]
  v.y=y+lift*[.18,.36,1.,1.,.6][row-6]*(1.-j*.32)
  var ala=.409+(.004 if f.nose==2 else 0.)-(.007 if f.female else 0.)
  v.z=[
   [.397,.384,.372],
   [.413,.389,ala-.006],
   [z-.009,z-.029,ala],
   [z,z-.017,ala-.004],
   [z-.005,lerpf(ridge,z,.56)-.017,.382]][row-6][j]
 elif row==11:
  v.y-=.022*(1.-j*.38)
  v.z=lerpf(v.z,[ridge-.018,.386,.362][j],.68)
 return v
