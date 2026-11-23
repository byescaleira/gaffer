#!/usr/bin/env python3
import ast
import importlib.util
import json
import os
import re
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(ROOT, "glass-art"))

PIECES = os.path.join(ROOT, "glass-art", "pieces")
CATALOG = os.path.join(ROOT, "..", "GafferKit/Sources/GafferResource/Assets/Media.xcassets/Illustrations")
VECTORS = os.path.join(ROOT, "..", "GafferKit/Sources/GafferResource/Assets/GlassArt")
WIDTH, HEIGHT = 1600, 1200


def load(name):
    spec = importlib.util.spec_from_file_location(name, os.path.join(PIECES, name + ".py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def render(name, destination):
    from engine import K, OX, OY, T, poly_lead, srgb
    from PIL import Image, ImageDraw, ImageFilter

    module = load(name)
    art = module.build()
    with tempfile.TemporaryDirectory() as folder:
        icon = os.path.join(folder, name + ".icon")
        os.makedirs(os.path.join(icon, "Assets"))

        def layer(layer_name, path, color, glass):
            with open(os.path.join(icon, "Assets", layer_name + ".svg"), "w") as handle:
                handle.write(
                    f'<svg width="1024" height="1024" viewBox="0 0 1024 1024" fill="none" '
                    f'xmlns="http://www.w3.org/2000/svg"><path d="{path}" fill="#000"/></svg>'
                )
            return {
                "fill-specializations": [{"value": {"solid": srgb(color)}}],
                "glass": glass,
                "image-name": layer_name + ".svg",
                "name": layer_name,
                "position": {"scale": 1, "translation-in-points": [0, 0]},
            }

        layers = []
        for index, item in list(enumerate(art.items))[::-1]:
            if item["lead"]:
                layers.append(layer(f"L{index}", " ".join(item["lead"]), poly_lead, False))
            layers.append(layer(f"P{index}", item["d"], item["c"], item["glass"]))
        glow = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
        pen = ImageDraw.Draw(glow)
        for x, y, radius, color in module.LIGHTS:
            cx, cy = T((x, y))
            size = radius * K
            pen.ellipse([cx - size, cy - size, cx + size, cy + size], fill=color)
        glow.filter(ImageFilter.GaussianBlur(70)).save(os.path.join(icon, "Assets", "Light.png"))
        light = {
            "blend-mode": "plus-lighter",
            "glass": False,
            "image-name": "Light.png",
            "name": "Light",
            "opacity": 0.6,
            "position": {"scale": 1, "translation-in-points": [0, 0]},
        }
        none = {"enabled": False, "value": 0.5}
        document = {
            "fill-specializations": [{"value": {"solid": srgb("#101018")}}],
            "groups": [
                {"layers": [light], "name": "Light", "shadow": {"kind": "none", "opacity": 0}, "translucency": none},
                {"layers": layers, "name": "Panes", "shadow": {"kind": "neutral", "opacity": 0.1}, "translucency": none},
            ],
            "supported-platforms": {"circles": ["watchOS"], "squares": "shared"},
        }
        with open(os.path.join(icon, "icon.json"), "w") as handle:
            json.dump(document, handle, indent=2)
        developer = subprocess.check_output(["xcode-select", "-p"], text=True).strip()
        tool = os.path.join(developer, "..", "Applications/Icon Composer.app/Contents/Executables/ictool")
        raw = os.path.join(folder, "raw.png")
        subprocess.run(
            [tool, icon, "--export-image", "--output-file", raw, "--platform", "iOS", "--rendition", "Default",
             "--width", "1024", "--height", "1024", "--scale", "2"],
            check=True, capture_output=True,
        )
        image = Image.open(raw).convert("RGB")
        scale = image.size[0] / 1024
        crop = (int(OX * scale), int(OY * scale), int((OX + 928) * scale), int((OY + 696) * scale))
        image = image.crop(crop).resize((WIDTH, HEIGHT), Image.LANCZOS)
    identifier = module.INFO["id"]
    if destination:
        os.makedirs(destination, exist_ok=True)
        image.save(os.path.join(destination, identifier + ".png"))
    else:
        folder = os.path.join(CATALOG, identifier + ".imageset")
        os.makedirs(folder, exist_ok=True)
        image.save(os.path.join(folder, identifier + ".jpg"), quality=88, optimize=True, progressive=True)
        with open(os.path.join(folder, "Contents.json"), "w") as handle:
            json.dump(
                {"images": [{"filename": identifier + ".jpg", "idiom": "universal"}],
                 "info": {"author": "xcode", "version": 1}},
                handle, indent=2,
            )
            handle.write("\n")
    print(identifier, len(art.items), "panes")


def vector(name):
    from engine import K, OX, OY, T

    module = load(name)
    art = module.build()

    def unit(point):
        return [round((point[0] - OX) / 928, 4), round((point[1] - OY) / 696, 4)]

    panes = []
    for item in art.items:
        pane = {"c": item["c"], "p": [unit(p) for p in item["pts"]], "w": round(item["w"] / 928, 5)}
        if item["xlead"]:
            pane["x"] = [[unit(p) for p in polygon] for polygon in item["xlead"]]
        if item["glass"]:
            pane["g"] = 1
        panes.append(pane)
    lights = []
    for x, y, radius, color in module.LIGHTS:
        lights.append(unit(T((x, y))) + [round(radius * K / 928, 4), "#%02X%02X%02X" % tuple(color[:3])])
    os.makedirs(VECTORS, exist_ok=True)
    with open(os.path.join(VECTORS, module.INFO["id"] + ".json"), "w") as handle:
        json.dump({"id": module.INFO["id"], "lights": lights, "panes": panes}, handle, separators=(",", ":"))
        handle.write("\n")


def main():
    arguments = sys.argv[1:]
    if "--vector" in arguments:
        arguments.remove("--vector")
        for name in arguments or sorted(f[:-3] for f in os.listdir(PIECES) if f.endswith(".py")):
            vector(name)
        return
    destination = None
    if "--proof" in arguments:
        at = arguments.index("--proof")
        destination = arguments[at + 1]
        del arguments[at:at + 2]
    names = arguments or sorted(f[:-3] for f in os.listdir(PIECES) if f.endswith(".py"))
    if not destination:
        os.makedirs(CATALOG, exist_ok=True)
        with open(os.path.join(CATALOG, "Contents.json"), "w") as handle:
            json.dump({"info": {"author": "xcode", "version": 1}}, handle, indent=2)
            handle.write("\n")
    for name in names:
        render(name, destination)
        if not destination:
            vector(name)


main()
