"""Generate the tide's voice and awakening breath. Run after generating a dry
'Вернись. Я ещё помню тебя.' line with Piper ru_RU-denis-medium (CC0 dataset).
Usage: python tools/echo.py source.wav
"""
from pathlib import Path
import numpy as np
from scipy.io.wavfile import read, write
from scipy.signal import butter, sosfilt, resample
import sys

sr, data = read(sys.argv[1])
rng = np.random.default_rng(8149)
voice = data.astype('f')
voice /= abs(voice).max()
a = np.flatnonzero(abs(voice)>.015)
voice = resample(voice[a[0]:a[-1]], int(sr*2.35))
carrier = rng.standard_normal(len(voice))
whisper = np.zeros_like(voice)
freqs = np.geomspace(120, 9700, 37)
for lo, hi in zip(freqs,freqs[1:]):
    band = butter(2,[lo,hi],fs=sr,btype='band',output='sos')
    energy = sosfilt(butter(2,52,fs=sr,output='sos'),abs(sosfilt(band,voice)))
    noise = sosfilt(band,carrier)
    whisper += energy*noise/np.std(noise)*(hi/900)**.47
whisper += voice*.115
layers = np.zeros((int(sr*2.86),2))
for delay, stretch, left, right in [(0,1,.95,.27),(.17,.95,.34,1),(.38,1.04,.26,.24),(.48,.96,.08,.19)]:
    start=int(sr*delay)
    sound=resample(whisper,int(stretch*len(whisper)))
    layers[start:start+len(sound)] += sound[:,None]*[left,right]
def store(name, samples):
    samples=np.tanh(samples/(np.std(samples)*5))
    samples[:125]*=np.linspace(0,1,125)[:,None]
    samples[-1000:]*=np.linspace(1,0,1000)[:,None]
    write(Path('audio')/(name+'.wav'),sr,(samples*26500).astype('int16'))
store('echo',layers)
t=np.arange(int(sr*1.14))/sr
air=sosfilt(butter(2,[490,3100],fs=sr,btype='band',output='sos'),rng.normal(size=t.size))
breath=(air+.32*np.sin((153+27*np.sin(t*5))*2*np.pi*t))*np.exp(-((t-.18)/.157)**2)
breath+=.28*air*np.exp(-((t-.79)/.195)**2)
store('breath',np.stack([breath,np.roll(breath,4)],axis=1))
