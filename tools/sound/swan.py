"""Short, breathy two-note contact call. Synthesis only, no samples."""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 48000
rng = random.Random(1104)
out = Path(__file__).resolve().parents[2] / "game/sound/swan.wav"
samples = [0.] * RATE
for start, duration, pitch, gain in ((.13, .36, 278., .32), (.58, .26, 315., .17)):
    phase = wind = 0.
    for i in range(round(duration * RATE)):
        t = i / RATE
        u = t / duration
        wind += .21 * (rng.uniform(-1., 1.) - wind)
        phase += math.tau * pitch * (1. - .21*u + .125*math.sin(5.3*u) + .035*wind) / RATE
        reed = sum(math.sin(n * phase) * g for n, g in enumerate(
            (0., .52, .63, .42, .25, .17, .07, .05, .03)))
        envelope = math.sin(math.pi * u**.65)**1.6
        samples[round(start*RATE)+i] = gain*envelope*(reed*(.79+.35*wind)+.81*wind)
with wave.open(str(out), "wb") as wav:
    wav.setparams((1, 2, RATE, 0, "NONE", "none"))
    wav.writeframes(b"".join(struct.pack("<h", round(32767*x)) for x in samples))
