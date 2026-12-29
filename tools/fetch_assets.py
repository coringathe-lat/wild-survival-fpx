#!/usr/bin/env python3
"""Baixa texturas e modelos CC0 da Poly Haven para assets/ph e grava assets/manifest.json."""
import json, os, sys, urllib.request, urllib.parse

API = "https://api.polyhaven.com"
UA = "WildSurvivalFPX/0.1 (jogo de sobrevivencia Android; download de assets)"
RES = os.environ.get("ASSET_RES", "2k")
OUT = "assets/ph"
MAX_BIN = 9_000_000  # limite de geometria por modelo, para o celular aguentar

# papel -> palavras procuradas no nome do asset
TEXTURES = {
    "grass": ["forrest_ground", "forest_ground", "grass"],
    "dirt": ["brown_mud", "forest_floor", "mud", "dirt"],
    "rock": ["mossy_rock", "rock_face", "rock"],
    "sand": ["coast_sand", "sand"],
    "bark": ["pine_bark", "bark"],
    "wood": ["weathered_planks", "planks", "wood"],
}
# papel -> (palavras, quantidade)
MODELS = {
    "rock": (["boulder", "rock"], 5),
    "plant": (["fern", "shrub", "nettle", "weed", "periwinkle"], 6),
    "stump": (["stump"], 2),
    "log": (["dead_tree_trunk", "trunk", "log"], 2),
    "branch": (["branch", "root"], 2),
}

def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=180) as r:
        return r.read()

def save(url, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(get(url))

def safe(base, rel):
    path = os.path.normpath(os.path.join(base, rel))
    if not path.startswith(os.path.normpath(base) + os.sep):
        sys.exit("caminho invalido no asset: " + rel)
    return path

def candidates(index, words):
    for w in words:
        for slug in sorted(index, key=lambda s: -index[s].get("download_count", 0)):
            if w in slug:
                yield slug

def files(slug):
    return json.loads(get(f"{API}/files/{urllib.parse.quote(slug)}"))

def pick(node):
    return node.get(RES) or node.get("1k") if node else None

manifest = {"textures": {}, "models": {}}
textures = json.loads(get(API + "/assets?type=textures"))
models = json.loads(get(API + "/assets?type=models"))

for role, words in TEXTURES.items():
    for slug in candidates(textures, words):
        tree = files(slug)
        maps = {}
        for key, names in (("albedo", ["Diffuse", "diff", "col"]), ("normal", ["nor_gl"]), ("rough", ["Rough", "rough"])):
            for n in names:
                res = pick(tree.get(n))
                if res and "jpg" in res:
                    path = f"{OUT}/{slug}/{key}.jpg"
                    save(res["jpg"]["url"], path)
                    maps[key] = "res://" + path
                    break
        if "albedo" in maps:
            manifest["textures"][role] = maps
            print("textura", role, slug)
            break

used = set()
for role, (words, amount) in MODELS.items():
    manifest["models"][role] = []
    for slug in candidates(models, words):
        if len(manifest["models"][role]) >= amount:
            break
        if slug in used:
            continue
        res = pick(files(slug).get("gltf"))
        if not res:
            continue
        gltf = res["gltf"]
        include = gltf.get("include", {})
        if sum(v.get("size", 0) for k, v in include.items() if k.endswith(".bin")) > MAX_BIN:
            continue
        base = f"{OUT}/{slug}"
        main = f"{base}/{slug}.gltf"
        save(gltf["url"], main)
        for rel, info in include.items():
            save(info["url"], safe(base, rel))
        used.add(slug)
        manifest["models"][role].append("res://" + main)
        print("modelo", role, slug)

if len(manifest["textures"]) < 4 or not manifest["models"]["rock"]:
    sys.exit("ERRO: poucos assets baixados; o APK sairia sem texturas")
with open("assets/manifest.json", "w") as f:
    json.dump(manifest, f, indent=1)
