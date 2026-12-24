"""Liza and Stepa: approved sprite sheets -> clean native frames -> all game poses.
Run: python tools/build_characters.py  ->  assets/characters/{liza,stepa,pairs}.png + data/characters.json

Walk and idle frames are the user's own art. New poses (sitting, sleeping, hugs...) are assembled
from the same pixels, so faces, hair and clothes stay recognisable."""
import json, os, sys
import cv2, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from pixelgrid import sprite_native, up15

ROOT = os.path.join(os.path.dirname(__file__), '..')
CW, CH = 30, 36            # native canvas; feet on the last row, centre between columns 14 and 15
K = (4, 3, 4, 255)

def cut(name):
    a = cv2.imread(f'{ROOT}/art/ref/{name}.webp'); m = (a.min(2) < 200).astype(np.uint8)
    _, _, st, _ = cv2.connectedComponentsWithStats(cv2.dilate(m, np.ones((9, 9))), connectivity=8)
    b = sorted([s for s in st[1:] if s[4] > 5000], key=lambda s: (round(s[1] / 318), s[0]))
    return [clean(sprite_native(a[y + 4:y + h - 4, x + 4:x + w - 4], 9.35)) for x, y, w, h, _ in b]

def clean(s):
    """Removes leftovers of the white background stuck between hair strands (shoes are left alone)."""
    s = s.copy()
    for _ in range(4):
        c = s[..., :3].astype(int); a = s[..., 3] > 0
        grey = (c.max(2) - c.min(2) < 10) & (c.min(2) > 60); grey[-4:] = False
        out = np.pad(~a, 1, constant_values=True)
        near = out[:-2, 1:-1] | out[2:, 1:-1] | out[1:-1, :-2] | out[1:-1, 2:]
        s[a & grey & near] = 0
    c = s[..., :3].astype(int); a = s[..., 3] > 0; p = np.pad(a, 1).astype(int)
    solid = p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:]
    s[a & (c.min(2) > 150) & (c.max(2) - c.min(2) < 8) & (solid <= 2)] = 0      # specks by the shoes
    k, lab, st, _ = cv2.connectedComponentsWithStats((s[..., 3] > 0).astype(np.uint8), connectivity=8)
    for j in range(1, k):
        if st[j][4] < 8: s[lab == j] = 0
    return s

# head rows, first body row, rows to drop / double in the body, x shift; per direction: step A, idle, step B
SPEC = {
 'liza': dict(ox=dict(down=3, left=4, right=4, up=4), rows={
   'down':  (18, [(20, [24], [], 0), (18, [], [21], 0), (18, [], [], 0)]),
   'left':  (18, [(16, [22], [], 0), (18, [23, 25], [], 0), (17, [22, 27], [], 0)]),
   'right': (18, [(18, [23], [], 0), (18, [], [], 0), (18, [23], [], 0)]),
   'up':    (15, [(15, [21], [], -1), (15, [22], [], 0), (14, [], [], 0)])}),
 'stepa': dict(ox=dict(down=3, left=3, right=2, up=3), rows={
   'down':  (19, [(21, [], [], 1), (19, [], [], 0), (20, [22], [], 0)]),
   'left':  (18, [(19, [], [], 1), (18, [], [], 0), (18, [], [], 1)]),
   'right': (19, [(20, [], [], 1), (19, [], [], 0), (19, [], [22], 0)]),
   'up':    (19, [(18, [], [], 0), (19, [], [], 0), (19, [23], [], 0)])}),
}
DIRS = ['down', 'left', 'right', 'up']

def paste(dst, src, x, y):
    h, w = src.shape[:2]
    for r in range(h):
        for c in range(w):
            if src[r, c, 3] and 0 <= y + r < dst.shape[0] and 0 <= x + c < dst.shape[1]: dst[y + r, x + c] = src[r, c]
    return dst

def body_rows(f, start, drop, dup):
    rows = []
    for r in range(start, f.shape[0]):
        if r in drop: continue
        rows.append(f[r]);
        if r in dup: rows.append(f[r])
    return np.array(rows)

def canvas(w=CW, h=CH): return np.zeros((h, w, 4), np.uint8)

def eyes(name, im):
    c = im[..., :3].astype(int); a = im[..., 3] > 0
    if name == 'liza': e = a & (c[..., 1] >= c[..., 2] + 7) & (c.sum(2) > 170)
    else: e = a & (c[..., 0] >= c[..., 2] + 14) & (c.sum(2) > 200)
    e[20:] = False if im.shape[0] <= 24 else e[20:]
    return e

LIDS = {  # Liza's irises are almost skin-grey, so her eyelids are placed by hand: x, first row, rows
 'down': [((10, 11), 17), ((18, 19), 17)], 'left': [((11,), 17)], 'right': [((18,), 17)]}

def close_eyes(name, im, view='down', dy=0):
    """Eyelids: the iris becomes skin, its lowest row becomes a lash line."""
    im = im.copy(); lash = (52, 44, 58, 255)
    if name == 'liza':
        for xs, y in LIDS[view]:
            for x in xs:
                if view != 'down': im[y - 1 + dy, x] = (136, 142, 160, 255)
                im[y + dy, x] = (150, 152, 170, 255); im[y + 1 + dy, x] = (226, 228, 242, 255); im[y + 2 + dy, x] = lash
            if view != 'down': im[y + 2 + dy, xs[0] + (-1 if view == 'left' else 1)] = lash
        return im
    e = eyes(name, im); skin = (222, 226, 240, 255)
    k, lab, st, _ = cv2.connectedComponentsWithStats(e.astype(np.uint8), connectivity=8)
    for j in range(1, k):
        x, y, w, h, n = st[j]
        if n < 2: continue
        im[y:y + h, x:x + w][lab[y:y + h, x:x + w] == j] = skin
        for cx in range(x, x + max(w, 2)):
            if im[y + h - 1, cx, 3] and im[y + h - 1, cx, :3].sum() > 380: im[y + h - 1, cx] = lash
    return im

def art(rows, pal, flip=False):
    o = np.zeros((len(rows), len(rows[0]), 4), np.uint8)
    for r, line in enumerate(rows):
        for c, ch in enumerate(line):
            if ch in pal: o[r, c] = pal[ch]
    return o[:, ::-1] if flip else o

PAL = {'K': K, 'S': (222, 226, 240, 255), 's': (190, 192, 212, 255), 'G': (92, 88, 100, 255), 'W': (214, 214, 214, 255),
       'T': (62, 58, 60, 255), 't': (46, 42, 44, 255), 'B': (38, 34, 36, 255), 'H': (52, 46, 48, 255)}

def build(name):
    f = cut(name); sp = SPEC[name]; out = {}
    for d, dn in enumerate(DIRS):
        hr, parts = sp['rows'][dn]; idle = f[d * 3 + 1]; ox = sp['ox'][dn]; fr = []
        for k, (start, drop, dup, dx) in enumerate(parts):
            b = body_rows(f[d * 3 + k], start, drop, dup)
            im = canvas(); top = CH - len(b) - hr
            paste(im, b, ox + dx, top + hr); paste(im, idle[:hr], ox, top)
            fr.append(im)
        out[f'idle_{dn}'] = fr[1]
        out[f'walk_{dn}_0'], out[f'walk_{dn}_1'], out[f'walk_{dn}_2'], out[f'walk_{dn}_3'] = fr[0], fr[1], fr[2], fr[1]
    for dn in ('down', 'left', 'right'): out[f'blink_{dn}'] = close_eyes(name, out[f'idle_{dn}'], dn)

    # sitting: the legs are foreshortened (front/back) or bent at the knee (side)
    liza = name == 'liza'
    def drop_rows(im, rows):
        keep = [r for r in range(CH) if r not in rows]
        o = canvas(); o[len(rows):] = im[keep]; return o
    legs = {'liza': dict(down=[31, 32], up=[32, 33, 34]), 'stepa': dict(down=[30, 32], up=[30, 31, 32])}[name]
    out['sit_down'] = drop_rows(out['idle_down'], legs['down'])
    out['sit_up'] = drop_rows(out['idle_up'], legs['up'])
    out['sit_blink'] = close_eyes(name, out['sit_down'], 'down', 2)
    leg = (["KKKKKKKK.", "KSSGSSSSK", "KSSGKKKKK", "KSSK.....", "KKWK.....", "KKKK....."] if liza else
           ["KKKKKKKKK", "KTTTTTTTK", "KTTTKKKKK", "KTTK.....", "WWtK.....", "KKKK....."])
    for dn, flip in (('left', False), ('right', True)):
        im = out[f'idle_{dn}'].copy(); hide = 5 if liza else 6
        hair = im.copy()
        im[CH - hide:] = 0
        a = art(leg, PAL, flip)
        body = np.flatnonzero(im[CH - hide - 1 - 2, :, 3])
        torso = {'liza': dict(left=(11, 17), right=(12, 18)), 'stepa': dict(left=(11, 20), right=(10, 19))}[name][dn]
        x = torso[0] - 3 if not flip else torso[1] + 3 - a.shape[1] + 1
        paste(im, a, x, CH - 6 - (0 if liza else 0))
        o = canvas(); o[1:] = im[:-1]; o[0] = 0
        out[f'sit_{dn}'] = im
    out['sleep'] = close_eyes(name, out['idle_down']); out['rest'] = out['idle_down']
    return out

L, T = build('liza'), build('stepa')

# ---- pair poses: one canvas for both, so arms can wrap around the partner --------------------
PW, PH = 58, 44
def pair(parts, extra=()):
    im = canvas(PW, PH)
    for src, x, y in parts: paste(im, src, x, PH - CH + y)
    for src, x, y in extra: paste(im, src, x, PH - CH + y)
    return im
def line_arm(im, pts, col, hand=None, th=2):
    """Sleeve/arm as a thick pixel line with a dark outline, ends with a hand."""
    m = np.zeros(im.shape[:2], np.uint8)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]): cv2.line(m, (x0, y0), (x1, y1), 1, 1); cv2.line(m, (x0, y0 + 1), (x1, y1 + 1), 1, 1)
    o = cv2.dilate(m, np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8))
    im[(o > 0) & (m == 0)] = K; im[m > 0] = col
    if hand:
        x, y = pts[-1]; im[y:y + 2, x - 1:x + 1] = PAL['S']
    return im
SLEEVE = (50, 45, 47, 255); SKIN = PAL['S']

def arm(im, pts, who, hand=True):
    return line_arm(im, pts, SLEEVE if who == 'stepa' else SKIN, hand and (2 if who == 'stepa' else 0))

def make_pairs():
    """Stepa stands on the left, Liza on the right; frames 0/1 breathe. Coordinates: pair canvas."""
    o = {}; b = PH - CH
    for k in (0, 1):
        # hug: he is half a step behind, she leans into his chest
        im = canvas(PW, PH)
        paste(im, T['blink_right'], 8, b - 4); paste(im, L['blink_left'], 21 - k, b)
        arm(im, [(26 - 1, 30), (31, 32), (37 - k, 32)], 'stepa')
        o[f'hug_{k}'] = im
        im = canvas(PW, PH)   # kiss
        paste(im, T['blink_right'], 5 + k, b - 1); paste(im, L['blink_left'], 24 - k, b)
        arm(im, [(23 + k, 31), (31 - k, 32)], 'stepa')
        o[f'kiss_{k}'] = im
        im = canvas(PW, PH)   # he hugs her from behind, both look at us
        paste(im, T['blink_down'], 17, b - 7 + k); paste(im, L['blink_down'], 14, b)
        arm(im, [(22, 34 - 0), (28, 35)], 'stepa', False); arm(im, [(35, 34), (29, 35)], 'stepa', True)
        o[f'back_s_{k}'] = im
        im = canvas(PW, PH)   # she hugs him from behind
        paste(im, L['blink_down'], 18, b - 7 + k); paste(im, T['blink_down'], 14, b)
        arm(im, [(23, 34), (28, 35)], 'liza', False); arm(im, [(34, 34), (29, 35)], 'liza', False)
        o[f'back_l_{k}'] = im
        im = canvas(PW, PH)   # he pats her head
        paste(im, T['idle_right'], 4, b - 5); paste(im, L['blink_left'], 24, b + k)
        arm(im, [(22, 27), (26, 22), (33 + k, 13 + k)], 'stepa')
        o[f'pat_s_{k}'] = im
        im = canvas(PW, PH)   # she pats his head
        paste(im, L['idle_left'], 25, b - 5); paste(im, T['blink_right'], 4, b + 1 + k)
        arm(im, [(34, 26), (30, 21), (23 - k, 13 + k)], 'liza')
        o[f'pat_l_{k}'] = im
    return o
PAIRS = make_pairs()


def export():
    os.makedirs(f'{ROOT}/assets/characters', exist_ok=True); meta = {}
    def sheet(name, frames, cols=8):
        ims = [up15(v) for v in frames.values()]; h, w = ims[0].shape[:2]
        o = np.zeros((((len(ims) - 1) // cols + 1) * h, cols * w, 4), np.uint8)
        for i, im in enumerate(ims):
            r, c = divmod(i, cols); o[r * h:(r + 1) * h, c * w:(c + 1) * w] = im
        cv2.imwrite(f'{ROOT}/assets/characters/{name}.png', o)
        meta[name] = dict(size=[w, h], cols=cols, frames=list(frames))
    sheet('liza', L); sheet('stepa', T)
    both = dict(PAIRS)
    sheet('pairs', both, 6)
    json.dump(meta, open(f'{ROOT}/data/characters.json', 'w'), indent=1)
export()

if __name__ == '__main__' and len(sys.argv) > 1:   # contact sheet for eyeballing
    tiles = [(n, d) for d in (L, T) for n in d.items()]
    cols = 10; k = 6; names = list(L)
    sh = np.full((((len(names) * 2) // cols + 1) * CH * k + 10, cols * CW * k, 3), 150, np.uint8)
    i = 0
    for d in (L, T):
        for n in names:
            r, c = divmod(i, cols); t = cv2.resize(d[n], None, fx=k, fy=k, interpolation=0)
            q = sh[r * CH * k:(r + 1) * CH * k, c * CW * k:(c + 1) * CW * k]; q[:] = np.where(t[..., 3:] > 0, t[..., :3], q)
            cv2.putText(sh, n, (c * CW * k + 3, r * CH * k + 12), 0, .4, (0, 0, 160), 1); i += 1
    cv2.imwrite(sys.argv[1], sh)
    k = 7; sh = np.full((3 * PH * k, 4 * PW * k, 3), (150, 170, 190), np.uint8)
    for i, (n, im) in enumerate(PAIRS.items()):
        r, c = divmod(i, 4); t = cv2.resize(im, None, fx=k, fy=k, interpolation=0)
        q = sh[r * PH * k:(r + 1) * PH * k, c * PW * k:(c + 1) * PW * k]; q[:] = np.where(t[..., 3:] > 0, t[..., :3], q)
        cv2.putText(sh, n, (c * PW * k + 3, r * PH * k + 12), 0, .5, (0, 0, 160), 1)
    cv2.imwrite(sys.argv[1].replace('.png', '_pairs.png'), sh)
_m = canvas(66, 36); paste(_m, L['idle_down'], 6, 0); paste(_m, T['idle_down'], 30, 0)
cv2.imwrite(f'{ROOT}/assets/characters/menu_couple.png', cv2.resize(up15(_m), None, fx=3, fy=3, interpolation=0))
