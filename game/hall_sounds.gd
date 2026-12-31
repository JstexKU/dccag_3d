extends RefCounted

# Original Foley clips. Keep both synthesis and playback off the gameplay RNG.
static func fill(bank):
 var rng=RandomNumberGenerator.new()
 rng.seed=30077
 var extra=["steps","rustle","crackle","pour"]
 for n in 9+extra.size():
  var clips=[]
  for take in 2:
   var rate=16000
   var data=PackedByteArray()
   var samples=rate if n!=9 else int(rate*.32)
   data.resize(samples*2)
   var low=0.
   var pitch=1.+take*.14
   var pop=0.
   for i in samples:
    var t=float(i)/rate
    var noise=rng.randf_range(-1.,1.)
    low=lerpf(low,noise,.18)
    var x=0.
    var u=fposmod(t,.31)
    var f=TAU*t*pitch
    match n:
     0,4: # Crowd murmur and overlapping footsteps.
      x=low*.68+sin(f*156.+sin(26.*t)*2.)*.18+sin(f*113.+sin(19.*t))*.13
      x+=sin(460.*u)*exp(-23.*u)*.67
     1,6: # A page turning, shears on cloth.
      x=(noise-low)*pow(absf(sin(t*7.)),6.)*.59
      if n==6:x+=sin(8510.*u)*exp(-79.*u)
     2:x=.36*sin(239.*f)+.21*sin(481.*f)*exp(-2.*t)+low*.13
     3:x=(sin(833.*f)+.48*sin(1981.*f))*exp(-19.*u)
     5:x=low*(1.-t)+noise*exp(-14.*u)*.31
     7:x=sin(u*(1800.+3800.*u)*pitch)*exp(-13.*u)
     8:x=.49*sin(84.*f+sin(t*12.))+.23*sin(168.*f)+low*.34
     9:
      x=(low*1.6+.38*sin(560.*t))*exp(-19.*t)+low*.44*exp(-48.*absf(t-.14))
     10:x=(noise-low)*(.23+.17*sin(18.*t))*(1.-t)
     11:
      if rng.randf()<.00081:pop=rng.randf_range(.41,1.)
      pop*=.986
      x=noise*(pop+.06)+low*.18
     12:
      x=low*.46+sin(u*(2130.+6900.*u)*pitch)*.35*exp(-19.*u)
    var fade=smoothstep(0.,.019,t)*(1.-smoothstep(.59,1.,t))
    data.encode_s16(i*2,clampi(int(x*fade*23900.),-32767,32767))
   var clip=AudioStreamWAV.new()
   clip.format=AudioStreamWAV.FORMAT_16_BITS
   clip.mix_rate=rate
   clip.data=data
   clips.append(clip)
  bank["hall"+str(n) if n<9 else extra[n-9]]=clips

# Short world-space sounds share the existing bank. Music and continuous
# background tracks remain on the main mixer, independently of camera motion.
var players=[]
var randomizer=RandomNumberGenerator.new()
var next_work=0.
var next_detail=0.
var last_step=-1.
var turn=0
var venue=-1

func enter(world,parent,n):
 venue=n
 randomizer.seed=8821+n
 turn=0
 next_work=world.game.t+1.1
 next_detail=world.game.t+2.6
 last_step=-1.
 if world.game.bank.is_empty():return
 for i in 4:
  var player=AudioStreamPlayer3D.new()
  # Orthographic camera is high above the miniature. Preserve left/right
  # placement while avoiding distance loss from that fixed height.
  player.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
  player.panning_strength=2.2
  player.attenuation_filter_cutoff_hz=20500.
  parent.add_child(player)
  players.append(player)

func clear():
 for player in players:
  player.stop()
  player.stream=null
 players.clear()

func levels(game):
 for player in players:
  if not player.playing:continue
  var channel=player.get_meta("channel")
  var volume=game.prefs_ui.values[channel]*.01 if game.sfx_on else 0.
  player.volume_db=player.get_meta("base")+linear_to_db(maxf(volume,.00001))

func play(game,key,pos,db,channel=3):
 if not game.sfx_on or game.paused or (game.test and not game.audio_probe):return
 if game.prefs_ui.values[channel]==0:return
 for player in players:
  if player.playing:continue
  var clips=game.bank[key]
  player.stream=clips[randomizer.randi_range(0,clips.size()-1)]
  player.position=pos
  player.pitch_scale=randomizer.randf_range(.93,1.065)
  player.set_meta("base",float(db))
  player.set_meta("channel",channel)
  player.volume_db=db+linear_to_db(game.prefs_ui.values[channel]*.01)
  player.play()
  return

func footfall(world,a,previous):
 if players.is_empty() or a.amount<.45 or world.game.t-last_step<.22:return
 if floori(previous/PI)==floori(a.phase/PI):return
 last_step=world.game.t
 play(world.game,"steps",a.root.position,-30.)

func frame(world,rooms,t,strike):
 var game=world.game
 if players.is_empty() or game.paused or not game.sfx_on:return
 if strike:play(game,"anvil",Vector3(.22,1.32,-1.13),-25.,2)
 if t<next_work and t<next_detail:return
 var count=world.indoor_count
 var activity=clampf(.16+.075*count+.32*rooms.day,0.,1.)
 if venue==3 and count==8:activity=1.
 if venue in [7,8]:activity=maxf(.61,activity)
 var db=-30.+8.*activity
 if t>=next_work:
  var at=Vector3(0,1.18,-1.)
  match venue:
   0:at=Vector3(-4.65 if turn%2==0 else 5.57,1.3,-1.)
   1:at=Vector3(-5.65 if turn%2 else 0.,1.1,-.65)
   2:at=Vector3(-5.43 if turn%2 else 5.43,1.3,-2.62)
   3:at=Vector3(-5.35 if turn%2 else 5.35,1.1,.3)
   4:at=Vector3(-5.36,1.3,.5)
   5:at=Vector3(-3.67,1.32,.04)
   7:at=Vector3(5.43,1.68,.27) if turn%2 else Vector3(-6.54,1.53,-.81)
   8:
    at=Vector3(0,2.39,-3.85)
    if rooms.gate_ready(game):db+=4.
  var work="hall"+str(venue)
  if turn%2:
   work={1:"page",3:"mug",6:"shears"}.get(venue,work)
  play(game,work,at,db)
  turn+=1
  next_work=t+randomizer.randf_range(3.1,5.6)+(1.-activity)*4.+(3. if venue==2 else 0.)
 if t>=next_detail:
  var side=-1. if randomizer.randf()<.5 else 1.
  match venue:
   0:play(game,"rustle",Vector3(side*5.6,2.9,-2.6),db-2.)
   1:play(game,"steps",Vector3(5.65,.05,1.98),db-4.)
   2:play(game,"crackle",Vector3(side*2.52,1.46,-3.31),db-5.)
   3:
    if count>=4 and randomizer.randf()<.62:play(game,"hall0",Vector3(side*5.35,1.3,.3),db-3.)
    else:play(game,"crackle",Vector3(-5.28,.6,-2.64),db)
   4:
    if count==10:play(game,"steel",Vector3(5.36,1.3,.5),db-6.)
    else:play(game,"page",Vector3(-5.36,1.,.5),db-2.)
   5:play(game,"crackle",Vector3(-5.38,.56,-2.38),db)
   6:play(game,"rustle",Vector3(-5.65,1.,-.33),db)
   7:play(game,"pour",Vector3(-5.54,1.54,-.81),db)
   8:play(game,"crackle",Vector3(side*5.73,1.64,.59),db)
  next_detail=t+randomizer.randf_range(3.6,6.1)+(1.-activity)*2.
