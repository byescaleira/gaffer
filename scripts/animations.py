#!/usr/bin/env python3
import json
import math
import os
import subprocess
import tempfile

W, H, FPS = 320, 180, 60
INTRO, LOOP = 45, 240
LOOP_END = INTRO + LOOP
CX, CY = W / 2, H / 2
ROOT = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(ROOT, "animations")
SWIFT = os.path.join(ROOT, "..", "GafferKit/Sources/GafferResource/GafferResourceAnimation.swift")
PREVIEW = os.path.join(ROOT, "animations-preview.html")
SYMBOL_SOURCE = os.path.join(ROOT, "symbols.swift")
SYMBOL_MAP = os.path.join(ROOT, "symbols-map.json")

# EASE is a fluid ease-in-out with a soft landing; SNAP leaves quickly; FALL accelerates like gravity.
EASE = ((0.2, 1.0), (0.4, 0.0))
SNAP = ((0.1, 1.0), (0.6, 0.0))
FALL = ((0.9, 0.7), (0.6, 0.0))
LINEAR = ((1.0, 1.0), (0.0, 0.0))
KAPPA = 0.5523

PALETTE = {
    "tint": (0xCC, 0x13, 0x4F), "cyan": (0x03, 0x7A, 0x84), "positive": (0x06, 0x7F, 0x5C),
    "warning": (0xA4, 0x5E, 0x02), "pro": (0x8C, 0x6A, 0x05), "negative": (0xBD, 0x34, 0x03),
    "ink": (0x1C, 0x1C, 0x1E), "paper": (0xFF, 0xFF, 0xFF), "neutral-2": (0xF9, 0xF9, 0xFA),
}

DARK_PALETTE = {
    "tint": (0xFF, 0x6A, 0x84), "cyan": (0x2A, 0xD5, 0xE5), "positive": (0x51, 0xDA, 0xA7),
    "warning": (0xFE, 0xA7, 0x54), "pro": (0xF9, 0xC6, 0x47), "negative": (0xFE, 0x75, 0x50),
    "neutral-2": (0x12, 0x12, 0x14),
}

GLYPHS = {}
MISSING = set()


# --- SF Symbol outlines ---------------------------------------------------------------------


def symbols_binary():
    binary = os.path.join(tempfile.gettempdir(), "gaffer-symbols")
    if not os.path.exists(binary) or os.path.getmtime(binary) < os.path.getmtime(SYMBOL_SOURCE):
        subprocess.run(["swiftc", "-O", "-o", binary, SYMBOL_SOURCE], check=True)
    return binary


def load_glyphs(weight, names):
    with tempfile.NamedTemporaryFile(suffix=".json") as handle:
        subprocess.run([symbols_binary(), weight, SYMBOL_MAP, handle.name, *sorted(names)], check=True)
        with open(handle.name) as output:
            GLYPHS.setdefault(weight, {}).update(json.load(output))


def scaled_path(part, factor):
    def points(values):
        return [[round(x * factor, 2), round(y * factor, 2)] for x, y in values]
    return {"c": part["c"], "v": points(part["v"]), "i": points(part["i"]), "o": points(part["o"])}


def symbol(name, color, height, weight="Semibold", opacity=100, position=(0, 0), rotation=0, flip=False, parts=None, fade=None):
    glyph = GLYPHS.get(weight, {}).get(name)
    if glyph is None:
        MISSING.add((weight, name))
        return group([], name)
    factor = height / glyph["h"]
    paths = [part for index, part in enumerate(glyph["paths"]) if parts is None or index in parts]
    shapes = [{"ty": "sh", "d": 1, "ks": const(scaled_path(part, factor))} for part in paths]
    scale = const([-100 if flip else 100, 100])
    return group(shapes + [fill(color, opacity), transform(position, scale=scale, rotation=const(rotation), opacity=fade)], name)


# --- Lottie primitives ----------------------------------------------------------------------


def rgb(name):
    r, g, b = PALETTE[name]
    return [r / 255, g / 255, b / 255, 1]


def const(value):
    return {"a": 0, "k": value}


def anim(frames, ease=EASE):
    keys = []
    for index, frame in enumerate(frames):
        time, value = frame[0], frame[1]
        segment = frame[2] if len(frame) > 2 else ease
        values = value if isinstance(value, list) else [value]
        key = {"t": round(time), "s": values}
        if index < len(frames) - 1:
            key["i"] = {"x": [segment[0][0]] * len(values), "y": [segment[0][1]] * len(values)}
            key["o"] = {"x": [segment[1][0]] * len(values), "y": [segment[1][1]] * len(values)}
        keys.append(key)
    return {"a": 1, "k": keys}



def fill(color, opacity=100):
    return {"ty": "fl", "c": const(rgb(color)), "o": const(opacity), "r": 1}


def transform(position=(0, 0), scale=None, rotation=None, opacity=None, anchor=(0, 0)):
    return {
        "ty": "tr", "p": position if isinstance(position, dict) else const(list(position)),
        "a": const(list(anchor)), "s": scale if scale is not None else const([100, 100]),
        "r": rotation if rotation is not None else const(0),
        "o": opacity if opacity is not None else const(100),
    }


def rect(size, radius=0, position=(0, 0)):
    return {"ty": "rc", "d": 1, "s": const(list(size)), "p": const(list(position)), "r": const(radius)}


def ellipse(diameter, position=(0, 0)):
    return {"ty": "el", "d": 1, "s": const([diameter, diameter]), "p": const(list(position))}


def group(items, name="group"):
    return {"ty": "gr", "nm": name, "it": items}


def box_path(x0, y0, x1, y1):
    return {"c": True, "v": [[x0, y0], [x1, y0], [x1, y1], [x0, y1]], "i": [[0, 0]] * 4, "o": [[0, 0]] * 4}


def pocket_path(width, height, radius, lip, dip):
    w, h, k = width / 2, height / 2, KAPPA
    vertices = [
        ((-w, -h + lip), (0, 0), (0, -lip * k)), ((-w + lip, -h), (-lip * k, 0), (0, 0)),
        ((-dip, -h), (0, 0), (0, dip * k)), ((0, -h + dip), (-dip * k, 0), (dip * k, 0)), ((dip, -h), (0, dip * k), (0, 0)),
        ((w - lip, -h), (0, 0), (lip * k, 0)), ((w, -h + lip), (0, -lip * k), (0, 0)),
        ((w, h - radius), (0, 0), (0, radius * k)), ((w - radius, h), (radius * k, 0), (0, 0)),
        ((-w + radius, h), (0, 0), (-radius * k, 0)), ((-w, h - radius), (0, radius * k), (0, 0)),
    ]
    path = {"c": True, "v": [list(v) for v, _, _ in vertices], "i": [list(i) for _, i, _ in vertices], "o": [list(o) for _, _, o in vertices]}
    return {"ty": "sh", "d": 1, "ks": const(path)}


def wipe(delay, length, size, direction="right", ease=EASE):
    w, h = size[0] / 2 + 2, size[1] / 2 + 2
    full = box_path(-w, -h, w, h)
    start = {
        "right": box_path(-w, -h, -w, h), "left": box_path(w, -h, w, h),
        "up": box_path(-w, h, w, h), "down": box_path(-w, -h, w, -h),
    }[direction]
    path = {"a": 1, "k": [
        {"t": delay, "s": [start], "i": {"x": [ease[0][0]], "y": [ease[0][1]]}, "o": {"x": [ease[1][0]], "y": [ease[1][1]]}},
        {"t": delay + length, "s": [full]},
    ]}
    return {"inv": False, "mode": "a", "pt": path, "o": const(100), "x": const(0), "nm": "wipe"}


def layer(name, shapes, position=(CX, CY), scale=None, rotation=None, opacity=None, anchor=(0, 0), mask=None):
    item = {
        "ddd": 0, "ind": 1, "ty": 4, "nm": name, "sr": 1, "ao": 0, "ip": 0, "op": LOOP_END, "st": 0, "bm": 0,
        "ks": {
            "o": opacity if opacity is not None else const(100),
            "r": rotation if rotation is not None else const(0),
            "p": position if isinstance(position, dict) else const([position[0], position[1], 0]),
            "a": const([anchor[0], anchor[1], 0]),
            "s": scale if scale is not None else const([100, 100, 100]),
        },
        "shapes": shapes,
    }
    if mask is not None:
        item["hasMask"] = True
        item["masksProperties"] = [mask]
    return item


def animation(name, layers):
    layers = list(reversed(layers))
    for index, item in enumerate(layers):
        item["ind"] = index + 1
    document = {"v": "5.9.0", "fr": FPS, "ip": 0, "op": LOOP_END, "w": W, "h": H, "nm": name, "ddd": 0, "assets": [], "layers": layers,
                "markers": [{"tm": 0, "cm": "intro", "dr": INTRO}, {"tm": INTRO, "cm": "loop", "dr": LOOP}]}
    check_loop(document)
    return document


def animated(node, path):
    if isinstance(node, dict):
        if node.get("a") == 1 and isinstance(node.get("k"), list):
            yield path, node["k"]
            return
        for key, value in node.items():
            yield from animated(value, path + [str(key)])
    elif isinstance(node, list):
        for index, value in enumerate(node):
            yield from animated(value, path + [str(index)])


def value_at(keys, frame, where):
    if frame <= keys[0]["t"]:
        return keys[0]["s"]
    if frame >= keys[-1]["t"]:
        return keys[-1]["s"]
    for key, following in zip(keys, keys[1:]):
        if key["t"] == frame:
            return key["s"]
        if key["t"] < frame < following["t"]:
            if key["s"] == following["s"]:
                return key["s"]
            raise SystemExit(f"{where}: no key at frame {frame}")


def same(first, second, turn):
    if isinstance(first, dict) and isinstance(second, dict):
        return first.keys() == second.keys() and all(same(first[key], second[key], False) for key in first)
    if isinstance(first, list) and isinstance(second, list):
        return len(first) == len(second) and all(same(a, b, turn) for a, b in zip(first, second))
    if turn:
        return abs((first - second) % 360) < 0.01 or abs((first - second) % 360 - 360) < 0.01
    return abs(first - second) < 0.01


def check_loop(document):
    for item in document["layers"]:
        for path, keys in animated(item, []):
            where = f"{document['nm']}/{item['nm']}#{item['ind']}/{'.'.join(path)}"
            start, end = value_at(keys, INTRO, where), value_at(keys, LOOP_END, where)
            if not same(start, end, path[-1] == "r"):
                raise SystemExit(f"{where}: frame {INTRO} is {start}, frame {LOOP_END} is {end}")


# --- Motion language --------------------------------------------------------------------------



def fade(delay, length=14):
    return anim([(delay, 0), (delay + length, 100)])






def icon(name, color, height, position, weight="Semibold", alpha=100, flip=False, **keys):
    return layer(color, [symbol(name, color, height, weight, alpha, flip=flip)], position=position, **keys)



def dot(color, diameter, opacity=100):
    return group([ellipse(diameter), fill(color, opacity), transform()])


# --- Loop vocabulary -------------------------------------------------------------------------


def scale(value):
    x, y = value if isinstance(value, tuple) else (value, value)
    return [x, y, 100]


def point(x, y):
    return [x, y, 0]


def cycle(keys, period=LOOP, intro=()):
    frames = [tuple(frame) for frame in intro]
    for start in range(INTRO, LOOP_END, period):
        for key in keys:
            frame = (start + key[0], *key[1:])
            if frames and frames[-1][0] == frame[0]:
                frames[-1] = frame
            else:
                frames.append(frame)
    return anim(frames)


def beat(period, at, rest, action):
    keys = []
    for time, *value in [(0, rest), (at, rest)] + [(at + offset, *value) for offset, *value in action] + [(period, rest)]:
        time = round(time)
        if keys and keys[-1][0] == time:
            keys[-1] = (time, *value)
        elif not keys or time < period or keys[-1][0] < period:
            keys.append((time, *value))
    if keys[-1][0] > period:
        raise SystemExit(f"beat runs past its period of {period} frames")
    return keys


def bounce(period, at, amount=10):
    return beat(period, at, scale(100), [
        (7, scale((100 + amount * 0.4, 100 - amount * 0.6))), (17, scale((100 - amount * 0.3, 100 + amount))),
        (27, scale((100 + amount * 0.25, 100 - amount * 0.25))), (38, scale(100))])


def hop(period, at, x, y, height=8):
    return beat(period, at, point(x, y), [(7, point(x, y + height * 0.2)), (17, point(x, y - height), FALL), (30, point(x, y))])


def sine(period, low, high, phase=0, samples=6):
    keys = []
    for index in range(samples + 1):
        time = round(index * period / samples)
        wave_value = 0.5 - 0.5 * math.cos(2 * math.pi * (time - phase) / period)
        keys.append((time, round(low + (high - low) * wave_value, 2)))
    return keys


def pulse(period, low, high, phase=0):
    return [(time, scale(value)) for time, value in sine(period, low, high, phase)]


def wiggle(period, at, angle=12):
    return beat(period, at, 0, [(6, -angle), (14, angle * 0.8), (22, -angle * 0.5), (30, angle * 0.25), (38, 0)])


def spin(turns=1):
    return [(0, 0, LINEAR), (LOOP, 360 * turns)]


def variable(period, on, off, low=25, high=100):
    return beat(period, on, low, [(8, high), (off - on, high), (off - on + 12, low)])


def pop(period, at, amount=16):
    return beat(period, at, scale(100), [(6, scale(100 + amount)), (16, scale(100))])


def replace(period, at, hold):
    outgoing = (
        beat(period, at, scale(100), [(10, scale(40)), (hold, scale(40)), (hold + 12, scale(108)), (hold + 20, scale(100))]),
        beat(period, at, 100, [(8, 0), (hold + 2, 0), (hold + 10, 100)]),
    )
    incoming = (
        beat(period, at, scale(40), [(4, scale(40)), (14, scale(112)), (22, scale(100)), (hold - 2, scale(100)), (hold + 8, scale(40))]),
        beat(period, at, 0, [(4, 0), (10, 100), (hold - 2, 100), (hold + 6, 0)]),
    )
    return outgoing, incoming


def drops(period, starts, x, top, bottoms, length=30, hold=12):
    position, opacity = [(0, point(x, top))], [(0, 0)]
    for at, bottom in zip(starts, bottoms):
        land = at + length
        position += [(at, point(x, top), FALL), (land, point(x, bottom)), (land + 7, point(x, bottom - 5)),
                     (land + 14, point(x, bottom), FALL), (land + hold + 14, point(x, bottom)), (land + hold + 15, point(x, top))]
        opacity += [(at, 0), (at + 5, 100), (land + hold, 100), (land + hold + 12, 0)]
    position.append((period, point(x, top)))
    opacity.append((period, 0))
    return position, opacity


def burst(period, at, center, angle, distance, length=34, fall=0, turns=0, start=0):
    radians = math.radians(angle)
    x, y = center[0] + math.cos(radians) * start, center[1] + math.sin(radians) * start
    out = (x + math.cos(radians) * distance, y + math.sin(radians) * distance)
    end = (out[0] + math.cos(radians) * distance * 0.2, out[1] + fall)
    rest = point(x, y)
    if fall:
        position = beat(period, at, rest, [(0, rest, SNAP), (length * 0.4, point(*out), FALL), (length, point(*end)), (length + 1, rest)])
    else:
        position = beat(period, at, rest, [(0, rest, SNAP), (length, point(*end)), (length + 1, rest)])
    grow = beat(period, at, scale(0), [(8, scale(110)), (length * 0.6, scale(100)), (length, scale(30)), (length + 1, scale(0))])
    opacity = beat(period, at, 0, [(4, 100), (length * 0.6, 100), (length, 0)])
    rotation = beat(period, at, 0, [(0, 0, LINEAR), (length, 360 * turns), (length + 1, 0)]) if turns else None
    return position, grow, opacity, rotation


def shimmer(name, height, period, at, length=40, color="neutral-2", alpha=60, parts=None):
    span = height * 0.9
    def band(x):
        slant, half = height * 0.25, height * 0.12
        return {"c": True, "v": [[x - half + slant, -span], [x + half + slant, -span], [x + half - slant, span], [x - half - slant, span]],
                "i": [[0, 0]] * 4, "o": [[0, 0]] * 4}
    keys = beat(period, at, band(-span * 1.4), [(0, band(-span * 1.4), EASE), (length, band(span * 1.4)), (length + 1, band(-span * 1.4))])
    mask = {"inv": False, "mode": "a", "pt": cycle(keys, period), "o": const(100), "x": const(0), "nm": "shimmer"}
    return layer(color, [symbol(name, color, height, opacity=alpha, parts=parts)], mask=mask)


def follow(item, leader):
    for key in ("p", "s", "r", "a"):
        item["ks"][key] = leader["ks"][key]
    return item


def ambient(points):
    layers = []
    for color, size, (x, y), period, phase in points:
        drift = [(time, point(x, y + value)) for time, value in sine(period, -3, 3, phase + period / 4)]
        layers.append(layer(color, [dot(color, size)], position=cycle(drift, period),
                            scale=cycle(pulse(period, 55, 100, phase), period, [(0, scale(0))]),
                            opacity=cycle(sine(period, 25, 60, phase), period, [(0, 0)])))
    return layers

def saw(period, phase, length, start, end):
    def at(fraction):
        return [round(a + (b - a) * fraction, 2) for a, b in zip(start, end)]
    if phase + length < period:
        return [(0, start), (phase, start, LINEAR), (phase + length, end), (phase + length + 1, start), (period, start)]
    elapsed = period - phase
    return [(0, at(elapsed / length), LINEAR), (length - elapsed, end), (length - elapsed + 1, start), (phase, start, LINEAR), (period, at(elapsed / length))]


def still(value):
    return [(0, value), (LOOP, value)]


def entering(delay):
    return [(0, scale(40)), (delay, scale(40))], [(0, 0), (delay, 0)]


def hero(name, color, height, position, **keys):
    keys.setdefault("scale", cycle(still(scale(100)), intro=[(0, scale(50)), (24, scale(106))]))
    keys.setdefault("opacity", fade(0))
    return icon(name, color, height, position, **keys)


def hand(position, length, turns, color="neutral-2", width=4):
    return layer(color, [group([rect((width, length), width / 2, (0, -length / 2 + width / 2)), fill(color), transform()])],
                 position=position, rotation=cycle(spin(turns)), opacity=fade(16, 10))


def draw_loop(at, length, size, direction="right", gone=196):
    w, h = size[0] / 2 + 2, size[1] / 2 + 2
    full = box_path(-w, -h, w, h)
    empty = {"right": box_path(-w, -h, -w, h), "up": box_path(-w, h, w, h)}[direction]
    keys = beat(LOOP, at, empty, [(0, empty, EASE), (length, full), (gone + 30 - at, full), (gone + 31 - at, empty)])
    mask = {"inv": False, "mode": "a", "pt": cycle(keys), "o": const(100), "x": const(0), "nm": "draw"}
    opacity = cycle(beat(LOOP, gone, 100, [(14, 0), (30, 0), (31, 100)]))
    return mask, opacity


def loop_bar(color, center, ratio, on, off, width=120, height=12):
    x, y = center
    track = layer("ink", [group([rect((width, height), height / 2), fill("ink", 12), transform()])], position=(x, y), opacity=fade(6))
    grow = beat(LOOP, on, scale((0, 100)), [(40, scale((ratio * 100, 100))), (off - on, scale((ratio * 100, 100))), (off - on + 20, scale((0, 100)))])
    fill_layer = layer(color, [group([rect((width, height), height / 2, (width / 2, 0)), fill(color), transform()])], position=(x - width / 2, y), scale=cycle(grow))
    return [track, fill_layer]


SLOTS = [(28, 36), (292, 30), (22, 146), (298, 150), (164, 18), (150, 166), (72, 162), (250, 18)]


def sky(colors, shift=0):
    points = []
    for index, color in enumerate(colors):
        x, y = SLOTS[(index + shift) % len(SLOTS)]
        period = 120 if index % 2 == 0 else 240
        points.append((color, 4 + (index * 3) % 4, (x, y), period, (index * 37 + shift * 11) % period))
    return ambient(points)



# --- Animations ------------------------------------------------------------------------------


def backup():
    cloud = hero("icloud.fill", "cyan", 70, (214, 64), scale=cycle(beat(LOOP, 0, scale(100), [(96, scale(100)), (104, scale(108)), (116, scale(100))]), intro=[(0, scale(50)), (24, scale(106))]))
    drive = icon("externaldrive.fill", "tint", 48, (90, 130), scale=cycle(beat(LOOP, 4, scale(100), [(6, scale(94)), (14, scale(104)), (22, scale(100))]), intro=entering(14)[0]),
                 opacity=cycle(still(100), intro=entering(14)[1]))
    arrows = []
    for index, (x, y) in enumerate([(118, 118), (136, 106), (154, 94)]):
        on = 10 + index * 20
        arrows.append(icon("arrow.up", "ink", 18, (x, y), alpha=55, rotation=const(55), opacity=cycle(variable(120, on, 84, low=15), 120, [(0, 0)]),
                           scale=cycle(pop(120, on, 20), 120, [(0, scale(40))])))
    check = icon("checkmark.circle.fill", "positive", 30, (250, 94), scale=cycle(beat(LOOP, 112, scale(0), [(10, scale(118)), (18, scale(100)), (90, scale(100)), (100, scale(0))])),
                 opacity=cycle(beat(LOOP, 112, 0, [(4, 100), (90, 100), (98, 0)])))
    return sky(["warning", "positive", "tint", "cyan", "tint", "cyan"], 1) + arrows + [drive, cloud, check]

def launch():
    float_keys = [(time, point(150, 92 + value)) for time, value in sine(120, -5, 5)]
    card = hero("creditcard.fill", "tint", 80, cycle(float_keys, 120), rotation=cycle([(time, value) for time, value in sine(120, -3, 3, 30)], 120))
    coins = []
    for index, at in enumerate([10, 90, 170]):
        x = 224 + (index - 1) * 26
        path = beat(LOOP, at, point(150, 92), [(0, point(150, 92), SNAP), (24, point(x, 30), FALL), (54, point(x, 138)), (60, point(x, 132)), (66, point(x, 138)), (67, point(150, 92))])
        coins.append(icon("dollarsign.circle.fill", "warning", 24 - index * 2, cycle(path),
                          rotation=cycle(beat(LOOP, at, 0, [(0, 0, LINEAR), (54, 360), (55, 0)])),
                          opacity=cycle(beat(LOOP, at, 0, [(4, 100), (60, 100), (66, 0)]))))
    sparkles = [icon("sparkle", "warning", size, (x, y), scale=cycle(pulse(120, 55, 100, phase), 120, [(0, scale(0))]),
                     opacity=cycle(sine(120, 45, 100, phase), 120, [(0, 0)]))
                for size, x, y, phase in [(18, 66, 46, 0), (14, 80, 138, 60), (12, 276, 60, 30)]]
    return sky(["positive", "cyan", "tint", "cyan", "tint", "warning"], 5) + coins + [card] + sparkles

def widgets():
    phone = hero("iphone", "ink", 100, (90, 90), alpha=35)
    (out_scale, out_opacity), (in_scale, in_opacity) = replace(LOOP, 120, 80)
    lock = icon("lock.fill", "ink", 26, (90, 92), alpha=55, scale=cycle(out_scale, intro=entering(20)[0]), opacity=cycle(out_opacity, intro=entering(20)[1]))
    opened = icon("lock.open.fill", "positive", 36, (90, 92), scale=cycle(in_scale), opacity=cycle(in_opacity))
    slots = [(196, 58), (262, 58), (196, 122), (262, 122)]
    blocks = []
    for index, (color, size) in enumerate([("tint", (56, 56)), ("positive", (56, 56)), ("warning", (56, 56)), ("cyan", (56, 56))]):
        on = 10 + index * 14
        start, swapped = slots[index], slots[[1, 0, 3, 2][index]]
        move_keys = beat(LOOP, 70, point(*start), [(0, point(*start), EASE), (24, point(*swapped)), (130, point(*swapped)), (154, point(*start))])
        blocks.append(layer(color, [group([rect(size, 14), fill(color), transform()])], position=cycle(move_keys),
                            opacity=cycle(variable(LOOP, on, 220, low=0), intro=[(0, 0)]), scale=cycle(pop(LOOP, on, 12), intro=[(0, scale(40))])))
    return sky(["tint", "cyan", "warning", "positive", "cyan", "tint"], 0) + [phone, lock, opened] + blocks

def done():
    center = (160, 84)
    check = layer("positive", [symbol("checkmark.circle.fill", "positive", 88)], position=center, mask=wipe(0, 30, (92, 92), "right"),
                  opacity=fade(0, 8), scale=cycle(bounce(120, 4, 8), 120, [(0, scale(70)), (30, scale(106))]))
    confetti = []
    colors = ["tint", "warning", "cyan", "tint", "cyan", "positive", "negative", "warning", "tint", "cyan"]
    for index, color in enumerate(colors):
        angle = -168 + index * 17
        distance = 58 + (index * 13) % 26
        shape = rect((6, 11), 2) if index % 2 else ellipse(7)
        position, grow, opacity, rotation = burst(120, 6, center, angle, distance, length=70, fall=50, turns=1 if index % 2 else 0, start=40)
        confetti.append(layer(color, [group([shape, fill(color), transform()])], position=cycle(position, 120), scale=cycle(grow, 120),
                              opacity=cycle(opacity, 120), rotation=cycle(rotation, 120) if rotation else None))
    corners = []
    for index, (x, y, phase) in enumerate([(74, 42, 0), (248, 46, 60), (262, 138, 30)]):
        twinkle = cycle(pulse(120, 60, 100, phase), 120, [(0, scale(0)), (20 + index * 6, scale(0))])
        corners.append(icon("sparkle", "warning", 26 - index * 6, (x, y), scale=twinkle, opacity=cycle(sine(120, 50, 100, phase), 120, [(0, 0)]),
                            rotation=cycle(spin(1), LOOP)))
    sparks = ambient([("cyan", 5, (40, 96), 120, 10), ("tint", 6, (96, 150), 240, 70), ("warning", 5, (222, 160), 120, 50),
                      ("cyan", 6, (292, 92), 240, 130), ("tint", 4, (120, 26), 120, 90), ("positive", 5, (206, 22), 240, 20)])
    return sparks + confetti + [check] + corners

def editor():
    pencil = hero("square.and.pencil", "tint", 76, (100, 88), rotation=cycle(beat(LOOP, 14, 0, [(8, -6), (50, 4), (60, 0)])))
    line_mask, line_opacity = draw_loop(20, 50, (80, 6))
    line = layer("ink", [group([rect((80, 6), 3), fill("ink", 35), transform()])], position=(108, 146), mask=line_mask, opacity=line_opacity)
    (out_scale, out_opacity), (in_scale, in_opacity) = replace(LOOP, 90, 80)
    folder = icon("folder.fill", "positive", 40, (236, 66), scale=cycle(out_scale, intro=entering(16)[0]), opacity=cycle(out_opacity, intro=entering(16)[1]))
    added = icon("folder.badge.plus", "positive", 42, (240, 66), scale=cycle(in_scale), opacity=cycle(in_opacity))
    tag = icon("tag.fill", "warning", 36, (238, 116), anchor=(0, -16), rotation=cycle(wiggle(120, 60, 14), 120),
               scale=cycle(still(scale(100)), intro=entering(26)[0]), opacity=cycle(still(100), intro=entering(26)[1]))
    tag["ks"]["p"] = const([238, 100, 0])
    return sky(["warning", "positive", "cyan", "tint", "cyan", "tint"], 0) + [line, pencil, folder, added, tag]

def privacy():
    shield = hero("shield.fill", "tint", 88, (130, 90))
    shine = follow(shimmer("shield.fill", 88, 120, 70), shield)
    (out_scale, out_opacity), (in_scale, in_opacity) = replace(LOOP, 10, 150)
    opened = icon("lock.open.fill", "neutral-2", 44, (132, 92), scale=cycle(out_scale, intro=entering(12)[0]), opacity=cycle(out_opacity, intro=entering(12)[1]))
    closed = icon("lock.fill", "neutral-2", 30, (130, 92), scale=cycle(in_scale), opacity=cycle(in_opacity))
    particles = []
    for index in range(8):
        color = ["warning", "cyan", "tint", "cyan"][index % 4]
        position, grow, opacity, _ = burst(LOOP, 30, (130, 90), index * 45, 60 + (index % 2) * 14, length=50, start=50)
        particles.append(layer(color, [dot(color, 7)], position=cycle(position), scale=cycle(grow), opacity=cycle(opacity)))
    face = icon("faceid", "ink", 40, (250, 90), alpha=50, scale=cycle(pulse(120, 96, 104), 120, entering(22)[0]), opacity=cycle(still(100), intro=entering(22)[1]))
    return sky(["positive", "warning", "cyan", "cyan", "tint", "tint"], 2) + particles + [shield, shine, opened, closed, face]

ANIMATIONS = {
    "backup": backup,
    "done": done,
    "editor": editor,
    "launch": launch,
    "privacy": privacy,
    "widgets": widgets,
}


# --- Output ----------------------------------------------------------------------------------


def build_all():
    documents = {name: animation(name, build()) for name, build in ANIMATIONS.items()}
    while MISSING:
        by_weight = {}
        for weight, name in MISSING:
            by_weight.setdefault(weight, set()).add(name)
        MISSING.clear()
        for weight, names in by_weight.items():
            load_glyphs(weight, names)
        documents = {name: animation(name, build()) for name, build in ANIMATIONS.items()}
    return documents


def write_swift(texts):
    lines = ["import Foundation", "", "public enum GafferResourceAnimation {",
             "    public static func json(named name: String) -> String? {", "        switch name {"]
    for name, text in texts.items():
        lines += [f'        case "{name}":', f'            #"{text}"#']
    lines += ["        default: nil", "        }", "    }", "}", ""]
    with open(SWIFT, "w") as handle:
        handle.write("\n".join(lines))


def write_preview(texts):
    cards = "\n".join(f'<figure><div class="stage" data-name="{name}"></div><figcaption>{name}</figcaption></figure>' for name in texts)
    data = json.dumps(texts, separators=(",", ":")).replace("</", "<\\/")
    dark = json.dumps({name: [round(channel / 255, 4) for channel in value] + [1] for name, value in DARK_PALETTE.items()}, separators=(",", ":"))
    page = f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Gaffer animations</title>
<style>
  :root {{ --bg: #F5F1EA; --fg: #1C1C1E; --card: #FFFFFF; }}
  body.dark {{ --bg: #1C1C1E; --fg: #F5F1EA; --card: #2C2C2E; }}
  body {{ margin: 0; padding: 24px; background: var(--bg); color: var(--fg); font: 14px -apple-system, system-ui, sans-serif; }}
  header {{ display: flex; gap: 16px; align-items: center; margin-bottom: 20px; }}
  button {{ font: inherit; padding: 6px 12px; border-radius: 8px; border: 1px solid currentColor; background: transparent; color: inherit; }}
  main {{ display: grid; grid-template-columns: repeat(auto-fill, minmax(260px, 1fr)); gap: 20px; }}
  figure {{ margin: 0; }}
  .stage {{ aspect-ratio: 16 / 9; background: var(--card); border-radius: 16px; overflow: hidden; }}
  figcaption {{ margin-top: 8px; font-family: ui-monospace, monospace; }}
</style>
</head>
<body>
<header><strong>Gaffer animations</strong><button id="theme">Dark</button><button id="restart">Restart</button></header>
<main>
{cards}
</main>
<script src="https://cdnjs.cloudflare.com/ajax/libs/lottie-web/5.12.2/lottie.min.js"></script>
<script>
const animations = {data};
const colors = {{ light: {{ ink: [0.11, 0.11, 0.12, 1] }}, dark: {{ ink: [0.96, 0.95, 0.92, 1], ...{dark} }} }};
let players = [];
function recolor(items, color) {{
  items.forEach((item) => {{
    if (item.ty === "fl" || item.ty === "st") item.c.k = color;
    if (item.it) recolor(item.it, color);
  }});
}}
function load() {{
  players.forEach((player) => player.destroy());
  players = [];
  const theme = document.body.classList.contains("dark") ? "dark" : "light";
  document.querySelectorAll(".stage").forEach((stage) => {{
    const data = JSON.parse(animations[stage.dataset.name]);
    data.layers.filter((item) => item.nm in colors[theme]).forEach((item) => recolor(item.shapes, colors[theme][item.nm]));
    const looped = (data.markers || []).some((marker) => marker.cm === "loop");
    const player = lottie.loadAnimation({{ container: stage, renderer: "svg", loop: !looped, autoplay: !looped, animationData: data }});
    if (looped) {{
      player.addEventListener("complete", () => {{ player.loop = true; player.playSegments([{INTRO}, {LOOP_END}], true); }});
      player.playSegments([0, {INTRO}], true);
    }}
    players.push(player);
  }});
}}
load();
document.getElementById("theme").addEventListener("click", () => {{ document.body.classList.toggle("dark"); load(); }});
document.getElementById("restart").addEventListener("click", load);
</script>
</body>
</html>
"""
    with open(PREVIEW, "w") as handle:
        handle.write(page)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    texts = {}
    for name, document in build_all().items():
        text = json.dumps(document, separators=(",", ":"))
        with open(os.path.join(OUT, name + ".json"), "w") as handle:
            handle.write(text + "\n")
        texts[name] = text
    write_swift(texts)
    write_preview(texts)
    print(f"{len(ANIMATIONS)} animations written to {os.path.abspath(OUT)}, {os.path.abspath(SWIFT)} and {os.path.abspath(PREVIEW)}")
