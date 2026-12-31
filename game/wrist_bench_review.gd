extends "res://halls_review.gd"
var scene

func frames(label):
 var ms=[]
 var cpu=[]
 var visible=0
 for i in 72:
  game.t=2.+i/60. if label!="battle" else .12+i/92.
  var start=Time.get_ticks_usec()
  scene.update_world(1./60.)
  var update=Time.get_ticks_usec()-start
  await RenderingServer.frame_post_draw
  if i>=12:
   cpu.append(update*.001)
   ms.append((Time.get_ticks_usec()-start)*.001)
 for a in scene.actors:
  if a.root.visible:visible+=1
 var avg=ms.reduce(func(x,y):return x+y)/ms.size()
 ms.sort()
 cpu.sort()
 print("FRAME ",label," actors ",visible," fps ",1000./avg," mean ",avg," median ",ms[30]," p95 ",ms[56]," update ",cpu[30])

func run():
 game.menu=false
 game.step("new42")
 game.command("city")
 scene=game.district
 scene.hour=14.
 await frames("town")
 game.command("walk3")
 for i in 160:
  if game.s.visit:break
  game.step("tick")
 assert(game.s.visit)
 scene.hour=19.
 for i in 40:scene.update_world(.1)
 await frames("inn")
 game.command("back")
 game.step("new42")
 game.command("go")
 for i in 300:
  if game.s.combat:break
  game.step("tick")
 assert(game.s.combat)
 game.action={}
 scene.update_world(0.)
 game.action={"a":{"hero":true,"id":0,"style":scene.actors[0].weapon},"lineup":game.s.enemies,"at":0.,"duration":1.,"src":game.hero_pos(0),"targets":[game.foe_pos(0)],"before":game.s.party,"wounds":{}}
 await frames("battle")
 for n in [1,5]:
  var samples=[]
  for cycle in 7:
   var start=Time.get_ticks_usec()
   for k in 21:
    for j in n:
     var a=scene.actors[j]
     scene.HeroMotion.walk(a)
     a.wristL.rotation=a.gripL
     a.wristR.rotation=a.gripR
     scene.HeroMotion.combat(a,a.weapon,k*.05,game.IMPACT,"",0.,false)
     scene.ArmorFit.shoulders(a)
   if cycle>0:samples.append((Time.get_ticks_usec()-start)/21.)
  samples.sort()
  print("POSE ",n," us ",(samples[2]+samples[3])*.5)
 print("BENCH PASS")
 quit()
