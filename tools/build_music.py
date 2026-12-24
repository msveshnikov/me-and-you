"""Original soundtrack: three calm pieces written here note by note, played with the FluidR3 GM soundfont (MIT).
-> assets/music/*.ogg"""
import os, subprocess, sys
import numpy as np, tinysoundfont
ROOT = os.path.join(os.path.dirname(__file__), '..'); SR = 44100
SF = '/usr/share/sounds/sf2/FluidR3_GM.sf2'
rng = np.random.default_rng(12)
N = {n: i for i, n in enumerate(['C', 'Db', 'D', 'Eb', 'E', 'F', 'Gb', 'G', 'Ab', 'A', 'Bb', 'B'])}
def m(s): return N[s[:-1]] + 12 * (int(s[-1]) + 1)

class Song:
    def __init__(s, bpm): s.b = 60 / bpm; s.ev = []; s.end = 0
    def note(s, ch, t, d, p, v, hum=.012):
        p = m(p) if isinstance(p, str) else p
        a = t * s.b + abs(rng.normal(0, hum)); z = a + d * s.b * .97
        s.ev += [(a, 1, ch, p, int(np.clip(v + rng.normal(0, 4), 12, 120))), (z, 0, ch, p, 0)]; s.end = max(s.end, z)
    def chord(s, ch, t, d, ps, v, roll=.018):
        for i, p in enumerate(ps): s.note(ch, t + i * roll / s.b, d, p, v)
    def mel(s, ch, t, line, v, tr=0):
        """'F5:1 G5:.5 -:.5' -> notes"""
        for w in line.split():
            p, d = w.split(':'); d = float(d)
            if p != '-': s.note(ch, t, d, m(p) + tr, v)
            t += d
        return t
    def render(s, insts, pans, name, wet=.22, lp=7500, crackle=0.):
        sy = tinysoundfont.Synth(samplerate=SR, gain=-6); sid = sy.sfload(SF)
        for ch, pr in insts.items():
            sy.program_select(ch, sid, 128 if ch == 9 else 0, pr, ch == 9)
            sy.control_change(ch, 10, pans.get(ch, 64))
        out = []; pos = 0; total = int((s.end + 3.5) * SR)
        for t, on, ch, p, v in sorted(s.ev, key=lambda e: (e[0], e[1])):
            k = int(t * SR)
            if k > pos: out.append(np.frombuffer(bytes(sy.generate(k - pos)), np.float32).copy()); pos = k
            (sy.noteon(ch, p, v) if on else sy.noteoff(ch, p))
        out.append(np.frombuffer(bytes(sy.generate(total - pos)), np.float32).copy())
        a = np.concatenate(out).reshape(-1, 2).astype(np.float64)
        n = int(SR * 2.2); ir = rng.normal(0, 1, (n, 2)) * np.exp(-np.arange(n) / SR * 3.1)[:, None]; ir[:int(.018 * SR)] = 0
        L = 1 << int(np.ceil(np.log2(len(a) + n)))
        F = np.fft.rfft(a, L, axis=0); f = np.fft.rfftfreq(L, 1 / SR)[:, None]
        w = np.fft.irfft(F * np.fft.rfft(ir, L, axis=0) / (1 + (f / 3200) ** 2), L, axis=0)[:len(a)]
        a = np.fft.irfft(F / np.sqrt(1 + (f / lp) ** 4), L, axis=0)[:len(a)]
        a = a + w * wet * np.sqrt((a ** 2).mean() / (w ** 2).mean())
        if crackle:
            c = np.zeros(len(a)); idx = rng.integers(0, len(a), int(len(a) / SR * 7)); c[idx] = rng.normal(0, 1, len(idx))
            c = np.convolve(c, np.exp(-np.arange(60) / 9), 'same'); a += (c * crackle)[:, None] * np.abs(a).max()
        fi, fo = int(.05 * SR), int(3 * SR); a[:fi] *= np.linspace(0, 1, fi)[:, None]; a[-fo:] *= (np.linspace(1, 0, fo) ** 1.5)[:, None]
        rms = np.sqrt((a ** 2).mean()); a *= 10 ** (-19 / 20) / rms; a = np.tanh(a * 1.05) / 1.05
        os.makedirs(f'{ROOT}/assets/music', exist_ok=True)
        subprocess.run(['ffmpeg', '-y', '-v', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', '-c:a', 'libvorbis', '-q:a', '4',
                        f'{ROOT}/assets/music/{name}.ogg'], input=a.astype(np.float32).tobytes(), check=True)
        print(name, round(len(a) / SR), 's peak', round(np.abs(a).max(), 2))

# ---------------------------------------------------------------- 1. home: lo-fi, F major
def home():
    s = Song(74); E, B, C, FL, D = 0, 1, 2, 3, 9
    A = [('F2', 'E3 A3 C4 G4'), ('E2', 'D3 G3 B3 D4'), ('A2', 'Db3 G3 B3 E4'), ('D2', 'F3 A3 C4 E4'), ('C2', 'Eb3 G3 Bb3 D4'), ('F2', 'Eb3 A3 C4 G4'),
         ('Bb1', 'D3 F3 A3 C4'), ('A1', 'C3 E3 G3 B3'), ('D2', 'C3 Gb3 A3 E4'), ('G1', 'Bb2 D3 F3 A3'), ('C2', 'Bb2 E3 A3 D4')]
    Ad = [4, 2, 2, 4, 2, 2, 4, 2, 2, 4, 4]
    Bs = [('Bb1', 'D3 F3 A3 C4'), ('C2', 'D3 E3 G3 Bb3'), ('A1', 'C3 E3 G3 B3'), ('D2', 'C3 F3 A3 E4'), ('G1', 'Bb2 D3 F3 A3'), ('C2', 'Bb2 E3 A3 D4'), ('F2', 'E3 A3 C4 G4'), ('F2', 'Eb3 A3 C4 D4')]
    Bd = [4] * 8
    def comp(t, pr, du, busy):
        for (b, c), d in zip(pr, du):
            c = c.split(); s.note(B, t, min(d, 1.6), b, 74); 
            if d >= 4: s.note(B, t + 2.5, 1.2, m(b) + (7 if m(b) < 40 else 0), 62); s.note(B, t + 3.5, .45, m(b) + 12, 50)
            s.chord(E, t, 1.4 if busy else d, c, 52)
            if busy:
                s.chord(E, t + 1.5, min(d - 1.5, 1.8), c[1:], 44)
                if d >= 4: s.chord(E, t + 3.5, .5, c[2:], 38)
            t += d
        return t
    def drums(t, bars):
        for b in range(bars):
            q = t + b * 4
            for x, v in ((0, 62), (2.5, 50)): s.note(D, q + x, .2, 36, v)
            for x in (1, 3): s.note(D, q + x, .2, 38, 34)
            for x in np.arange(0, 4, .5): s.note(D, q + x + (.09 if x % 1 else 0), .1, 42, 30 if x % 1 else 40)
            if b % 4 == 3: s.note(D, q + 3.67, .1, 38, 24)
    m1 = "C5:1.5 A4:.5 G4:1 A4:1 -:1 B4:.5 D5:.5 Db5:1 A4:1 A4:1.5 F4:.5 E4:1 F4:1 G4:1.5 Bb4:.5 A4:2 -:.5 D5:.5 C5:.5 A4:.5 F4:1 A4:1 G4:1 E4:1 Gb4:2 -:.5 F4:.5 A4:.5 Bb4:.5 D5:1 C5:1 A4:3 -:1"
    m2 = "C5:1.5 D5:.5 E5:1 C5:1 D5:1.5 B4:.5 Db5:.5 E5:.5 G5:1 F5:2 E5:.5 D5:.5 C5:1 Bb4:1 D5:1 C5:2 A4:1 C5:.5 D5:.5 F5:1 D5:1 E5:1 C5:1 A4:2 Bb4:.5 A4:.5 F4:.5 D4:.5 F4:1 A4:1 G4:4"
    b1 = "D5:2 F5:1 A5:1 G5:1.5 E5:.5 D5:1 C5:1 B4:1 C5:1 E5:1 G5:1 F5:3 -:1 D5:1 Bb4:.5 D5:.5 F5:1.5 E5:.5 D5:1 E5:1 C5:1 Bb4:1 A4:3 C5:1 D5:2 Eb5:1 D5:1"
    t = comp(0, A[:0] or [('F2', 'E3 A3 C4 G4'), ('Bb1', 'D3 F3 A3 C4')], [4, 4], False)
    drums(t, 32); s.mel(C, t, m1, 60); t = comp(t, A, Ad, True); s.mel(C, t, m2, 62); t = comp(t, A, Ad, True)
    s.mel(FL, t, b1, 56); t = comp(t, Bs, Bd, True); s.mel(C, t, m2, 60); t = comp(t, A, Ad, True)
    for x in (0,): t = comp(t, [('F2', 'E3 A3 C4 G4'), ('Bb1', 'D3 F3 A3 C4'), ('F2', 'E3 A3 C4 G4')], [4, 4, 4], False)
    s.render({E: 4, B: 32, C: 11, FL: 73, D: 40}, {E: 54, C: 78, FL: 46}, 'home', .26, 5200, .010)

# ---------------------------------------------------------------- 2. evening: nylon guitar, D major
def evening():
    s = Song(66); G, P, M, B = 0, 1, 2, 3
    pr = [('D2', 'A2 D3 Gb3 A3 Db4'), ('B1', 'Gb2 B2 D3 A3 D4'), ('G1', 'D2 G2 B2 Gb3 A3'), ('A1', 'E2 A2 D3 E3 B3'),
          ('D2', 'A2 D3 Gb3 A3 E4'), ('Gb1', 'Db3 E3 A3 Db4 E4'), ('G1', 'D3 G3 B3 D4 Gb4'), ('A1', 'E3 G3 Db4 E4 A4')]
    br = [('B1', 'Gb2 B2 D3 Gb3 Db4'), ('E2', 'B2 E3 G3 D4 Gb4'), ('A1', 'E3 G3 B3 Db4 E4'), ('D2', 'A2 Db3 Gb3 A3 D4'),
          ('G1', 'D3 G3 B3 D4 Gb4'), ('Gb1', 'Db3 E3 A3 Db4 E4'), ('E2', 'B2 D3 G3 B3 Gb4'), ('A1', 'E3 A3 D4 E4 G4')]
    pat = [0, 2, 1, 3, 2, 4, 3, 1]
    def arp(t, pr, pad):
        for b, c in pr:
            c = c.split(); s.note(B, t, 3.6, b, 58)
            for i, k in enumerate(pat): s.note(G, t + i * .5, 1.4, c[k], 58 if i % 4 == 0 else 46)
            if pad: s.chord(P, t, 3.95, c[1:4], 34)
            t += 4
        return t
    a = "Gb4:1 A4:1 D5:1.5 Db5:.5 B4:3 A4:1 B4:1 D5:1 Gb5:1.5 E5:.5 E5:3 -:1 Gb5:1 E5:1 D5:1.5 A4:.5 Db5:2 A4:1 B4:1 D5:1.5 B4:.5 A4:1 G4:1 A4:4"
    a2 = "Gb5:1 E5:.5 D5:.5 A4:2 B4:1 D5:1 Gb5:2 G5:1 Gb5:1 E5:1 D5:1 E5:3 A4:1 Gb5:1.5 G5:.5 A5:1 Gb5:1 E5:2 Db5:1 A4:1 B4:1 D5:1 E5:1 Gb5:1 E5:4"
    b = "D5:1.5 Db5:.5 B4:1 Gb4:1 G4:2 B4:1 D5:1 Db5:1.5 B4:.5 A4:1 E4:1 Gb4:3 -:1 B4:1 D5:1 G5:1.5 Gb5:.5 E5:2 Db5:1 A4:1 B4:1 G4:1 D5:1 B4:1 A4:2 Db5:1 E5:1"
    t = arp(0, pr[:2], False)
    s.mel(M, t, a, 54); t = arp(t, pr, False); s.mel(M, t, a2, 56); t = arp(t, pr, True)
    s.mel(M, t, b, 52); t = arp(t, br, True); s.mel(M, t, a, 54); t = arp(t, pr, True)
    s.chord(G, t, 6, 'D2 A2 D3 Gb3 A3 E4'.split(), 50, .07); s.end = max(s.end, (t + 6) * s.b)
    s.render({G: 24, P: 48, M: 10, B: 32}, {G: 56, P: 70, M: 80}, 'evening', .34, 6500)

# ---------------------------------------------------------------- 3. window: waltz, piano + celesta, G major
def window():
    s = Song(92); P, C, S, B = 0, 1, 2, 3
    pr = [('G2', 'B3 D4 Gb4'), ('Gb2', 'A3 D4 E4'), ('E2', 'G3 B3 D4'), ('D2', 'G3 B3 D4'), ('C2', 'G3 B3 E4'), ('B1', 'G3 B3 D4'), ('A1', 'G3 C4 E4'), ('D2', 'Gb3 C4 E4'),
          ('G2', 'B3 D4 Gb4'), ('B1', 'A3 D4 Gb4'), ('C2', 'G3 B3 E4'), ('C2', 'G3 Bb3 Eb4'), ('B1', 'G3 B3 D4'), ('E2', 'Ab3 D4 E4'), ('A1', 'G3 C4 E4'), ('D2', 'Gb3 C4 D4')]
    br = [('E2', 'G3 B3 D4'), ('E2', 'G3 B3 D4'), ('B1', 'Gb3 A3 D4'), ('B1', 'Gb3 A3 D4'), ('C2', 'G3 B3 E4'), ('C2', 'G3 B3 E4'), ('G2', 'B3 D4 Gb4'), ('G2', 'B3 D4 Gb4'),
          ('A1', 'G3 C4 E4'), ('A1', 'G3 C4 E4'), ('B1', 'G3 A3 D4'), ('E2', 'Ab3 B3 D4'), ('A1', 'G3 C4 E4'), ('C2', 'G3 Bb3 Eb4'), ('D2', 'G3 C4 D4'), ('D2', 'Gb3 C4 D4')]
    def waltz(t, pr, st):
        for b, c in pr:
            c = c.split(); s.note(P, t, 2.8, b, 50); s.chord(P, t + 1, .9, c, 38, .01); s.chord(P, t + 2, .8, c, 33, .01)
            if st: s.chord(S, t, 2.95, c[:2], 34)
            t += 3
        return t
    a = "D5:2 B4:1 A4:2 B4:1 G4:3 -:1 G4:1 A4:1 B4:2 C5:1 D5:2 G5:1 E5:3 D5:3 D5:2 B4:1 D5:2 Gb5:1 E5:3 Eb5:2 E5:1 D5:2 B4:1 Ab4:2 B4:1 A4:2 C5:1 B4:1 A4:2"
    a2 = "G5:2 D5:1 Gb5:2 D5:1 E5:2 B4:1 D5:3 E5:1 G5:1 B5:1 D5:2 G5:1 C5:1 E5:1 A5:1 Gb5:3 G5:2 D5:1 A5:2 Gb5:1 G5:3 G5:1 Eb5:1 C5:1 D5:2 G5:1 E5:2 D5:1 C5:1 B4:1 A4:1 G4:3"
    b = "B4:2 E5:1 G5:3 Gb5:2 D5:1 A4:3 B4:2 E5:1 G5:2 E5:1 D5:3 -:3 C5:2 E5:1 A5:2 G5:1 Gb5:1 D5:1 A4:1 B4:3 C5:1 E5:1 G5:1 Eb5:2 C5:1 D5:3 -:3"
    t = waltz(0, pr[:4], False); s.mel(C, t, a, 50); t = waltz(t, pr, False); s.mel(C, t, a2, 52); t = waltz(t, pr, True)
    s.mel(P, t, b, 58); t = waltz(t, br, True); s.mel(C, t, a, 50); t = waltz(t, pr, True)
    s.chord(P, t, 6, 'G2 D3 B3 D4 Gb4'.split(), 46, .08); s.end = max(s.end, (t + 6) * s.b)
    s.render({P: 0, C: 8, S: 49, B: 32}, {P: 58, C: 84, S: 44}, 'window', .36, 6000)
home(); evening(); window()
