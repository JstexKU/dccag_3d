extends RefCounted

static func build(face,hinge,center,jaw_end,gap):
 var x=face.muzzle_width
 var jaw=face.jaw
 var front=face.front
 # Keep the hinge broad and tuck the chin behind the nose.
 face.arcade([[hinge,.207,jaw*1.081,.146,.151],[.331,.176,x*1.26,.111,.139],
   [center,.189,x*1.081,.089,.092],[jaw_end-.052,.202,x*.886,.074,.065],
   [jaw_end,.211,x*.591,.055,.044]],face.undercoat)
 face.arcade([[.267,.237,jaw*.847,.027,.02],[center,gap,x*1.072,.026,.027],
   [front-.068,gap+.004,x*.968,.022,.021],[jaw_end-.004,gap+.006,x*.685,.012,.014]],face.p.ink)
 face.arcade([[.196,.345,jaw*1.066,.136,.105],[.311,.352,x*1.27,.144,.103],
   [center,.352,x*1.096,.145,.102],
   [front-.072,.335,x,.106,.088],
   [front,.339,x*.781,.061,.071]],face.skin)
