"""Modela animais e personagem como superfícies contínuas e pinta a pelagem. Saída: models/criaturas e textures/criaturas."""
import os, json
import numpy as np
from skimage.measure import marching_cubes
from PIL import Image
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
MODELS = os.path.join(ROOT, "models", "criaturas")
TEX = os.path.join(ROOT, "textures", "criaturas")
os.makedirs(MODELS, exist_ok=True); os.makedirs(TEX, exist_ok=True)
rng = np.random.default_rng(11)

# ---- formas (distância com sinal) ----
def cone(a, b, ra, rb):
    """segmento de raio variável: ((x,y,z) a, b, raio em a, raio em b)"""
    a, b = np.array(a, float), np.array(b, float)
    def f(p):
        ab = b - a
        t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
        return np.linalg.norm(p - a - t[..., None] * ab, axis=-1) - (ra + (rb - ra) * t)
    return f, np.minimum(a - ra, b - rb), np.maximum(a + ra, b + rb)

def ball(c, r):
    c, r = np.array(c, float), np.array(r if hasattr(r, "__len__") else (r, r, r), float)
    def f(p):
        k = np.linalg.norm((p - c) / r, axis=-1)
        return (k - 1.0) * r.min()
    return f, c - r, c + r

def mesh(name, shapes, smooth, res, uv_box=None, origin=(0, 0, 0), bumps=0.0):
    lo = np.min([s[1] for s in shapes], 0) - smooth - res * 2
    hi = np.max([s[2] for s in shapes], 0) + smooth + res * 2
    axes = [np.arange(lo[i], hi[i] + res, res) for i in range(3)]
    p = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
    d = None
    for f, _, _ in shapes:
        v = f(p)
        if d is None:
            d = v
        else:
            h = np.clip(0.5 + 0.5 * (v - d) / smooth, 0, 1)
            d = v + (d - v) * h - smooth * h * (1 - h)
    if bumps:
        d = d + bumps * np.sin(p[..., 0] * 70) * np.sin(p[..., 1] * 53) * np.sin(p[..., 2] * 61)
    verts, faces, normals, _ = marching_cubes(d, 0.0, spacing=(res, res, res))
    verts += lo
    grad = np.stack(np.gradient(d), -1)
    idx = np.clip(np.round((verts - lo) / res).astype(int), 0, np.array(d.shape) - 1)
    normals = grad[idx[:, 0], idx[:, 1], idx[:, 2]]
    normals /= np.linalg.norm(normals, axis=1, keepdims=True) + 1e-9
    face_n = np.cross(verts[faces[:, 1]] - verts[faces[:, 0]], verts[faces[:, 2]] - verts[faces[:, 0]])
    if np.mean(np.sum(face_n * normals[faces[:, 0]], 1)) < 0:
        faces = faces[:, ::-1]
    if uv_box:
        (z0, z1), (y0, y1) = uv_box
        uv = np.stack([(verts[:, 2] - z0) / (z1 - z0), (verts[:, 1] - y0) / (y1 - y0)], 1)
    else:
        uv = np.stack([verts[:, 0] + verts[:, 2], verts[:, 1]], 1) * 3
    out = verts - np.array(origin, float)
    with open(os.path.join(MODELS, name + ".obj"), "w") as fh:
        for v in out: fh.write("v %.4f %.4f %.4f\n" % tuple(v))
        for t in uv: fh.write("vt %.4f %.4f\n" % tuple(t))
        for n in normals: fh.write("vn %.3f %.3f %.3f\n" % tuple(n))
        for a, b, c in faces + 1:
            fh.write(f"f {a}/{a}/{a} {b}/{b}/{b} {c}/{c}/{c}\n")
    return len(faces)

def noise(n, sx, sy):
    f = np.sqrt((np.fft.fftfreq(n)[:, None] * n * sy) ** 2 + (np.fft.rfftfreq(n)[None, :] * n * sx) ** 2); f[0, 0] = 1
    s = (rng.normal(size=f.shape) + 1j * rng.normal(size=f.shape)) / f ** 1.2
    s[0, 0] = 0
    a = np.fft.irfft2(s, s=(n, n))
    return (a - a.mean()) / a.std()

def coat(name, box, back, side, belly, belly_line, patches=()):
    """pelagem vista de lado: u = comprimento (frente à esquerda), v = altura"""
    n = 1024
    (z0, z1), (y0, y1) = box
    z = z0 + (np.arange(n) + .5) / n * (z1 - z0)
    y = y1 - (np.arange(n) + .5) / n * (y1 - y0)
    Z, Y = np.meshgrid(z, y)
    wob = noise(n, 1, 1) * (y1 - y0) * .012
    img = np.zeros((n, n, 3)) + np.array(side, float)
    def blend(color, t):
        nonlocal img
        img = img + (np.array(color, float) - img) * np.clip(t, 0, 1)[..., None]
    h = y1 - y0
    blend(back, (Y + wob - (belly_line + h * .28)) / (h * .12))
    blend(belly, np.minimum((belly_line - Y + wob) / (h * .06), (Y - belly_line + h * .1) / (h * .05)))
    # pernas escurecem em direção aos cascos
    blend(np.array(side) * .55, (belly_line * .7 - Y) / (h * .2))
    for color, cz, cy, rz, ry in patches:
        d = np.sqrt(((Z - cz) / rz) ** 2 + ((Y + wob - cy) / ry) ** 2)
        blend(color, (1.15 - d) * 4)
    hair = noise(n, 9, 1.6)
    img *= (1 + hair * .16 + noise(n, 2, 2) * .08)[..., None]
    Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).save(os.path.join(TEX, name + "_cor.png"))
    dx = np.roll(hair, -1, 1) - np.roll(hair, 1, 1); dy = np.roll(hair, -1, 0) - np.roll(hair, 1, 0)
    nm = np.dstack([-dx * .35, dy * .35, np.ones_like(dx)]); nm /= np.linalg.norm(nm, axis=2, keepdims=True)
    Image.fromarray(((nm * .5 + .5) * 255).astype(np.uint8)).save(os.path.join(TEX, name + "_normal.png"))

meta = {}

def quadruped(name, L, H, body_r, chest_r, neck, head_len, head_r, snout_r, leg_r, ear, tail, colors, antlers=False, patches=()):
    """animal de frente para -Z; H = altura do quadril"""
    front, rear = -L / 2, L / 2
    hy = H
    head = np.array((0, hy + neck[1], front - neck[0]))
    nose = head + np.array((0, -head_r * .45, -head_len))
    shapes = [
        cone((0, hy + body_r * .1, front * .55), (0, hy + body_r * .05, rear * .6), chest_r, body_r),
        ball((0, hy + body_r * .15, rear * .62), (body_r * .95, body_r * 1.02, body_r * 1.1)),
        ball((0, hy - chest_r * .05, front * .6), (chest_r * .9, chest_r * 1.08, chest_r)),
        cone((0, hy + chest_r * .35, front * .7), head, chest_r * .55, head_r * .72),
        ball(head, (head_r, head_r, head_r * 1.15)),
        cone(head + (0, -head_r * .2, -head_r * .4), nose, head_r * .68, snout_r),
    ]
    for s in (-1, 1):
        base = head + np.array((s * head_r * .6, head_r * .65, head_r * .25))
        shapes.append(cone(base, base + np.array((s * ear[0] * .45, ear[0], ear[0] * .2)), ear[1], ear[1] * .15))
    t0 = np.array((0, hy + body_r * .45, rear * .95))
    shapes.append(cone(t0, t0 + np.array((0, tail[1], tail[0])), tail[2], tail[3]))
    legs = {}
    hips = {}
    for tag, z in (("frente", front * .62), ("tras", rear * .66)):
        x = chest_r * .55
        hip = np.array((x, hy - body_r * .25, z))
        length = hip[1]
        back = 1 if tag == "tras" else 0
        knee = np.array((x, length * .52, z + back * L * .12 - (1 - back) * L * .015))
        ankle = np.array((x, length * .2, z + back * L * .11))
        foot = np.array((x, leg_r * .75, z + back * L * .07 - leg_r * .5))
        legs[tag] = [cone(hip + (0, body_r * .2, 0), knee, leg_r * (2.6 if back else 2.0), leg_r),
                     cone(knee, ankle, leg_r, leg_r * .68), cone(ankle, foot, leg_r * .68, leg_r * .62),
                     ball(foot + (0, -leg_r * .15, -leg_r * .35), (leg_r * .85, leg_r * .75, leg_r * 1.25))]
        hips[tag] = hip
    every = shapes + legs["frente"] + legs["tras"]
    lo = np.min([s[1] for s in every], 0); hi = np.max([s[2] for s in every], 0)
    box = ((float(lo[2]) - .02, float(hi[2]) + .02), (-.02, float(hi[1]) + .02))
    res = float(max(hi - lo)) / 68
    mesh(name + "_corpo", shapes, body_r * .35, res, box)
    for tag in legs:
        mesh(name + "_perna_" + tag, legs[tag], leg_r * .9, max(leg_r / 3.2, res * .6), box, origin=hips[tag])
    coat(name, box, colors[0], colors[1], colors[2], hy - body_r * .45, patches(box, hy, body_r, front, rear, head) if callable(patches) else patches)
    info = {"quadril": {k: [float(v) for v in hips[k]] for k in hips},
            "olho": [float(head_r * .78), float(head[1] + head_r * .28), float(head[2] - head_r * .72)], "olho_r": float(head_r * .15),
            "focinho": [0.0, float(nose[1] + snout_r * .25), float(nose[2] - snout_r * .7)], "focinho_r": float(snout_r * .55)}
    if antlers:
        parts = []
        for s in (-1, 1):
            a = head + np.array((s * head_r * .4, head_r * .8, 0))
            b = a + np.array((s * .13, .2, .06)); c = b + np.array((s * .08, .2, -.06))
            parts += [cone(a, b, .026, .019), cone(b, c, .019, .006), cone(a + (b - a) * .45, a + (b - a) * .45 + np.array((0, .12, -.12)), .016, .005),
                      cone(b, b + np.array((s * .02, .14, .09)), .015, .005)]
        mesh(name + "_galhada", parts, .008, .006)
    meta[name] = info

deer_patches = lambda box, hy, r, front, rear, head: [((232, 222, 198), rear * 1.02, hy + r * .15, r * .7, r * .75),
    ((214, 198, 168), head[2] - .2, head[1] - .08, .11, .06)]
quadruped("veado", 1.15, .92, .23, .24, (.34, .52), .24, .105, .045, .036, (.17, .045), (.1, -.02, .055, .02),
          ((92, 58, 34), (146, 100, 60), (208, 188, 154)), True, deer_patches)
quadruped("coelho", .3, .17, .11, .085, (.06, .13), .065, .065, .022, .018, (.14, .025), (.04, .02, .045, .035),
          ((104, 90, 72), (148, 130, 106), (222, 214, 198)))
quadruped("esquilo", .22, .12, .06, .052, (.05, .09), .055, .043, .013, .012, (.045, .014), (.12, .2, .03, .055),
          ((108, 50, 22), (164, 86, 36), (230, 206, 172)))
quadruped("lobo", .92, .66, .185, .215, (.3, .24), .24, .115, .042, .04, (.12, .05), (.3, -.28, .075, .03),
          ((50, 50, 54), (116, 112, 106), (188, 182, 170)))
quadruped("urso", 1.15, .72, .39, .42, (.34, .14), .2, .19, .085, .1, (.08, .065), (.06, -.04, .07, .04),
          ((44, 28, 18), (74, 48, 30), (92, 64, 42)))

# ave
body = [ball((0, 0, 0), (.085, .08, .15)), ball((0, .06, -.14), .055), cone((0, .06, -.18), (0, .045, -.25), .022, .004),
        cone((0, 0, .1), (0, .02, .3), .045, .012)]
mesh("ave_corpo", body, .03, .012, ((-.27, .32), (-.1, .13)))
mesh("ave_asa", [ball((.13, 0, 0), (.15, .012, .075)), ball((.27, 0, .025), (.11, .008, .045))], .03, .011, ((-.1, .1), (-.02, .02)))
coat("ave", ((-.27, .32), (-.1, .13)), (30, 34, 48), (62, 74, 104), (196, 130, 80), -.02, [((225, 170, 40), -.22, .05, .045, .025)])

# personagem (pés em y=0, olhando para -Z); cada peça com origem na articulação
mesh("h_torso", [ball((0, .02, 0), (.15, .11, .11)), cone((0, .05, 0), (0, .4, -.005), .125, .155), ball((0, .42, 0), (.205, .13, .125)),
     cone((-.19, .47, 0), (.19, .47, 0), .072, .072), cone((0, .5, 0), (0, .6, 0), .075, .058)], .05, .009, bumps=.0022)
mesh("h_cabeca", [ball((0, .11, .008), (.094, .112, .104)), ball((0, .062, -.035), (.068, .058, .07)), cone((0, .11, -.1), (0, .075, -.122), .012, .018),
     ball((-.097, .095, .012), (.016, .032, .022)), ball((.097, .095, .012), (.016, .032, .022)), cone((0, -.02, .01), (0, .06, .012), .052, .055)], .02, .006)
mesh("h_cabelo", [ball((0, .148, .022), (.104, .09, .112)), ball((0, .105, .062), (.096, .085, .07))], .02, .006, bumps=.004)
mesh("h_braco", [cone((0, 0, 0), (0, -.29, 0), .064, .048), ball((0, -.02, 0), .068)], .03, .007, bumps=.0018)
mesh("h_antebraco", [cone((0, 0, 0), (0, -.23, -.01), .05, .036), ball((0, -.225, -.01), (.042, .022, .042))], .02, .006, bumps=.0015)
hand = [ball((0, -.275, -.012), (.024, .045, .04))]
for i in range(4):
    z = -.04 + i * .019
    hand.append(cone((0, -.3, z), (-.004, -.355 + abs(i - 1.5) * .006, z - .006), .011, .008))
hand.append(cone((0, -.255, -.035), (-.008, -.3, -.068), .014, .009))
mesh("h_mao", hand, .008, .004)
mesh("h_coxa", [cone((0, 0, 0), (0, -.43, 0), .092, .062), ball((0, -.04, .01), .094)], .03, .008, bumps=.0018)
mesh("h_canela", [cone((0, 0, 0), (0, -.34, .005), .064, .047), ball((0, -.1, .022), (.052, .1, .052))], .03, .007, bumps=.0015)
mesh("h_bota", [cone((0, -.31, 0), (0, -.42, 0), .058, .058), ball((0, -.437, -.055), (.062, .045, .125)), cone((0, -.46, .03), (0, -.46, -.13), .03, .03)], .025, .006)
json.dump(meta, open(os.path.join(MODELS, "info.json"), "w"), indent=1)
