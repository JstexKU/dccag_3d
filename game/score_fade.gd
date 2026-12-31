extends RefCounted

# Rotate the current mix towards a single track, including on a reversal.
# The sum of squared gains stays constant once the initial fade-in finishes.
var target=""
var weights={}
var origin={}
var elapsed=0.
var duration=0.
var radius=0.
var angle=0.
var outgoing=0.

func advance(key,dt,seconds):
 if key!=target:
  target=key
  elapsed=0.
  duration=seconds
  origin=weights.duplicate()
  var incoming=origin.get(key,0.)
  origin.erase(key)
  outgoing=0.
  for k in origin:outgoing+=origin[k]*origin[k]
  outgoing=sqrt(outgoing)
  angle=atan2(outgoing,incoming)
  radius=sqrt(outgoing*outgoing+incoming*incoming)
 if elapsed>=duration:return
 elapsed=minf(duration,elapsed+dt)
 if elapsed>=duration:
  weights.clear()
  weights[key]=1.
  origin.clear()
  return
 var progress=smoothstep(0.,duration,elapsed)
 var amplitude=lerpf(radius,1.,progress)
 var arc=angle*(1.-progress)
 var scale=amplitude*sin(arc)/outgoing if outgoing>0. else 0.
 for k in origin:weights[k]=origin[k]*scale
 weights[key]=amplitude*cos(arc)
