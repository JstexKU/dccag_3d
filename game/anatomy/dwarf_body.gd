extends "res://anatomy/humanoid_body.gd"

# Compact rib cage and iliac crest in the original hip frame.
func torso(head_frame=null):
 var a=p.pelvis
 var b=p.waist
 var d=lerpf(.449,.568,(p.mass-.89)/.35)*1.108*(.978 if p.female else 1.)
 var chest=shoulder*(.951 if p.female else .973)
 var neck=(.222 if p.female else .257)*lerpf(1.,p.muscle,.43)*lerpf(1.,p.mass,.32)
 var sternum=p.bust if p.female else .084*p.muscle
 # Height, lateral radius, front and back depths, centre, chest relief.
 var rows=[
  [-.211,a*.523,.544,.67,-.048,0.],
  [-.104,a*.84,.787,.913,-.048,0.],
  [.041,a*1.008,.912,.956,-.038,0.],
  [.15*l,(a+b)*.517,.918,.918,-.022,0.],
  [.16*l,(a+b)*.516,.915,.915,-.02,0.],
  [.19*l,(a+b)*.506,.889,.889,-.014,0.],
  [.20*l,(a+b)*.502,.877,.877,-.011,0.],
  [.244*l,lerpf(a,b,.77),.873,.844,-.006,0.],
  [.334*l,b,.869,.771,.012,0.],
  [.437*l,lerpf(b,chest,.19),.889,.823,.002,0.],
  [.523*l,lerpf(b,chest,.48),.946,.91,-.007,0.],
  [.578*l,lerpf(b,chest,.67),.977,.968,-.009,.026],
  [.624*l,lerpf(b,chest,.82),1.,.992,-.008,.34],
  [.686*l,lerpf(b,chest,.96),1.024,1.012,-.005,.84],
  [.747*l,chest,1.04,1.016,-.006,1.],
  [.807*l,chest,1.02,.985,-.012,.76],
  [.877*l,shoulder*.995,.967,.921,-.022,.32],
  [.935*l,shoulder*1.021,.892,.839,-.029,.066],
  [l+.008,shoulder*1.018,.811,.768,-.032,0.],
  [l+.081,shoulder*.983,.742,.711,-.036,0.],
  [l+.139,shoulder*.893,.668,.672,-.041,0.],
  [l+.191,shoulder*.701,.581,.631,-.042,0.]]
 var prev=[]
 var old=Vector3.ZERO
 var n=40
 for i in rows.size():
  var row=rows[i]
  var rib=i-1 # Keep the thoracic landmarks above the extra seat ring.
  var mid=Vector3(0,row[0],row[4])
  var ring=[]
  for k in n:
   var theta=TAU*k/n
   var u=sin(theta)
   var v=cos(theta)
   var side=absf(u)
   var x=signf(u)*pow(side,.89)*row[1]
   var y=row[0]
   var z=signf(v)*pow(absf(v),.862)*d*(row[2] if v>0. else row[3])+row[4]
   var ridge=sin(PI*side)
   if i<=6:
    # Paired gluteal volumes taper into the sacrum and lumbar spine.
    var back=maxf(0.,-v)
    z-=back*ridge*[.059,.105,.099,.045,.033,.015,.008][i]
    y+=back*back*[.0,.016,.028,.034,.034,.037,.037][i]
    y-=maxf(0.,v)*[.0,.014,.025,.032,.032,.037,.037][i]
    x*=1.+[.0,.028,.027,.009,.009,.0,.0][i]*(1. if female else .69)
   if i>=7 and i<=9:
    if i<9:y-=.042*v*absf(v)
    z+=maxf(v,0.)*(p.mass-1.)*.22
   if rib>=8 and rib<=16:
    if v>=0.:
     # Broad sternum between the paired volumes, rising toward the axilla.
     z+=sternum*row[5]*v*(.53+.62*ridge if p.female else .57+.69*ridge)
     y-=row[5]*ridge*(.048 if p.female else .026)
     # Soften the sternum and taper the lower ribs into the flank.
     var oblique=exp(-pow((side-.69)/.231,2.))
     var power=p.muscle*(.61 if p.female else 1.)
     z+=v*power*oblique*[.021,.031,.023,.011,.0,.0,.0,.0,.0][rib-8]
     z-=v*power*exp(-side*9.)*.021
     if rib>=11:
      var pec=exp(-pow((side-.44)/.348,2.))
      z+=v*power*pec*[.006,.032,.054,.047,.03,.004][rib-11]
      y+=side*side*[.008,.016,.029,.023,.011,.0][rib-11]
    else:
     var blade=exp(-pow((side-.54)/.29,2.))
     z-=blade*.079*p.muscle*smoothstep(8.,13.,rib)
     z+=.032*exp(-side*8.)
   if rib>=15:
    # Let the clavicles descend towards the notch. The rear plane
    # continues up the trapezius instead of ending in a horizontal cap.
    var j=rib-15
    var notch=exp(-side*6.)
    y-=maxf(v,0.)*[.031,.066,.094,.084,.063,.041][j]*(.72+.28*notch)
    y+=maxf(-v,0.)*[.004,.012,.02,.025,.033,.036][j]
    z+=maxf(v,0.)*ridge*[.0,.0,.011,.035,.021,.005][j]
    if rib>16:
     # Shallow medial hollow between the SCM insertions.
     z-=maxf(v,0.)*notch*[.009,.019,.027,.014][rib-17]
     y+=ridge*maxf(v,0.)*[.012,.025,.02,.004][rib-17]
     z-=maxf(-v,0.)*ridge*[.061,.042,.023,.012][rib-17]*p.muscle
     y-=side*side*[.0,.006,.014,.017][rib-17]
   ring.append(p.Shape.trunk(p,Vector3(x,y,z),u,v,l))
  var center=old.lerp(mid,.5)
  if i==0:cap(ring,mid,leggings,Vector3.DOWN)
  elif p.v[19]==4 and p.female and rib>=6 and rib<=10:Wear.corset(self,prev,ring,center)
  elif rib==4 and p.v[19] in [2,4]:Wear.braid(self,prev,ring,center,welts)
  elif p.female and rib in [11,15]:preload("res://anatomy/underwear.gd").bodice(self,prev,ring,center,int(rib==15))
  else:
   var tint=skin
   if rib<=2 or (p.female and rib in [12,13,14]):tint=leggings
   if rib in [3,5]:tint=piping
   if rib==4:tint=welts
   link(prev,ring,center,tint)
  old=mid
  prev=ring
 preload("res://anatomy/neck.gd").build(self,p,l+.244,p.heads-hip-1.,neck,head_frame,prev,old)
 soften(0,.82)
 preload("res://anatomy/human_form.gd").sockets(self)
 return finish()

# The short humerus needs an early deltoid insertion. Give the cap a
# continuous slope in joint space without moving the elbow.
func upper_arm(s):
 var u=p.arm
 var b=elbow
 var d=u*(1.17 if female else 1.21)
 var rows=[
  [-b-u*.76,u*.268,u*.294],[-b-u*.519,u*.594,u*.634],
  [-b,u*.791,u*.804],[-b*.79,u*.878,u*.947,.017],
  [-b*.61,u*.983,u*1.044,.027,-.012],[-b*.478,u*1.03,u*1.091,.01,-.015],
  [-b*.35,u*1.064,u*1.046,-.012,-.014],[-b*.242,d*.921,d*.947,-.016,-.009],
  [-.118,d*.97,d*.989,-.019,-.008],[-.029,d*.944,d,-.021,-.014],
  [.052,d*.871,d*.94,-.023,-.022],[.119,d*.716,d*.802,-.027,-.034],
  [.169,d*.536,d*.56,-.029,-.05],[.192,d*.286,d*.314,-.031,-.059]]
 volume(s,rows,[joint_tone,joint_tone,skin,skin,skin,skin,skin,skin,skin,skin,skin,skin,skin,skin],
  12,.953,.753,deltoid.bind(s))
 # Apply the clavicle slope after lofting. A tilted ring otherwise
 # changes which side of a quad faces its original horizontal centre.
 for i in vertices.size():
  var v=vertices[i]
  var t=clampf((v.y+.47)/.54,0.,1.)
  var w=t*t*(3.-2.*t)
  var slope=.31*s*v.x+.024
  var dy=1.-slope*6.*t*(1.-t)/.54
  v.y-=w*slope
  vertices[i]=v
  var normal=normals[i]
  normal.y/=dy
  normal.x+=.31*s*w*normal.y
  normals[i]=normal.normalized()
 preload("res://anatomy/human_form.gd").sockets(self,"arm",s)
 return finish()

func deltoid(point,x,z,r,s):
 var shaft=Sections.upper_arm(point,x,z,r,s,elbow,p.muscle*(.69 if female else .92),p.arm*.82)
 var cap=smoothstep(-.45,-.215,point.y)
 return shaft.lerp(point,cap)

const Form=preload("res://anatomy/human_form.gd")

# Keep the medial knee landmark common to both halves. The short femur
# leaves less space between the seat and the quadriceps insertion.
func thigh(s):
 var length=hip-knee_height
 var knee=Sections.knee_radius(p)
 var u=socket
 var quad=u*lerpf(1.,p.muscle,.32)*(.964 if female else 1.014)
 var rows=[
  [-length-knee*.93,knee*.34,knee*.384,.012,-s*.051],
  [-length-knee*.54,knee*.821,knee*.874,.013,-s*.051],
  [-length*.987,knee*1.031,knee*1.079,.012,-s*.051],
  [-length*.884,knee*1.111,knee*1.206,.026,-s*.043],
  [-length*.788,lerpf(knee,quad,.358),lerpf(knee,quad,.498),.041,-s*.021],
  [-length*.67,quad*.811,quad*.914,.049,-s*.003],
  [-length*.535,quad*.902,quad*1.048,.038,s*.006],
  [-length*.403,quad*.966,quad*1.126,.013,s*.006],
  [-length*.306,u*1.037,u*1.197,-.012,s*.007],
  [-length*.211,u*1.08,u*1.262,-.042,s*.005],
  [-length*.098,u*1.098,u*1.307,-.066],
  [.024,u*1.03,u*1.207,-.064,-s*.012],
  [.135,u*.891,u*1.09,-.052,-s*.025],[.21,u*.679,u*.871,-.032,-s*.048]]
 preload("res://anatomy/underwear.gd").thigh(self,rows,s,32,femoral.bind(s,length,knee))
 Form.joint(self,-length,-s*.051,knee*1.17)
 Form.sockets(self,"leg",s)
 return finish()

func femoral(point,x,z,r,s,length,knee):
 var gain=lerpf(.81,1.08,p.relief)*p.muscle*(.63 if female else .88)
 var shape=Sections.thigh(point,x,z,r,s,length,gain,knee)
 # Round the inner adductors into the groin without crossing the midline.
 var gap=socket+shape.x*s
 var limit=socket*.16
 if gap<limit:
  shape.x=s*(-socket+limit*exp((gap-limit)/limit))
 return shape

func shin(s):
 var u=Sections.knee_radius(p)
 var calf=u*lerpf(.969,1.023,p.relief)*(1.074 if female else 1.112)*lerpf(1.,p.muscle,.48)
 var b=knee_height-.236
 var r=p.foot*.362
 # Compact calf with a broad tibial head; preserve the existing foot socket.
 Form.shin(self,s,[
  [-b-.081,r*.752,r*.794,-.01],[-b,r*.958,r*1.024,-.017],
  [-b*.931,r*.935,r*1.068,-.025,.001],[-b*.837,r*.933,r*1.086,-.039,.003],
  [-b*.732,r*1.14,r*1.272,-.058,.002],[-b*.618,calf*.812,calf*.877,-.067,-.007],
  [-b*.502,calf*.948,calf*.998,-.082,-.011],[-b*.397,calf,calf*1.046,-.083,-.018],
  [-b*.307,calf*.981,calf*1.014,-.068,-.024],[-b*.228,calf*.921,calf*.956,-.042,-.031],
  [-b*.163,u*.991,u*1.022,-.025,-.038],[-b*.114,u*.961,u*.979,.001,-.046],
  [-b*.072,u*.985,u*1.007,.012,-.051],[-.012,u*.99,u*1.039,.014,-.051],
  [.059,u*.935,u*.99,.014,-.051],[u*.856,u*.45,u*.527,.012,-.051]],.79)
 Form.joint(self,0.,-s*.051,u*1.14)
 return finish()

# Keep the flexor mass close to the elbow. The distal rings transition
# from muscle-driven width to the fixed base of the palm.
func forearm(s):
 var b=forearm_length
 var u=p.arm
 var w=p.palm*.352
 var gain=lerpf(.81,1.08,p.relief)*p.muscle*(.54 if female else .71)
 var hinge=skin.lerp(joint_tone,.32)
 var rows=[
  [-b-.072,w*.87,w*.766,.003],[-b-.014,w*.992,w*.863,.002],
  [-b*.96,w*1.013,w*.889,.001],[-b*.891,w*1.063,w*.943,.001,.002],
  [-b*.785,lerpf(w,u*.743,.57),lerpf(w*.916,u*.723,.56),.001,.004],
  [-b*.656,u*.749,u*.738,.002,.003],
  [-b*.531,u*.863,u*.842,.009,.011],
  [-b*.412,u*.948,u*.927,.016,.017],
  [-b*.316,u*.978,u*.965,.019,.017],
  [-b*.224,u*.958,u*.963,.014,.012],
  [-b*.143,u*.91,u*.932,.003,.008],
  [-b*.073,u*.846,u*.87,-.009,.004],
  [-.019,u*.813,u*.819,-.016],[u*.403,u*.69,u*.711,-.016],
  [u*.732,u*.312,u*.351,-.011]]
 volume(s,rows,[skin,skin,skin,skin,skin,skin,skin,skin,skin,skin,skin,skin,hinge,hinge,hinge],
  12,.938,.78,Sections.forearm.bind(s,b,gain,u*.82))
 Form.socket_end(self,b,false)
 Form.joint(self,0.,0.,u*.961)
 return finish()
