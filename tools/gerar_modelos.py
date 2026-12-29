"""Gera modelos 3D (OBJ) e materiais extras. Rodar depois de gerar_texturas.py."""
import os, json, math
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
# reaproveita as funções do gerador de texturas, sem refazer os materiais dele
src = open(os.path.join(HERE, "gerar_texturas.py"), encoding="utf-8").read()
exec(src[:src.index('stroke_material("grass"')].replace("__file__", repr(os.path.join(HERE, "gerar_texturas.py"))))
MODELS = os.path.join(HERE, "..", "models")
os.makedirs(MODELS, exist_ok=True)

# ---------- materiais extras ----------
_, edge, cell = worley(260)
big = noise(1.8)
crack = np.clip(1 - edge / 7, 0, 1)
rgb = mix((40, 40, 42), (102, 96, 90), np.clip(big * .7 + cell * .3, 0, 1)) * (1 - .4 * crack)[..., None]
save("cave", rgb, big * .8 + cell * .15 - crack * .3 + noise(1.0) * .3, 11, .55, .25)

_, edge, cell = worley(9000)
pebble = np.clip(edge / 14, 0, 1)
wet = noise(1.7)
rgb = mix((44, 32, 22), (92, 74, 54), wet)
stones = np.clip((cell - .6) * 6, 0, 1) * pebble
rgb = rgb + (mix((90, 86, 78), (156, 146, 128), cell) - rgb) * stones[..., None]
save("mud", rgb, wet * .3 + stones * .4, 6, .4, .2)

x = np.arange(N)[None, :].repeat(N, 0).astype(np.float32)
fiber = noise(1.1, 14.0, 1.0)
gap = ((x % 256) < 9).astype(np.float32)
rot = np.clip((noise(1.6) - .5) * 3, 0, 1)
rgb = mix((70, 66, 58), (146, 136, 118), np.clip(fiber * .8 + noise(1.5) * .4 - .1, 0, 1))
rgb = rgb + (np.array((48, 58, 30), np.float32) - rgb) * (rot * .6)[..., None]
rgb *= (1 - .7 * gap)[..., None]
save("oldwood", rgb, fiber * .3 - gap * .6, 6, .9)

marks = np.clip((noise(1.4, 1.0, 9.0) - .7) * 7, 0, 1)
peel = noise(1.6, 2.0, 1.0)
rgb = mix((168, 164, 150), (222, 218, 204), peel)
rgb = rgb + (np.array((42, 36, 30), np.float32) - rgb) * marks[..., None]
save("birch", rgb, peel * .3 - marks * .4, 5, .8)

# ---------- modelos ----------
rng = np.random.default_rng(7)

def write_obj(name, verts, uvs, normals, faces):
    with open(os.path.join(MODELS, name + ".obj"), "w") as f:
        for v in verts: f.write("v %.5f %.5f %.5f\n" % tuple(v))
        for t in uvs: f.write("vt %.5f %.5f\n" % tuple(t))
        for n in normals: f.write("vn %.4f %.4f %.4f\n" % tuple(n))
        for tri in faces:
            f.write("f " + " ".join(f"{i+1}/{i+1}/{i+1}" for i in tri) + "\n")

def icosphere(level):
    t = (1 + 5 ** .5) / 2
    v = [(-1,t,0),(1,t,0),(-1,-t,0),(1,-t,0),(0,-1,t),(0,1,t),(0,-1,-t),(0,1,-t),(t,0,-1),(t,0,1),(-t,0,-1),(-t,0,1)]
    v = [np.array(p, float) / np.linalg.norm(p) for p in v]
    f = [(0,11,5),(0,5,1),(0,1,7),(0,7,10),(0,10,11),(1,5,9),(5,11,4),(11,10,2),(10,7,6),(7,1,8),
         (3,9,4),(3,4,2),(3,2,6),(3,6,8),(3,8,9),(4,9,5),(2,4,11),(6,2,10),(8,6,7),(9,8,1)]
    for _ in range(level):
        cache, nf = {}, []
        def mid(a, b):
            k = (min(a, b), max(a, b))
            if k not in cache:
                m = v[a] + v[b]; v.append(m / np.linalg.norm(m)); cache[k] = len(v) - 1
            return cache[k]
        for a, b, c in f:
            ab, bc, ca = mid(a, b), mid(b, c), mid(c, a)
            nf += [(a,ab,ca),(b,bc,ab),(c,ca,bc),(ab,bc,ca)]
        f = nf
    return np.array(v), f

# rochas: esfera deformada por planos de corte e ruído
for i in range(8):
    v, f = icosphere(4)
    for _ in range(22):
        n = rng.normal(size=3); n /= np.linalg.norm(n)
        limit = .62 + rng.random() * .3
        over = np.maximum(v @ n - limit, 0)
        v = v - np.outer(over * .9, n)
    bump = np.zeros(len(v))
    for freq, amp in ((2.3, .12), (5.1, .06), (11.0, .025), (23.0, .01)):
        for _ in range(3):
            d = rng.normal(size=3); d /= np.linalg.norm(d)
            bump += amp / 1.7 * np.sin(v @ d * freq * 2 + rng.random() * 6.28)
    v = v * (1 + bump)[:, None] * np.array((1.0, .62 + rng.random() * .3, .8 + rng.random() * .3))
    normals = np.zeros_like(v)
    for a, b, c in f:
        nn = np.cross(v[b] - v[a], v[c] - v[a])
        normals[a] += nn; normals[b] += nn; normals[c] += nn
    normals /= np.linalg.norm(normals, axis=1, keepdims=True)
    uv = np.stack([v[:, 0], v[:, 2]], 1)
    v[:, 1] -= v[:, 1].min() + .15
    write_obj(f"rock{i}", v, uv, normals, f)

# árvores: tronco e galhos como tubos; folhas como cartões nas pontas
def tube(data, points, radii, sides=8):
    verts, uvs, normals, faces = data
    base = len(verts)
    length = 0.0
    for k, (p, r) in enumerate(zip(points, radii)):
        d = points[min(k + 1, len(points) - 1)] - points[max(k - 1, 0)]
        d /= np.linalg.norm(d)
        a = np.cross(d, (1, 0, 0) if abs(d[0]) < .9 else (0, 0, 1)); a /= np.linalg.norm(a)
        b = np.cross(d, a)
        if k: length += np.linalg.norm(p - points[k - 1])
        for s in range(sides + 1):
            ang = s / sides * math.tau
            n = a * math.cos(ang) + b * math.sin(ang)
            verts.append(p + n * r); normals.append(n); uvs.append((s / sides * 2, length * .7))
    row = sides + 1
    for k in range(len(points) - 1):
        for s in range(sides):
            i = base + k * row + s
            faces.append((i, i + 1, i + row)); faces.append((i + 1, i + row + 1, i + row))

def cards(data, center, size, count):
    verts, uvs, normals, faces = data
    for _ in range(count):
        c = center + rng.normal(size=3) * size * .55
        u = rng.normal(size=3); u /= np.linalg.norm(u)
        w = np.cross(u, rng.normal(size=3)); w /= np.linalg.norm(w)
        s = size * (.55 + rng.random() * .35)
        base = len(verts)
        out = c - center + np.array((0, .8, 0)); out /= np.linalg.norm(out)
        for (a, b), t in zip(((-1,-1),(1,-1),(1,1),(-1,1)), ((0,0),(1,0),(1,1),(0,1))):
            verts.append(c + u * a * s + w * b * s); uvs.append(t); normals.append(out)
        faces.append((base, base + 1, base + 2)); faces.append((base, base + 2, base + 3))

for i in range(6):
    wood, leaf = ([], [], [], []), ([], [], [], [])
    height = 6.0
    lean = rng.normal(size=2) * .25
    trunk = [np.array((lean[0] * t * t + rng.normal() * .04, height * t, lean[1] * t * t + rng.normal() * .04)) for t in np.linspace(0, 1, 9)]
    radii = [.3 * (1 - t) ** .8 + .05 for t in np.linspace(0, 1, 9)]
    radii[0] *= 1.45
    tube(wood, trunk, radii, 10)
    for b in range(11):
        k = 3 + int(rng.random() * 5)
        start = trunk[k]
        ang = b * 2.4 + rng.random()
        L = (1.0 + rng.random() * 1.3) * (1.25 - k / 10)
        d = np.array((math.cos(ang), .35 + rng.random() * .5, math.sin(ang)))
        pts = [start, start + d * L * .5 + rng.normal(size=3) * .12, start + d * L + np.array((0, .2, 0))]
        tube(wood, pts, [radii[k] * .55, radii[k] * .3, .02], 6)
        cards(leaf, pts[2], .75, 9)
        cards(leaf, pts[1], .55, 3)
    cards(leaf, trunk[-1], .95, 16)
    write_obj(f"tree{i}_wood", *wood)
    write_obj(f"tree{i}_leaves", *leaf)

manifest = json.load(open(os.path.join(OUT, "manifest.json")))
for n in ["cave", "mud", "oldwood", "birch"]:
    manifest["textures"][n] = {"albedo": f"res://textures/{n}_cor.png", "normal": f"res://textures/{n}_normal.png",
                               "rough": f"res://textures/{n}_rugosidade.png"}
json.dump(manifest, open(os.path.join(OUT, "manifest.json"), "w"), indent=1)
