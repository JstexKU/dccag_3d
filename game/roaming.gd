extends RefCounted

# Simulation coordinates remain absolute even when the map viewport scrolls.
var tracks={}
func sample(pack,tile,origin,dt,speed,manual):
 var id=int(pack.pack)
 if not tracks.has(id) or tracks[id].target.distance_to(tile)>1.45:
  tracks[id]={"pos":tile,"target":tile,"yaw":(origin-tile).angle_to(Vector2.DOWN),"cycle":0.,"weight":0.,"rate":0.}
 var tr=tracks[id]
 if tr.target!=tile:
  tr.target=tile
  tr.rate=tr.pos.distance_to(tile)/(.135 if manual else .28)
 var delta=dt*speed
 var previous=tr.pos
 if previous!=tile:
  var dir=tile-previous
  tr.yaw=rotate_toward(tr.yaw,atan2(dir.x,dir.y),delta*26.)
  tr.pos=previous.move_toward(tile,delta*tr.rate)
 var moved=tr.pos.distance_to(previous)
 var small=pack.type in ["rat","goblin","lizard","obsidian_beetle","astral_weaver"]
 var stride=.49 if small else (.93 if pack.type in ["dragon","deep_troll","mini_colossus"] else .71)
 tr.cycle=fposmod(tr.cycle+moved/stride,1.)
 tr.weight=move_toward(tr.weight,1. if moved>0 else 0.,delta*(20. if moved>0 else 8.))
 return tr
