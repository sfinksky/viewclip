"""Composes the original music and sounds of LEVEL UP from scratch (no samples): python compose.py
Loops are seamless: every note that rings over the end is added to the beginning."""
import numpy as np, subprocess, os, sys
SR = 44100; HERE = os.path.dirname(os.path.abspath(__file__)); rng = np.random.default_rng(7)
NOTE = {n: i for i, n in enumerate('C C# D D# E F F# G G# A A# B'.split())}
def hz(n): return 440 * 2 ** ((NOTE[n[:-1]] + 12 * (int(n[-1]) + 1) - 69) / 12)
def up(n, o): return n[:-1] + str(int(n[-1]) + o)
def t_(d): return np.arange(int(d * SR)) / SR
def lp(x, f):                                    # gentle low-pass in the frequency domain
    F = np.fft.rfft(x); w = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(F / (1 + (w / f) ** 4) ** .5, len(x))
def hp(x, f): return x - lp(x, f)
def env(t, d, a=.005, r=.06): return np.minimum(1, t / a) * np.clip((d - t) / r, 0, 1)

def marimba(f, d): t = t_(max(d, .5) + .3); return (np.sin(2*np.pi*f*t) * np.exp(-5*t) + .35*np.sin(2*np.pi*4*f*t) * np.exp(-14*t) + .12*np.sin(2*np.pi*9.2*f*t)*np.exp(-30*t)) * np.minimum(1, t/.002)
def pluck(f, d): t = t_(d + .25); return sum(np.sin(2*np.pi*f*k*t) / k ** 1.3 * np.exp(-(3 + 2*k)*t) for k in range(1, 9)) * np.minimum(1, t/.003)
def lead(f, d): t = t_(d); v = f * t + .004 * f / 5.5 * np.sin(2*np.pi*5.5*t) * np.minimum(1, t/.3); return sum(np.sin(2*np.pi*k*v) / k for k in (1, 3, 5, 7)) * env(t, d, .012, .07) * .8
def saw(f, d, det=.004): t = t_(d); return sum(np.sin(2*np.pi*k*f*(1+s)*t + k) / k for k in range(1, 12) for s in (-det, det)) * env(t, d, .01, .08) * .5
def bass(f, d): t = t_(d); return (np.sin(2*np.pi*f*t) + .5*np.sin(4*np.pi*f*t) + .25*np.sin(6*np.pi*f*t)) * env(t, d, .006, .05) * np.exp(-1.5*t)
def pad(f, d): t = t_(d + .4); return sum(np.sin(2*np.pi*f*k*(1+s)*t) / k**2 for k in (1, 2, 3) for s in (-.003, 0, .003)) * env(t, d + .4, .25, .4) * .33
def kick(p=1): t = t_(.32); return np.sin(2*np.pi*(48*p*t + 11*(1-np.exp(-30*t)))) * np.exp(-11*t)
def snare(): t = t_(.22); return hp(rng.normal(size=len(t)), 1400) * np.exp(-20*t) * .55 + np.sin(2*np.pi*190*t) * np.exp(-26*t) * .6
def clap(): t = t_(.2); e = sum(np.where(t > s, np.exp(-60*(t-s)), 0) for s in (0, .011, .022)) + np.exp(-18*t) * .4; return hp(rng.normal(size=len(t)), 1100) * e * .35
def hat(o=False): t = t_(.18 if o else .05); return hp(rng.normal(size=len(t)), 7000) * np.exp(-(18 if o else 70)*t) * .4
def tom(f): t = t_(.35); return np.sin(2*np.pi*(f*t + f*.05*(1-np.exp(-22*t)))) * np.exp(-9*t)

class Song:
    def __init__(s, bpm, bars): s.b = 60 / bpm; s.n = int(round(bars * 4 * s.b * SR)); s.buf = np.zeros((s.n, 2))
    def add(s, x, beat, vol=1., pan=0.):
        i = (int(round(beat * s.b * SR)) + np.arange(len(x))) % s.n
        np.add.at(s.buf[:, 0], i, x * vol * (1 - max(0, pan))); np.add.at(s.buf[:, 1], i, x * vol * (1 + min(0, pan)))
    def echo(s, beats, g): d = int(beats * s.b * SR); e = np.roll(s.buf, d, 0)[:, ::-1] * g + np.roll(s.buf, 2*d, 0) * g * g; s.buf = s.buf + e
    def room(s):                                 # short circular reverb
        ir = np.zeros((s.n, 2)); m = int(.9 * SR); ir[:m] = rng.normal(size=(m, 2)) * np.exp(-6.5 * np.arange(m) / SR)[:, None]; ir /= np.sqrt((ir ** 2).sum(0))
        s.buf = s.buf + .16 * np.fft.irfft(np.fft.rfft(s.buf, axis=0) * np.fft.rfft(ir, axis=0), s.n, axis=0)

def tune(song, text, inst, vol, start=0, pan=0, oct=0, gate=.92):
    """'E5:1 G5:.5 -:.5' = note:beats, '-' is a rest"""
    at = start
    for w in text.split():
        n, d = w.split(':'); d = float(d)
        if n != '-': song.add(inst(hz(up(n, oct)), d * song.b * gate), at, vol, pan)
        at += d
    return at
def write(name, buf, loud=.16, peak=.89):
    buf = buf - buf.mean(0); buf = buf * loud / np.sqrt((buf ** 2).mean()); buf = np.tanh(buf * 1.1) / 1.1
    buf = buf * min(1, peak / np.abs(buf).max()); raw = (buf * 32767).astype('<i2').tobytes()
    for ext, a in (('ogg', ['-c:a', 'libvorbis', '-q:a', '5']), ('mp3', ['-c:a', 'libmp3lame', '-q:a', '3'])):
        if ext == 'mp3' and name.startswith('sfx'): continue
        r = subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 's16le', '-ar', str(SR), '-ac', str(buf.shape[1]), '-i', '-', *a, f'{HERE}/{name}.{ext}'], input=raw, capture_output=True)
        if r.returncode: print(name, ext, r.stderr.decode()[-200:])
    print(f'{name}: {len(buf) / SR:.1f} s, peak {np.abs(buf).max():.2f}, rms {np.sqrt((buf ** 2).mean()):.3f}', flush=True)

def hub():
    s = Song(116, 16)
    ch = [('C', 'C4 E4 G4'), ('G', 'B3 D4 G4'), ('A', 'A3 C4 E4'), ('F', 'A3 C4 F4')] * 2 + [('F', 'A3 C4 F4'), ('G', 'B3 D4 G4'), ('E', 'B3 E4 G4'), ('A', 'A3 C4 E4'), ('D', 'A3 D4 F4'), ('G', 'B3 D4 G4'), ('C', 'C4 E4 G4'), ('G', 'B3 D4 F4')]
    for b, (root, notes) in enumerate(ch):
        o = b * 4; notes = notes.split()
        for h, l in ((0, .75), (1.5, .5), (2, .75), (3.5, .5)): s.add(bass(hz(root + '2'), l * s.b), o + h, .55)
        for h in (.5, 1.5, 2.5, 3.5):
            for k, n in enumerate(notes): s.add(pluck(hz(n), .3), o + h, .13, (k - 1) * .5)
        for n in notes: s.add(pad(hz(n), 4 * s.b), o, .07)
        for h in (0, 2): s.add(kick(), o + h, .75)
        if b % 2: s.add(kick(), o + 2.5, .5)
        for h in (1, 3): s.add(clap(), o + h, .75)
        for h in range(8): s.add(hat(h % 4 == 3), o + h / 2, .22 if h % 2 else .14, .25)
        if b % 4 == 3:
            for k in range(4): s.add(snare(), o + 3 + k / 4, .16 + .07 * k)
    a = 'E5:.5 G5:.5 C6:1 B5:.5 G5:.5 E5:1 | D5:.5 G5:.5 B5:1 A5:.5 G5:.5 D5:1 | C5:.5 E5:.5 A5:1 G5:.5 E5:.5 C5:1 | F5:.5 A5:.5 C6:.5 A5:.5 G5:1 E5:.5 D5:.5 |'
    a2 = 'E5:.5 G5:.5 C6:1 B5:.5 G5:.5 E5:1 | D5:.5 G5:.5 B5:1 D6:.5 B5:.5 G5:1 | C6:.5 B5:.5 A5:1 E5:.5 A5:.5 C6:1 | A5:.5 G5:.5 F5:.5 E5:.5 D5:1 G5:1 |'
    c = 'A5:1.5 C6:.5 A5:1 F5:1 | B5:1.5 D6:.5 B5:1 G5:1 | G5:.5 B5:.5 E6:1 D6:.5 B5:.5 G5:1 | C6:1.5 B5:.5 A5:2 | F5:.5 A5:.5 D6:1 C6:.5 A5:.5 F5:1 | G5:.5 B5:.5 D6:1 C6:.5 B5:.5 A5:.5 G5:.5 | C6:1 G5:.5 E5:.5 C5:1 E5:1 | G5:.5 A5:.5 B5:.5 D6:.5 G5:1 -:1 |'
    m = (a + a2 + c).replace('|', ''); tune(s, m, marimba, .5); tune(s, m, marimba, .16, oct=1, pan=.4)
    tune(s, c.replace('|', ''), lead, .09, start=32, pan=-.3)
    s.echo(.75, .2); s.room(); write('music_hub', s.buf)

def dungeon():
    s = Song(128, 16); ch = ['A', 'A', 'F', 'G', 'A', 'A', 'D', 'E'] * 2; tri = dict(A='A3 C4 E4', F='A3 C4 F4', G='B3 D4 G4', D='A3 D4 F4', E='G#3 B3 E4')
    for b, root in enumerate(ch):
        o = b * 4; n = tri[root].split()
        for h in range(8): s.add(bass(hz(root + ('2' if root in 'FGDE' else '1')) * (2 if h % 4 == 3 else 1), .42 * s.b), o + h / 2, .6 if h % 2 == 0 else .42)
        for h, k in enumerate((0, 1, 2, 1, 0, 2, 1, 2, 0, 1, 2, 1, 0, 2, 1, 2)): s.add(pluck(hz(up(n[k], 1)), .12), o + h / 4, .14, .6 * (-1) ** h)
        for x in n: s.add(pad(hz(x), 4 * s.b), o, .11)
        for h in (0, 1.5, 2): s.add(kick(), o + h, .8)
        for h in (1, 3): s.add(snare(), o + h, .6)
        for h in range(8): s.add(hat(h == 7), o + h / 2, .2, -.25)
        if b % 4 == 3:
            for k, f in enumerate((170, 170, 130, 130, 100, 80)): s.add(tom(f), o + 2.5 + k / 4, .4, (k - 3) / 5)
    m = 'A4:1.5 C5:.5 E5:1 D5:1 C5:1.5 B4:.5 A4:2 F4:1 A4:1 C5:1 A4:1 B4:1.5 D5:.5 G5:2 E5:1.5 D5:.5 C5:1 B4:1 A4:1 C5:1 E5:2 F5:1 E5:1 D5:1 A4:1 B4:1 G#4:1 E4:2 '
    m2 = 'A5:1 E5:.5 A5:.5 C6:1 B5:1 A5:1 E5:1 C5:1 E5:1 F5:1 C5:.5 F5:.5 A5:1 G5:1 D5:1 G5:1 B5:2 C6:1 B5:.5 A5:.5 E5:2 A5:.5 B5:.5 C6:1 E5:2 D6:1 C6:.5 A5:.5 F5:1 D5:1 E5:1 G#5:1 B5:1 -:1 '
    tune(s, m, lead, .17); tune(s, m2, lead, .15, start=32); tune(s, m2, marimba, .2, start=32, pan=.3); s.echo(.75, .24); s.room(); write('music_dungeon', s.buf)

def boss():
    s = Song(150, 16); ch = ['D', 'D', 'A#', 'C', 'D', 'D', 'G', 'A'] * 2; tri = {'D': 'D4 F4 A4', 'A#': 'D4 F4 A#4', 'C': 'C4 E4 G4', 'G': 'D4 G4 A#4', 'A': 'C#4 E4 A4'}
    for b, root in enumerate(ch):
        o = b * 4; n = tri[root].split(); low = root + ('1' if root in ('A#', 'A') else '2')
        for h in range(16):
            if h % 4 != 3: s.add(lp(saw(hz(low), .2 * s.b, .006), 900), o + h / 4, .42 if h % 4 == 0 else .3)
        for h in (0, 1.5, 3): 
            for k, x in enumerate(n): s.add(saw(hz(x), .45 * s.b), o + h, .085, (k - 1) * .6)
        for x in n: s.add(pad(hz(x), 4 * s.b), o, .1)
        for h in (0, .75, 1.5, 2, 2.75): s.add(kick(1.1), o + h, .8)
        for h in (1, 3): s.add(snare(), o + h, .75); s.add(clap(), o + h, .3)
        for h in range(8): s.add(hat(h % 2 == 1), o + h / 2, .15, .3)
        if b % 2: 
            for k in range(8): s.add(tom(150 - 11 * k), o + 2 + k / 4, .32, (k - 4) / 6)
    m = 'D5:.75 F5:.75 A5:.5 D6:1 C6:.5 A5:.5 A5:1.5 G5:.5 F5:1 E5:1 F5:.75 D5:.75 A#4:.5 D5:1 F5:1 G5:1.5 E5:.5 C5:2 D5:.5 E5:.5 F5:.5 G5:.5 A5:1 D6:1 F6:1.5 E6:.5 D6:1 C6:1 A#5:1 G5:1 D5:1 G5:1 A5:1 C#6:1 E6:2 '
    tune(s, m, lead, .2); tune(s, m, lead, .17, start=32); tune(s, m, saw, .09, start=32, oct=1, pan=.3); s.echo(.5, .18); s.room(); write('music_boss', s.buf)

def one(name, parts, sec, loud=.2):
    b = np.zeros(int(sec * SR))
    for at, x, v in parts: i = int(at * SR); x = x[:len(b) - i]; b[i:i + len(x)] += x * v
    e = np.minimum(1, (sec - np.arange(len(b)) / SR) / .08); write(name, (b * e)[:, None], loud)
def sfx():
    M = lambda n, d=.5: marimba(hz(n), d); L = lambda n, d: lead(hz(n), d); sweep = lambda a, b, d: np.sin(2*np.pi*(a*t_(d) + (b-a)*t_(d)**2/(2*d))) * env(t_(d), d, .01, .1)
    noise = lambda d, k: rng.normal(size=int(d*SR)) * np.exp(-k * t_(d)); ring = lambda f, d: sum(np.sin(2*np.pi*f*k*t_(d)) * np.exp(-(5+2*k)*t_(d)) / k for k in (1, 2.76, 5.4))
    one('sfx_coin', [(0, M('B5'), 1), (.07, M('E6'), 1), (.07, M('B6'), .3)], .6)
    one('sfx_craft', [(0, ring(620, .6), 1), (0, noise(.05, 90), .7), (.22, ring(700, .6), 1), (.22, noise(.05, 90), .7), (.44, ring(930, .9), 1), (.5, M('E6'), .5), (.58, M('B6'), .5)], 1.4)
    one('sfx_hatch', [(0, noise(.06, 70), .5), (.16, noise(.06, 70), .6), (.3, hp(noise(.12, 30), 900), .7), (.34, sweep(400, 1300, .18), .4), (.5, M('G5'), .7), (.58, M('C6'), .7), (.66, M('E6'), .7), (.74, M('G6'), .8)], 1.6)
    one('sfx_levelup', [(k * .09, M(n), .8) for k, n in enumerate('C5 E5 G5 C6 E6 G6'.split())] + [(.56, L('C6', .7), .25), (.56, L('E6', .7), .2), (.56, L('G6', .7), .2)], 1.6)
    one('sfx_hit', [(0, kick(2), 1), (0, noise(.08, 45), .5)], .25, .25)
    one('sfx_click', [(0, sweep(700, 1100, .05), .8), (0, M('C6', .1), .4)], .14, .18)
    one('sfx_victory', [(0, L('G4', .14), .5), (.15, L('G4', .14), .5), (.3, L('G4', .14), .5)] + [(.45, L(n, .5), .35) for n in ('C5', 'E5', 'G5')] + [(1, L(n, .25), .35) for n in ('A4', 'C5', 'F5')] + [(1.28, L(n, .25), .35) for n in ('B4', 'D5', 'G5')] + [(1.56, L(n, 1.3), .35) for n in ('C5', 'E5', 'G5', 'C6')] + [(x, kick(), .7) for x in (0, .45, 1, 1.56)] + [(1.56, hat(True), .8)], 3.1)
if __name__ == '__main__':
    for f in sys.argv[1:] or ['hub', 'dungeon', 'boss', 'sfx']: globals()[f]()
