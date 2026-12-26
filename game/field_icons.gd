extends RefCounted

# Small line drawings on a 20-unit grid. Kept in UI space so that they
# remain crisp on the atlas, on world labels and on the potion belt.
const INK=Color("111821")
const BOTTLES={"hp":Color("ff8978"),"mp":Color("79cdfc"),"stress":Color("d4a0ff")}
const GLYPHS={
 "@":[[0,-9,7,-5,6,2,0,9,-6,2,-7,-5,0,-9],[0,-5,0,4],[-3,-2,3,-2]],
 "%":[[-8,-7,8,-7,8,7,-8,7,-8,-7],[2,-7,-2,-1,2,0,-2,7],[-8,0,-5,0],[5,0,8,0]],
 "V":[[-6,-4,6,-4,3,1,-3,1,-6,-4],[0,1,0,7],[-4,7,4,7]],
 "!":[[-7,1,-7,-4,-4,-7,4,-7,7,-4,7,1,4,3,4,7,-4,7,-4,3,-7,1],[-4,-2,-2,-1],[4,-2,2,-1],[0,5,0,7]],
 "H":[[-7,8,6,4],[-6,4,7,8]],
 "S":[[-5,-2,-5,-5,-3,-8,3,-8,5,-5,5,-2],[-7,-2,7,-2,7,7,-7,7,-7,-2],[0,1,0,4]],
 "T":[[-8,-5,-6,3,-3,6,3,6,6,3,8,-5],[ -7,-2,-4,1,-3,-3,0,1,3,-3,4,1,7,-2],[0,6,0,9]],
 "~":[[-8,2,-5,6,5,6,8,2,-8,2],[0,6,0,9],[0,2,0,-5,-3,-7,-6,-5],[0,-4,3,-7,6,-5]],
 ">":[[-8,-6,-3,-6,-3,-1,2,-1,2,4,7,4,7,8],[6,-8,6,-1],[3,-4,6,-1,9,-4]],
 "<":[[-8,7,-8,-3,-4,-7,4,-7,8,-3,8,7],[6,1,-3,1],[0,-2,-3,1,0,4]],
 "v":[[-7,7,7,7],[-4,6,-4,2,4,2,4,6],[-7,1,7,1]],
 "?":[[-6,-2,-4,-6,0,-8,4,-6,6,-2,6,5,0,8,-6,5,-6,-2],[-3,0,-2,2],[3,0,2,2]],
 "§":[[0,-4,-4,-6,-8,-6,-8,5,-4,5,0,7,4,5,8,5,8,-6,4,-6,0,-4,0,7]],
 "$":[[-8,6,-8,-3,-5,-6,5,-6,8,-3,8,6,-8,6],[-8,-1,8,-1],[0,-1,0,3]],
 "K":[[-8,6,1,-3],[0,-6,3,-9,7,-8,8,-4,5,-1,1,-2,0,-6],[-5,3,-2,6],[-8,6,-6,8]],
 "*":[[-8,-2,-4,-7,4,-7,8,-2,0,8,-8,-2,8,-2],[-3,-2,0,8,3,-2]],
 "o":[[-5,-8,5,-8,7,-3,7,3,5,8,-5,8,-7,3,-7,-3,-5,-8],[-6,-4,6,-4],[-6,4,6,4],[0,-7,0,7]],
 "frost":[[0,-9,0,9],[-8,-5,8,5],[-8,5,8,-5],[-3,-6,0,-4,3,-6],[-3,6,0,4,3,6]],
 "fire":[[-6,4,-6,0,-3,-4,-2,0,1,-9,6,-1,6,4,2,8,-2,8,-6,4]],
 "vampiric":[[0,-9,-6,1,-5,5,-2,8,2,8,5,5,6,1,0,-9],[-3,2,-2,4]],
 "stone":[[-8,0,-3,-7,4,-6,8,1,5,7,-6,7,-8,0],[-3,-7,1,0,8,1],[1,0,-2,7]],
 "lightning":[[3,-9,-6,1,0,1,-3,9,7,-2,1,-2,3,-9]],
 "blade":[[-7,7,5,-5],[-7,1,-1,7],[-4,1,4,-8,8,-8,8,-4,-1,4]],
 "bottle":[[-3,-6,-3,-3,-7,1,-6,6,-3,8,3,8,6,6,7,1,3,-3,3,-6],[-4,-7,4,-7]]
}
const ALIAS={"piercing":"blade","i":"V","_":"v","poison":"!"}

func paint(g,p,key,color,size=22.):
 var unit=size/20.
 var symbol=ALIAS.get(key,key)
 if BOTTLES.has(key):
  color=BOTTLES[key]
  symbol="bottle"
  g.draw_circle(p+Vector2(0,-8)*unit,2.4*unit,Color("d9a66a"))
  g.draw_colored_polygon(PackedVector2Array([p+Vector2(-5,1)*unit,p+Vector2(5,1)*unit,p+Vector2(4,5)*unit,p+Vector2(0,7)*unit,p+Vector2(-4,5)*unit]),color)
  var center=p+Vector2(0,3.5)*unit
  if key=="hp":
   g.draw_line(center-Vector2(2,0)*unit,center+Vector2(2,0)*unit,INK,1.3*unit)
   g.draw_line(center-Vector2(0,2)*unit,center+Vector2(0,2)*unit,INK,1.3*unit)
  elif key=="mp":g.draw_line(center+Vector2(-1,2)*unit,center+Vector2(1,-2)*unit,INK,1.8*unit)
  else:g.draw_arc(center+Vector2.UP*.7*unit,2.4*unit,.15,PI-.15,10,INK,1.3*unit,true)
 for line in GLYPHS.get(symbol,[]):
  var points=PackedVector2Array()
  for i in range(0,line.size(),2):
   points.append(p+Vector2(line[i],line[i+1])*unit)
  g.draw_polyline(points,color,maxf(1.3,1.7*unit),true)
 if key in ["H","i","_"]:
  paint(g,p-Vector2(0,3 if key=="H" else 7)*unit,"fire",color,size*.66)

# Old saves and the shared terminal item names still contain enchantment tags.
const ENCHANTS={"🔥":"fire","☣️":"poison","❄️":"frost","⚡":"lightning","🗡️":"blade"}
func item(g,text,x,y,points,color,width):
 for tag in ENCHANTS:
  if tag in text:
   var key=ENCHANTS[tag]
   paint(g,Vector2(x+10,y-6),key,g.TINT.get(key,g.GOLD),21)
   text=text.replace(tag+" ","").replace(tag,"ур. ")
   x+=26
   width-=26
   break
 g.txt(text,x,y,points,color,width)
