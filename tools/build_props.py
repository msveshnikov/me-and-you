"""Small hand-drawn sprites: things in hands, hearts, bubbles, UI frames and icons. -> assets/ui, assets/props"""
import os
import cv2, numpy as np
ROOT = os.path.join(os.path.dirname(__file__), '..')
P = {'K': (52, 40, 50), 'W': (244, 248, 252), 'w': (214, 222, 232), 'C': (206, 220, 238), 'B': (92, 124, 170), 'b': (66, 90, 132),
     'R': (128, 110, 226), 'r': (104, 84, 190), 'p': (190, 178, 246), 'T': (70, 130, 190), 't': (46, 70, 110), 'c': (40, 56, 86),
     'G': (96, 150, 112), 'g': (70, 112, 82), 'Y': (120, 206, 250), 'y': (84, 168, 232), 'L': (206, 170, 140), 'l': (176, 138, 110),
     'S': (222, 226, 240), 'D': (110, 96, 104), 'd': (150, 138, 146), 'N': (120, 80, 60), 'n': (90, 58, 44), 'O': (96, 150, 236)}
def spr(name, rows, k=1, folder='props'):
    w = max(map(len, rows)); o = np.zeros((len(rows), w, 4), np.uint8)
    for r, l in enumerate(rows):
        for c, ch in enumerate(l):
            if ch in P: o[r, c] = (*P[ch], 255)
    os.makedirs(f'{ROOT}/assets/{folder}', exist_ok=True)
    cv2.imwrite(f'{ROOT}/assets/{folder}/{name}.png', cv2.resize(o, None, fx=k, fy=k, interpolation=0))
spr('tea', [".KKKKKK..", "KGGGGGGK.", "KWWWWWWKK", "KWWpRWWKK", "KWWWWWWK.", ".KKKKKK.."])
spr('coffee', [".KKKKKK..", "KttttttK.", "KBBBBBBKK", "KBBWBBBKK", "KBBBBBBK.", ".KKKKKK.."])
spr('snack', ["...TyT....", "..yTTTy...", ".KTyTyTK..", "KWWWWWWWK.", ".KwwwwwK..", "..KKKKK..."])
spr('book', ["KKKKKKKKKKKK", "KRWWWKKWWWRK", "KRWwWKWWwWRK", "KRWWwKWwWWRK", "KRRRRKRRRRRK", "SKKKKKKKKKKS"])
spr('heart', [".KK.KK.", "KppKRRK", "KpRRRRK", "KRRRRrK", ".KRRrK.", "..KrK..", "...K..."])
spr('heart_small', [".R.R.", "RpRRR", "RRRRr", ".RRr.", "..r.."])
spr('zzz', ["WWWW....", "..W.....", ".W...WWW", "WWWW..W.", ".....WWW"])
spr('note', ["..KKKK", "..KWWK", "..K..K", "KKK.KK", "KWKKWK", "KKK.KK"])
spr('kettle', ["....KK....", "..KKLLKK..", ".KLLLLLLKK", "KLLWLLLLLK", "KLLLLLLLlK", "KlLLLLLllK", ".KKKKKKKK."])
spr('steam', [".w..", "..w.", ".w..", "w...", ".w.."])
spr('arrow', ["KKKKKKKKK", "KWWWWWWWK", ".KWWWWWK.", "..KWWWK..", "...KWK...", "....K...."])
spr('cake', ["....Y..Y....", "....R..R....", "..KKRKKRKK..", ".KppppppppK.", "KpWpWpWpWppK", "KWWWWWWWWWWK", "KLLLLLLLLLLK", "KRRRRRRRRRRK", "KLLLLLLLLLLK", ".KKKKKKKKKK."])
spr('bouquet', ["..RR.pp.", ".RRRpppR", ".RGRpGRR", "..GRRGG.", "..KGGGK.", "..KWWK..", "...KWK..", "....K..."])
spr('drop', ["..B..", ".BBB.", ".BWB.", "BBBBB", ".BBB."])
spr('foam', [".WW.WWW.WW.", "WwWWWwWWWwW", ".WW.WWW.WW."])
# icons 16x16 -> x2
I = lambda n, r: spr(n, r, 2, 'ui')
I('icon_calendar', ["..KK......KK....", ".KKKKKKKKKKKKK..", "KRRKRRRRRRKRRRK.", "KRRKRRRRRRKRRRK.", "KRRRRRRRRRRRRRK.", "KKKKKKKKKKKKKKK.", "KWWWWWWWWWWWWWK.",
   "KWDDWDDWDDWDDWK.", "KWDDWDDWDDWDDWK.", "KWWWWWWWWWWWWWK.", "KWDDWRRWDDWDDWK.", "KWDDWRRWDDWDDWK.", "KWWWWWWWWWWWWWK.", ".KKKKKKKKKKKKK.."])
I('icon_album', [".KKKKKKKKKKKKKK.", "KTKTTTTTTTTTTTTK", "KTKTTTTTTTTTTTTK", "KTKTKKKKKKKKKTTK", "KTKTKWWWWWWWKTTK", "KTKTKWRWWRWWKTTK", "KTKTKRRRRRRWKTTK", "KTKTKRRRRRRWKTTK",
   "KTKTKWRRRRWWKTTK", "KTKTKWWRRWWWKTTK", "KTKTKWWWWWWWKTTK", "KTKTKKKKKKKKKTTK", "KTKTTTTTTTTTTTTK", "KTKTTTTTTTTTTTTK", ".KKKKKKKKKKKKKK."])
I('icon_menu', ["................", ".KKKKKKKKKKKKK..", "KWWWWWWWWWWWWWK.", "KwwwwwwwwwwwwwK.", ".KKKKKKKKKKKKK..", "................", ".KKKKKKKKKKKKK..", "KWWWWWWWWWWWWWK.", "KwwwwwwwwwwwwwK.", ".KKKKKKKKKKKKK..", "................", ".KKKKKKKKKKKKK..", "KWWWWWWWWWWWWWK.", "KwwwwwwwwwwwwwK.", ".KKKKKKKKKKKKK.."])
I('w_sun', [".....KK.....", ".K..KYYK..K.", "..KKKYYKKK..", "..KYYYYYYK..", ".KKYYYYYYKK.", "KYYYYYYYYYYK", "KYYYYYYYYYYK", ".KKYYYYYYKK.", "..KYYYYYYK..", "..KKKyyKKK..", ".K..KyyK..K.", ".....KK....."])
I('w_moon', ["....KKKK....", "..KKYYK.....", ".KYYYK......", ".KYYK.......", "KYYYK.......", "KYYYK.......", "KYYYYK....K.", "KYYYYYKKKKYK", ".KYYYYYYYYK.", ".KyYYYYYYyK.", "..KKyyyyKK..", "....KKKK...."])
CL = ["....KKKK....", "..KKWWWWK...", ".KWWWWWWWKK.", "KWWWWWWWWWWK", "KwWWWWWWWWwK", ".KwwwwwwwwK.", "..KKKKKKKK.."]
I('w_cloud', ["............", "............"] + CL + ["............", "............", "............"])
I('w_rain', CL + ["............", "..B..B..B...", ".B..B..B....", "............", "...B..B....."])
I('w_snow', CL + ["............", "..W...W..W..", "....W.......", ".W.....W....", "...W..W..W.."])
I('w_fog', CL + ["............", ".wwwwwwww...", "...wwwwwwww.", ".wwwwwww....", "............"])
I('w_leaf', ["........KK..", "......KKOK..", "....KKOOOK..", "...KOOOyOK..", "..KOOOyOOK..", "..KOOyOOK...", ".KOOyOOK....", ".KOyOOK.....", "..KyKK......", ".KK.........", "K...........", "............"])
# 9-patch frames (x3 pixels)
def frame(name, fill, edge, hi, lo, k=3, n=12):
    o = np.zeros((n, n, 4), np.uint8); o[1:-1, 1:-1] = (*fill, 255)
    o[0, 2:-2] = o[-1, 2:-2] = (*edge, 255); o[2:-2, 0] = o[2:-2, -1] = (*edge, 255)
    for y, x in ((1, 1), (1, -2), (-2, 1), (-2, -2)): o[y, x] = (*edge, 255)
    o[1, 2:-2] = (*hi, 255); o[-2, 2:-2] = (*lo, 255); o[-3, 1:-1] = np.where(o[-3, 1:-1] == 255, 255, o[-3, 1:-1])
    cv2.imwrite(f'{ROOT}/assets/ui/{name}.png', cv2.resize(o, None, fx=k, fy=k, interpolation=0))
os.makedirs(f'{ROOT}/assets/ui', exist_ok=True)
E = (72, 62, 84)
frame('panel', (222, 236, 246), E, (240, 248, 253), (196, 212, 228))
frame('panel_dark', (58, 46, 56), (36, 28, 36), (78, 64, 74), (48, 38, 46))
frame('btn', (206, 222, 238), E, (232, 242, 250), (172, 190, 212))
frame('btn_hover', (206, 206, 246), E, (230, 228, 252), (172, 164, 222))
frame('btn_down', (176, 180, 224), E, (160, 160, 206), (200, 204, 240))
frame('paper', (238, 244, 250), (188, 200, 214), (246, 250, 253), (222, 230, 240))
frame('slot', (196, 210, 226), (150, 160, 182), (184, 198, 216), (212, 224, 238))
# app icon: heart on cream
h = [".KK...KK.", "KppK.KRRK", "KpRRKRRRK", "KRRRRRRrK", "KRRRRRRrK", ".KRRRRrK.", "..KRRrK..", "...KrK...", "....K...."]
o = np.zeros((16, 16, 4), np.uint8); o[:] = (222, 236, 246, 255); o[0, 0] = o[0, -1] = o[-1, 0] = o[-1, -1] = 0
o[0, 1:-1] = o[-1, 1:-1] = (*E, 255); o[1:-1, 0] = o[1:-1, -1] = (*E, 255)
for r, l in enumerate(h):
    for c, ch in enumerate(l):
        if ch in P: o[4 + r, 3 + c] = (*P[ch], 255)
cv2.imwrite(f'{ROOT}/assets/ui/icon.png', cv2.resize(o, (256, 256), interpolation=0))
# soft shadow, seasonal decor, touch controls
yy, xx = np.mgrid[0:8, 0:24]; a = ((xx - 11.5) / 11.5) ** 2 + ((yy - 3.5) / 3.8) ** 2
cv2.imwrite(f'{ROOT}/assets/props/shadow.png', np.dstack([np.full((8, 24), 50), np.full((8, 24), 34), np.full((8, 24), 46), np.where(a < 1, 70, 0)]).astype(np.uint8))
spr('pumpkin', ["....gg....", "...gK.....", ".KKKKKKKK.", "KOOyOOyOOK", "KOyOOOOyOK", "KOyOOOOyOK", "KOOyOOyOOK", ".KKKKKKKK."])
yy, xx = np.mgrid[0:48, 0:48]; r = np.hypot(xx - 23.5, yy - 23.5)
for n, rad, f in (('joy_base', 23, 70), ('joy_knob', 12, 190)):
    al = np.where(r < rad, f, 0); al[(r < rad) & (r > rad - 2)] = 220
    cv2.imwrite(f'{ROOT}/assets/ui/{n}.png', cv2.resize(np.dstack([np.full((48, 48), 246), np.full((48, 48), 236), np.full((48, 48), 222), al]).astype(np.uint8), None, fx=3, fy=3, interpolation=0))
yy, xx = np.mgrid[0:19, 0:19]; r = np.hypot(xx - 9, yy - 9); o = np.zeros((19, 19, 4), np.uint8)
o[r < 9.3] = (150, 168, 186, 255); o[r < 8.2] = (196, 210, 224, 255); o[np.hypot(xx - 7, yy - 6) < 4] = (212, 224, 236, 255)
cv2.imwrite(f'{ROOT}/assets/props/lamp_off.png', o)
