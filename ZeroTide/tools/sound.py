"""Synthesize the original score and cues without sample packs."""
import numpy as np
from scipy.signal import butter,sosfilt
from scipy.io.wavfile import write
from pathlib import Path
import subprocess
sr=22050
r=np.random.default_rng(515)
def clock(length): return np.arange(int(sr*length))/sr
def osc(t,f): return np.sin(2*np.pi*f*t)
def hiss(t,low,high):
    y=sosfilt(butter(3,[low,high],btype='bandpass',fs=sr,output='sos'),r.normal(size=t.size))
    return y/np.std(y)
def save(name,y):
    y=y/np.max(np.abs(y))*.94
    y[:100]*=np.linspace(0,1,100)
    y[-170:]*=np.linspace(1,0,170)
    path=Path(f'audio/{name}.wav')
    write(path,sr,np.asarray(y*32767,dtype=np.int16))
    if len(y)>sr*4:
        subprocess.run(["ffmpeg","-v","error","-y","-i",str(path),"-q:a","6",str(path.with_suffix(".ogg"))],check=True)
        path.unlink()
def bell(t,f):
    return sum(a*osc(t,f*k)*np.exp(-t*(.64+k*.117)) for a,k in [(1,1),(.48,2.008),(.28,2.91),(.28,4.11),(.22,.501),(.16,5.87),(.21,7.36)])
def add(y,offset,cue):
    off=int(offset*sr)
    y[off:off+len(cue)]+=cue[:len(y)-off]
t=clock(.81)
save('pulse',sum(np.exp(-((t-a)/.046)**2)*(.73*osc(t,f)+.22*hiss(t,45,95)) for a,f in [(.09,56),(.299,74)]))
save('step',np.exp(-t*28)*(.8*hiss(t,100,300)+.38*hiss(t,980,2400))+.28*np.exp(-((t-.087)/.048)**2)*hiss(t,1000,4800))
save('thud',np.exp(-t*12)*(.6*hiss(t,60,220)+osc(t,113-72*t))+.37*np.exp(-t*18)*hiss(t,550,3400))
save('rustle',hiss(t,1000,6200)*np.sin(2*np.pi*t)**4*np.exp(-t*2))
t=clock(3.9)
save('bell',bell(t,294))
save('rewind',np.exp(-((t-.92)/.7)**2)*(.31*hiss(t,88,1020)+.34*osc(t,83+101*t)+osc(t,58+16*t))+.45*bell(t[::-1],220))
t=clock(24)
for i,name in enumerate(['day','dusk']):
    wind=hiss(t,230,1300)*(.12+.08*osc(t,.125)+.035*osc(t,.25))
    y=wind+.26*hiss(t,50,154)+.12*hiss(t,2000,5300)*(.85+.6*osc(t,.25))
    for f in [73.42,110,146.83,220 if not i else 155.57]:
        y+=.22*(osc(t,f)+.63*osc(t,f+.16))*(1+.45*osc(t,.125))
    for j,k in enumerate([0,7,12,15 if i else 14,10,7,2,5,7,3,2,0]):
        c=clock(4.5)
        add(y,j*2+.24,.32*bell(c,146.83*2**(k/12)))
    if not i:
        for j in [2,3,7,13,16,16.7,21]:
            b=clock(1)
            add(y,j,.39*osc(b,r.uniform(880,1100)+255*np.sin(2.07*b))*np.sin(np.pi*b)**4)
    else:
        for j in range(32):
            b=clock(1)
            add(y,j*.75,.65*np.exp(-b*6)*osc(b,81-24*b))
    y[:4000]*=np.linspace(0,1,4000);y[-4000:]*=np.linspace(1,0,4000)
    save(name,y)
