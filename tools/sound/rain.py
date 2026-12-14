"""Procedural stereo rain. Use circular filtering and wrap impacts at the loop."""
from pathlib import Path
import subprocess
import numpy as np

rng = np.random.default_rng(261214)
hz = 32000
frames = hz * 15
f = np.fft.rfftfreq(frames, 1/hz)
shape = (.12 + f/(f+480)) / (1 + (f/4200)**1.65)
bed = rng.normal(size=(3, frames))
streams = np.fft.irfft(shape*np.fft.rfft(bed))
out = (streams[1:] + streams[0]*.95)*.145
for _ in range(3000):
    start = rng.integers(frames)
    t = np.arange(1400)/hz
    pitch = rng.uniform(560, 3400)
    hit = np.sin((pitch*t + t*t*pitch*2)*np.pi*2)*.52 + rng.normal(size=len(t))
    hit *= np.exp(-t*rng.uniform(135, 360))*min(t[-1], .02)*rng.power(.52)*12.
    pan = rng.uniform(.05, 1.52)
    out[:, (start+np.arange(len(t)))%frames] += np.array([[np.cos(pan)], [np.sin(pan)]])*hit
file = Path(__file__).resolve().parents[2]/'game/sound/rain.ogg'
subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(hz),'-ac','2','-i','-',
                '-c:a','vorbis','-strict','experimental','-b:a','112k',file],
               input=(out.T/np.abs(out).max()*.88).astype('<f4').tobytes(),check=True)
