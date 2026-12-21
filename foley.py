"""Original 48 kHz mono combat bank. Run with Python + NumPy."""
import numpy as np,wave,pathlib
out=pathlib.Path('game/sfx');out.mkdir(exist_ok=True)
rng=np.random.default_rng(42);rate=48000
t=np.arange(rate*2)/rate;pi=np.pi
def noise(f,w):
 b=np.fft.rfftfreq(len(t),1/rate)
 s=np.fft.irfft(np.fft.rfft(rng.normal(size=len(t)))*np.exp(-.5*((b-f)/w)**2))
 return s/s.std()
def tone(f,fall,dec):
 return np.sin(2*pi*(f*t+fall*.05*(1-np.exp(-20*t))))*np.exp(-dec*t)
def later(x,d):
 k=int(d*rate);return np.pad(x[:-k],(k,0))
for i in range(3):
 r=1+rng.uniform(-.1,.1)
 air=noise(350*r,228)*np.exp(-((t-.127)/.068)**2)+.32*noise(1860,876)*np.exp(-((t-.163)/.047)**2)
 ring=sum(tone(f*r,10,5+j*2)/(1+j*.35) for j,f in enumerate([946,1630,2362,4126,5663]))
 crack=noise(2200,1840)*np.exp(-68*t)
 thud=tone(71*r,178,15)+.43*noise(231,184)*np.exp(-24*t)
 twang=sum(tone(320*r*j,230*j,17+j)*.5/j for j in range(1,8))
 sparkle=sum(np.sin(2*pi*f*r*(t+.036*t*t))*np.exp(-((t-.13*j)/.21)**2)/(1+j*.24) for j,f in enumerate([294,440,588,880,1320]))
 for key,x in dict(sweep=air,arrow=twang+.55*air+crack*.36,steel=.48*ring+crack+thud*.75,
  crush=thud+crack*.42+later(.6*thud,.069),bite=crack+later(crack,.05)+thud*.74,
  spell=air*.48+sparkle+.24*noise(620,140)*np.exp(-4*t),heal=sparkle,
  ward=ring*.63+crack,door=thud+later(thud,.165)+noise(610,68)*np.exp(-9*t)*.35,
  drums=thud+later(thud,.24)+tone(62,23,3)).items():
  y=x.copy()
  for d in [.034,.076,.124,.189,.29,.357]:y+=later(x,d)*.15*np.exp(-4*d)
  y=np.tanh(y*1.6/np.max(np.abs(y)))*np.minimum(1,t*950)*np.minimum(1,(2-t)*10)
  with wave.open(str(out/(key+str(i)+'.wav')),'wb') as f:
   f.setparams((1,2,rate,0,'NONE',''));f.writeframes((y*28300).astype('<i2').tobytes())
