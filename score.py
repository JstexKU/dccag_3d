"""Seven original stereo cues. Procedural sample bank, round-robin strings, felt piano, drums and room responses."""
import sys
import numpy as np,subprocess,pathlib,functools
R=44100
rng=np.random.default_rng(515)
out=pathlib.Path('game/music')
pi=np.pi
def noise(n,hz,low=0):
 f=np.fft.rfftfreq(n,1/R)
 return np.fft.irfft(np.fft.rfft(rng.standard_normal(n))*np.exp(-(f/hz)**2)*(f>=low),n)
@functools.lru_cache(None)
def sample(inst,note):
 f=440*2**((note-69)/12)
 t=np.arange(int(R*dict(bow=6,keys=4,bass=4,pulse=1.2,drum=1.7,rim=.46,brush=.24).get(inst,3)))/R
 q=t*2*pi*f
 if inst=='bow':
  # staggered bow attacks, vibrato and drifting tuning
  v=np.zeros_like(t)
  for ratio in [.994,1.001,1.005]:
   phase=q*ratio+.22*np.sin(t*rng.uniform(27,34)+rng.uniform(0,6))+.3*np.sin(t*4.4)
   for k in range(1,11):
    v+=np.sin(phase*k+rng.uniform(0,6))*k**-1.42*(.88+.12*np.sin(t*2.7+k))
  v=(v+.13*noise(len(t),2900,750))*(1-np.exp(-5*t))**1.8
 elif inst=='lute':
  v=np.zeros_like(t)
  for harmonic in range(1,13):
   # Double courses, offset attacks and a short plectrum transient.
   k=harmonic
   pair=np.sin(q*k)+.68*np.sin(q*k*1.0037-.28*k)
   v+=pair*np.sin(.22*pi*k)*np.exp(-t*(2.3+.89*k))/(k**1.12)
  v+=.09*noise(len(t),5500,700)*np.exp(-t*79)
 elif inst=='keys':
  v=np.zeros_like(t)
  for k in range(1,13):
   p=q*k*np.sqrt(1+.00032*k*k)
   v+=(np.sin(p)+.68*np.sin(p*1.0019))*np.exp(-t*(.94+.18*k**1.53))*[1,.64,.26,.18,.09,.07,.07,.04,.03,.02,.01,.01][k-1]
  v+=noise(len(t),3200)*.32*np.exp(-42*t)
 elif inst=='bass':
  v=np.tanh(1.45*np.sin(q)+.42*np.sin(2*q)+.21*np.sin(3*q))*np.exp(-.32*t)*(1-np.exp(-19*t))
 elif inst=='pulse':
  v=np.sin(2*pi*49*t+28*(1-np.exp(-32*t)))*np.exp(-7*t)+.18*noise(len(t),3500)*np.exp(-87*t)
 elif inst=='drum':
  v=sum(np.sin(q*k+4*(1-np.exp(-21*t)))*np.exp(-t*3*k)/k for k in [1,1.47,2.14,3.8])+.9*noise(len(t),1700)*np.exp(-23*t)
 elif inst=='rim':
  v=noise(len(t),8200,380)*np.exp(-21*t)+.46*np.sin(t*1120)*np.exp(-27*t)
 else:v=noise(len(t),12900,6100)*np.exp(-38*t)
 return (v/np.max(abs(v))*np.minimum(1,t*480)).astype('f')
for name,bpm,base,prog,mel in [
 ('town',80,38,[0,-4,3,-2,0,5,-4,-2],[7,10,14,12,7,5,3,2,0]),
 ('market',98,40,[0,3,5,-2,0,7,5,3],[3,7,10,7,5,2,0,7]),
 ('inn',106,45,[0,-2,-4,-2,3,-2,5,0],[12,10,7,5,3,7,2,0]),
 ('forge',87,36,[0,0,-2,3,0,-4,5,-2],[0,7,3,2,0,-2,3,7]),
 ('deep',63,37,[0,0,-4,-2,5,3,-4,-2],[12,7,2,3,-2,0,10,7]),
 ('minstrel',112,38,[0,3,-2,0,5,3,-2,0],[12,7,10,12,15,14,10,7]),
 ('fight',133,38,[0,-4,-2,0,3,5,-4,-2],[0,7,12,10,7,5,3,2])]:
 if '--minstrel' in sys.argv and name!='minstrel':continue
 if name=='minstrel':rng=np.random.default_rng(744)
 beat=60/bpm
 N=round(96*beat*R)
 a=np.zeros((N,2),'f')
 def put(at,midi,inst,g,pan=.5,length=4):
  v=sample(inst,midi)
  n=min(len(v),int(length*beat*R))
  x=v[:n].copy()
  l=min(n//2,int(R*(.55 if inst=='bow' else .095)))
  x[-l:]*=np.linspace(1,0,l)
  i=int(at*R*beat)%N
  val=x[:,None]*np.sqrt([1-pan,pan])*g*rng.uniform(.85,1.08)
  k=min(N-i,n)
  a[i:i+k]+=val[:k]
  a[:n-k]+=val[k:]
 hard=name in ['fight','forge']
 for j in range(24):
  m=prog[j%8]; at=j*4; root=base+m
  shape=[0,3,7,14] if m in [0,5,7] else [0,4,7,14 if m!=-4 else 11]
  for k,d in enumerate(shape):
   pitch=root+12+d
   put(at-.3+k*.054,pitch,'bow',.114 if k!=3 else .061,[.23,.8,.58,.11][k],5.3)
   if name!='deep' and j%4!=3:put(at+k*.022,pitch,'keys',.122,.32+k*.1,3.7)
  put(at,root,'bass',.25,.5,3.96)
  if j%2==0 or name in ['inn','fight','market']:
   for k,off in enumerate([.03,1.52,2.05,3.52] if name!='deep' else [1.5]):
    if j%4==2 and k==3:continue
    d=mel[(j*2+k+(2 if j>=16 else 0))%len(mel)]
    put(at+off+rng.uniform(-.015,.015),base+24+d,'keys',.126 if k%2 else .192,.59,3.4)
  if 8<=j<16:
   put(at+.2,base+24+mel[j%8],'bow',.099,.63,4.7)
  if name=='minstrel':
   for k,b in enumerate([0,.52,1,1.26,1.53,2,2.52,3,3.54]):
    if (j%4==3 and k>6) or (k==3 and j%2==0):continue
    note=base+24+mel[(k+j*3)%8] if k%3 else root+24+shape[(j+k//3)%3]
    put(at+b,note,'lute',.33 if k%3==0 else .25,.47,.92)
   for b in [1,3]:
    for k in range(3):put(at+b+k*.016,root+12+shape[k],'lute',.17,.77,.53)
    put(at+b,42,'rim',.078,.3)
  if name=='deep':
   if j%2==0:put(at,root,'drum',.23,.3)
   continue
  if 4<=j<22 or hard:
   for b in ([0,1.5,2.5] if hard else [0,2.5]):
    put(at+b,36,'pulse',.38 if hard else .21)
   put(at+2,40,'rim',.166 if hard else .082,.52)
   for b in range(8):
    put(at+b*.5+rng.uniform(0,.026),45,'brush',(.077 if b%2 else .029),.71)
   for b in ([0,.75,1.5,3,3.5] if hard else [3.5]):
    put(at+b,root+(12 if b>2 else 5),'drum',.28 if hard else .12,rng.uniform(.2,.8))
   if name in ['fight','inn','market']:
    for b in range(8):put(at+b*.5,root+12+shape[b%3],'keys',.091,.23,.49)
 # stereo early reflections, diffuse hall with a circular tail for gapless loops
 for c in range(2):
  t=np.arange(R*3)/R
  ir=noise(len(t),6500)*np.exp(-t*2.7)*(t>.037)
  ir*=.26/np.linalg.norm(ir)
  ir[int((.23+.055*c)*R)]+=.12
  size=1<<(len(ir)+N-1).bit_length()
  wet=np.fft.irfft(np.fft.rfft(a[:,1-c],size)*np.fft.rfft(ir,size),size)
  a[:,c]+=wet[:N]
  a[:len(ir),c]+=wet[N:N+len(ir)]
 a=np.tanh(a*(.162/np.sqrt(np.mean(a*a))))*.91
 subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(R),'-ac','2','-i','-','-c:a','libvorbis','-q:a','5',str(out/(name+'.ogg'))],input=a.astype('<f4').tobytes(),check=True)
 print(name,flush=True)
