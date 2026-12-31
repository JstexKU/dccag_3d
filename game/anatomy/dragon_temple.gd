extends RefCounted

static func brow(f,s):
 var root=Vector3(s*f.w*.741,.792,.044)
 var tone=f.skin.lerp(f.p.hair,.18)
 f.g.sweep([f.surface(s*f.w*.26,.60),f.surface(s*f.w*.52,.639,.026),
  f.surface(s*f.w*.77,.688,.022),root+Vector3(s*.024,-.062,.056),root],
  [.016,.055,.077,.106,.112],[f.skin,f.skin,tone,tone,tone],.59,8,Vector3.BACK)

static func cheek(f,s):
 # Broad temporal plate above a narrow, lower zygomatic spur.
 for row in [[.577,.431,1.30,-.55,.119],[.389,.216,1.20,-.339,.078]]:
  var start=Vector3(s*f.w*.76,row[0],.28)
  var cheek=Vector3(s*f.w*1.013,row[0]-.016,.014)
  var tip=Vector3(s*f.w*row[2],row[1],row[3])
  var tone=f.skin.lerp(f.p.hair,.14)
  f.g.sweep([start,cheek,cheek.lerp(tip,.55),tip],
   [.052,row[4],row[4]*.66,.002],[f.skin,tone,tone,tone],.77,8,Vector3.RIGHT*s)
