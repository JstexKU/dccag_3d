"""Loopable stereo ambience and percussion stems for the original 96-beat score."""
import numpy as np, subprocess
rate=44100
rng=np.random.default_rng(42)
def save(name,a):
    a=.82*np.tanh(a*(.155/np.sqrt(np.mean(a*a))))
    subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(rate),'-ac','2','-i','-','-c:a','libvorbis','-q:a','4','game/music/'+name+'.ogg'],input=a.astype('<f4').tobytes(),check=True)
def add(a,start,v,pan):
    idx=(np.arange(len(v))+round(start*rate))%len(a)
    a[idx]+=v[:,None]*np.sqrt([1-pan,pan])
def noise(n,f):
    bins=np.fft.rfftfreq(n,1/rate)
    y=np.fft.irfft(np.fft.rfft(rng.standard_normal(n))*np.exp(-.5*((bins-f)/(.46*f))**2),n)
    return y/y.std()
for name,bpm in [('pursuit',63),('peril',133)]:
    beat=60/bpm
    a=np.zeros((round(96*beat*rate),2))
    t=np.arange(rate)/rate
    for i in range(24):
        for j in ([0,1.5,2,3.5] if bpm==133 else [0,.5,2.75]):
            freq=(73 if bpm==133 else 69)*(1 if j==0 else 1.5)
            v=np.sin(2*np.pi*t*freq+8*(1-np.exp(-28*t)))*np.exp(-7*t)
            v+=.26*noise(rate,560)*np.exp(-35*t)
            add(a,(4*i+j)*beat,v*(1-np.exp(-400*t))*(1 if j==0 else .54),rng.uniform(.28,.72))
        for j in range(8):
            v=noise(rate,5300)*np.exp(-47*t)*(1-np.exp(-240*t))
            add(a,(4*i+j*.5)*beat,v*(.16 if j%4==2 else .06),.72 if i%2 else .28)
    save(name,a)
for name,hz in [('river',1600),('embers',210),('cavern',105)]:
    n=18*rate
    t=np.arange(n)/rate
    a=np.stack([noise(n,hz)+.6*noise(n,340) for _ in range(2)],1)
    a*=.11+.045*np.sin(2*np.pi*t[:,None]/6)+.02*np.sin(2*np.pi*t[:,None]/3.6)
    t=np.arange(rate)/rate
    for i in range({'river':330,'embers':126,'cavern':9}[name]):
        f=rng.uniform(720,1840)
        if name=='embers':
            v=noise(rate,f*1.6)*np.exp(-rng.uniform(45,180)*t)
        else:
            v=np.sin(2*np.pi*f*t+10*t*t*f**.5)*np.exp(-t*(16 if name=='cavern' else 70))
            if name=='cavern':v+=.28*np.roll(v,7300)+.12*np.roll(v,11900)
        add(a,rng.uniform(0,18),v*(1-np.exp(-950*t))*rng.uniform(.14,.62),rng.uniform(.06,.94))
    save(name,a)
