"""Builds the Scorpion's and the Tail blade's sounds from CC0 recordings, layered, re-pitched,
distorted and put in a big steel room.

1. Unpack the sources (listed in assets/licenses/monster-sounds.txt) into assets/incoming/monster/
   and assets/incoming/sfx/; the hits and squelches come from assets/incoming/gun_sources/.
2. blender -b --python tools/monster_sounds/build.py -- all     (Blender brings numpy and aud)
   Writes WAV takes and a recipe per cue to out/monster_sounds/. A cue's name builds only that.
   `roars` writes every roar in ROARS to out/monster_sounds/roars/, to pick one from.
3. godot --headless --path godot -s ../tools/gen_gun_sounds.gd -- monster_sounds scorpion
   Packs them into godot/assets/audio/scorpion/*.res and prints the volume each cue wants.

To change the roar, edit ROAR. The music is music.py.
"""
import aud, glob, json, os, sys, wave
import numpy as np
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(sys.argv[sys.argv.index('--python') + 1])))).replace('\\', '/')
IN = REPO + '/assets/incoming/'
OUT = REPO + '/out/monster_sounds/'; os.makedirs(OUT + 'roars', exist_ok=True)
SR = 44100
ROAR = 'Screech'
M, B, C, G = 'monster/', 'monster/beasts/*/', 'sfx/c[12]/', 'gun_sources/'
# name: (files, from second, to second)
SRC = {
 'deep': (M+'deep/monster_roar.wav', 0, 4.4), 'troll1': (M+'troll/troll-roars_0.ogg', 0, 1.3), 'troll2': (M+'troll/troll-roars_0.ogg', 1.6, 3.2), 'troll3': (M+'troll/troll-roars_0.ogg', 3.2, 4.9),
 'scrap': (M+'troll/scrapped-troll-sounds.ogg', 8.5, 10.1), 'snarl1': (M+'snarl/monster-snarl-attack_0.ogg', 3.2, 4.6), 'snarl2': (M+'snarl/monster-snarl-attack_0.ogg', 8.4, 9.6), 'snarl3': (M+'snarl/monster-snarl-attack_0.ogg', 11.7, 13.2),
 'snarl4': (M+'snarl/monster-snarl-attack_0.ogg', 16.4, 17.8), 'low1': (M+'snarl/monster-snarls_0.ogg', 0, 2.4), 'low2': (M+'snarl/monster-snarls_0.ogg', 8.9, 11.), 'growl2': (B+'Beast Growl 2.wav', 0, 2.2),
 'growl3': (B+'Beast Growl 3.wav', 0, 2.7), 'growl4': (B+'Beast Growl 4.wav', 0, 3.2), 'demon': (B+'Demon Growl.wav', .2, 4.6), 'choir': (B+'Demon Call.wav', 7., 12.4), 'voice': (B+'Demon Call One Voice.wav', 5., 10.), 'dying': (B+'Dieing Beast.wav', 0, 1.4),
 'yuck': (B+'Yucky Beast [1-6].wav', 0, 1), 'scream': (C+'scream_0[12].ogg', 0, 1), 'roar': (C+'roar_0[456].ogg', 0, 1.2), 'bark': (C+'roar_03.ogg', 0, .5), 'stomp': (C+'stomp_01.ogg', 0, .5), 'eat': (C+'eat_0[124].ogg', 0, .6),
 'spit': (C+'spit_0*.ogg', 0, .8), 'burble': (C+'burble_0*.ogg', 0, 1), 'hiss': (C+'breath*.ogg', 0, .7), 'bug': (C+'bug_0[148].ogg', 0, .6), 'slime': (C+'slime_0[1234].ogg', 0, .6),
 'crack': (G+'2-wooden*/**/crack1[12]*', 0, 1), 'splat': (G+'squish8/**/impactsplat0*.flac', 0, 1), 'squish': (G+'singles/squish*__squish_0[1-6]*', 0, 1), 'punch': (G+'combat150/**/impact_punch_heavy*.wav', 0, .6),
 'slam': (G+'cc100/**/slam_0[2346].ogg', 0, 1), 'metal': (G+'cc100/**/metal_0[6789].ogg', 0, 1), 'boom': (G+'kenney_scifi/**/lowFrequency_explosion_00*.ogg', 0, 1.5), 'crunch': (G+'kenney_scifi/**/explosionCrunch_00[0134].ogg', 0, 1.2),
}
_c = {}
def rng(seed): return np.random.default_rng(abs(sum(ord(c) * (i + 7) for i, c in enumerate(str(seed)))))
def flt(x, hp=0, lp=0):
    F = np.fft.rfft(x, len(x) + 4096); f = np.fft.rfftfreq(len(x) + 4096, 1 / SR) + 1e-3
    if hp: F /= np.sqrt(1 + (hp / f)**4)
    if lp: F /= np.sqrt(1 + (f / lp)**4)
    return np.fft.irfft(F)[:len(x)]
def load(key):
    if key in _c: return _c[key]
    pat, a, b = SRC[key]; fs = sorted(glob.glob(IN + pat, recursive=True)); assert fs, 'MISSING ' + key; r = []
    for p in fs:
        s = aud.Sound(p); sr = int(s.specs[0]); x = s.data().astype(float); x = x.mean(1) if x.ndim > 1 else x
        x = x[int(a * sr):int(b * sr)]; x = np.interp(np.arange(0, len(x) - 1, sr / SR), np.arange(len(x)), x)
        on = np.abs(x) > np.abs(x).max() * .06; x = x[max(0, int(np.argmax(on)) - 60):].copy(); e = min(900, len(x) // 4); x[:30] *= np.linspace(0, 1, 30); x[-e:] *= np.linspace(1, 0, e)
        r.append(x / (np.abs(x).max() + 1e-9))
    _c[key] = r; return r
def put(o, x, at, gain):
    d = int(at * SR); y = x[:max(0, len(o) - d)]; o[d:d + len(y)] += y * gain
def voice(L, layers, v=0, sub=None):
    """layers: (source, gain, pitch, starts at, falls to this pitch by its end, low cut, high cut)"""
    o = np.zeros(int(L * SR)); j = 1 + (v * .37 % 1 - .5) * .09 if v else 1.
    for l in layers:
        key, g, p, at, fall, hp, lp = tuple(l) + (1., 0., None, 0, 0)[len(l) - 2:]
        t = load(key); x = t[v % len(t)]; n = int(len(x) / p); q = np.linspace(p, p if fall is None else fall, n) * j; i = np.cumsum(q); i = i[i < len(x) - 1]
        x = np.interp(i, np.arange(len(x)), x); x = flt(x, hp, lp) if hp or lp else x
        put(o, x / (np.sqrt(np.sort(x**2)[-len(x) // 3:].mean()) + 1e-9) * .25, at, g)
    if sub:
        f0, f1, s, g = sub; t = np.arange(int(s * SR)) / SR; f = f0 + (f1 - f0) * t / s; put(o, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * np.minimum(t / s, 1)**.5), 0, g * .5)
    return o
def whoosh(L, lo, hi, peak=.45, seed=0, sharp=3.):
    """Air cut by something long: noise whose band climbs to `hi` at the peak and falls away."""
    n = int(L * SR); x = rng(seed).standard_normal(n + 2048); o = np.zeros(n + 2048); w = np.hanning(1024); f = np.fft.rfftfreq(1024, 1 / SR) + 1
    for a in range(0, n, 256):
        u = a / n; e = (u / peak if u < peak else (1 - u) / (1 - peak))**sharp; c = lo + (hi - lo) * e; o[a:a + 1024] += np.fft.irfft(np.fft.rfft(x[a:a + 1024] * w) * np.exp(-(np.log(f / c) / .42)**2)) * e
    return o[:n] / (np.abs(o).max() + 1e-9)
def hall(x, wet=.25, secs=1.6, lp=3200, more=.9):
    """The same sound in a long steel hull."""
    n = len(x) + int(more * SR); t = np.arange(int(secs * SR)) / SR; ir = rng('hull').standard_normal(len(t)) * np.exp(-t * 6.9 / secs); ir[:int(.018 * SR)] = 0; ir = flt(ir, 90, lp); ir /= np.sqrt((ir**2).sum())
    N = n + len(ir); y = np.fft.irfft(np.fft.rfft(x, N) * np.fft.rfft(ir, N), N)[:n]; o = np.zeros(n); o[:len(x)] = x; return o + y * wet
def finish(x, drive=2., hp=32, lp=0):
    x = x / (np.abs(x).max() + 1e-9); x = np.tanh(x * drive) / np.tanh(drive); x = flt(x, hp, lp); n = len(x); f = int(n * .3); x[-f:] *= np.cos(np.linspace(0, np.pi / 2, f))**2
    x[:40] *= np.linspace(0, 1, 40); return x / (np.abs(x).max() + 1e-9) * .92
def rough(x, hz, deep):
    """A flutter in the throat."""
    t = np.arange(len(x)) / SR; return x * (1 - deep * (.5 + .5 * np.sin(2 * np.pi * hz * t + 2 * np.sin(2 * np.pi * 3.1 * t))))
ROARS = {
 'Nemesis': lambda: hall(finish(rough(voice(2.7, [('troll2', 1, .62, .0, .5), ('growl3', .9, .8, .0, .7), ('deep', .8, 1.05, .05, .8), ('scream', .5, .5, .06, .36, 200, 4500), ('snarl3', .6, .62, .1, .5)], 0, (70, 34, 2.2, .7)), 31, .35), 4.5), .32, 2.),
 'Leviathan': lambda: hall(finish(voice(3.2, [('deep', 1.2, .72, 0, .6), ('growl4', .8, .7, 0, .6), ('choir', .35, .5, .1, .42, 0, 1800), ('troll2', .5, .45, .15, .38)], 0, (55, 28, 2.8, .9)), 3.), .45, 2.6),
 'Engine': lambda: hall(finish(rough(voice(2.8, [('voice', .7, .8, 0, .6, 150, 3500), ('troll1', .9, .55, 0, .45), ('growl3', 1, .7, .1, .55), ('dying', .6, .5, .2, .36)], 0, (64, 32, 2.4, .6)), 44, .5), 6.), .3, 2.),
 'Screech': lambda: hall(finish(voice(2.5, [('scream', 1, .62, 0, .42, 150), ('dying', .9, .8, .02, .5), ('snarl4', .8, .7, .05, .6), ('growl3', .9, .9, 0, .75), ('roar', .8, .6, .03, .5)], 1, (80, 36, 2., .6)), 4.), .35, 2.),
 'Beast': lambda: hall(finish(rough(voice(2.5, [('snarl3', 1, .7, 0, .5), ('snarl1', .8, .6, .35, .45), ('low2', .9, .75, 0, .6), ('growl2', .9, .8, .1, .65), ('troll3', .6, .6, 0, .45)], 0, (75, 36, 2., .6)), 26, .3), 5.), .28, 1.8),
}
def bite(x, gain=1.6, hz=650):
    """More of the throat, so it still roars on small speakers."""
    return fit(x + gain * flt(x, hz))
def fit(x): return x * (.95 / (np.abs(x).max() + 1e-9))
def voc(L, layers, sub=None, drive=3., wet=.15, more=.35): return lambda v: bite(hall(finish(voice(L, layers, v, sub), drive), wet, 1.2, 3000, more), 1.)
def hit(L, layers, sub, drive=3., wet=.1, air=None):
    def made(v):
        x = voice(L, layers, v, sub)
        if air: put(x, whoosh(*air, seed=v), 0, .4)
        return fit(hall(finish(x, drive), wet, .9, 3000, .2))
    return made
def air(L, lo, hi, peak, layers=(), drive=1.6):
    def made(v):
        x = voice(L, layers, v); put(x, whoosh(L * .9, lo, hi * (1 + .1 * (v % 3 - 1)), peak, v), 0, .55); return finish(x, drive, 60)
    return made
# cue: (takes, how loud in the mix, how one take is made)
CUES = {
 'her_scream': (1, 4.4, lambda v: bite(ROARS[ROAR]())),
 'her_comes': (1, 1.1, voc(1.9, [('growl4', 1, .9), ('low1', .7, .7, .1)], (60, 40, 1.4, .5))),
 'her_shriek': (2, 1.5, voc(1.5, [('scream', .9, .75, 0, .5, 150), ('troll3', .8, .8, 0, .6), ('snarl2', .8, .7, .05, .55), ('growl2', .7, .9, .05)], (90, 45, 1., .4), 4.5, .3, .8)),
 'her_dies': (1, 1.8, voc(2.9, [('dying', 1, .7, 0, .34), ('troll2', .9, .6, .05, .3), ('scream', .6, .6, .1, .25, 150), ('demon', .9, .9, .7, .5), ('burble', .5, .6, 1.7)], (70, 24, 2.6, .8), 3.5, .4, 1.2)),
 'her_leaves': (1, 1., voc(2.3, [('demon', 1, .9, 0, .75), ('snarl1', .5, .6, .2, .5)], (50, 36, 1.6, .4), 2.5, .4, 1.)),
 'her_step': (4, .5, hit(.34, [('stomp', 1, .8), ('crack', .35, .8, .01), ('punch', .5, .7)], (80, 38, .2, .8), 2.5, .08)),
 'scorpion_enters': (1, 1.5, hit(1.5, [('boom', 1, .7), ('slam', 1, .5), ('metal', .8, .5, .02), ('crunch', .7, .6), ('growl3', .5, .9, .15)], (85, 24, 1.1, 1.2), 4., .35)),
 'her_land': (2, 1.3, hit(1., [('boom', 1, .9), ('slam', .9, .6), ('metal', .6, .6, .02), ('growl2', .4, 1.1, .1)], (75, 28, .7, 1.1), 3.5, .25)),
 'her_leap': (2, .9, air(.7, 200, 1500, .35, [('bark', .8, .55), ('roar', .8, .8)], 3.)),
 'her_eats': (3, .6, hit(.5, [('crack', .8, .9), ('splat', .8, .8, .03), ('eat', .6, .7, .12)], (110, 50, .15, .4))),
 'scorpion_club': (2, .9, voc(.85, [('roar', 1, .75), ('troll1', .8, .9, 0, .75), ('crack', .25, .5, .1)], (70, 50, .6, .4))),
 'scorpion_blade': (2, .85, voc(.6, [('snarl4', .8, 1.05), ('metal', .6, 1.3, .02, 1.6, 900), ('bug', .35, .6, .05, None, 500)], None, 3., .12)),
 'scorpion_gland': (2, .8, voc(.75, [('burble', 1, .6, 0, .9), ('slime', .8, .6, .08), ('squish', .6, .6, .2), ('low1', .4, .8)], (55, 80, .6, .3), 2.5)),
 'scorpion_snatch': (2, .8, voc(.7, [('yuck', .9, .7), ('squish', .8, .8, .03), ('crack', .5, 1., .08)], None, 3.)),
 'scorpion_ram': (1, 1.1, voc(1.05, [('growl3', 1, .8, 0, 1.05), ('snarl3', .6, .8, .1), ('stomp', .5, .9, .0), ('stomp', .5, 1., .3), ('stomp', .5, 1.1, .55)], (45, 70, .9, .7), 4.)),
 'scorpion_swing': (3, 1., air(.55, 150, 1100, .3, [('boom', .7, 1.3, .1, None, 0, 500), ('roar', .35, .9)], 2.4)),
 'scorpion_slice': (3, .85, air(.38, 500, 4200, .35, [('metal', .35, 1.6, .05, None, 1500)], 2.)),
 'scorpion_stab': (3, 1.15, hit(.6, [('slam', 1, .8), ('metal', .9, .75, .005), ('crack', .6, .8)], (120, 40, .3, .8), 3.5, .15)),
 'scorpion_spray': (3, .8, hit(.5, [('spit', 1, .7), ('splat', .8, .9, .02), ('burble', .4, .9)], None, 2.5)),
 'scorpion_splat': (3, .75, hit(.5, [('splat', 1, .65), ('punch', .7, .7), ('crack', .5, .8)], (110, 42, .2, .6))),
 'scorpion_torn': (2, 1.4, hit(.95, [('crunch', .7, 1.1), ('crack', 1, .6), ('splat', 1, .55, .02), ('squish', .7, .5, .12), ('crack', .6, .8, .16)], (100, 34, .4, .9), 4., .2)),
 'tail_blade_swing': (5, .62, air(.3, 450, 3400, .3, [('crack', .22, 1.3, .03, None, 600), ('punch', .5, 1., .05)], 2.)),
 'tail_blade_stab': (3, .95, hit(.42, [('crack', .9, .9, .03), ('punch', 1, .8, .03), ('metal', .35, 1.2, .03), ('bark', .25, .9)], (130, 50, .18, .6), 3., .1, (.3, 600, 4200, .25))),
}
def loud(x):
    y = flt(x, 110) + .55 * flt(x, 1800); b = int(.05 * SR); e = np.sort([(y[i:i + b]**2).mean() for i in range(0, max(1, len(y) - b), b)])[::-1]; return float(np.sqrt(e[:max(1, int(len(e) * .4))].mean()))
def save(name, x):
    w = wave.open(OUT + name + '.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(x, -1, 1) * 32767).astype('<i2').tobytes()); w.close()
TARGET = .11
def build(cue):
    n, level, make = CUES[cue]; vs = [make(v) for v in range(n)]
    for k, x in enumerate(vs): save('%s_%d' % (cue, k), x)
    r = dict(cue=cue, takes=n, volume_db=round(float(20 * np.log10(level * TARGET / loud(vs[0]))), 1), impact=n > 1, seconds=round(len(vs[0]) / SR, 2)); json.dump(r, open(OUT + cue + '.json', 'w')); print('DONE', r)
if __name__ == '__main__':
    job = sys.argv[-1]
    if job == 'roars':
        for n, f in ROARS.items(): x = bite(f()); save('roars/' + n, x * min(1, .2 / loud(x))); print('ROAR', n, round(len(x) / SR, 2), round(loud(x), 3))
    else:
        for c in (CUES if job == 'all' else job.split(',')): build(c)
