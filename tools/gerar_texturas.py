import numpy as np, json, os, sys
from PIL import Image, ImageDraw
from scipy.spatial import cKDTree
N = 2048
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "textures")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(2026)

def noise(beta, sx=1.0, sy=1.0):
    """ruído fractal sem emendas (síntese espectral)"""
    fx = np.fft.fftfreq(N) * N * sx
    fy = np.fft.rfftfreq(N) * N * sy
    f = np.sqrt(fx[:, None] ** 2 + fy[None, :] ** 2); f[0, 0] = 1
    s = (rng.normal(size=f.shape) + 1j * rng.normal(size=f.shape)) / f ** beta
    s[0, 0] = 0
    a = np.fft.irfft2(s, s=(N, N))
    lo, hi = np.percentile(a, [1, 99])
    return np.clip((a - lo) / (hi - lo), 0, 1).astype(np.float32)

def worley(n):
    pts = rng.random((n, 2)) * N
    g = np.arange(N)
    yy, xx = np.meshgrid(g, g, indexing="ij")
    wx = (xx + (noise(1.8) - .5) * 60) % N
    wy = (yy + (noise(1.8) - .5) * 60) % N
    d, i = cKDTree(pts, boxsize=N).query(np.stack([wx % N, wy % N], -1).reshape(-1, 2), k=2)
    return (d[:, 0].reshape(N, N).astype(np.float32), (d[:, 1] - d[:, 0]).reshape(N, N).astype(np.float32),
            rng.random(n).astype(np.float32)[i[:, 0]].reshape(N, N))

def mix(a, b, t):
    a = np.array(a, np.float32); b = np.array(b, np.float32)
    return a + (b - a) * t[..., None]

def strokes(img, height, count, length, width, colors, angle=None, spread=3.14):
    d, h = ImageDraw.Draw(img), ImageDraw.Draw(height)
    for _ in range(count):
        x, y = rng.random(2) * N
        a = rng.random() * 6.283 if angle is None else angle + (rng.random() - .5) * spread
        L = length * (0.5 + rng.random())
        dx, dy = np.cos(a) * L, np.sin(a) * L
        c = colors[rng.integers(len(colors))]
        v = int(rng.integers(-18, 19))
        c = tuple(int(np.clip(k + v, 0, 255)) for k in c)
        lvl = int(rng.integers(90, 255))
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                x0, y0 = x + ox, y + oy
                if max(x0, x0 + dx) < -10 or min(x0, x0 + dx) > N + 10 or max(y0, y0 + dy) < -10 or min(y0, y0 + dy) > N + 10:
                    continue
                d.line([x0, y0, x0 + dx, y0 + dy], fill=c, width=width)
                h.line([x0, y0, x0 + dx, y0 + dy], fill=lvl, width=width)

def save(name, rgb, height, strength, rough_base, rough_var=0.12):
    grain = noise(0.35)
    rgb = np.clip(rgb * (0.86 + 0.28 * grain[..., None]), 0, 255)
    height = height + (grain - .5) * 0.04
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.dstack([-dx, dy, np.ones_like(dx)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    rough = np.clip(rough_base + (noise(1.0) - .5) * rough_var * 2, 0, 1)
    Image.fromarray(rgb.astype(np.uint8)).save(f"{OUT}/{name}_cor.png")
    Image.fromarray(((n * .5 + .5) * 255).astype(np.uint8)).save(f"{OUT}/{name}_normal.png")
    Image.fromarray((rough * 255).astype(np.uint8)).save(f"{OUT}/{name}_rugosidade.png")
    print(name, flush=True)

def stroke_material(name, base_a, base_b, layers, strength, rough):
    base = mix(base_a, base_b, noise(1.6))
    img = Image.fromarray(base.astype(np.uint8))
    h = Image.fromarray((noise(1.4) * 90).astype(np.uint8))
    for args in layers:
        strokes(img, h, *args)
    save(name, np.asarray(img, np.float32), np.asarray(h, np.float32) / 255, strength, rough)

stroke_material("grass", (38, 48, 20), (70, 64, 34), [
    (9000, 28, 4, [(96, 82, 46), (120, 104, 62)]),
    (42000, 36, 4, [(52, 82, 28), (70, 104, 34), (92, 118, 44), (44, 70, 24)])], 5, .9)
stroke_material("dirt", (62, 44, 29), (104, 80, 54), [
    (2500, 40, 5, [(70, 50, 30), (130, 100, 66)]),
    (7000, 6, 9, [(120, 108, 92), (84, 70, 56), (50, 38, 28)])], 4, .92)
stroke_material("fur", (105, 78, 52), (140, 112, 80), [
    (60000, 34, 3, [(96, 68, 44), (150, 118, 82), (176, 150, 112), (70, 50, 34)], 1.5708, .7)], 2.5, .95)
stroke_material("leaves", (30, 40, 14), (58, 56, 22), [
    (16000, 34, 14, [(56, 84, 26), (84, 100, 34), (118, 96, 36), (44, 66, 20)])], 4, .85)

# rocha: blocos irregulares, fissuras e musgo
_, edge, cell = worley(150)
big, fine = noise(1.7), noise(1.0)
crack = np.clip(1 - edge / 9, 0, 1) * np.clip(noise(1.5) * 2 - .5, 0, 1)
h = big * .7 + fine * .3 + cell * .12 - crack * .25
rgb = mix((74, 72, 68), (142, 138, 128), np.clip(big * .6 + fine * .3 + cell * .25 - .1, 0, 1))
rgb *= (1 - .45 * crack)[..., None]
moss = np.clip((noise(1.6) - .55) * 4, 0, 1) * np.clip(noise(.8) * 1.5, 0, 1)
rgb = rgb + (np.array((62, 82, 32), np.float32) - rgb) * (moss * .85)[..., None]
save("rock", rgb, h + moss * .08, 9, .85)

rip = noise(1.3, 1.0, 3.0)
_, _, cell = worley(30000)
save("sand", mix((142, 122, 88), (192, 170, 128), np.clip(rip * .6 + cell * .4, 0, 1)), rip * .4 + cell * .08, 5, .95)

# casca: sulcos verticais
ridge = noise(1.5, 6.0, 1.0)
_, edge, cell = worley(500)
groove = np.clip(1 - np.abs(ridge - .5) * 5, 0, 1)
h = ridge * .3 - groove * .6 + noise(1.0, 3, 1) * .3
rgb = mix((88, 66, 46), (138, 112, 84), noise(1.2, 4, 1)) * (1 - .6 * groove)[..., None]
save("bark", rgb, h, 7, .95)

# tábuas com veios e frestas
x = np.arange(N)[None, :].repeat(N, 0).astype(np.float32)
y = x.T
plank = (y // 256).astype(int)
tone = rng.random(8).astype(np.float32)[plank]
grain = np.sin((y + noise(1.8, 1, 8) * 220) * 0.19) * .5 + .5
fiber = noise(1.1, 1.0, 14.0)
gap = ((y % 256) < 7).astype(np.float32)
end = (np.abs((x + plank * 613) % 1024) < 6).astype(np.float32)
gap = np.maximum(gap, end)
rgb = mix((84, 58, 36), (150, 112, 72), np.clip(grain * .35 + fiber * .5 + tone * .35 - .1, 0, 1)) * (1 - .7 * gap)[..., None]
save("wood", rgb, grain * .12 + fiber * .15 - gap * .6, 6, .75)

# tecido trançado
wx = np.sin(x * np.pi * 2 / 16) * .5 + .5
wy = np.sin(y * np.pi * 2 / 16) * .5 + .5
chk = (((x // 8) + (y // 8)) % 2).astype(np.float32)
weave = wx * chk + wy * (1 - chk)
stain = noise(1.7)
save("cloth", mix((42, 58, 36), (96, 108, 72), np.clip(weave * .5 + stain * .6 - .1, 0, 1)), weave * .25 + noise(2.0) * .5, 4, .95)

# ramo de folhas com transparência (copas das árvores)
img = Image.new("RGBA", (1024, 1024), (50, 80, 28, 0))
d = ImageDraw.Draw(img)
for _ in range(420):
    r, a = np.sqrt(rng.random()) * 440, rng.random() * 6.283
    cx, cy = 512 + np.cos(a) * r, 512 + np.sin(a) * r
    ang, L = rng.random() * 6.283, 34 + rng.random() * 30
    u, v = np.array((np.cos(ang), np.sin(ang))), np.array((-np.sin(ang), np.cos(ang)))
    c = np.array((cx, cy))
    pts = [c + u * L * np.cos(t) + v * L * .45 * np.sin(t) for t in np.linspace(0, 6.283, 20)]
    k = int(rng.integers(-20, 25))
    d.polygon([tuple(p) for p in pts], fill=(58 + k, 96 + k, 34 + k // 2, 255))
    d.line([tuple(c - u * L), tuple(c + u * L)], fill=(100 + k, 130 + k, 60, 255), width=3)
img.save(f"{OUT}/foliage_cor.png")

m = {"textures": {n: {"albedo": f"res://textures/{n}_cor.png", "normal": f"res://textures/{n}_normal.png",
     "rough": f"res://textures/{n}_rugosidade.png"} for n in ["grass","dirt","rock","sand","bark","wood","cloth","fur","leaves"]}}
json.dump(m, open(f"{OUT}/manifest.json", "w"), indent=1)

sheet = Image.new("RGB", (2000, 800), "black")
for i, n in enumerate(["grass","dirt","rock","sand","bark","wood","cloth","fur","leaves","foliage"]):
    im = Image.open(f"{OUT}/{n}_cor.png").convert("RGBA")
    if n != "foliage": im = im.crop((0, 0, 1024, 1024))
    bg = Image.new("RGBA", im.size, (10, 10, 10, 255)); bg.alpha_composite(im)
    sheet.paste(bg.convert("RGB").resize((400, 400)), ((i % 5) * 400, (i // 5) * 400))
sheet.save(sys.argv[1]) if len(sys.argv) > 1 else None
