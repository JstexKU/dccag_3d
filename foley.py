"""Original 48 kHz mono combat and town banks. Run with Python + NumPy."""
import numpy as np,wave,pathlib,sys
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
for i in range(0 if "--city" in sys.argv else 3):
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

# Separate seed keeps the combat bank and the city-only rebuild independent.
rng=np.random.default_rng(7634)
def effect(key,i,x,seconds):
 n=int(seconds*rate)
 y=x[:n].copy()
 y*=np.minimum(1,t[:n]*1300)*np.minimum(1,(seconds-t[:n])*16)
 y=np.tanh(y*1.35/np.max(np.abs(y)))
 with wave.open(str(out/(key+str(i)+'.wav')),'wb') as f:
  f.setparams((1,2,rate,0,'NONE',''))
  f.writeframes((y*28300).astype('<i2').tobytes())

for i in range(3):
 r=rng.uniform(.91,1.08)
 def knock(freq):
  return tone(freq*r,36,33)+.45*noise(1040,750)*np.exp(-107*t)
 def metal(freq,decay):
  return sum(tone(f*freq*r,0,decay*(1+j*.42))/(1+j*.4)
             for j,f in enumerate([1.,1.736,2.38,3.54]))
 def rub(freq,at,width):
  return noise(freq,freq*.61)*np.exp(-((t-at)/width)**2)
 coins=knock(243)*.72
 for j,at in enumerate([.017,.082,.141,.174,.275]):
  pitch=rng.uniform(2680,3690)
  coins+=later(metal(pitch,32)*.65+knock(1123)*.51,at*r)/(1+.24*j)
 effect('coins',i,coins,.57)
 paper=rub(1740,.128,.081)*(.55+.4*np.sin(87*t))+rub(3160,.232,.052)*.29
 effect('page',i,paper+later(knock(350),.266),.51)
 effect('seal',i,paper*.33+later(knock(110)+.39*knock(353),.273)+later(knock(221),.335)*.26,.59)
 strike=knock(205)+.34*metal(1100,8)+.42*noise(3510,1800)*np.exp(-61*t)
 effect('anvil',i,strike+later(strike,.306*r)*.61,.91)
 cut=rub(3310,.086,.051)*.5+later(knock(915)+.43*metal(3050,45),.126)
 effect('shears',i,cut+later(cut,.196*r)*.87+rub(750,.272,.103)*.23,.56)
 glass=metal(1590,14)
 drops=sum(later(tone(rng.uniform(530,1060),-310,32),j*.042+.147) for j in range(5))
 effect('vial',i,glass*.61+drops*.78+later(knock(387)+glass*.42,.43),.84)
 effect('mug',i,knock(149)+metal(762,17)*.41+later(knock(266)*.44,.061)+rub(425,.189,.064)*.14,.47)
