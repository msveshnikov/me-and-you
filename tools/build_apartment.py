"""Splits the approved apartment picture into a clean floor and separate furniture sprites.
Run: python tools/build_apartment.py   ->  assets/world, assets/furniture, data/furniture.json

Every coordinate is in world units: 1 unit = 1 art pixel of the reference (640x510)."""
import json, os, sys
import cv2, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from pixelgrid import apartment_native

ROOT = os.path.join(os.path.dirname(__file__), '..')
src = apartment_native(f'{ROOT}/art/ref/apartment.webp')
H, W = src.shape[:2]

def R(x0, y0, x1, y1): return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
def oval(x0, y0, x1, y1, n=28):
    t = np.linspace(0, 2 * np.pi, n, endpoint=False)
    return [((x0 + x1) / 2 + (x1 - x0) / 2 * np.cos(a), (y0 + y1) / 2 + (y1 - y0) / 2 * np.sin(a)) for a in t]

# Materials: a hole is only filled from the same material, row by row (planks run horizontally).
MATERIALS = [
    ('bed_wall', R(57, 27, 261, 52)), ('bed_floor', R(57, 52, 261, 241)), ('bed_rug', R(78, 106, 232, 219)),
    ('bath_wall', R(44, 251, 189, 270)), ('bath_floor', R(44, 270, 189, 364)), ('bath_rug', R(87, 289, 144, 324)),
    ('liv_wall', R(278, 27, 306, 56)), ('liv_win', R(440, 10, 487, 55)), ('liv_wall2', R(486, 27, 532, 56)),
    ('liv_floor', R(278, 56, 532, 236)), ('liv_floor2', R(204, 236, 600, 364)), ('desk_wall', R(536, 219, 600, 229)),
    ('liv_rug', R(301, 110, 454, 223)), ('din_rug', R(372, 241, 467, 308)), ('mat', R(434, 318, 491, 341)),
    ('hall', R(204, 364, 343, 458)), ('hall_l', R(180, 376, 209, 458)), ('hall_r', R(343, 373, 373, 458)),
    ('balcony', R(553, 56, 620, 206)), ('bed_floor', R(232, 236, 257, 256)), ('bath_floor', R(188, 308, 204, 338)),
]

# name, outline, extra: flat (always under the characters), sort (y used for depth), solid (blocked rects)
ITEMS = [
 # --- bedroom
 dict(n='wardrobe', p=R(20, 47, 57, 223), flat=1, keep=1, solid=[[20, 47, 58, 241]]),
 dict(n='shelf_plant', p=[(56,36),(80,36),(80,82),(56,82)], flat=1, solid=[[57, 52, 80, 82]]),
 dict(n='nightstand_l', p=R(79, 51, 103, 99), flat=1, solid=[[79, 52, 103, 97]]),
 dict(n='nightstand_r', p=[(203,43),(220,43),(223,52),(223,99),(201,99),(201,52)], flat=1, solid=[[201, 52, 223, 97]]),
 dict(n='bed', nopeel=1, p=[(102,51),(201,51),(201,118),(204,124),(204,166),(202,170),(202,193),(102,193),(102,176),(101,165),(101,122),(103,118)], flat=1, solid=[[102, 52, 202, 190]]),
 dict(n='vanity', nopeel=1, p=[(245,48),(262,48),(262,98),(224,98),(224,58),(245,58)], flat=1, solid=[[224, 57, 262, 92]]),
 dict(n='stool', p=R(234, 88, 253, 103), flat=1, solid=[]),
 dict(n='bed_tv', p=R(251, 109, 262, 182), flat=1, solid=[[251, 110, 262, 181]]),
 dict(n='pouf', p=oval(69, 200, 98, 230), sort=213, solid=[[71, 210, 96, 228]]),
 dict(n='floor_plant', p=R(56, 211, 68, 240), sort=230, solid=[[56, 226, 67, 241]]),
 # --- bathroom
 dict(n='bath', p=R(44, 254, 80, 344), flat=1, keep=1, solid=[[44, 251, 81, 364]]),
 dict(n='bath_shelf', p=R(44, 344, 81, 364), flat=1, keep=1, solid=[]),
 dict(n='bath_sink', nopeel=1, p=R(98, 258, 132, 282), flat=1, solid=[[82, 251, 189, 270], [98, 257, 133, 281]]),
 dict(n='toilet', nopeel=1, p=[(157,272),(178,272),(178,296),(173,300),(162,300),(157,296)], flat=1, solid=[[156, 271, 179, 299]]),
 dict(n='bath_plants', p=R(81, 326, 112, 364), sort=341, solid=[[81, 338, 112, 364]]),
 dict(n='cabinet_white', nopeel=1, p=R(113, 337, 148, 363), sort=341, solid=[[112, 340, 150, 364]]),
 dict(n='washer', nopeel=1, p=R(151, 337, 188, 363), sort=341, solid=[[150, 340, 189, 364]]),
 # --- living room
 dict(n='plant_a', p=[(279,36),(304,36),(304,58),(299,62),(299,75),(284,75),(284,62),(279,58)], flat=1, solid=[[278, 60, 300, 74]]),
 dict(n='armchair', p=[(300,66),(314,53),(339,65),(339,77),(321,98),(318,98),(300,79)], sort=66, solid=[[301, 64, 338, 88], [312, 86, 328, 95]]),
 dict(n='window_console', nopeel=1, p=[(341,54),(352,54),(352,46),(440,46),(440,54),(454,54),(454,76),(341,76)], flat=1, solid=[[341, 54, 454, 74]]),
 dict(n='book_shelf', p=R(276, 100, 292, 178), flat=1, solid=[[276, 110, 292, 177]]),
 dict(n='plant_b', p=[(275,176),(305,176),(305,208),(295,208),(295,223),(280,223),(280,208),(275,208)], sort=212, solid=[[278, 208, 296, 221]]),
 dict(n='sofa', nopeel=1, p=[(306,103),(422,103),(424,101),(435,108),(435,103),(449,103),(449,155),(357,155),(359,163),(352,172),(338,185),(338,210),(307,210),(306,195),(305,175)], sort=112, solid=[[306, 111, 448, 153], [306, 150, 337, 209]]),
 dict(n='coffee_table', p=oval(358, 162, 420, 212), sort=174, solid=[[364, 171, 414, 208], [359, 178, 419, 199]]),
 dict(n='slim_shelf', p=R(494, 188, 507, 232), sort=214, solid=[[495, 212, 507, 231]]),
 dict(n='tv_console', p=[(506,144),(533,144),(533,220),(517,220),(517,250),(506,250)], flat=1, solid=[[506, 146, 533, 249]]),
 dict(n='hanging_plant', p=[(279,227),(334,227),(335,243),(327,250),(317,250),(315,262),(311,262),(303,261),(296,258),(293,271),(286,271),(282,255)], over=1, stay=1, solid=[]),
 # --- tree and presents (winter only)
 dict(n='xmas_tree', p=[(487,26),(499,26),(501,38),(505,44),(509,55),(516,66),(521,82),(527,94),(527,108),(518,112),(512,118),(496,121),(480,119),(470,113),(461,108),(461,92),(468,78),(473,64),(478,52),(482,42),(486,36)], sort=112, solid=[[480, 109, 510, 121]], season='winter'),
 dict(n='gift_blue', p=R(464, 110, 481, 127), sort=119, solid=[[465, 116, 481, 127]], season='winter'),
 dict(n='gift_dots', p=R(474, 120, 489, 137), sort=130, solid=[[474, 126, 488, 136]], season='winter'),
 dict(n='gift_small', p=R(488, 123, 498, 134), sort=128, solid=[[488, 125, 497, 133]], season='winter'),
 dict(n='gift_bronze', p=R(483, 133, 498, 151), sort=134, solid=[[462, 134, 474, 144]], at=[461, 128], season='winter'),
 dict(n='gift_pink', p=R(502, 119, 519, 142), sort=150, solid=[[475, 146, 491, 158]], at=[475, 137], season='winter'),
 dict(n='gift_silver', p=[(513,110),(528,110),(528,127),(518,127),(518,120),(513,119)], sort=119, solid=[[514, 114, 528, 125]], season='winter'),
 dict(n='gift_tiny', p=R(518, 126, 526, 140), sort=128, solid=[], at=[498, 112], season='winter'),
 # --- dining
 dict(n='chair_tl', p=R(391, 236, 416, 249), sort=246, solid=[]),
 dict(n='chair_tr', p=R(424, 236, 448, 249), sort=246, solid=[]),
 dict(n='chair_bl', p=R(391, 285, 416, 303), sort=304, solid=[[393, 286, 414, 301]]),
 dict(n='chair_br', p=R(424, 285, 449, 303), sort=304, solid=[[425, 286, 447, 301]]),
 dict(n='dining_table', p=[(381,247),(459,247),(459,285),(454,287),(454,289),(386,289),(384,286),(381,284)], sort=250, solid=[[382, 246, 458, 288]]),
 # --- desk and kitchen
 dict(n='desk', nopeel=1, p=[(534,220),(600,220),(600,259),(517,259),(517,222)], flat=1, solid=[[517, 220, 602, 256]]),
 dict(n='side_shelf', p=R(585, 249, 599, 299), flat=1, solid=[[586, 250, 602, 300]]),
 dict(n='office_chair', p=[(554,250),(574,250),(581,262),(580,276),(574,280),(580,291),(567,294),(560,294),(550,291),(556,280),(549,274),(549,260)], sort=284, solid=[[554, 268, 576, 288]]),
 dict(n='kitchen', p=[(391,338),(567,338),(567,389),(391,389)], sort=346, keep=1, solid=[[374, 345, 602, 389]]),
 dict(n='coffee_nook', p=R(374, 339, 392, 358), sort=346, keep=1, solid=[]),
 dict(n='fridge', p=[(557,297),(601,297),(601,389),(567,389),(567,340),(557,340)], sort=299, solid=[[557, 298, 602, 389]]),
 # --- cats' corner
 dict(n='cat_bed_pink', p=oval(246, 278, 284, 315), flat=1, solid=[[250, 285, 280, 311]], soft=1),
 dict(n='cat_bed_blue', p=oval(287, 278, 325, 316), flat=1, solid=[[291, 285, 321, 312]], soft=1),
 dict(n='bowls_pink', p=R(248, 316, 283, 334), flat=1, solid=[[249, 318, 281, 332]], soft=1),
 dict(n='bowls_blue', p=R(284, 316, 310, 334), flat=1, solid=[[285, 318, 308, 332]], soft=1),
 dict(n='cat_tree', nopeel=1, p=[(317,253),(321,250),(332,250),(335,254),(335,262),(330,268),(331,275),(342,279),(342,288),(338,292),(338,300),(351,299),(351,326),(341,326),(341,332),(319,332),(319,312),(326,312),(326,290),(319,286),(319,264),(316,262)], sort=318, solid=[[320, 312, 349, 331]]),
 # --- hallway
 dict(n='hall_shelf', p=R(203, 252, 224, 279), flat=1, solid=[[203, 254, 222, 277]]),
 dict(n='hall_plant', p=R(203, 338, 216, 375), flat=1, solid=[[203, 350, 215, 374]]),
 dict(n='hall_partition', p=[(250,355),(297,355),(297,374),(284,374),(283,381),(263,381),(262,374),(250,374)], sort=362, solid=[[251, 361, 297, 374], [264, 372, 282, 380]]),
 dict(n='hall_junk', p=R(296, 358, 325, 375), drop=1),
 dict(n='hall_bench', p=R(180, 376, 210, 458), flat=1, keep=1, solid=[[178, 374, 211, 460]]),
 dict(n='hall_dresser', p=[(262,386),(264,381),(284,386),(284,377),(307,377),(307,386),(314,386),(314,433),(262,433)], sort=398, solid=[[263, 396, 313, 430]]),
 dict(n='hall_big_plant', p=oval(317, 428, 344, 458), sort=446, solid=[[322, 443, 342, 457]]),
 dict(n='hall_wardrobe', p=R(343, 373, 374, 458), flat=1, keep=1, solid=[[343, 372, 376, 460]]),
 # --- balcony
 dict(n='bal_plant_a', p=[(596,35),(622,35),(622,60),(615,62),(615,70),(602,70),(596,62)], flat=1, solid=[[600, 56, 622, 70]]),
 dict(n='bal_chair', nopeel=1, p=[(590,64),(596,62),(613,71),(613,86),(603,98),(596,101),(578,90),(578,84),(590,76)], sort=84, solid=[[581, 80, 613, 98]]),
 dict(n='bal_plant_b', p=[(594,95),(619,95),(619,115),(615,118),(614,126),(600,126),(600,118),(594,114)], sort=118, solid=[[599, 113, 617, 125]]),
 dict(n='bal_table', p=oval(566, 103, 595, 132), sort=112, solid=[[568, 111, 594, 129]]),
 dict(n='bal_window', p=R(551, 176, 591, 202), flat=1, solid=[[551, 178, 592, 208]]),
 dict(n='bal_plant_c', p=[(596,170),(627,175),(627,193),(622,206),(594,206),(594,186)], flat=1, solid=[[594, 188, 622, 208]]),
 # --- doors
 dict(n='door_bedroom', p=[(233,250),(233,226),(234,217),(238,217),(256,233),(256,250)], flat=1, solid=[]),
 dict(n='door_bathroom', nopeel=1, p=[(178,310),(182,307),(204,307),(204,338),(196,337),(178,313)], flat=1, solid=[]),
 dict(n='door_balcony', p=R(536, 97, 556, 173), flat=1, keep=1, solid=[]),
]

WALLS = [  # solid parts of the building (rooms are what is left)
 [0, 0, 640, 52], [0, 0, 57, 251], [262, 0, 277, 241], [0, 241, 231, 255], [258, 241, 274, 255],
 [0, 241, 45, 500], [0, 363, 204, 376], [189, 251, 203, 308], [189, 337, 203, 376],
 [0, 364, 180, 510], [0, 458, 640, 510], [374, 363, 640, 510], [343, 363, 392, 373], [374, 340, 392, 390],
 [533, 0, 552, 119], [533, 146, 552, 220], [533, 206, 640, 222], [620, 0, 640, 222], [600, 206, 640, 510], [272, 50, 278, 236],
 [277, 0, 533, 57], [552, 0, 620, 57],
]
# glass panes: live sky, weather and seasons are drawn there
GLASS = [R(107, 21, 135, 38), R(139, 21, 167, 38), R(308, 21, 358, 39), R(308, 43, 358, 50), R(366, 21, 394, 39), R(398, 21, 427, 39),
         R(365, 43, 428, 50), R(436, 21, 482, 39), R(435, 43, 483, 50), R(554, 21, 581, 50), R(585, 21, 617, 50), R(557, 184, 585, 194)]

def mask_of(p):
    m = np.zeros((H, W), np.uint8)
    cv2.fillPoly(m, [np.round(np.array(p)).astype(np.int32)], 255)
    return m > 0

RUGS = {'bed_rug', 'bath_rug', 'liv_rug', 'din_rug', 'mat'}

def fill_rows(img, hole):
    """Planks: robust row colour + smooth shading taken from both sides of the hole.
    Rugs: pixels drawn at random from the visible part of the same rug."""
    src_f = img.astype(np.float32); out = src_f.copy(); left = hole.copy(); rng = np.random.default_rng(7)
    mat = np.full((H, W), -1)
    names = list(dict.fromkeys(n for n, _ in MATERIALS))
    for n, p in MATERIALS: mat[mask_of(p)] = names.index(n)
    for i, name in enumerate(names):
        reg = mat == i; good_all = reg & ~hole
        if not good_all.any(): continue
        if name in RUGS:
            inner = cv2.erode(reg.astype(np.uint8), np.ones((9, 9))) > 0
            pool = src_f[good_all & inner]
            lum = pool.sum(1); pool = pool[(lum > np.percentile(lum, 12))]
            bad = reg & hole; n = int(bad.sum())
            out[bad] = pool[rng.integers(0, len(pool), n)] * .45 + np.median(pool, 0) * .55
            left[bad] = False; continue
        mid = np.median(src_f[good_all], axis=0)
        ys = np.flatnonzero(reg.any(1)); med = {}
        for y in ys:
            q = src_f[y, good_all[y]]
            if len(q) >= 12:
                m = np.median(q, axis=0)
                if np.abs(m - mid).sum() < 110: med[y] = m
        if not med: med[ys[0]] = mid
        for y in ys:
            bad = np.flatnonzero(reg[y] & hole[y])
            if not len(bad): continue
            k = y if y in med else min(med, key=lambda t: abs(t - y))
            row = np.repeat(med[k][None], len(bad), 0)
            good = np.flatnonzero(good_all[y])
            for q in np.split(np.arange(len(bad)), np.flatnonzero(np.diff(bad) > 1) + 1):
                x0, x1 = bad[q[0]], bad[q[-1]]; off = []
                for near in (good[good < x0][-8:], good[good > x1][:8]):
                    d = np.median(src_f[y, near], 0) - med[k] if len(near) >= 4 else None
                    off.append(d if d is not None and np.abs(d).sum() < 60 else None)
                l, r = off; l = l if l is not None else r; r = r if r is not None else l
                if l is not None:
                    t = np.linspace(0, 1, len(q))[:, None]; row[q] += l * (1 - t) + r * t
            out[y, bad] = row + rng.normal(0, 1.2, (len(bad), 1)); left[y, bad] = False
    # soften the row-to-row jitter of the shading
    sm = cv2.blur(out, (5, 1)); h = hole & ~left & ~np.isin(mat, [j for j, n in enumerate(names) if n in RUGS])
    out[h] = sm[h]
    return np.clip(out, 0, 255).astype(np.uint8), left

hole = np.zeros((H, W), bool)
for it in ITEMS:
    if not it.get('keep'): hole |= cv2.dilate(mask_of(it['p']).astype(np.uint8), np.ones((3, 3))) > 0
for p in (R(455, 119, 504, 137), R(203, 358, 343, 374), R(376, 99, 438, 105), R(278, 78, 341, 101), R(520, 80, 531, 142)):   # traces of furniture outlines
    hole |= mask_of(p)
walls = np.zeros((H, W), bool)
floor, rest = fill_rows(src, hole)
floor[rest] = src[rest]
for it in ITEMS:
    if it.get('stay'): floor[mask_of(it['p'])] = src[mask_of(it['p'])]
# the right end of the big window was hidden by the tree: mirrored left end, sill taken from the clean part
for x in range(425, 488):
    if x < 478: floor[49:56, x] = src[49:56, 331 + x % 8]
    else: floor[34:56, x] = src[34:56, 306 + (487 - x)]
floor[357:364, 203:343] = floor[349:356, 203:343]
# the opening of the sliding balcony door
floor[97:173, 536:556] = (np.array([150, 160, 184]) + ((np.arange(76) % 38 < 1)[:, None, None] * -40)).astype(np.uint8)
floor[97:173, 536] = floor[97:173, 555] = (70, 60, 66)

os.makedirs(f'{ROOT}/assets/world', exist_ok=True)
cv2.imwrite(f'{ROOT}/assets/world/floor.png', floor)

items = []
for it in ITEMS:
    m = mask_of(it['p'])
    if it.get('drop'): continue
    if it.get('stay'):       # only the leaves cover the characters
        c = src.astype(int); m &= (c[..., 1] >= c[..., 2] - 8) | (c.sum(2) < 190)
        m = (cv2.morphologyEx(m.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((3, 3))) > 0) & mask_of(it['p'])
    elif not it.get('keep') and not it.get('nopeel'):   # peel off floor-coloured fringe that touches the outline
        same = np.abs(src.astype(int) - floor.astype(int)).sum(2) < 42
        ring = m & ~(cv2.erode(m.astype(np.uint8), np.ones((3, 3))) > 0)
        cur = ring & same
        while True:
            nxt = (cv2.dilate(cur.astype(np.uint8), np.ones((3, 3))) > 0) & m & same
            if (nxt == cur).all(): break
            cur = nxt
        m = m & ~cur
        if it['n'] == 'xmas_tree': m &= ~((src[..., 0].astype(int) > src[..., 2] + 6) & (src.sum(2) > 330))
        k, lab, st, _ = cv2.connectedComponentsWithStats(m.astype(np.uint8), connectivity=8)
        for j in range(1, k):
            if st[j][4] < 6: m[lab == j] = False
    ys, xs = np.flatnonzero(m.any(1)), np.flatnonzero(m.any(0))
    x0, x1, y0, y1 = xs[0], xs[-1] + 1, ys[0], ys[-1] + 1
    cv2.imwrite(f"{ROOT}/assets/furniture/{it['n']}.png", np.dstack([src, np.where(m, 255, 0).astype(np.uint8)])[y0:y1, x0:x1])
    a = it.get('at'); px, py = (a if a else (int(x0), int(y0)))
    items.append(dict(id=it['n'], pos=[int(px), int(py)], size=[int(x1 - x0), int(y1 - y0)],
        layer='flat' if it.get('flat') else 'over' if it.get('over') else 'sorted', sort=it.get('sort', 0),
        solid=it.get('solid', []), soft=bool(it.get('soft')), season=it.get('season', '')))

# --- derived sprites -------------------------------------------------------------------------
def save(name, img, m, x0, y0, x1, y1):
    cv2.imwrite(f'{ROOT}/assets/furniture/{name}.png', np.dstack([img, np.where(m, 255, 0).astype(np.uint8)])[y0:y1, x0:x1])
bedm = mask_of(ITEMS[[i['n'] for i in ITEMS].index('bed')]['p'])
cov = bedm.copy(); cov[:95] = False
save('bed_cover', src, cov, 100, 90, 205, 194)
# cat beds without the cats: smooth cushion inside
for name, (cx, cy), box in (('cat_bed_pink', (265, 296), (246, 278, 285, 316)), ('cat_bed_blue', (306, 297), (287, 278, 326, 317))):
    im = cv2.imread(f'{ROOT}/assets/furniture/{name}.png', cv2.IMREAD_UNCHANGED)
    e = next(i for i in items if i['id'] == name); ox, oy = e['pos']
    yy, xx = np.mgrid[0:im.shape[0], 0:im.shape[1]]; xx = xx + ox; yy = yy + oy
    inner = ((xx - cx) / 14.2) ** 2 + ((yy - cy + .5) / 11.5) ** 2
    base = np.array([176, 156, 214] if 'pink' in name else [186, 160, 156], float)
    shade = 0.84 + 0.2 * np.clip((yy - (cy - 11)) / 22, 0, 1) + ((xx * 7 + yy * 13) % 5 == 0) * 0.025
    im[..., :3] = np.where((inner < 1)[..., None], np.clip(base * shade[..., None], 0, 255), im[..., :3])
    edge = (inner >= .84) & (inner < 1) & (yy < cy)
    im[..., :3] = np.where(edge[..., None], im[..., :3] * .86, im[..., :3]).astype(np.uint8)
    cv2.imwrite(f'{ROOT}/assets/furniture/{name}.png', im)

glass = np.zeros((H, W), np.uint8)
for p in GLASS: glass[mask_of(p)] = 255
view = src.copy(); view[34:56, 470:488] = floor[34:56, 470:488]
b, g, r = [view[..., i].astype(int) for i in range(3)]
notglass = (g > b - 4) | (r > b)   # sill plants and the garland stay in front
glass[notglass] = 0
cv2.imwrite(f'{ROOT}/assets/world/glass_mask.png', np.dstack([np.full((H, W, 3), 255, np.uint8), glass]))

json.dump(dict(size=[W, H], walls=WALLS, items=items), open(f'{ROOT}/data/furniture.json', 'w'), indent=1)
print(len(items), 'items')
cv2.imwrite(f'{ROOT}/assets/world/menu_bg.png', src)   # the whole picture for the main menu
