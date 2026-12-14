"""Render two synchronous stems of the original score and mono positional cues.
Run from the game repository with Python, NumPy, ffmpeg and the adjacent Blender repo.
"""
from pathlib import Path
import subprocess
import sys
import wave
import numpy as np

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'game/sound'
rng=np.random.default_rng(212207)
rate=32000
tau=2*np.pi


def stems():
    sys.path.insert(0,str(ROOT.parent/'JLU-Campus-Blender/tools'))
    import score
    # Render twice with the exact same timing and impulse response. The
    # second render silences the sampled keys, leaving strings and glints.
    saved_room=score.room
    gains=[]
    def room(track,*args):
        saved_room(track,*args)
        gains.append(track.std())
    score.room=room
    notes=score.piano()
    score.piano=lambda:notes
    full=score.music()
    full*=gains[0]
    score.R=np.random.default_rng(7712)
    score.piano=lambda:{k:(a*0,b*0) for k,(a,b) in notes.items()}
    strings=score.music()
    strings*=gains[1]
    keys=full-strings
    for name,pcm in [('score',keys),('strings',strings)]:
        pcm*=.14/pcm.std()
        pcm=np.tanh(pcm)*.92
        pcm[:24000]*=np.linspace(0,1,24000)[:,None]
        pcm[-113000:]*=np.linspace(1,0,113000)[:,None]
        subprocess.run(['ffmpeg','-y','-v','error','-f','f32le','-ar','48000','-ac','2','-i','-',
            '-c:a','vorbis','-strict','experimental','-b:a','128k',str(OUT/(name+'.ogg'))],
            input=pcm.astype('<f4').tobytes(),check=True)


def time(s):
    return np.arange(round(s*rate))/rate


def noise(t,lo,hi):
    f=np.fft.rfftfreq(len(t),1/rate)
    y=np.fft.irfft(np.fft.rfft(rng.normal(size=len(t)))*np.exp(-((f-(lo+hi)*.5)/(hi-lo))**2*3),len(t))
    return y/y.std()


def write(name,y):
    y=y-y.mean()
    edge=np.linspace(0,1,84)
    y[:84]*=edge
    y[-84:]*=edge[::-1]
    with wave.open(str(OUT/(name+'.wav')),'wb') as w:
        w.setparams((1,2,rate,len(y),'NONE',''))
        w.writeframes((y*(28700/max(abs(y)))).astype('<i2').tobytes())


def main():
    for k in range(3):
        t=time(.52)
        u=t*(.88+.12*k)
        granular=noise(t,860,7400)*np.clip(noise(t,29,381)+.27,0,2.)
        snow=(noise(t,40,312)*1.6+noise(t,410,1730)+granular)*np.exp(-u*17)
        snow+=np.exp(-((u-.139)*21)**2)*(.84*granular+.64*noise(t,124,514))
        write('powder'+str(k),snow*(1.-np.exp(-u*131)))
    t=time(1.74)
    y=t*0
    for q in (t,t-.119):
        u=np.maximum(0,q)
        for h,g,d in [(1185,1,4),(1692,.54,3.3),(3394,.37,7.8),(5152,.23,13)]:
            y+=np.sin(tau*h*u)*g*np.exp(-d*u)*(1-np.exp(-u*1400))
    write('chime',y)
    t=time(.41)
    write('bounce',np.sin(tau*(86*t-.32*np.exp(-t*147)))*np.exp(-t*27)+.34*noise(t,270,1950)*np.exp(-t*99)+.15*np.sin(tau*177*t)*np.exp(-t*24))
    t=time(.76)
    call=np.sin(tau*(226*t+2.92*np.sin(t*6.2))+.22*np.sin(t*191))
    write('pond',(call+.78*call**3+.28*noise(t,250,760))*np.sin(t/.76*np.pi)**2*np.maximum(.03,np.sin(t*133))**.6)
    for kind,hz in [('canvas',420.),('leafdrop',1370.),('stonefall',2650.)]:
        y=time(4.5)*0
        for j in range(145):
            t=time(.092)
            h=hz*rng.uniform(.56,1.83)
            wavelet=(.4*noise(t,h*.34,h*2.2)+np.sin(tau*h*(t-.012*np.exp(-t*46))))*np.exp(-t*rng.uniform(68,154))
            offset=rng.integers(0,len(y)-len(t))
            y[offset:offset+len(t)]+=wavelet*rng.uniform(.2,1.)*(1-np.exp(-t*1300))
        write(kind,y)
    # Indistinct distant group murmur, no words or field recordings.
    t=time(6.)
    y=0*t
    for j in range(9):
        source=noise(t,80,330)+.44*noise(t,400,610)+.23*noise(t,1010,1720)
        beats=np.interp(t*5,np.arange(32),rng.random(32)**2)
        y+=source*beats*(.52+.48*np.cos(t*rng.uniform(.65,3.1)+j))
    write('murmur',y*np.clip(np.minimum(t,6.-t)*6,0,1))


if __name__=='__main__':
    main()
    if '--effects-only' not in sys.argv:stems()
