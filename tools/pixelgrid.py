"""Recover true pixels of the AI-upscaled references (shared helpers)."""
import cv2, numpy as np

def apartment_native(path):
    """1280x1021 picture drawn with 2x2 pixels -> 640x510, median of each cell + light sharpen."""
    c = cv2.imread(path)[:1020, :1280].astype(np.float32)
    n = c.reshape(510, 2, 640, 2, 3).transpose(0, 2, 1, 3, 4).reshape(510, 640, 4, 3)
    n = np.median(n, axis=2).astype(np.float32)
    n = n + 0.45 * (n - cv2.GaussianBlur(n, (0, 0), 1.0))
    return np.clip(n, 0, 255).astype(np.uint8)

def grid_1d(energy, cell, lo=0.72, hi=1.3):
    """Cell borders with uneven spacing that best follow the colour edges (dynamic programming)."""
    n = len(energy); a, b = int(cell * lo), int(np.ceil(cell * hi))
    best = np.full(n, -1e18); prev = np.full(n, -1)
    best[:3] = energy[:3]
    m = energy.mean()
    for i in range(3, n):
        for s in range(a, b + 1):
            j = i - s
            if j >= 0 and best[j] > -1e17:
                v = best[j] + energy[i] - m * 1.0 - 0.02 * m * (s - cell) ** 2
                if v > best[i]: best[i], prev[i] = v, j
    i = n - 3 + int(np.argmax(best[-3:])); out = [i]
    while prev[i] >= 0:
        i = prev[i]; out.append(i)
    return out[::-1]

def sprite_native(img, cell):
    """img: BGR crop on white, tight. Returns RGBA native sprite."""
    p = cv2.copyMakeBorder(img, 1, 1, 1, 1, cv2.BORDER_CONSTANT, value=(253, 253, 253)).astype(np.float32)
    ex = np.r_[0, np.abs(np.diff(p, axis=1)).sum((0, 2))]
    ey = np.r_[0, np.abs(np.diff(p, axis=0)).sum((1, 2))]
    gx, gy = grid_1d(ex, cell), grid_1d(ey, cell)
    out = np.zeros((len(gy) - 1, len(gx) - 1, 3), np.uint8)
    for r in range(len(gy) - 1):
        for c in range(len(gx) - 1):
            q = p[gy[r] + 2:max(gy[r + 1] - 1, gy[r] + 3), gx[c] + 2:max(gx[c + 1] - 1, gx[c] + 3)]
            out[r, c] = np.median(q.reshape(-1, 3), axis=0)
    # white background -> transparent (only the part connected to the border)
    h, w = out.shape[:2]
    bg = (out.min(2) > 243).astype(np.uint8)
    pad = cv2.copyMakeBorder(bg, 1, 1, 1, 1, cv2.BORDER_CONSTANT, value=1)
    _, lab = cv2.connectedComponents(pad, connectivity=4)
    alpha = np.where(lab[1:-1, 1:-1] == lab[0, 0], 0, 255).astype(np.uint8)
    return np.dstack([out, alpha])

def scale3x(im):
    """AdvMAME3x (EPX) on RGBA."""
    h, w = im.shape[:2]
    p = np.pad(im, ((1, 1), (1, 1), (0, 0)))
    k = p.astype(np.int64); k = k[..., 0] | k[..., 1] << 8 | k[..., 2] << 16 | (k[..., 3] > 0).astype(np.int64) << 24
    k[p[..., 3] == 0] = 0
    A, B, C = k[:-2, :-2], k[:-2, 1:-1], k[:-2, 2:]
    D, E, F = k[1:-1, :-2], k[1:-1, 1:-1], k[1:-1, 2:]
    G, H, I = k[2:, :-2], k[2:, 1:-1], k[2:, 2:]
    def near(a, b):   # outline/skin tones are noisy: compare with tolerance
        t = 0
        for s in (0, 8, 16): t = t + abs(((a >> s) & 255) - ((b >> s) & 255))
        return (t < 26) & ((a >> 24) == (b >> 24))
    db, bf, dh, hf = near(D, B), near(B, F), near(D, H), near(H, F)
    c1 = db & ~bf & ~dh; c2 = bf & ~db & ~hf; c3 = dh & ~db & ~hf; c4 = hf & ~dh & ~bf
    o = np.zeros((h * 3, w * 3), np.int64)
    o[0::3, 0::3] = np.where(c1, D, E); o[0::3, 1::3] = np.where((c1 & ~near(E, C)) | (c2 & ~near(E, A)), B, E); o[0::3, 2::3] = np.where(c2, F, E)
    o[1::3, 0::3] = np.where((c1 & ~near(E, G)) | (c3 & ~near(E, A)), D, E); o[1::3, 1::3] = E
    o[1::3, 2::3] = np.where((c2 & ~near(E, I)) | (c4 & ~near(E, C)), F, E)
    o[2::3, 0::3] = np.where(c3, D, E); o[2::3, 1::3] = np.where((c3 & ~near(E, I)) | (c4 & ~near(E, G)), H, E); o[2::3, 2::3] = np.where(c4, F, E)
    return np.dstack([(o >> s) & 255 for s in (0, 8, 16)] + [np.where((o >> 24) & 1, 255, 0)]).astype(np.uint8)

def up15(im):
    """x1.5 to the apartment's pixel density: EPX x3, then 2x2 -> 1 (alpha vote, colour of the opaque part)."""
    h, w = im.shape[:2]
    im = np.pad(im, ((h % 2, 0), (0, w % 2), (0, 0)))
    b = scale3x(im); H, W = b.shape[:2]
    q = b.reshape(H // 2, 2, W // 2, 2, 4).transpose(0, 2, 1, 3, 4).reshape(H // 2, W // 2, 4, 4).astype(np.float32)
    a = q[..., 3:] / 255; n = a.sum(2)
    # darkest-majority: keep outlines crisp instead of blurring them
    lum = q[..., :3].sum(3) + (1 - a[..., 0]) * 9999
    order = np.argsort(lum, axis=2)
    mean = (q[..., :3] * a).sum(2) / np.maximum(n, 1)
    dark = np.take_along_axis(q, order[:, :, :1, None], 2)[:, :, 0, :3]
    dn = ((lum < 90).sum(2) >= 2)[..., None]
    rgb = np.where(dn, dark, mean)
    return np.dstack([rgb, np.where(n[..., 0] >= 2, 255, 0)]).astype(np.uint8)
