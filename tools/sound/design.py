"""Regenerate campus audio. Needs Python 3, numpy and libsndfile.
Pass score.wav as first argument for a different project root. Files land
in stage/sound. Run the independent Godot import and test before releasing.
"""
import ctypes as ct
import ctypes.util
import os
from pathlib import Path
import wave
import math
import sys
import numpy as np

R = np.random.default_rng(620629)
RATE = 32000
P = Path(__file__).resolve().parent
OUT = P / "stage" / "sound"
OUT.mkdir(exist_ok=True, parents=True)
score_path = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(os.environ.get("C", P.parents[2] / "JLU-Campus-Blender")) / "assets" / "score.wav"
credit = ("Piano samples by Alexander Holm, Salamander Grand Piano v3, via Tone.js "
          "https://github.com/Tonejs/audio/tree/master/salamander "
          "CC BY 3.0 https://creativecommons.org/licenses/by/3.0/ "
          "Transposed, filtered, enveloped, reverberated, mixed with synthesized ambience "
          "and transcoded to Ogg Vorbis.")
tau = 2 * math.pi
sin, cos, exp = np.sin, np.cos, np.exp

class Info(ct.Structure):
    _fields_ = [('frames',ct.c_int64)] + [(k,ct.c_int) for k in ('samplerate','channels','format','sections','seekable')]

def ogg(name, x, rate=RATE, quality=.46, comment="JLU Campus | synthesized soundscape"):
    path = os.environ.get('SNDFILE_PATH') or ctypes.util.find_library('sndfile')
    if not path:
        # A standard SoundFile wheel provides libsndfile even on desktops
        # without a standalone installation.
        import _soundfile_data
        path = str(next(p for p in Path(_soundfile_data.__file__).parent.glob('libsndfile*') if p.suffix in ['.dylib', '.dll', '.so']))
    lib = ct.CDLL(path)
    lib.sf_open.restype = ct.c_void_p
    lib.sf_writef_float.restype = ct.c_int64
    samples = np.ascontiguousarray(x, dtype='<f4')
    info = Info(0,rate,samples.shape[1],0x200060,0,0)
    ptr = ct.c_void_p(lib.sf_open(os.fsencode(OUT/(name+'.ogg')),0x20,ct.byref(info)))
    if not ptr:
        raise OSError(f'Cannot open {name} for writing')
    val = ct.c_double(quality)
    lib.sf_command(ptr,0x1300,ct.byref(val),ct.sizeof(val))
    if lib.sf_set_string(ptr,5,comment.encode('utf8')) != 0:
        raise OSError(f'Cannot write credits to {name}')
    for start in range(0,len(samples),2048):
        block = samples[start:start+2048]
        wrote = lib.sf_writef_float(ptr,ct.c_void_p(block.ctypes.data),ct.c_int64(len(block)))
        if wrote != len(block):
            raise OSError(f'Short audio write {wrote} in {name}')
    if lib.sf_close(ptr) != 0:
        raise OSError(f'Closing {name} failed')

def score():
    with wave.open(str(score_path),'rb') as f:
        assert (f.getnchannels(), f.getsampwidth()) == (2,2)
        pcm = np.frombuffer(f.readframes(f.getnframes()),'<i2').reshape(-1,2).astype('f') / 32768
        # Existing 0.57 s attack and 2.41 s coda end in silence, keep timing.
        pcm[:64] *= np.linspace(0.,1.,64)[:,None]
        pcm[-64:] *= np.linspace(1.,0.,64)[:,None]
        ogg('score',pcm,f.getframerate(),.48,credit)

def time(s):
    return np.arange(round(s * RATE))/RATE

def noise(t, low, high, tilt=0.):
    # FFT shaping makes the signal circular, no discontinuity when repeated.
    f = np.fft.rfftfreq(len(t),1/RATE)
    shape = ((f+.1)/low)**tilt / ((1+(low/(f+.1))**6)*(1+(f/high)**6))
    wave0 = np.fft.irfft(shape*np.fft.rfft(R.normal(size=len(t))),len(t))
    return wave0 / max(.000001, wave0.std())

def ease(u):
    return .5 - .5*cos(np.pi*np.clip(u,0,1))

def env(t,a,r):
    return ease(t/a) * exp(-np.maximum(t,0)/r)

def burst(t, at, attack, decay, lo, hi):
    return noise(t,lo,hi,-.15)*env(t-at,attack,decay)

def tone(t, hz, at, decay, bend=0., attack=.002):
    u = t-at
    return sin(tau*hz*(u - .025*bend*exp(-np.maximum(u,0)/.025))) * env(u,attack,decay)

def stereo(t):
    return np.zeros((len(t),2))

def add(track,x,at=0,pan=0.,gain=1.):
    index = round(at * RATE)
    n = min(len(track)-index,len(x))
    if n > 0:
        track[index:index+n,0] += x[:n]*gain*math.sqrt(1-pan)
        track[index:index+n,1] += x[:n]*gain*math.sqrt(1+pan)

def width(x, pan=0, refl=.09):
    t = np.zeros((len(x),2))
    add(t,x,pan=pan)
    for i,d in enumerate((.009,.024,.041,.062,.091,.131,.168)):
        add(t, x, d + R.uniform(-.003,.003), ((-1)**i)*R.uniform(.20,.73), refl*(.79**i))
    return t

def clip(name,x,peak=.72):
    # Hand-finished short clips use PCM to keep transient timing exact.
    x *= ease(np.arange(len(x))[::-1]/(RATE*.028))[:,None]
    x *= ease(np.arange(len(x))/(RATE*.001))[:,None]
    x *= peak/abs(x).max()
    with wave.open(str(OUT/(name+'.wav')),'wb') as f:
        f.setparams((2,2,RATE,0,"NONE","not compressed"))
        f.writeframes(np.round(x*32767).astype('<i2').tobytes())

def loop(name,x,level=-17.,cut=0.):
    if cut:
        count=round(RATE*cut)
        a = ease(np.linspace(0.,1.,count))[:,None]
        x[:count] = x[:count]*np.sqrt(a) + x[-count:]*np.sqrt(1-a)
        x=x[:-count]
    x *= 10**(level/20)/x.std()
    ogg(name,.91*np.tanh(x/.91))

def summer():
    # Wide deciduous canopy. Rustle arrives a little before the gust reaches
    # the other ear. The quieter drone stays in the center.
    t=time(29.5)
    sky=stereo(t)
    add(sky,noise(t,55,780,-.53),gain=.27)
    add(sky,noise(t,83,225,-.4),gain=.12)
    for side in (-1,1):
        gust=sin(tau*t/(12.7+side*.92)+.4*side)+.7*cos(tau*t/5.8-.52*side)+.32*cos(tau*t/2.8+side)
        amp=.43+.48*ease((gust+1.27)/2.63)
        add(sky,noise(t,125,1090,-.72)*amp,pan=.65*side,gain=.34)
        add(sky,noise(t,620,6200,-.83)*(amp**2),pan=.91*side,gain=.52)
        for j in range(48):
            at=R.uniform(.04,28.3)
            u=time(.85)
            sprig=burst(u,.0,.035,R.uniform(.07,.25),R.uniform(670,1700),R.uniform(2100,6700))
            add(sky,sprig,at,R.uniform(.3,.95)*side,R.uniform(.014,.077))
    loop('canopy',sky,cut=2.5)

    t=time(24.75)
    summer=stereo(t)
    # Irregular cicada pulses, scattered in the boughs.
    for i in range(10):
        pan=R.uniform(-.94,.94)
        bass=R.uniform(2860,4370)
        grain=(.73 + .08*sin(248*t)+.13*cos(R.uniform(150,176)*t+3.9*sin(2.7*t)))
        flow=.17+.83*ease(.34+.64*sin(R.uniform(.64,1.13)*t+6*pan)+.34*cos(R.uniform(2.,2.45)*t))
        carrier=noise(t,bass*.91,bass*1.07)
        core=noise(t,bass*.98,bass*1.02)
        # Tight bands of insect wings over a distant diffuse hiss.
        carrier=.53*carrier+.26*core + .32*sin(tau*bass*t+6*sin(46*t)+9*cos(4.1*t))
        add(summer,carrier*flow*grain,pan=pan,gain=R.uniform(.23,.46))
    loop('cicadas',summer,cut=2.25)

    # One cluster of bank eddies lasts 0.5–1.7 s, and fades before the next.
    t=time(18.75)
    shore=stereo(t)
    add(shore,noise(t,160,1700,-.51),gain=.18)
    for i in range(37):
        u=time(1.8)
        at=R.uniform(.0,17.4)
        side=R.uniform(-.85,.85)
        gain=R.uniform(.16,.78)
        lap = burst(u,.001,.1,.369,200,840)+.81*burst(u,.02,.14,.26,671,2440)+.37*burst(u,.31,.055,.39,970,4620)
        add(shore,lap,at,side,gain)
        for j in range(17):
            hz = R.uniform(450,2520)
            v=time(.091)
            bubble = sin(tau*hz*v*(1+.04*sin(55*v))) * env(v,.001,R.uniform(.002,.014))
            add(shore,bubble,at+R.uniform(.005,.672),side*.77+R.uniform(-.18,.18),gain*R.uniform(.05,.59))
    loop('shore',shore,cut=2.25)

def birds():
    # Start, length, relative f0 contour of each syllable.
    motifs=[
        [(0,.164,[1630,2410,2240,1840]),(.21,.105,[2270,3170,2410]),(.36,.16,[1840,2040,1490])],
        [(0,.196,[1380,1870,2050,1610]),(.29,.2,[1490,2240,1960,1630]),(.52,.18,[1540,2210,1920,1650])],
        [(0,.137,[2920,3370,2960,2400]),(.16,.088,[2750,3520,2810]),(.29,.084,[2610,3400,2890]),(.49,.091,[2430,3120,2620])],
        [(0,.08,[2030,2310]),(.10,.19,[2180,2750,1840,1320]),(.37,.185,[1410,1760,1610,1280]),(.63,.101,[1560,2520,2620])],
        [(0,.27,[1280,1460,1670,1570,1370]),(.36,.167,[1680,1890,2430]),(.55,.123,[2470,1930,1870])],
        [(0,.125,[2190,2110,1740]),(.18,.13,[2180,2320,1860]),(.37,.11,[2280,1980,1800])],
    ]
    for i,motif in enumerate(motifs):
        out=time(1.24)*0
        for start,dur,shape in motif:
            t=time(dur)
            hz=np.interp(t,np.linspace(0,dur,len(shape)),shape)+36*sin(167*t)+13*noise(t,52,124)
            ph=tau*np.cumsum(hz)/RATE
            voice=sin(ph)+.22*sin(2*ph+.29)+.066*sin(3*ph-.18)+.075*noise(t,1390,4500)
            voice*=ease(t/.017)*ease((dur-t)/.057)*(.82+.16*sin(R.uniform(57,106)*t))
            k=round(start*RATE)
            out[k:k+len(t)]+=voice*R.uniform(.63,1)
        v=width(out,(-1)**i * R.uniform(.36,.83),.28)
        add(v,out,.172,(-1)**(i+1)*.48,.115)
        add(v,out,.265,(-1)**i*.61,.059)
        clip(f'bird{i}',v,.51)

def wheels():
    t=time(6.1)
    track=stereo(t)
    add(track,noise(t,54,277,-.12),gain=.78)
    add(track,noise(t,272,835,-.33),gain=.43)
    for s in (-1,1):
        add(track,noise(t,630,3250,-.41)*(.87+.08*sin(tau*2.3*t+s*2)),pan=s*.69,gain=.27)
        for i in range(27):
            v=time(.144)
            add(track,burst(v,.001,.004,.024,161,1700),R.uniform(.0,5.95),s*.45,R.uniform(.10,.59))
    loop("rubber",track,cut=.7)

    t=time(4.8)
    grass=stereo(t)
    for s in (-1,1):
        add(grass,noise(t,470,3700,-.21),pan=s*.8,gain=.19)
        for j in range(85):
            v=time(.265)
            add(grass,burst(v,.0,.011,.064,330,3560),R.uniform(.0,4.49),s*.72,R.uniform(.04,.39))
    loop("gravel",grass,cut=.41)

    t=time(8.3)
    stream=stereo(t)
    for s in (-1,1):
        mod=sin(7.8*t+s)*.036+cos(3.58*t-s*.4)*.061+sin(1.44*t-.68*s)*.077+.8
        add(stream,noise(t,57,1240,-.42)*mod,pan=s*.68,gain=.68)
        add(stream,noise(t,1210,3900,-.66)*mod,pan=s*.89,gain=.15)
    loop("slipstream",stream,cut=1.)

    # Discrete pawl engagement, one link in every six carries extra load.
    t=time(4.5)
    chain=stereo(t)
    for i in range(162):
        v=time(.075)
        r=R.uniform(.92,1.06)
        tic=burst(v,.0004,.0009,.0024,1863,5872)+.67*burst(v,.0034,.001,.0043,410,1720)
        tic+=.36*tone(v,r*2400,.001,.004,.02)+.16*tone(v,r*4800,.001,.010)
        add(chain,tic,.001 + i/36+R.uniform(-.0004,.0005),.16,R.uniform(.48,.93)*(1.24 if i%6==0 else .89))
    loop("chain",chain,level=-21,cut=.5)

def footsteps():
    # Initial heel compression, the midsole, then a much quieter toe shear.
    for zone in ("lawn","road","tile"):
        for k in range(4):
            t=time(.38)
            weight=R.uniform(.93,1.08)
            lag=R.uniform(.042,.062)
            body=.76*burst(t,.001,.005,.034,64,218)+.39*burst(t,lag,.009,.037,107,320)
            body+=.45*tone(t,104*weight,.003,.036,.41)
            sole=.31*burst(t,.003,.0031,.026,324,1120)+.14*burst(t,lag+.002,.0023,.033,350,1520)
            if zone=="lawn":
                body*=.75
                sole*=.63
                top=.31*burst(t,.001,.017,.065,1110,5360)+.22*burst(t,.089,.036,.048,540,3200)
                for _ in range(59):
                    top+=R.uniform(.13,.46)*burst(t,R.exponential(.037),.0009,.0027,1230,5140)
            else:
                top=.21*burst(t,.001,.0016,.019,1600,4550)
                top+=.071*burst(t,lag,.016,.055,720,4610)
                if zone=="road":
                    for _ in range(28):
                        top+=R.uniform(.03,.22)*burst(t,R.exponential(.035),.001,.0047,1110,4090)
                else:
                    sole+=.51*burst(t,.001,.0009,.014,610,2360)
                    sole+=.19*tone(t,698*weight,.004,.014)+.24*tone(t,443*weight,.006,.018)
                    top+=.15*burst(t,lag+.001,.0012,.023,1530,4170)
            clip(zone+str(k),width(.86*body+sole+top,(-1)**k*.16,.129 if zone=="tile" else .074))

def actions():
    t=time(.49)
    fabric=.89*burst(t,.005,.061,.065,610,4160)+burst(t,.106,.044,.07,230,1280)+.77*burst(t,.203,.057,.034,1500,2910)
    clip('cloth',width(fabric,.12))
    t=time(.85)
    # A light wooden seat yields under tension.
    creak=sin(2*np.pi*np.cumsum(237+58*sin(t*26)+13*noise(t,74,110))/RATE)
    wood=.92*burst(t,.008,.014,.069,73,289)+.34*burst(t,.039,.019,.048,619,2150)
    for hz,level in [(113,.77),(158,.3),(274,.27),(497,.21),(713,.075)]:
        wood+=level*tone(t,hz,.014,.098)
    wood+=creak*env(t-.076,.081,.118)*(.14+.17*cos(t*273))
    clip('oak',width(wood,-.07))
    t=time(.45)
    hit=burst(t,.002,.002,.021,181,954)+.39*burst(t,.019,.003,.012,1500,6100)
    for hz,level in [(326,.31),(634,.23),(1282,.084),(2450,.084)]:
        hit+=level*tone(t,hz,.014,.046)
    clip('pedal',width(hit,.19))
    t=time(.62)
    # Spring, joint and tip of the center stand.
    stand=tone(t,156,.001,.031,.23)+.41*tone(t,739,.002,.071)+.13*tone(t,2230,.001,.064)
    stand+=.94*burst(t,.001,.001,.021,270,2600)+.66*burst(t,.081,.002,.023,440,3450)
    stand+=.27*tone(t,1103,.082,.061,.034)+.057*tone(t,3121,.082,.138)
    clip("stand",width(stand,-.23))
    t=time(.71)
    # Opening the rear lock. A short servo sweep and two latch contacts.
    servo=sin(tau*np.cumsum(440+357*ease(t/.12)-201*ease((t-.14)/.04))/RATE)
    latch=(.22*servo+.19*noise(t,920,3500))*ease(t/.03)*ease((.19-t)/.05)
    for d,g in [(.163,1.),(.222,.57)]:
        latch+=g*(.86*burst(t,d,.001,.016,420,2870)+burst(t,d+.009,.001,.028,135,399))
        for hz,l in [(430,.22),(1070,.24),(2450,.13),(3900,.046)]:
            latch+=g*l*tone(t,hz,d,.055)
    clip('latch',width(latch,-.12))
    t=time(.93)
    ping=0*t
    # D-major response to the opening phrase of the local score.
    for d,hz,v in [(0,880.,.74),(.104,1174.66,1)]:
        ping+=v*(tone(t,hz,d,.122,0.,.007)+.19*tone(t,hz*2.01,d,.057)+.08*tone(t,hz*3.04,d,.051))
    clip('unlock',width(ping,.09,.12),.59)
    t=time(.56)
    rubber=burst(t,.001,.047,.14,1020,5200)+.53*burst(t,.005,.04,.136,259,1030)
    rubber+=.32*sin(tau*(740*t-216*t*t))*env(t-.012,.041,.16)
    clip('brake',width(rubber))

if __name__ == '__main__':
    score()
    summer()
    birds()
    wheels()
    # Keep the shorter foley independent of edits to the outdoor tracks.
    R = np.random.default_rng(620629)
    footsteps()
    actions()
