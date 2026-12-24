"""Cats of the approved apartment picture: the lying poses are cut from it, walking and sitting ones
are drawn in the same palette.  ->  assets/cats/{yuna,richard}.png + data/cats_frames.json"""
import json, os, sys
import cv2, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from pixelgrid import apartment_native
ROOT = os.path.join(os.path.dirname(__file__), '..')
src = apartment_native(f'{ROOT}/art/ref/apartment.webp')
CW, CH = 32, 24

SIDE = ["..KK.......................", ".KBBK..............K....K..", ".KBK..............KPK..KPK.", ".KBK..............KPBKKBPK.",
        ".KBBK.............KBBBBBBBK", "..KBBKKKKKKKKKKKKKKBBEBBEBK", "...KBBBBBBBBBBBBBBBBBEBBEBK", "....KBBBBBBBBBBBBBBBBBBNNBK",
        "....KBBBBBBBBBBBBBBBKLLLLK.", "....KBDBBBBBBBBBBBBBBKKKK..", "....KDBBBBBBBBBBBBBBLK.....", "....KDBBBBBLLLLLBBBBLK.....", "....KDDBBKKKKKKKKBBDBK....."]
LEGS = [["....KBBKBBK....KBBKBBK.....", "....KBBKBBK....KBBKBBK.....", "....KLLKLLK....KLLKLLK.....", "....KKKKKKK....KKKKKKK....."],
        ["...KBBK.KBBK..KBBK.KBBK....", "..KBBK...KBBK.KBBK..KBBK...", "..KLLK...KLLKKLLK...KLLK...", "..KKKK...KKKKKKKK...KKKK..."],
        [".....KBBBBK.....KBBBBK.....", ".....KBBDK......KBBDK......", ".....KLLDK......KLLDK......", ".....KKKK.......KKKK......."]]
FRONT = ["..K........K..", ".KPK......KPK.", ".KPBKKKKKKBPK.", ".KBBBBBBBBBBK.", "KBBBBBBBBBBBBK", "KBBEBBBBBBEBBK", "KBBEBBBBBBEBBK",
         "KBBBBBNNBBBBBK", ".KBLLLNNLLLBK.", "..KLLLLLLLLK..", "..KBBLLLLBBK..", "..KBBLLLLBBK..", "..KBBBLLBBBK.."]
FLEGS = [["..KBBKBBKBBK..", "..KLLKKKKLLK..", "..KKKK..KKKK.."], ["..KBBKBBKBBK..", "..KLLKKKKLLK..", "..KKKK...KK..."], ["..KBBKBBKBBK..", "..KLLKKKKLLK..", "...KK...KKKK.."]]
BACK = ["..K........K..", ".KBK......KBK.", ".KBBKKKKKKBBK.", ".KBBBBBBBBBBK.", "KBBBBBBBBBBBBK", "KBBBBBBBBBBBBK", "KBBBBBBBBBBBBK",
        ".KBBBBKKBBBBK.", ".KBBBKBBKBBBK.", "..KBBKBBKBBK..", "..KBBKBBKBBK..", "..KBBKBBKBBK..", "..KBBBKKBBBK.."]
SIT = FRONT[:10] + ["..KBBLLLLBBK....", ".KBBBLLLLBBBKKK.", ".KBBBLLLLBBBKBBK", ".KBBKBLLBKBBKBBK", ".KBBKLKKLKBBBBK.", "..KKKKKKKKKKKK.."]
PALS = {'yuna': dict(K=(78, 66, 96), B=(208, 216, 236), D=(178, 185, 213), L=(230, 235, 248), P=(170, 160, 222), E=(70, 60, 76), N=(140, 128, 190)),
        'richard': dict(K=(40, 34, 44), B=(92, 90, 104), D=(76, 73, 86), L=(120, 117, 132), P=(116, 104, 136), E=(52, 158, 178), N=(60, 52, 66))}
BOX = {'yuna': (252, 285, 279, 307), 'richard': (292, 286, 320, 308)}

def art(rows, pal, flip=False):
    w = max(map(len, rows)); o = np.zeros((len(rows), w, 4), np.uint8)
    for r, l in enumerate(rows):
        for c, ch in enumerate(l):
            if ch in pal: o[r, c] = (*pal[ch], 255)
    return o[:, ::-1] if flip else o
def put(im):
    o = np.zeros((CH, CW, 4), np.uint8); h, w = im.shape[:2]; x = (CW - w) // 2; o[CH - h:, x:x + w] = im; return o
# outline of the lying cats on the picture, 1/12 of a unit from (240, 270)
POLY = {'yuna': [(145,350),(155,270),(210,222),(298,215),(296,182),(320,182),(355,208),(400,208),(436,184),(450,205),(442,295),(420,330),(434,385),(415,428),(345,436),(290,412),(270,438),(200,424),(148,385)],
        'richard': [(630,345),(645,270),(705,222),(785,215),(785,182),(808,182),(840,210),(885,210),(915,186),(932,205),(930,290),(905,330),(918,385),(902,430),(830,426),(780,436),(700,424),(635,392)]}
def lying(name):
    p = np.array([(240 + x / 12, 270 + y / 12) for x, y in POLY[name]]); m = np.zeros(src.shape[:2], np.uint8)
    cv2.fillPoly(m, [np.round(p).astype(np.int32)], 255)
    x0, y0 = p.min(0).astype(int); x1, y1 = np.ceil(p.max(0)).astype(int) + 1
    return np.dstack([src, m])[y0:y1, x0:x1]
def main():
    os.makedirs(f'{ROOT}/assets/cats', exist_ok=True); names = None
    for n, pal in PALS.items():
        shut = dict(pal, E=pal['D']); fr = {}
        for k, l in enumerate(LEGS): fr[f'walk_right_{k}'] = put(art(SIDE + l, pal)); fr[f'walk_left_{k}'] = put(art(SIDE + l, pal, True))
        for k, l in enumerate(FLEGS): fr[f'walk_down_{k}'] = put(art(FRONT + l, pal)); fr[f'walk_up_{k}'] = put(art(BACK + l, pal))
        fr['sit'] = put(art(SIT, pal)); fr['sit_blink'] = put(art(SIT, shut))
        lie = lying(n); fr['lie'] = put(lie)
        s = lie.copy(); h = lie.shape[0]
        for x, y in ((16, 7), (21, 7)):   # closed eyes
            s[y - 1:y + 2, x - 1:x + 2, :3] = s[y + 2, x, :3] if n == 'richard' else pal['L']; s[y, x - 1:x + 2, :3] = pal['K']
        fr['sleep'] = put(s)
        cols = 6; names = list(fr); o = np.zeros((((len(fr) - 1) // cols + 1) * CH, cols * CW, 4), np.uint8)
        for i, im in enumerate(fr.values()):
            r, c = divmod(i, cols); o[r * CH:(r + 1) * CH, c * CW:(c + 1) * CW] = im
        cv2.imwrite(f'{ROOT}/assets/cats/{n}.png', o)
    json.dump(dict(size=[CW, CH], cols=6, frames=names), open(f'{ROOT}/data/cats_frames.json', 'w'), indent=1)
main()
