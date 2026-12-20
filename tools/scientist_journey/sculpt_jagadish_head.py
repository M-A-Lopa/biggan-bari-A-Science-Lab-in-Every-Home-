"""Sculpts Jagadish's head as one smooth mesh (chin at y=0, +z is forward) and saves it as a GLB."""
import numpy as np, sys
from skimage import measure
import trimesh

N = int(sys.argv[1]) if len(sys.argv) > 1 else 120
LO, HI = np.array([-.215, -.03, -.225]), np.array([.215, .43, .225])
OUT = 'D:/biggan-bari/app/scientist_journey/assets/characters/jagadish/head.glb'
rng = np.random.default_rng(5)
L = np.linalg.norm


def ell(p, c, r):
    q = p - np.array(c); r = np.array(r)
    k0 = L(q / r, axis=-1); k1 = L(q / r ** 2, axis=-1)
    return k0 * (k0 - 1) / np.maximum(k1, 1e-6)


def ball(p, c, r): return L(p - np.array(c), axis=-1) - r


def cap(p, a, b, ra, rb):
    a, b = np.array(a), np.array(b); ab = b - a
    t = np.clip(((p - a) @ ab) / max(ab @ ab, 1e-12), 0, 1)
    return L(p - a - t[..., None] * ab, axis=-1) - (ra + (rb - ra) * t)


def join(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def carve(a, b, k): return -join(-a, b, k)


EYE = [np.array([s * .0600, .150, .1105]) for s in (-1, 1)]
R = .0395


def base(p):
    d = ell(p, (0, .215, -.012), (.165, .163, .17))
    d = join(d, ell(p, (0, .118, .032), (.127, .117, .122)), .055)
    d = join(d, ball(p, (0, .030, .094), .040), .06)
    for s in (-1, 1):
        d = join(d, ball(p, (s * .072, .092, .090), .046), .05)
    return d


def chain(p, pts, rad, k=.004):
    d = None
    for a, b, ra, rb in zip(pts[:-1], pts[1:], rad[:-1], rad[1:]):
        e = cap(p, a, b, ra, rb); d = e if d is None else np.minimum(d, e)
    return d


def onto(x, y, lift=0.):
    """z of the face surface at x, y."""
    z = np.linspace(.22, 0, 900); q = np.stack([np.full_like(z, x), np.full_like(z, y), z], -1)
    d = base(q); i = np.argmax(d < 0)
    return z[i] + lift


# curves that follow the face
mx = np.linspace(-.043, .043, 11)
seam = [np.array([x, .0595 + .0185 * (abs(x) / .043) ** 2.0, 0]) for x in mx]
for s in seam: s[2] = onto(s[0], s[1], .001)
upper = [s + [0, .0046 * (1 - (abs(s[0]) / .05) ** 2) - (.0014 if abs(s[0]) < .004 else 0), .0015] for s in seam]
lower = [s - [0, .0066 * (1 - (abs(s[0]) / .05) ** 2), -.002] for s in seam]
taper = 1 - (np.abs(mx) / .052) ** 2
brow = []
for s in (-1, 1):
    pts = []
    for t in np.linspace(0, 1, 8):
        x = s * (.026 + .068 * t); y = .191 + .0135 * np.sin(np.pi * (t * .85 + .12)) - .006 * t
        pts.append(np.array([x, y, onto(x, y, .0025)]))
    brow.append(pts)


def skin(p):
    d = base(p)
    for e in EYE:
        d = carve(d, ball(p, e + [0, 0, .022],   .0405), .018)             # sockets
        for up, off, thick in ((1, .0200, .0056), (-1, -.0215, .0034)):    # eyelids, cut to an almond opening
            q = p - e
            lid = np.abs(L(q, axis=-1) - (R + .0030)) - thick * .5
            edge = up * (off + up * -.012 * (q[..., 0] / R) ** 2 - q[..., 1])
            lid = np.maximum(lid, edge); lid = np.maximum(lid, -(q[..., 2] + .006))
            d = join(d, lid, .009)
    d = join(d, cap(p, (0, .168, .142), (0, .118, .166), .0085, .0135), .022)     # bridge
    d = join(d, ball(p, (0, .1075, .1745), .0185), .012)                          # tip
    for s in (-1, 1):
        d = join(d, ell(p, (s * .0175, .1015, .1625), (.0105, .0095, .0125)), .009)
        d = carve(d, ell(p, (s * .0092, .0945, .170), (.0048, .0042, .007)), .004)  # nostrils
        # ears: rim, bowl and lobe
        c = np.array([s * .170, .112, -.022])
        ear = ell(p, c, (.017, .044, .030)); ear = join(ear, ell(p, c + [0, -.032, .006], (.012, .016, .016)), .012)
        ear = carve(ear, ell(p, c + [s * .016, .006, .006], (.013, .028, .017)), .006)
        d = join(d, ear, .010)
    d = carve(d, cap(p, (0, .084, .168), (0, .074, .165), .0035, .0035), .007)      # groove above the lip
    return d


def lips(p):
    d = chain(p, upper, .0042 * taper + .0010)
    d = join(d, chain(p, lower, .0058 * taper + .0010), .003)
    return carve(d, chain(p, [s + [0, 0, .0065] for s in seam], .0019 * np.ones(11)), .0025)


def brows(p): return np.minimum(chain(p, brow[0], np.interp(np.linspace(0, 1, 8), [0, .3, 1], [.0062, .0078, .0028])),
                                chain(p, brow[1], np.interp(np.linspace(0, 1, 8), [0, .3, 1], [.0062, .0078, .0028])))


# --- hair: a close cap, then locks combed from the parting -------------------------------------------
C = np.array([0, .215, -.012]); RAD = np.array([.165, .163, .17])


def hairline(th):
    """Lowest height of the hair by direction; 0 is the front, pi is the back."""
    return np.interp(np.abs(th), [0, .45, .85, 1.12, 1.35, 1.62, 1.95, 2.5, np.pi], [.268, .262, .240, .180, .118, .168, .100, .066, .058])


def on_head(th, y, lift):
    s = np.clip((y - C[1]) / RAD[1], -1, 1)
    n = np.array([np.sin(th) * np.sqrt(1 - s * s), s, np.cos(th) * np.sqrt(1 - s * s)])
    q = C + n * RAD
    if s < 0: q = q * [1, 1, 1] + np.array([np.sin(th) * -.006 * -s, 0, 0])
    return q + n * lift


locks = []
part = np.array([.030, .381, .010])
for i in range(150):
    th = -np.pi + 2 * np.pi * (i + rng.uniform(-.3, .3)) / 150
    front = np.exp(-(th / .85) ** 2)
    sw = 1 / (1 + np.exp((th - .50) / .10)); end_th = th - .66 * front * sw + .16 * front * (1 - sw)   # fringe swept to his right, parting on his left
    off = rng.uniform(-.003, .0045)
    end_y = hairline(end_th) + rng.uniform(-.012, .012) - rng.uniform(.0, .034) * front
    pts = []
    n = 9
    start = part + np.array([np.sin(th) * .02, 0, np.cos(th) * .02])
    for t in np.linspace(0, 1, n):
        tt = t ** .85
        a = th + (end_th - th) * t ** 1.6
        y = C[1] + RAD[1] * np.cos(np.interp(tt, [0, 1], [.10, np.arccos(np.clip((end_y - C[1]) / RAD[1], -1, 1))]))
        q = on_head(a, y, .0075 + .0075 * np.sin(np.pi * min(1, t * 1.05)) * (1 + 1.1 * front) + off)
        w = np.clip(1 - t * 4.5, 0, 1) ** 1.5
        pts.append(q * (1 - w) + (start + [0, .004, 0]) * w)
    r = np.interp(np.linspace(0, 1, n), [0, .25, .7, 1], [.006, .0105, .0105, .0018]) * rng.uniform(.85, 1.12)
    locks.append((np.array(pts), r))


def hair(p):
    q = p - C
    th = np.arctan2(q[..., 0] / RAD[0], q[..., 2] / RAD[2])
    shell = ell(p, C, RAD + .0065)
    d = np.maximum(shell, (hairline(th) + .006 - p[..., 1]) * .9)
    for pts, r in locks:
        box = np.maximum(pts.min(0) - .03 - p, p - pts.max(0) - .03).max(-1)
        near = box < 0
        if near.any():
            d[near] = join(d[near], chain(p[near], pts, r), .0030)
    return d


g = [np.linspace(LO[i], HI[i], int(N * (HI - LO)[i] / (HI - LO)[1])) for i in range(3)]
P = np.stack(np.meshgrid(*g, indexing='ij'), -1); shape = P.shape[:3]; P = P.reshape(-1, 3)


def field(p):
    s = skin(p); l = lips(p); b = brows(p); h = hair(p)
    return join(join(join(s, l, .004), b, .0035), h, .004), s, l, b, h


F = field(P)[0].reshape(shape)
v, f, _, _ = measure.marching_cubes(F, 0, spacing=[(HI - LO)[i] / (shape[i] - 1) for i in range(3)])
v = v + LO
e = .0012
n = np.stack([field(v + e * np.eye(3)[i])[0] - field(v - e * np.eye(3)[i])[0] for i in range(3)], -1)
n /= L(n, axis=1, keepdims=True)
_, s, l, b, h = field(v)

# --- colour: warm skin with blush, rosy lips, black hair with a sheen along the locks ------------------
skin_c = np.array([222, 160, 112.]); deep = np.array([178, 108, 68.]); rosy = np.array([226, 132, 100.])
col = np.tile(skin_c, (len(v), 1))


def mix(c, to, w): return c * (1 - w[:, None]) + to * w[:, None]


for sx in (-1, 1):
    col = mix(col, rosy, .55 * np.exp(-(L((v - [sx * .088, .088, .13]) / [.04, .032, .06], axis=1) ** 2)))
    col = mix(col, deep, .16 * np.exp(-(L((v - EYE[(sx + 1) // 2] - [0, .004, .03]) / [.044, .032, .05], axis=1) ** 2)))
    col = mix(col, rosy, .6 * np.exp(-(L((v - [sx * .178, .11, -.02]) / [.02, .05, .04], axis=1) ** 2)))
col = mix(col, rosy, .5 * np.exp(-(L((v - [0, .106, .185]) / [.022, .018, .03], axis=1) ** 2)))
# soft shade in the creases: how much open space lies just outside the surface
open_ = np.clip(sum(field(v + n * t)[0] / t for t in (.006, .014, .028)) / 3, 0, 1)
fine = .5 + .5 * np.sin(v[:, 0] * 900) * np.sin(v[:, 1] * 870) * np.sin(v[:, 2] * 910)
col *= (.985 + .03 * fine)[:, None]
col = mix(col, np.array([203, 120, 96.]), .85 * np.clip((.0042 - l) / .0046, 0, 1) * np.clip((s - l + .005) / .007, 0, 1))
for e_ in EYE:   # lashes along the edge of the upper lid
    q = v - e_; edge = .0200 - .012 * (q[:, 0] / R) ** 2
    w = np.exp(-((q[:, 1] - edge + .0004) / .0022) ** 2) * (q[:, 2] > .006) * (np.abs(L(q, axis=1) - R - .004) < .0075) * (np.abs(q[:, 0]) < .036)
    col = mix(col, np.array([46, 30, 26.]), np.clip(w * 1.15, 0, 1))
hair_c = np.array([40, 32, 33.]); shine = np.array([112, 100, 100.])
strand = np.zeros(len(v))
for pts, r in locks:
    dd = chain(v, pts, r); strand = np.maximum(strand, np.exp(-(np.maximum(dd, 0) / .0016) ** 2) * (r.max() / .0125))
band = np.exp(-((v[:, 1] - .315) / .032) ** 2)
hc = mix(np.tile(hair_c, (len(v), 1)), shine, .5 * strand * band + .10 * strand)
isb = np.clip((s - b + .001) / .003, 0, 1) * (b < .003); col = mix(col, np.array([52, 36, 30.]), isb)
ish = np.clip((np.minimum(s, b) - h + .0012) / .0024, 0, 1); col = col * (1 - ish[:, None]) + hc * ish[:, None]
col *= (.66 + .34 * np.clip(open_ * 1.15, 0, 1))[:, None]
rgba = np.concatenate([np.clip(col, 0, 255), np.full((len(v), 1), 255)], 1).astype('uint8')

m = trimesh.Trimesh(v, f[:, ::-1], vertex_normals=n, vertex_colors=rgba, process=False)
if m.volume < 0: m = trimesh.Trimesh(v, f, vertex_normals=n, vertex_colors=rgba, process=False)
m.export(OUT)
print('vertices', len(v), 'triangles', len(f), 'bounds', v.min(0).round(3), v.max(0).round(3))
