"""Writes the hunt music: what plays while the Scorpion is on you. Made in-house; the clangs and
booms in it are cut from the CC0 recordings that build.py uses (assets/licenses/monster-sounds.txt).

    blender -b --factory-startup --python tools/monster_sounds/music.py

It is weight, not tune (owner: "as oppressive" as running out of air, and not like any tune that
says so). A low bass grinds without a rest; horns lean on notes that rub against each other and
swell over you every other bar; the drums are slow and far too big. Behind it something climbs
for ever: octaves fade in at the bottom and out at the top, so it never arrives and the loop has
no seam.
"""
import os, sys, wave
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(sys.argv[sys.argv.index('--python') + 1])))
sys.dont_write_bytecode = True
from build import REPO, SR, flt, load, rng, hall
OUT = REPO + '/godot/assets/audio/music/'
STEP = 5250  # samples in a sixteenth: 126 beats a minute, drums at half that
LEAD, BARS = 2, 8  # bars of way in, bars in the loop
ROOT = 36.71  # a low D
END = 2 * BARS + 2  # two bars past what is kept, so nothing is cut short at the join
TOTAL = (LEAD + END) * 16 * STEP
t = np.arange(TOTAL) / SR
GRIND = 'x.xx..x.xx.xx.x.'  # the bass in a bar
LINE = [0, 0, 1, 0, 0, 0, 6, 1]  # semitones above the root, bar by bar: always pulled back down
def when(bar, step=0): return ((bar + LEAD) * 16 + step) * STEP
def put(o, x, a, g=1.):
    y = x[:max(0, len(o) - a)]; o[a:a + len(y)] += y * g
def saw(f, n, spread):
    q = np.arange(n) / SR; return sum(2 * ((f * d * q + p) % 1) - 1 for d, p in ((1 - spread, .1), (1., .43), (1 + spread, .77))) / 3
def bass():
    """Short, dirty and always there."""
    o = np.zeros(TOTAL)
    for b in range(-LEAD, END):
        f = ROOT * 2**(LINE[b % BARS] / 12)
        for k in range(16):
            if GRIND[k] == '.': continue
            n = int(STEP * 1.5); q = np.arange(n) / SR; x = saw(f, n, .006) + .8 * saw(f * 2, n, .009) + 1.2 * np.sin(2 * np.pi * f * q)
            put(o, np.tanh(x * 2.5) * np.minimum(1, q / .003) * np.exp(-q / .11) * np.minimum(1, q[::-1] / .01), when(b, k), 1. if k in (0, 6, 12) else .7)
    low = flt(np.tanh(o * 1.8), 28, 400); teeth = flt(np.tanh(flt(o, 90, 5200) * 7), 420, 5200)
    return norm(low) + .75 * norm(teeth)
def horns():
    """A wall of low brass on a root, the note beside it and the one furthest from it. It swells, then chokes."""
    o = np.zeros(TOTAL); n = 30 * STEP; q = np.arange(n) / n
    for b in range(-LEAD, END, 2):
        up = LINE[(b + 2) % BARS] if b % BARS == 4 else 0; x = np.zeros(n)
        for semi, g in ((0, 1.), (12, .8), (13, .6), (18, .55), (24, .3)): x += saw(ROOT * 2**((semi + up) / 12), n, .005) * g
        dark, bright = flt(x, 0, 260), flt(x, 0, 2600); swell = q**1.6; y = np.tanh((dark * (1 - swell) + bright * swell) * 1.6)
        put(o, y * (.35 + .65 * swell) * np.minimum(1, q * 40) * np.minimum(1, (1 - q) * 60), when(b))
        put(o, np.tanh(bright * 2)[:10 * STEP] * np.exp(-q[:10 * STEP] * 14), when(b), .9)  # the blow that starts it
    return norm(flt(o, 0, 220)) * .6 + norm(flt(o, 220, 4200))
def climb():
    """A siren that only ever goes up, two octaves in the loop."""
    o = np.zeros(TOTAL); bar = t * SR / (16 * STEP) - LEAD; rate = 2. / BARS; one = ROOT * 2**(bar * rate); turn = np.cumsum(one) / SR
    zero, loop = when(0), when(BARS); gain = turn[loop] - turn[zero]; phi = {}
    # Octave k starts the loop where k - 2 began it, so the join cannot be heard.
    for k in range(-6, 9):
        phi[k] = phi.get(k - 2, 0.) + (gain * 2.**(k - 2) if k - 2 in phi else 0.)
        f = one * 2.**k; o += np.sin(2 * np.pi * ((turn - turn[zero]) * 2.**k + phi[k])) * np.exp(-(np.log2(f / 620) / .85)**2)
    return o * (.7 + .3 * np.cos(2 * np.pi * bar * 8))
def drum(f0, f1, secs, click, fall=.03):
    n = int(secs * SR); q = np.arange(n) / SR; f = f1 + (f0 - f1) * np.exp(-q / fall); return np.tanh(1.8 * np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-q / (secs * .35)) + rng('click').standard_normal(n) * np.exp(-q / .004) * click)
def drums():
    o = np.zeros(TOTAL); kick = drum(170, 38, .6, .3, .04); tom = drum(150, 62, .35, .15); metal, slam, boom = load('metal'), load('slam'), load('boom')
    for b in range(-LEAD, END):
        c = b % BARS
        for k, g in ((0, 1.), (3, .6), (10, .85)): put(o, kick, when(b, k), g)
        put(o, slam[c % len(slam)][:SR], when(b, 8), 1.); put(o, metal[(c * 3) % len(metal)][:SR], when(b, 8), .7); put(o, tom, when(b, 8), .8)
        for k in range(0, 16, 2): put(o, tom, when(b, k), .28 if k % 4 else .4)
        if c % 4 == 3: [put(o, tom, when(b, 12 + j), .6 + .1 * j) for j in range(4)]
        if c % 4 == 0 or b == -LEAD: put(o, boom[c % len(boom)][:3 * SR], when(b), 1.)
    return o
def norm(x): return x / (np.sqrt((x[when(BARS):]**2).mean()) + 1e-9)
if __name__ == '__main__':
    ba, ho, cl, dr = norm(bass()), norm(horns()), norm(climb()), norm(drums())
    wet = hall(ho * .5 + cl * .5 + dr * .5, .5, 1.5, 3200, 0.)[:TOTAL]; wide = np.concatenate([np.zeros(331), wet[:-331]])
    mid = ba * .85 + ho * .8 + cl * .3 + dr * 1.0 + norm(flt(dr, 1200, 9000)) * .45; mid *= .8
    both = np.stack([mid + wet * .4, mid + wide * .4]); both = np.tanh(both / np.sqrt((both[:, when(BARS):]**2).mean()) * .5); both *= .94 / np.abs(both).max()
    a, z = when(BARS), when(2 * BARS)
    for name, x in (('scorpion_hunt_opening', both[:, :a]), ('scorpion_hunt_loop', both[:, a:z])):
        w = wave.open(OUT + name + '.wav', 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x.T * 32767).astype('<i2').tobytes()); w.close()
        print('MUSIC', name, round(x.shape[1] / SR, 2), 's rms', round(float(np.sqrt((x**2).mean())), 3))
    print('ENDS', float(np.abs(both[:, a - 4000:a] - both[:, z - 4000:z]).max()))
    spec = np.abs(np.fft.rfft(both[0, a:z]))**2; fr = np.fft.rfftfreq(z - a, 1 / SR); print('BANDS', {n: round(float(spec[(fr >= lo) & (fr < hi)].sum() / spec.sum()), 2) for n, lo, hi in (('sub', 0, 60), ('bass', 60, 200), ('low mid', 200, 800), ('mid', 800, 3000), ('high', 3000, 20000))})
    half = STEP * 8; print('SHAPE', [round(float(np.sqrt((both[0, i:i + half]**2).mean())), 2) for i in range(0, a, half)])
