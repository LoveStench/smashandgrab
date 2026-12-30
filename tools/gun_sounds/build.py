"""Builds the gun and impact sounds the owner picked (2026-12-30) from real recordings.

Each shot is layered: a recorded gunshot, a heavier body, a falling sub-bass thump, then
distortion. Five takes per gun, so no two shots in a row are the same.

1. Unpack the sources (listed in assets/licenses/gun-sounds.txt) into assets/incoming/gun_sources/.
2. blender -b --python tools/gun_sounds/build.py -- all      (Blender brings numpy and aud)
   Writes WAV takes and recipe.json to out/gun_sounds/. Jobs can run in parallel by name.
3. godot --headless --path godot -s ../tools/gen_gun_sounds.gd
   Packs them into godot/assets/audio/guns/*.res.

To change a pick, edit PICKS or IMPACT_PICKS. Volumes in recipe.json make every gun equally loud.
"""
import aud, glob, json, os, random, sys, wave
import numpy as np
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(sys.argv[sys.argv.index('--python') + 1])))).replace('\\', '/')
ROOT = REPO + '/assets/incoming/gun_sources/'
OUT = REPO + '/out/gun_sounds/'; os.makedirs(OUT, exist_ok=True)
SR = 44100
PICKS = {'rifle': 'Grinder', 'smg': 'True steel', 'minigun': 'Breach', 'nailgun': 'War machine', 'prospector': 'War machine', 'shotgun': 'Grinder', 'sawn_off': 'Breach',
 'hand_cannon': 'War machine', 'revolver': 'True steel', 'rail_lance': 'War machine', 'arc_gun': 'True steel', 'rpg': 'Grinder', 'grenade_launcher': 'Grinder'}
FLAME_PICK = 'Dragon'
# cue: (kind, option, level in the mix)
IMPACT_PICKS = {'enemy_hit': ('hit', 'Bone crack', .5), 'gore_splat': ('kill', 'Woodchipper', .85), 'bullet_wall': ('wall', 'Slammed', .5), 'container_hit': ('crate', 'Locker', .6),
 'big_blast': ('blast', 'Breach charge', 1.1), 'small_blast': ('blast', 'Breach charge', .75)}
FA = 'firearms/Prepared SFX Library/'
C1 = 'combat150/**/'
SRC = {
 'ak': [FA+'AK-47/C_34P.wav', FA+'AK-47/C_31P.wav'], 'ar': [FA+'AR-15/D_24P.wav', FA+'AR-15/D_32P.wav'],
 'ppsh': [FA+'PPSh/P_18P.wav'], 'cg': [FA+'Carl Gustav M45/G_31P.wav', FA+'Carl Gustav M45/G_20P.wav'],
 'sg': [FA+'Mossberg/N_26P.wav', FA+'Nova/O_17P.wav'], 'sg2': [FA+'Model 12/K_17P.wav', FA+'Mossberg/N_30P.wav'],
 'mosin': [FA+'Mosin Nagant/M_21P.wav'], 'tikka': [FA+'Tikka/W_24P.wav', FA+'Tikka/W_29P.wav'],
 'm1911': [FA+'1911/A_34P.wav', FA+'1911/A_42P.wav'], 'm1917': [FA+'1917/B_24P.wav', FA+'1917/B_16P.wav'],
 'snub': [FA+'Smith & Wesson 642/V_22P.wav', FA+'Smith & Wesson 642/V_27P.wav'],
 'ruger': [FA+'Ruger Mark III/R_30P.wav', FA+'Ruger Mark III/R_35P.wav'],
 'b_rifle': ['baradari/**/rifle.wav'], 'b_cg': ['baradari/**/cg1.wav'], 'b_shot': ['baradari/**/shotgun.wav'], 'b_pistol': ['baradari/**/pistol.wav'],
 'crunch': ['kenney_scifi/**/explosionCrunch_00[0134].ogg'], 'low': ['kenney_scifi/**/lowFrequency_explosion_00*.ogg'],
 'heavy': [C1+'HeavyShot_0*.wav'], 'cannon': ['25-cc0*/**/cannon_0[14].ogg', '25-cc0*/**/bang_03.ogg'], 'bang': ['25-cc0*/**/bang_0[1379].ogg'],
 'imet': ['kenney_scifi/**/impactMetal_00*.ogg'], 'slam': ['cc100/**/slam_0[2346].ogg'], 'metal': ['cc100/**/metal_0[6789].ogg'], 'ting': ['cc100/**/metal_0[2]*.ogg', 'cc100/**/metal_11.ogg', 'cc100/**/hit_0[12].ogg'],
 'tool': ['cc100/**/tools_0[235].ogg', 'cc100/**/switch_01.ogg'],
 'lasL': ['kenney_scifi/**/laserLarge_00*.ogg'], 'lasR': [C1+'Laser Rifle [1-5]*.wav'], 'lasP': [C1+'Laser Pistol [1-4]*.wav'], 'zap': [C1+'ZapLauncher_0*.wav'], 'elec': [C1+'ElectricExplosion*.wav'],
 'rocket': ['50-cc0*/**/rocket_01.ogg'], 'thrust': ['kenney_scifi/**/thrusterFire_00[0134].ogg'],
 'dull': ['singles/dull*'], 'chunky': ['singles/chunky*'], 'synthx': ['singles/synthe*'], 'xpl': ['50-cc0*/**/explosion_0*.ogg'], 'blast': [C1+'BlastImpact_0*.wav'],
 'splat': ['squish8/**/impactsplat0*.flac'], 'squish': ['singles/squish*__squish_0[1-6]*'], 'pop': ['singles/*squishpop*', 'singles/*squishsplat*'],
 'crack': ['2-wooden*/**/crack11*', '2-wooden*/**/crack12*'], 'punchH': [C1+'impact_punch_heavy*.wav'], 'punchM': [C1+'impact_punch_medium*.wav'],
 'wood': ['cc100/**/wooden_0*.ogg'], 'wbreak': ['woodmetal/**/*wood*break*.ogg', 'woodmetal/**/*wood*crack*.ogg'], 'gravb': [C1+'GravityBomb_0*.wav'], 'simp': [C1+'Impact_0*.wav'],
}
_c = {}
def flt(x, hp=0, lp=0):
    s = aud.Sound.buffer(np.ascontiguousarray(x.astype(np.float32).reshape(-1, 1)), SR)
    if hp: s = s.highpass(float(hp), .707)
    if lp and lp < 20000: s = s.lowpass(float(lp), .707)
    return s.data()[:, 0].astype(float)
def takes(key):
    """Every separate shot or hit in the source files, cut at its attack."""
    if key in _c: return _c[key]
    res = []
    for pat in SRC[key]:
        fs = sorted(glob.glob(ROOT + pat, recursive=True))
        if not fs: print('MISSING', key, pat)
        for p in fs:
            s = aud.Sound(p); sr = int(s.specs[0]); m = s.data().astype(float).mean(1)
            if sr != SR:
                if sr > SR:
                    b = aud.Sound.buffer(np.ascontiguousarray(m.astype(np.float32).reshape(-1, 1)), sr).lowpass(19000., .707); m = b.data()[:, 0].astype(float)
                m = np.interp(np.arange(0, len(m) - 1, sr / SR), np.arange(len(m)), m)
            h = 220; e = np.array([np.sqrt((m[i:i+h]**2).mean()) for i in range(0, max(1, len(m) - h), h)]) + 1e-9
            pk = e.max(); on = []; last = -999
            for i in range(len(e)):
                if e[i] > pk * .3 and (i < 3 or e[max(0, i-14):max(1, i-1)].mean() < pk * .15) and i - last > 40: on.append(i); last = i
            for j, i in enumerate(on or [int(e.argmax())]):
                a = max(0, (i - 2) * h); seg = m[a:a + SR * 3]
                w = np.abs(seg[:h * 8]); st = max(0, int(np.argmax(w > w.max() * .12)) - 30)
                end = (on[j + 1] - on[j]) * h - st - 600 if j + 1 < len(on) else SR * 3
                seg = seg[st:st + max(2000, end)].copy(); seg[:20] *= np.linspace(0, 1, 20); res.append(seg)
    _c[key] = res; return res
def layer(n, key, k, gain, pitch=1., lp=0, hp=0, hold=.02, dec=.1, at=0.):
    t = takes(key); x = t[k % len(t)]
    x = np.interp(np.arange(0, len(x) - 1, pitch), np.arange(len(x)), x)[:n]
    x = flt(x, hp, lp); tt = np.arange(len(x)) / SR
    x *= np.where(tt < hold, 1, np.exp(-(tt - hold) / dec))
    r = np.sqrt((x[:int(.05 * SR)]**2).mean()) + 1e-9
    o = np.zeros(n); d = int(at * SR); y = x[:n - d]; o[d:d + len(y)] = y * gain * .25 / r; return o
def sub(n, f0, f1, tau, amp, gain):
    t = np.arange(n) / SR; ph = 2 * np.pi * (f1 * t + (f0 - f1) * tau * (1 - np.exp(-t / tau)))
    return np.sin(ph) * np.exp(-t / amp) * np.minimum(1, t / .0015) * gain * .5
def finish(x, drive, lp=0):
    x = x / (np.abs(x).max() + 1e-9); x = np.tanh(x * drive) / np.tanh(drive)
    x = flt(x, 32, lp); n = len(x); f = int(n * .22); x[-f:] *= np.cos(np.linspace(0, np.pi / 2, f))**2
    return x / (np.abs(x).max() + 1e-9) * .92
def shot(L, layers, sb, drive, v, lp=0):
    n = int(L * SR); rnd = random.Random(f'{v}{L}{layers}'); j = 1 + rnd.uniform(-.035, .035); x = np.zeros(n)
    for l in layers:
        l = dict(zip(('key', 'gain', 'pitch', 'lp', 'hp', 'hold', 'dec', 'at'), l)); x += layer(n, l['key'], v, l['gain'], l['pitch'] * j, l.get('lp', 0), l.get('hp', 0), l.get('hold', .02), l.get('dec', .1), l.get('at', 0.))
    if sb: x += sub(n, sb[0] * j, sb[1] * j, sb[2], sb[3], sb[4])
    return finish(x, drive, lp)
def kweight(x):  # near enough to how loud it sounds
    return flt(x, 110) + .55 * flt(x, 1800)
def seq(vs, rate, secs=2.4):
    n = int(secs * SR); o = np.zeros(n + SR * 3); i = 0
    while i / rate < secs:
        v = vs[i % len(vs)]; a = int(round(i / rate * 60) / 60 * SR); o[a:a + len(v)] += v; i += 1
    return o[:n]
def loud(x):
    y = kweight(x); b = int(.05 * SR); e = np.sort([(y[i:i+b]**2).mean() for i in range(0, len(y) - b, b)])[::-1]
    return float(np.sqrt(e[:max(1, int(len(e) * .4))].mean()))
def lowshare(x):
    F = np.abs(np.fft.rfft(x))**2; f = np.fft.rfftfreq(len(x), 1 / SR); return float(F[(f > 30) & (f < 180)].sum() / F[f > 20].sum())
def save(name, x):
    w = wave.open(OUT + name + '.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((np.clip(x, -1, 1) * 32767).astype('<i2').tobytes()); w.close()

# gun: rate, source takes, pitch, length, sub (from Hz, to Hz), decay, extra layers, tail source
GUNS = {
 'rifle': (15, 'ak', 1., .17, (105, 52), .05, [], 'ak'), 'smg': (20, 'cg', 1.05, .12, (130, 68), .035, [], 'cg'),
 'minigun': (38, 'ar', 1.0, .10, (115, 58), .03, [], 'ar'), 'nailgun': (8, 'ruger', .8, .17, (140, 62), .04, [('tool', .8, .8, 0, 300, .02, .04), ('slam', .7, 1.1, 0, 0, .02, .05)], 'ruger'),
 'prospector': (5.5, 'm1911', .95, .24, (120, 55), .06, [('ting', .3, .9, 0, 1500, .01, .08)], 'm1911'),
 'shotgun': (1.6, 'sg', .9, .62, (95, 36), .13, [], 'sg2'), 'sawn_off': (.95, 'sg2', .74, .95, (85, 30), .2, [('sg', .7, .6, 2500, 0, .03, .2)], 'sg'),
 'hand_cannon': (1.7, 'm1917', .75, .58, (100, 38), .12, [('mosin', .6, .8, 0, 0, .02, .1)], 'mosin'),
 'revolver': (1.4, 'snub', .85, .6, (100, 40), .11, [], 'm1917'),
 'rail_lance': (1, 'tikka', .7, 1.1, (150, 32), .22, [('lasL', .8, .8, 0, 0, .05, .2), ('lasR', .5, 1., 0, 400, .05, .25)], 'mosin'),
 'rpg': (10, 'bang', .7, .5, (90, 38), .09, [('rocket', .7, 1.5, 0, 150, .3, .15), ('thrust', .35, 1.2, 0, 700, .25, .12)], 'mosin'),
 'grenade_launcher': (2.4, 'dull', .7, .3, (135, 48), .07, [('bang', .5, .6, 1500, 0, .02, .06), ('tool', .3, .7, 0, 800, .01, .03)], 'sg'),
 'arc_gun': (5, 'elec', 1.6, .26, (120, 50), .06, [('zap', .8, 1.2, 0, 0, .04, .08), ('lasP', .4, 1., 0, 500, .03, .08)], 'elec'),
}
STYLES = ['True steel', 'Slab', 'Grinder', 'Breach', 'Hull hammer', 'War machine']
def style(gun, s, v):
    rate, prim, p, L, f, sd, extra, _ = GUNS[gun]; d = L * .3; f0, f1 = f
    if s == 0: return shot(L, [(prim, 1., p, 0, 0, .015, d)] + extra, (f0, f1, .02, sd, .55), 1.8, v)
    if s == 1: return shot(L * 1.15, [(prim, .8, p * .7, 0, 0, .02, d * 1.2), ('sg', .75, .68, 2200, 60, .02, d)] + extra, (f0 * .85, f1 * .85, .022, sd * 1.25, 1.05), 2.4, v, 9000)
    if s == 2: return shot(L, [(prim, .8, p * .85, 0, 0, .02, d), ('b_rifle', .8, .95, 0, 0, .025, d), ('crunch', .5, 1.3, 0, 200, .02, d)] + extra, (f0, f1, .02, sd, .8), 5.5, v, 8500)
    if s == 3: return shot(L * 1.2, [(prim, .55, p, 0, 1300, .008, d * .5), ('cannon', .8, .8, 0, 0, .025, d * 1.2), ('low', .7, 1.6, 700, 0, .03, d * 1.2)] + extra, (f0 * .9, f1 * .9, .025, sd * 1.2, .9), 3., v)
    if s == 4: return shot(L, [(prim, .85, p * .9, 0, 0, .015, d), ('imet', .6, 1.25, 0, 90, .02, d), ('slam', .55, .8, 0, 0, .02, d * .8)] + extra, (f0, f1, .02, sd, .75), 3., v)
    return shot(L * 1.1, [('heavy', 1., 1., 0, 0, .03, d * 1.1), (prim, .65, p * .8, 0, 500, .012, d)] + extra, (f0 * .9, f1, .02, sd, .6), 3.2, v)
def tail(src, s):
    n = int(1.3 * SR); x = layer(n, src, 0, 1, [1., .7, .8, .75, .9, .8][s], [5000, 2200, 3200, 2600, 4000, 3000][s], 60, .3, .3)
    x += .6 * layer(n, 'low', 1, 1, 1., 500, 0, .1, .3); x[:int(.03 * SR)] *= np.linspace(0, 1, int(.03 * SR)); return finish(x, 1.5)
def wrap_loop(vs, rate, secs, bed=None):
    n = int(round(secs * rate) / rate * SR); o = np.zeros(n); r = random.Random(5); last = -1
    for i in range(int(round(secs * rate))):
        k = r.choice([q for q in range(len(vs)) if q != last]); last = k; v = vs[k] * r.uniform(.85, 1.); a = int(i / rate * SR)
        o[(a + np.arange(len(v))) % n] += v
    if bed is not None: o += bed[:n]
    return o
def seamless(key, k, secs, pitch, lp, hp):
    t = takes(key); x = t[k % len(t)]; x = np.interp(np.arange(0, len(x) - 1, pitch), np.arange(len(x)), x); x = flt(x, hp, lp)
    n = int(secs * SR); f = int(.35 * SR)
    while len(x) < n + f:
        g = np.linspace(0, 1, f); x = np.concatenate([x[:-f], x[-f:] * (1 - g)**.5 + x[:f] * g**.5, x[f:]])
    y = x[:n].copy(); g = np.linspace(0, 1, f); y[:f] = x[:f] * g**.5 + x[n:n + f] * (1 - g)**.5
    return y / (np.sqrt((y**2).mean()) + 1e-9) * .2
TARGET = .11
def note(cue, takes, y, level=1., **more):
    r = dict(cue=cue, takes=takes, volume_db=round(20 * np.log10(level * TARGET / loud(y)), 1), low=round(lowshare(y), 2), **more)
    json.dump(r, open(OUT + cue + '.json', 'w')); print('DONE', r)
def do_gun(gun):
    rate = GUNS[gun][0]; s = STYLES.index(PICKS[gun]); vs = [style(gun, s, v) for v in range(5)]; y = seq(vs, rate); more = {}
    for k, x in enumerate(vs): save(f'{gun}_shot_{k}', x)
    if gun == 'minigun':
        lp = wrap_loop(vs, rate, 2.0, .5 * seamless('thrust', 3, 3, 1.6, 1200, 150)); lp = np.tanh(lp / np.abs(lp).max() * 2.2); lp *= .92 / np.abs(lp).max()
        save(gun + '_loop', lp); y = np.tile(lp, 2); more['loop'] = True
    if rate > 2.5:  # slower guns ring out inside each shot
        save(gun + '_tail', tail(GUNS[gun][7], s) * .55); more['tail'] = True
    # Single big shots sit louder than a stream of small ones (owner, 2026-12-30).
    note(gun + '_shot', 5, y, 10 ** ((2.5 if rate <= 2.5 else -3) / 20), **more)
FLAME = {'Furnace': [(0, .8, 0, 0, 1), (3, .6, 900, 0, 1)], 'Afterburner': [(1, 1., 0, 0, 1), (3, .5, 500, 0, 1.4)], 'Napalm': [(3, 1.3, 0, 0, 1), (4, 1., 0, 1500, .5)], 'Dragon': [(2, .55, 0, 0, 1.2), (1, .5, 400, 0, 1.2)]}
def do_flame():
    n = int(3 * SR); o = np.zeros(n)
    for k, p, lp, hp, g in FLAME[FLAME_PICK]: o += g * seamless('thrust', k, 3, p, lp, hp)
    o = np.tanh(o / np.abs(o).max() * 3); o *= .92 / np.abs(o).max(); save('flamethrower_loop', o)
    m = int(.35 * SR); save('flamethrower_shot_0', o[:m] * .5 * np.cos(np.linspace(0, np.pi / 2, m)))  # the puff as it lights
    m = int(.6 * SR); save('flamethrower_tail', flt(o[:m] * np.exp(-np.arange(m) / SR / .16), 0, 2500) * .55)
    note('flamethrower_shot', 1, o, 10 ** (-3 / 20), loop=True, tail=True)
IMP = {
 'hit': (12, .16, [('Butcher', [('punchM', 1, 1), ('squish', .8, 1, 0, 0, .03, .05)], (150, 70, .015, .03, .5), 2), ('Wet slap', [('splat', 1, 1.1, 0, 0, .04, .05), ('punchM', .6, .9)], (140, 70, .015, .03, .4), 2),
   ('Bone crack', [('crack', 1, 1.1, 0, 0, .03, .05), ('punchH', .8, 1.2)], (160, 75, .015, .03, .4), 2.5), ('Body blow', [('punchH', 1, .95), ('dull', .5, 1.2)], (130, 55, .02, .04, .8), 2.5), ('Shredder', [('splat', .9, .85, 0, 0, .04, .05), ('simp', .8, 1), ('crack', .5, 1.3, 0, 800)], (150, 65, .015, .03, .6), 5)], 'enemy_hit'),
 'kill': (6, .5, [('Pop', [('pop', .9, .8, 0, 0, .1, .1), ('punchH', 1, .8), ('splat', .7, .9, 0, 0, .1, .12)], (140, 45, .03, .07, .9), 2.5), ('Bucket of guts', [('splat', 1, .7, 0, 0, .15, .15), ('squish', .7, .7, 0, 0, .2, .12, .04), ('punchH', .7, .7)], (110, 45, .03, .08, .8), 2.2),
   ('Snapped', [('crack', 1, .85, 0, 0, .1, .12), ('splat', .7, .8, 0, 0, .1, .12, .02), ('punchH', .8, .8)], (130, 48, .03, .07, .7), 2.8), ('Ruptured', [('low', .9, 1.7, 900, 0, .05, .1), ('splat', 1, .75, 0, 0, .12, .14)], (120, 38, .03, .1, 1.1), 3), ('Woodchipper', [('crack', .8, .7, 0, 0, .1, .1), ('splat', .9, .6, 0, 0, .15, .12), ('crunch', .7, 1.2, 0, 0, .06, .08)], (120, 45, .03, .07, .8), 6)], 'gore_splat'),
 'wall': (12, .2, [('Hull plate', [('imet', 1, 1.2, 0, 0, .03, .06), ('ting', .4, 1, 0, 1500, .01, .05)], (160, 80, .015, .03, .3), 2), ('Slammed', [('slam', 1, 1, 0, 0, .03, .06), ('metal', .6, 1.2, 0, 300, .02, .05)], (150, 70, .015, .03, .5), 2.5),
   ('Sparks', [('ting', 1, 1.15, 0, 900, .02, .06), ('punchM', .7, 1.2)], (170, 90, .01, .02, .3), 2), ('Punch-through', [('blast', .8, 1.4, 0, 0, .02, .05), ('metal', .8, .9, 0, 0, .03, .07)], (140, 60, .02, .04, .7), 4)], 'bullet_wall'),
 'crate': (10, .26, [('Splinter', [('wood', 1, .8), ('crack', .6, 1.1), ('punchM', .6, .9)], (140, 65, .02, .04, .5), 2.2), ('Locker', [('metal', 1, .8, 0, 0, .05, .08), ('slam', .8, .9)], (130, 60, .02, .04, .5), 2.2), ('Demolition', [('slam', 1, .7, 0, 0, .05, .08), ('crunch', .7, 1.4), ('wood', .7, .7)], (120, 50, .02, .05, .9), 4)], 'container_hit'),
 'blast': (2, 1.5, [('Chunky', [('chunky', 1, .95, 0, 0, .4, .35), ('crunch', .6, .8, 0, 0, .2, .25)], (90, 30, .06, .25, .9), 2.2), ('Earthmover', [('low', 1, .8, 0, 0, .4, .35), ('cannon', .8, .6, 0, 0, .1, .25), ('crunch', .7, .7, 0, 0, .2, .3)], (80, 26, .08, .35, 1.3), 3), ('Crunch', [('crunch', 1, .85, 0, 0, .3, .3), ('blast', .8, .8, 0, 0, .15, .2)], (95, 32, .05, .2, .8), 6),
   ('Breach charge', [('b_shot', .7, .6, 0, 0, .05, .2), ('xpl', 1, .8, 0, 0, .3, .35), ('imet', .5, .6, 0, 0, .1, .25)], (90, 30, .06, .25, .9), 2.8), ('Shockwave', [('synthx', 1, .8, 0, 0, .3, .3), ('gravb', .5, .7, 0, 0, .2, .3), ('bang', .6, .7, 0, 0, .05, .15)], (85, 24, .09, .4, 1.3), 2.5)], 'rocket_blast'),
}
def do_imp(cue):
    kind, name, level = IMPACT_PICKS[cue]; rate, L, opts, _ = IMP[kind]; nm, ls, sb, dr = [o for o in opts if o[0] == name][0]
    ls = [tuple(l) + (0, 0, .03, L * .3)[len(l) - 3:] if len(l) < 7 else l for l in ls]
    if cue == 'small_blast': L = .95; ls = [(l[0], l[1], l[2] * 1.2) + tuple(l[3:]) for l in ls]
    vs = [shot(L, ls, sb, dr, v) for v in range(4 if kind == 'blast' else 6)]
    for q, x in enumerate(vs): save(f'{cue}_{q}', x)
    note(cue, len(vs), seq(vs, rate), level, impact=True)
job = sys.argv[-1]
for j in (list(GUNS) + ['flame'] + list(IMPACT_PICKS) if job == 'all' else job.split(',')):
    do_flame() if j == 'flame' else do_imp(j) if j in IMPACT_PICKS else do_gun(j)
