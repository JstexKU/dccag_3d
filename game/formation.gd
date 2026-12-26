extends RefCounted

# Keep combat, UI and equipment indices stable. Only the positions are compacted.
static func walking(h):
 return h.hp>0 and not h.get("dead",false) and not h.get("downed",false)

static func visible_in(h,mode):
 if h.get("dead",false):return false
 return mode=="arena" or mode=="gate" or walking(h)

static func order(party):
 var slots=[]
 for i in party.size():
  if walking(party[i]):slots.append(i)
 return slots

static func next_slot(party,slot,direction):
 for step in party.size():
  var i=posmod(slot+direction*step,party.size())
  if walking(party[i]):return i
 return -1

static func street(target,trail,offset,rank):
 if rank==0 or trail.is_empty():return target
 if rank>=trail.size():return trail.back()+Vector2(rank-trail.size()+1,0)
 if rank+1==trail.size():return trail[rank]
 return trail[rank].lerp(trail[rank+1],minf(offset.length(),1.))

static func dungeon(origin,history,offset,rank):
 if rank==0:return origin-offset
 var spread=Vector2(.41 if rank%2 else -.41,.41 if rank<3 else -.41)
 if rank>=history.size():return history.back()+spread
 var tail=history[rank+1] if history.size()>rank+1 else history[rank]+spread
 return history[rank].lerp(tail,minf(offset.length(),1.))

static func companion(rank):
 var x=(-1 if rank%2 else 1)*(1.12 if rank<3 else 2.26)
 # Keep the centre clear for the party member walking to the counter.
 return Vector3(x,.086,3.36 if rank<3 else 3.04)
