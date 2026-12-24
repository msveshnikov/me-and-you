"""All sound effects, synthesised from scratch. -> assets/sfx/*.wav (loops: rain, wind, bubbling, purr, fire-free)"""
import os, wave
import numpy as np
ROOT = os.path.join(os.path.dirname(__file__), '..'); SR = 32000; rng = np.random.default_rng(5)
T = lambda d: np.arange(int(d * SR)) / SR
def bp(x, lo, hi):
    F = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(F * ((f > lo) & (f < hi)) , len(x))
def soft(x, lo, hi):
    F = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(F / (1 + (f / hi) ** 4) * (f ** 2 / (f ** 2 + lo ** 2 + 1e-9)), len(x))
noise = lambda d: rng.normal(0, 1, int(d * SR))
def save(n, x, vol=.7, fade=.004):
    x = x / (np.abs(x).max() + 1e-9) * vol; k = int(fade * SR)
    if k: x[:k] *= np.linspace(0, 1, k); x[-k:] *= np.linspace(1, 0, k)
    os.makedirs(f'{ROOT}/assets/sfx', exist_ok=True)
    with wave.open(f'{ROOT}/assets/sfx/{n}.wav', 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())
def mix(d, parts):
    o = np.zeros(int(d * SR))
    for t, x, v in parts:
        i = int(t * SR); n = min(len(x), len(o) - i); o[i:i + n] += x[:n] * v
    return o
def bell(f, d=.6, k=7): t = T(d); return (np.sin(2 * np.pi * f * t) + .35 * np.sin(2 * np.pi * f * 2 * t) * np.exp(-t * 6) + .12 * np.sin(2 * np.pi * f * 3.01 * t) * np.exp(-t * 12)) * np.exp(-t * k)
def knock(f, d=.12, k=45): t = T(d); return np.sin(2 * np.pi * f * t * (1 + .3 * np.exp(-t * 60))) * np.exp(-t * k) + soft(noise(d), 300, 1800) * np.exp(-t * k * 1.6) * .4
def loop(x, ov=.4):
    k = int(ov * SR); a = x[:-k].copy(); r = np.linspace(0, 1, k); a[:k] = a[:k] * np.sqrt(r) + x[-k:] * np.sqrt(1 - r); return a
save('click', knock(880, .07, 70), .45); save('hover', knock(1300, .04, 110), .2)
save('open', mix(.4, [(0, bell(523, .3, 12), 1), (.07, bell(784, .3, 11), .9)]), .4)
save('close', mix(.4, [(0, bell(784, .3, 13), 1), (.07, bell(523, .3, 12), .9)]), .4)
save('heart', mix(1.1, [(0, bell(784), .8), (.11, bell(988), .8), (.22, bell(1319, .8, 5), .9)]), .38)
save('morning', mix(3, [(i * .22, bell(f, 1.6, 3), 1) for i, f in enumerate((523, 659, 784, 988, 1175))]), .4)
save('holiday', mix(2.6, [(i * .13, bell(f, 1.4, 4), 1) for i, f in enumerate((523, 659, 784, 1047, 784, 1047, 1319, 1568))]), .45)
save('sleep', mix(2.4, [(i * .3, bell(f, 1.4, 3), 1) for i, f in enumerate((784, 659, 523, 392))]), .35)
for i in range(4): t = T(.09); save(f'step{i}', soft(noise(.09), 90, 500 + 90 * i) * np.exp(-t * 55) + .7 * np.sin(2 * np.pi * (95 + 9 * i) * t) * np.exp(-t * 60), .3)
t = T(.5); save('door', mix(.55, [(0, soft(noise(.4), 200, 900) * np.sin(np.pi * T(.4) / .4) ** 2, .5), (.36, knock(170, .16, 30), 1)]), .4)
save('glass_door', mix(.6, [(0, soft(noise(.5), 500, 2600) * np.sin(np.pi * T(.5) / .5) ** 1.5, .6), (.46, knock(320, .1, 50), .8)]), .3)
save('switch', mix(.1, [(0, knock(1900, .03, 160), 1), (.035, knock(1200, .04, 120), .8)]), .4)
t = T(.5); save('sit', soft(noise(.5), 80, 700) * np.exp(-((t - .12) / .1) ** 2), .32)
t = T(.9); save('blanket', soft(noise(.9), 500, 3200) * (np.exp(-((t - .2) / .12) ** 2) + .7 * np.exp(-((t - .55) / .14) ** 2)), .25)
save('fridge_open', mix(.5, [(0, soft(noise(.12), 100, 1500) * np.exp(-T(.12) * 25), 1), (.05, np.sin(2 * np.pi * 60 * T(.4)) * np.exp(-T(.4) * 5), .4)]), .45)
save('fridge_close', knock(110, .22, 22), .5)
t = T(2.2); g = np.interp(t, [0, .15, 1.9, 2.2], [0, 1, 1, 0]); f = 420 + 380 * t / 2.2
save('pour', soft(noise(2.2), 300, 2600) * g * .5 + np.sin(2 * np.pi * np.cumsum(f + 90 * np.sin(2 * np.pi * 17 * t) + 40 * soft(noise(2.2), 1, 40)) / SR) * g * .25 * (1 + np.sin(2 * np.pi * 23 * t)), .4)
save('sip', soft(noise(.35), 900, 4200) * np.sin(np.pi * T(.35) / .35) ** 2, .18)
save('cup', mix(.3, [(0, bell(2100, .25, 22), .7), (.03, knock(700, .08, 60), .7)]), .35)
d = 4.0; save('kettle', loop(soft(noise(d), 120, 900) * (.7 + .3 * soft(noise(d), .5, 6) * 8), .5), .25, 0)
def keys(d):
    p = []; q = .05
    while q < d - .1: p.append((q, knock(rng.uniform(1300, 2100), .045, 120), rng.uniform(.5, 1))); q += rng.choice([.09, .12, .15, .2, .42], p=[.3, .3, .2, .15, .05])
    return mix(d, p)
save('typing', keys(4), .22, 0)
save('page', soft(noise(.45), 900, 5200) * (np.exp(-((T(.45) - .1) / .05) ** 2) + .6 * np.exp(-((T(.45) - .26) / .06) ** 2)), .3)
def water(d, lo, hi): return loop(soft(noise(d), lo, hi) * (1 + .5 * np.clip(soft(noise(d), 2, 14) * 12, -1, 1)), .5)
save('tap', water(3.5, 700, 4200), .25, 0)
save('watering', soft(noise(1.6), 900, 4500) * np.interp(T(1.6), [0, .2, 1.3, 1.6], [0, 1, .8, 0]) * (1 + .6 * np.sin(2 * np.pi * 11 * T(1.6))), .2)
save('brush', mix(2, [(i * .18, soft(noise(.14), 1800, 6000) * np.sin(np.pi * T(.14) / .14), 1) for i in range(10)]), .15)
def rain(d):
    x = soft(noise(d), 500, 5000) * .5; p = np.zeros(int(d * SR)); i = rng.integers(0, len(p) - 400, int(d * 90))
    for k in i: n = 300; p[k:k + n] += np.sin(2 * np.pi * rng.uniform(900, 2600) * np.arange(n) / SR) * np.exp(-np.arange(n) / 50) * rng.uniform(.2, 1)
    return loop(x + p * 1.2, 1)
save('rain', rain(9), .5, 0)
t = T(11); save('wind', loop(soft(noise(11), 100, 480) * (1 + .7 * np.sin(2 * np.pi * t / 5)) , 1), .4, 0)
t = T(2.4); r = 25; env = np.where((t % 1.2) < .62, np.sin(np.pi * np.clip((t % 1.2) / .62, 0, 1)) ** .5, .75 * np.sin(np.pi * np.clip(((t % 1.2) - .64) / .54, 0, 1)) ** .5)
save('purr', soft(noise(2.4), 60, 420) * (np.sin(2 * np.pi * r * t) > .1) * env, .45, 0)
def meow(f0, d, bend):
    t = T(d); u = t / d; f = f0 * (1 + bend * np.sin(np.pi * u) - .12 * u); ph = 2 * np.pi * np.cumsum(f * (1 + .012 * np.sin(2 * np.pi * 6 * t))) / SR
    x = np.zeros(len(t)); F1 = np.interp(u, [0, .3, .7, 1], [450, 1000, 1100, 500]); F2 = np.interp(u, [0, .3, .7, 1], [2300, 1800, 1500, 1000])
    for h in range(1, 14):
        fh = f * h; x += np.sin(ph * h) * (np.exp(-((fh - F1) / 260) ** 2) + .55 * np.exp(-((fh - F2) / 380) ** 2) + .06) / h ** .3
    return x * np.sin(np.pi * np.clip(u, 0, 1)) ** .6
save('meow1', meow(560, .55, .28), .32); save('meow2', meow(430, .7, .22), .32); save('mrr', meow(330, .3, .3) * (1 + .7 * np.sin(2 * np.pi * 28 * T(.3))), .28)
save('eat', mix(1.4, [(i * .27, soft(noise(.09), 700, 3400) * np.exp(-T(.09) * 40), 1) for i in range(5)]), .22)
save('scratch', mix(1.2, [(i * .15, soft(noise(.12), 1500, 5200) * np.linspace(1, 0, int(.12 * SR)), 1) for i in range(7)]), .18)
t = T(5); save('washer', loop((np.sin(2 * np.pi * 52 * t) + .5 * soft(noise(5), 100, 500)) * (.7 + .3 * np.sin(2 * np.pi * 1 * t)), .5), .3, 0)
t = T(1.3); save('tv_on', mix(.5, [(0, bell(660, .3, 10), .7), (.1, bell(990, .3, 9), .7)]), .25)
def tvtalk(d):
    p = []; q = 0.
    while q < d - .5: n = rng.uniform(.08, .22); p.append((q, meow(rng.choice([130, 165, 190]), n, rng.uniform(-.15, .2)), rng.uniform(.4, 1))); q += n + (rng.uniform(.02, .06) if rng.random() < .8 else .35)
    return soft(mix(d, p), 200, 1100)
save('tv', tvtalk(8), .16, 0)
save('photo', mix(.3, [(0, soft(noise(.05), 1500, 6000) * np.exp(-T(.05) * 60), 1), (.1, soft(noise(.06), 1000, 5000) * np.exp(-T(.06) * 50), .8)]), .35)
