#!/usr/bin/env python3
"""Paints the fancy bowls into assets/wraps/fancy. Needs numpy, scipy, Pillow.

Every pattern is worked out on a ball, not on a flat sheet, so it has no seam
and does not bunch up on the flat faces. A design can have a second picture,
NAME_glow, which the bowl lights up from inside.
"""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.spatial import cKDTree

OUT = Path(__file__).resolve().parent.parent / "assets" / "wraps" / "fancy"
W, H = 1024, 512
_v, _u = np.meshgrid((np.arange(H) + 0.5) / H, (np.arange(W) + 0.5) / W, indexing="ij")
TH, PH = _v * np.pi, _u * 2 * np.pi
P = np.stack([np.sin(TH) * np.cos(PH), np.sin(TH) * np.sin(PH), np.cos(TH)], -1)
Z = P[..., 2]


def hexa(c):
    c = c.lstrip("#")
    return np.array([int(c[i : i + 2], 16) / 255 for i in (0, 2, 4)])


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return a + (b - a) * np.asarray(t)[..., None]


def ramp(x, stops):
    x = np.clip(x, 0, 1)
    at = [s[0] for s in stops]
    cs = np.array([hexa(s[1]) for s in stops])
    return np.stack([np.interp(x, at, cs[:, i]) for i in range(3)], -1)


def noise(p, seed=0):
    """Smooth noise in space, about -1 to 1."""
    i = np.floor(p).astype(np.int64)
    f = p - i
    w = f * f * f * (f * (f * 6 - 15) + 10)
    total = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                h = (i[..., 0] + dx) * 374761393 + (i[..., 1] + dy) * 668265263 + (i[..., 2] + dz) * 2147483647 + seed * 1274126177
                h = (h ^ (h >> 13)) * 1274126177 & 0xFFFFFFFF
                h = (h ^ (h >> 16)) & 0xFFFF
                a, b = h / 65535 * 2 * np.pi, ((h * 40503) & 0xFFFF) / 65535 * 2 - 1
                s = np.sqrt(1 - b * b)
                g = (f[..., 0] - dx) * s * np.cos(a) + (f[..., 1] - dy) * s * np.sin(a) + (f[..., 2] - dz) * b
                k = (w[..., 0] if dx else 1 - w[..., 0]) * (w[..., 1] if dy else 1 - w[..., 1]) * (w[..., 2] if dz else 1 - w[..., 2])
                total = total + g * k
    return total * 1.5


def fbm(p, seed=0, octaves=5):
    out, amp = 0, 0.5
    for o in range(octaves):
        out = out + noise(p * 2**o, seed + o) * amp
        amp *= 0.5
    return out


def warp(p, by, scale, seed):
    return p + by * np.stack([fbm(p * scale, seed + 10 * k, 3) for k in range(3)], -1)


def even(n):
    """Points spread evenly over a ball: nearly perfect hexagons."""
    i = np.arange(n) + 0.5
    t, a = np.arccos(1 - 2 * i / n), np.pi * (1 + 5**0.5) * i
    return np.stack([np.sin(t) * np.cos(a), np.sin(t) * np.sin(a), np.cos(t)], -1)


def loose(n, seed, tries=12):
    """Points spread at random but never bunched."""
    rng = np.random.default_rng(seed)
    got = []
    for _ in range(n):
        c = rng.normal(size=(tries, 3))
        c /= np.linalg.norm(c, axis=1, keepdims=True)
        got.append(c[0] if not got else c[np.argmax(np.min(np.linalg.norm(c[:, None] - np.array(got)[None], axis=-1), 1))])
    return np.array(got)


def cells(points, p=P):
    d, i = cKDTree(points).query(p.reshape(-1, 3), k=3)
    return d.reshape(H, W, 3), i.reshape(H, W, 3)


def edge(points, p=P):
    """Distance to the line between two cells, and which cell."""
    d, i = cells(points, p)
    a, b = points[i[..., 0]], points[i[..., 1]]
    return (d[..., 1] ** 2 - d[..., 0] ** 2) / (2 * np.linalg.norm(a - b, axis=-1) + 1e-9), i[..., 0], d


def local(points, seed, p=P):
    """Each spot seen from its nearest point: how far, and which way round."""
    rng = np.random.default_rng(seed)
    d, i = cells(points, p)
    c = points[i[..., 0]]
    up = np.where(np.abs(points[:, 2:]) < 0.9, [[0, 0, 1.0]], [[1.0, 0, 0]])
    e1 = np.cross(points, up)
    e1 /= np.linalg.norm(e1, axis=1, keepdims=True)
    e2 = np.cross(points, e1)
    q = p - c
    x, y = np.sum(q * e1[i[..., 0]], -1), np.sum(q * e2[i[..., 0]], -1)
    return np.hypot(x, y), np.arctan2(y, x) + rng.random(len(points))[i[..., 0]] * 6.283, i[..., 0]


def scales(rows, around):
    """Overlapping scales. Gives how far down the scale you are, how far across
    it, and a number for each one."""
    best = np.full((H, W), np.inf)
    down, across, ident = np.zeros((H, W)), np.zeros((H, W)), np.zeros((H, W))
    t = TH / np.pi * rows
    for back in (1, 0, -1):
        r = np.floor(t) - back
        mid = (r + 0.5) / rows * np.pi
        n = np.maximum(5, np.round(around * np.sin(np.clip(mid, 0.05, np.pi - 0.05))))
        shift = (r % 2) * 0.5
        c = PH / (2 * np.pi) * n + shift
        k = np.floor(c)
        x = (c - k - 0.5) * 2
        y = (t - r) / 1.0
        r2 = np.hypot(x * 0.98, np.maximum(y - 0.85, 0) * 1.25 + np.minimum(y - 0.85, 0) * 0.2)
        inside = (r2 < 1) & (y > 0) & (y < 1.75)
        order = np.where(inside, r, np.inf)
        take = order < best
        best = np.where(take, order, best)
        down, across = np.where(take, y / 1.7, down), np.where(take, np.hypot(x, np.maximum(y - 0.85, 0) * 1.25), across)
        ident = np.where(take, r * 131 + np.mod(k, n), ident)
    rnd = np.mod(np.sin(ident * 12.9898) * 43758.5453, 1)
    return down, across, rnd


def blur(a, r):
    wide = np.concatenate([a[:, -64:], a, a[:, :64]], 1)
    im = Image.fromarray((np.clip(wide, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))
    return (np.asarray(im) / 255.0)[:, 64:-64]


WHITE = np.ones(3)


def blossom():
    base = ramp(0.5 + fbm(P * 1.6, 3) * 0.9, [(0, "#8E2A5E"), (0.5, "#C8457F"), (1, "#E97FA8")])
    for n, seed, size in ((46, 5, 0.205), (70, 9, 0.120)):
        r, a, i = local(loose(n, seed), seed)
        shape = size * (0.62 + 0.38 * np.abs(np.cos(a * 2.5)) ** 0.6)
        on = step(0.006, -0.004, r - shape)
        tone = mix(hexa("#FF9DBE"), hexa("#FFF3F7"), step(0.0, 0.8, r / size))
        base = mix(base * (1 - 0.30 * step(0.03, 0, np.abs(r - shape - 0.012)))[..., None], tone, on)
        base = mix(base, hexa("#E0487C"), on * step(0.05, 0.0, np.abs(np.sin(a * 2.5)) * r / size) * 0.5)
        base = mix(base, hexa("#FFC63A"), step(0.004, -0.002, r - size * 0.20))
    return base, None


def leopard():
    p = warp(P, 0.10, 2.5, 4)
    pts = loose(210, 8)
    r, a, i = local(pts, 8, p)
    rnd = np.random.default_rng(3).random(len(pts))[i]
    size = 0.085 + 0.030 * rnd
    wob = noise(P * 9, 6) * 0.020
    ring = step(0.020, 0.010, np.abs(r + wob - size)) * step(-0.55, -0.35, np.sin(a * (2 + (rnd * 2).astype(int)) + rnd * 9))
    base = ramp(0.5 + fbm(P * 2, 1) * 0.8, [(0, "#C8812F"), (0.5, "#E8A94C"), (1, "#F8D08A")])
    base = mix(base, hexa("#A85F20"), step(0.0, -0.03, r + wob - size) * 0.75)
    base = mix(base, hexa("#1C0F08"), ring)
    d, _ = cells(loose(520, 21))
    return mix(base, hexa("#1C0F08"), step(0.024, 0.014, d[..., 0]) * (r > size + 0.05)), None


def stripes(seed, count, thick):
    q = warp(P, 0.34, 1.5, seed)
    q = q / np.linalg.norm(q, axis=-1, keepdims=True)
    line = -np.cos(np.arccos(np.clip(q[..., 2], -1, 1)) * count + 1.7 * (noise(q * 1.8, seed + 4)))
    return step(thick - 0.07, thick + 0.07, line + 0.35 * noise(P * 3.2, seed + 7))


def zebra():
    on = stripes(5, 14, 0.02)
    return mix(ramp(0.5 + fbm(P * 2, 2), [(0, "#DAD6CC"), (1, "#FFFEF8")]), hexa("#0E0D12"), on), None


def tiger():
    on = stripes(11, 15, 0.24)
    base = ramp(0.5 + 0.35 * P[..., 1] + fbm(P * 2.5, 3) * 0.6, [(0, "#FFD9A0"), (0.35, "#FFA02C"), (1, "#D9480F")])
    return mix(base, hexa("#170A06"), on), None


def honeycomb():
    e, i, _ = edge(even(190))
    rnd = np.random.default_rng(2).random(190)[i]
    cell = ramp(step(0.0, 0.10, e) * 0.65 + rnd * 0.35, [(0, "#B85A06"), (0.5, "#F59A12"), (1, "#FFD558")])
    shine = step(0.05, 0.0, np.abs(noise(P * 5, 3) - 0.1)) * 0.25 * step(0.02, 0.05, e)
    line = step(0.016, 0.010, e)
    return mix(mix(cell, WHITE, shine), hexa("#5A2A05"), line), cell * (0.30 * step(0.03, 0.09, e) * (rnd > 0.55))[..., None]


def watermelon():
    q = PH + 0.20 * noise(P * 4, 3) + 0.10 * noise(P * 11, 5)
    band = np.cos(q * 9) + 0.5 * noise(P * 7, 8)
    skin = mix(hexa("#7CCB4B"), hexa("#14592B"), step(-0.05, 0.25, band))
    skin = mix(skin, hexa("#B5E27E"), step(0.06, 0.0, np.abs(band + 0.75)) * 0.5)
    r = np.sin(TH)
    flesh = ramp(r / 0.74, [(0, "#FF4B5C"), (0.75, "#F0314A"), (1, "#FF7A80")])
    flesh = flesh * (1 + 0.10 * noise(P * 22, 4))[..., None]
    a = np.mod(PH / (2 * np.pi) * 10, 1) - 0.5
    seed = np.hypot(a * r * 1.55, (r - 0.46) * 0.62)
    flesh = mix(flesh, hexa("#1B0B0B"), step(0.050, 0.040, seed))
    b = np.mod(PH / (2 * np.pi) * 6 + 0.25, 1) - 0.5
    flesh = mix(flesh, hexa("#1B0B0B"), step(0.040, 0.032, np.hypot(b * r * 1.2, (r - 0.24) * 0.62)))
    out = mix(skin, hexa("#E9F7C8"), step(0.84, 0.82, r))
    return mix(out, flesh, step(0.755, 0.735, r)), None


def koi():
    down, across, rnd = scales(15, 27)
    patch = fbm(P * 1.5, 12)
    base = ramp(0.30 + 0.45 * across + 0.25 * rnd, [(0, "#043B4D"), (0.5, "#0E8C95"), (1, "#63E0CF")])
    gold = ramp(0.25 + 0.5 * across + 0.25 * rnd, [(0, "#A64A06"), (0.5, "#FF9A1F"), (1, "#FFE08A")])
    out = mix(base, gold, step(0.02, 0.07, patch))
    out = out * (0.45 + 0.55 * step(0.35, 0.70, down))[..., None]
    return mix(out, hexa("#FFF1C4"), step(0.84, 0.95, across) * 0.75), None


def candy():
    s = np.sin(PH * 6 + 9 * (TH - np.pi / 2))
    out = mix(hexa("#FFF7F4"), hexa("#E5172F"), step(-0.08, 0.08, s))
    thin = step(0.10, 0.05, np.abs(np.sin(PH * 6 + 9 * (TH - np.pi / 2) + 1.57)) )
    out = mix(out, hexa("#FF8FA0"), thin * (s < 0))
    return out * (0.90 + 0.10 * np.cos(PH * 12 + 18 * TH))[..., None], None


def harlequin():
    a, b = PH / np.pi * 7, TH / np.pi * 7
    p, q = a + b, a - b
    i, j = np.floor(p), np.floor(q)
    which = np.mod(i + 2 * j, 4)
    tones = np.array([hexa(c) for c in ("#6A1FB0", "#12A37F", "#F2B21B", "#D81E5B")])
    fp, fq = np.abs(p - i - 0.5), np.abs(q - j - 0.5)
    edge_ = 0.5 - np.maximum(fp, fq)
    out = tones[which.astype(int)] * (0.72 + 0.5 * step(0, 0.5, edge_))[..., None]
    out = mix(out, hexa("#FFE6A3"), step(0.055, 0.035, edge_))
    return mix(out, hexa("#FFFFFF"), step(0.12, 0.06, np.hypot(0.5 - fp, 0.5 - fq))), None


def glass():
    pts = loose(150, 31, 7)
    e, i, d = edge(pts, warp(P, 0.05, 3, 2))
    hue = np.array([hexa(c) for c in ("#E8193C", "#FF8A00", "#FFD21F", "#16B364", "#0FA3E0", "#3B3BEB", "#A21CE0", "#FF4FA0")])
    rng = np.random.default_rng(6)
    tone = hue[rng.integers(0, 8, len(pts))[i]] * (0.72 + 0.45 * rng.random(len(pts))[i])[..., None]
    tone = tone * (0.86 + 0.28 * fbm(P * 7, 4) + 0.25 * step(0.02, 0.10, e))[..., None]
    lead = step(0.017, 0.010, e)
    return mix(tone, hexa("#14131C"), lead), np.clip(tone, 0, 1) * (0.42 * step(0.012, 0.05, e))[..., None]


def circuit():
    big = 2
    im = Image.new("L", (W * big, H * big), 0)
    pads = Image.new("L", im.size, 0)
    d, e = ImageDraw.Draw(im), ImageDraw.Draw(pads)
    rng = np.random.default_rng(14)
    g = 32 * big // 2
    gw, gh = W * big // g, H * big // g
    used = set()
    for _ in range(300):
        x, y = int(rng.integers(0, gw)), int(rng.integers(3, gh - 3))
        if (x, y) in used:
            continue
        way = int(rng.integers(0, 8))
        path = [(x, y)]
        used.add((x, y))
        for _s in range(int(rng.integers(3, 11))):
            if rng.random() < 0.28:
                way = (way + int(rng.choice([-1, 1]))) % 8
            nx, ny = path[-1][0] + (1, 1, 0, -1, -1, -1, 0, 1)[way], path[-1][1] + (0, 1, 1, 1, 0, -1, -1, -1)[way]
            if (nx % gw, ny) in used or ny < 2 or ny > gh - 3:
                break
            used.add((nx % gw, ny))
            path.append((nx, ny))
        if len(path) < 3:
            continue
        for off in (-gw, 0, gw):
            pts = [((px + off) * g, py * g) for px, py in path]
            d.line(pts, fill=255, width=3 * big)
            for q in (pts[0], pts[-1]):
                e.ellipse([q[0] - 6 * big, q[1] - 6 * big, q[0] + 6 * big, q[1] + 6 * big], fill=255)
                e.ellipse([q[0] - 2.4 * big, q[1] - 2.4 * big, q[0] + 2.4 * big, q[1] + 2.4 * big], fill=0)
    line = np.asarray(im.resize((W, H), Image.LANCZOS)) / 255.0
    pad = np.asarray(pads.resize((W, H), Image.LANCZOS)) / 255.0
    base = ramp(0.5 + fbm(P * 3, 2), [(0, "#03190F"), (1, "#0A3D26")])
    out = mix(mix(base, hexa("#25D98A"), line), hexa("#FFD36B"), pad)
    hum = blur(line, 5)
    return out, line[..., None] * hexa("#28FFA0") + pad[..., None] * hexa("#FFC04A") * 0.9 + hum[..., None] * hexa("#06A35C") * 0.5


def neon():
    la = np.abs(np.mod(PH / (2 * np.pi) * 24 + 0.5, 1) - 0.5) / 24 * 2 * np.pi * np.maximum(np.sin(TH), 0.12)
    lb = np.abs(np.mod(TH / np.pi * 13 + 0.5, 1) - 0.5) / 13 * np.pi
    near = np.minimum(la, lb)
    sky = ramp(_v, [(0, "#FF2E97"), (0.28, "#5B1390"), (0.5, "#14063A"), (0.72, "#103A8A"), (1, "#18D4F0")])
    tint = ramp(_v, [(0, "#FFE45C"), (0.35, "#FF3DB0"), (0.65, "#8A5BFF"), (1, "#3DF5FF")])
    line, halo = step(0.016, 0.008, near), np.exp(-near * 26)
    return mix(sky * 0.62, tint, np.clip(line + halo * 0.35, 0, 1)), tint * (line + halo * 0.45)[..., None]


def deepsea():
    base = ramp(0.5 + fbm(warp(P, 0.3, 1.5, 2) * 1.7, 5) * 1.1, [(0, "#010B1F"), (0.5, "#04304F"), (1, "#07697C")])
    glow = np.zeros((H, W, 3))
    for n, seed, size, tint in ((700, 4, 0.011, "#4FF5E0"), (260, 7, 0.018, "#3FA8FF"), (60, 9, 0.026, "#C070FF")):
        d, _ = cells(loose(n, seed, 2))
        keep = step(-0.05, 0.25, noise(P * 2.4, seed))
        glow += (np.exp(-((d[..., 0] / size) ** 2)) * keep)[..., None] * hexa(tint)
    r, a, i = local(loose(15, 41), 41)
    bell = np.exp(-(((r - 0.15) / 0.012) ** 2)) + 0.5 * np.exp(-(((r - 0.09) / 0.010) ** 2))
    arms = np.exp(-((np.sin(a * 6 + r * 20) / 0.16) ** 2)) * step(0.15, 0.13, r) * step(0.01, 0.05, r) * 0.55
    glow += (bell + arms + 0.25 * np.exp(-((r / 0.10) ** 2)))[..., None] * mix(hexa("#FF5FC4"), hexa("#59F0FF"), (i % 2).astype(float))
    return np.clip(base + glow * 0.75, 0, 1), np.clip(glow, 0, 1)


def aurora():
    q = warp(P, 0.35, 1.3, 9)
    sheet = np.sin(q[..., 0] * 8 + 2.6 * noise(q * 1.6, 3))
    ray = 0.55 + 0.45 * noise(np.stack([np.cos(PH) * 9, np.sin(PH) * 9, Z * 0.8], -1), 4)
    light = np.clip(step(0.15, 0.95, sheet) * ray * 1.35, 0, 1)
    tint = ramp(0.5 + 0.55 * noise(P * 1.5, 7), [(0, "#14F195"), (0.45, "#20E3C2"), (0.7, "#5D7BFF"), (1, "#D44BFF")])
    night = ramp(0.5 + 0.5 * fbm(P * 2, 1), [(0, "#030824"), (1, "#0B1F52")])
    star, _ = cells(loose(900, 3, 1))
    s = np.exp(-((star[..., 0] / 0.0055) ** 2))
    return np.clip(night + tint * (light * 0.9)[..., None] + s[..., None] * 0.9, 0, 1), np.clip(tint * light[..., None] + s[..., None] * 0.5, 0, 1)


def damascus():
    f = fbm(warp(P, 0.55, 1.6, 3) * 1.5, 6, 4)
    line = 0.5 + 0.5 * np.sin(f * 62)
    out = ramp(line, [(0, "#23272F"), (0.35, "#59616E"), (0.6, "#A4ADBA"), (1, "#EEF3FA")])
    return out * (0.92 + 0.16 * noise(P * 30, 2))[..., None], None


def filigree():
    base = ramp(0.5 + fbm(P * 2, 4) * 0.7, [(0, "#060B2E"), (1, "#14246B")])
    r, a, i = local(even(42), 17)
    size = 0.285
    curl = np.abs(np.sin(a * 2.5 + 15 * r)) * r
    gold = step(0.020, 0.010, curl) * step(size, size - 0.02, r) * step(0.03, 0.05, r)
    gold = np.maximum(gold, step(0.009, 0.004, np.abs(r - 0.215 - 0.020 * np.cos(a * 10))))
    gold = np.maximum(gold, step(0.030, 0.024, r))
    gold = np.maximum(gold, step(0.007, 0.003, np.abs(r - 0.045)))
    e, _, _ = edge(even(42))
    gold = np.maximum(gold, step(0.010, 0.005, np.abs(e - 0.012)))
    tone = ramp(0.5 + noise(P * 8, 3) * 0.8, [(0, "#B97A18"), (0.5, "#F4C04A"), (1, "#FFF0B0")])
    return mix(base, tone, gold), None


def kintsugi():
    p = warp(P, 0.20, 2.2, 8)
    e, i, _ = edge(loose(34, 12, 4), p)
    wide = 0.010 + 0.010 * step(-0.3, 0.5, noise(P * 3, 2))
    gold = step(wide, wide - 0.006, e)
    glaze = ramp(0.5 + fbm(P * 2.4, 5) * 0.9, [(0, "#06070C"), (0.6, "#12182A"), (1, "#26365C")])
    tone = ramp(0.55 + noise(P * 14, 6), [(0, "#A8640E"), (0.5, "#F0B232"), (1, "#FFF2B8")])
    d, _ = cells(loose(420, 4, 1))
    fleck = step(0.011, 0.006, d[..., 0]) * step(0.05, 0.3, noise(P * 2.2, 11))
    return mix(mix(glaze, tone, fleck * 0.8), tone, gold), None


def storm():
    cloud = ramp(0.5 + fbm(warp(P, 0.5, 1.4, 3) * 1.9, 2) * 1.2, [(0, "#070816"), (0.45, "#1D2145"), (0.8, "#4A4F86"), (1, "#8A8FC4")])
    glow = np.zeros((H, W))
    for seed, scale, thin, gate in ((5, 1.5, 0.012, 0.0), (9, 2.6, 0.010, 0.08), (15, 4.2, 0.010, 0.16)):
        n = fbm(warp(P, 0.18, 4, seed) * scale, seed, 5)
        keep = step(gate - 0.05, gate + 0.10, noise(P * 1.7, seed + 2))
        glow = np.maximum(glow, np.exp(-((n / thin) ** 2)) * keep)
    halo = blur(glow, 9)
    light = glow[..., None] * hexa("#F2ECFF") + halo[..., None] * hexa("#7A5CFF") * 1.3
    return np.clip(cloud + light, 0, 1), np.clip(light, 0, 1)


def hsv(h, s, v):
    k = np.mod(np.stack([h * 6 + 5, h * 6 + 3, h * 6 + 1], -1), 6)
    return v[..., None] * (1 - s[..., None] * np.clip(np.minimum(k, 4 - k), 0, 1))


def opal():
    e, i, _ = edge(loose(420, 9, 3), warp(P, 0.10, 3, 2))
    rnd = np.random.default_rng(4).random(420)[i]
    hue = np.mod(0.36 + 0.85 * fbm(P * 1.2, 3) + rnd * 0.30, 1)
    fire = hsv(hue, 0.35 + 0.45 * rnd, np.full_like(hue, 1.0))
    milk = ramp(0.5 + fbm(P * 2, 8), [(0, "#B8D8E8"), (1, "#FFF6FA")])
    k = step(0.0, 0.035, e) * step(0.15, 0.85, rnd + 0.4 * noise(P * 3, 5))
    return mix(milk, fire, k * 0.85), fire * (k * 0.28)[..., None]


def peacock():
    down, across, rnd = scales(8, 15)
    barb = 0.86 + 0.14 * np.sin(down * 90 + across * 30)
    out = ramp(np.clip(across, 0, 1), [(0, "#0A3A2A"), (0.5, "#0E7D55"), (0.85, "#6BBF3A"), (1, "#C9C24A")]) * barb[..., None]
    r = across + np.abs(down - 0.74) * 1.35
    for size, tone in ((0.62, "#C98A1E"), (0.50, "#1FC7A8"), (0.37, "#1449D8"), (0.20, "#0A0F3C")):
        out = mix(out, hexa(tone), step(size + 0.03, size - 0.03, r))
    out = out * (0.45 + 0.55 * step(0.35, 0.60, down))[..., None]
    return out, ramp(r, [(0, "#0A0F3C"), (0.3, "#1E63FF"), (0.45, "#1FFFD0"), (0.6, "#000000")]) * 0.45


def molten():
    p = warp(P, 0.22, 2.4, 6)
    e, i, _ = edge(loose(75, 19, 4), p)
    e2, _, _ = edge(loose(330, 23, 3), p)
    heat = np.exp(-((e / 0.020) ** 2)) + 0.55 * np.exp(-((e2 / 0.008) ** 2)) * step(0.10, 0.0, e)
    halo = np.exp(-e * 22) * 0.55
    rock = ramp(0.5 + fbm(P * 6, 3) * 1.0, [(0, "#0B0708"), (1, "#3A2624")])
    fire = ramp(np.clip(heat, 0, 1), [(0, "#4A0500"), (0.35, "#E02B00"), (0.7, "#FF8A00"), (1, "#FFF0A0")])
    light = fire * np.clip(heat + halo, 0, 1)[..., None]
    return np.clip(rock * (1 - np.clip(heat, 0, 1))[..., None] + light, 0, 1), np.clip(light, 0, 1)


def dragon():
    down, across, rnd = scales(13, 22)
    body = ramp(0.15 + 0.55 * across + 0.30 * rnd, [(0, "#1A0206"), (0.5, "#7E0A16"), (1, "#E0262E")])
    body = body * (0.35 + 0.65 * step(0.35, 0.75, down))[..., None]
    rim = step(0.82, 0.95, across)
    out = mix(body, hexa("#FFC24A"), rim)
    ember = step(0.60, 0.42, down) * step(-0.05, 0.3, noise(P * 2.3, 3))
    light = ember[..., None] * hexa("#FF5A0A") + (rim * 0.35)[..., None] * hexa("#FF9A2A")
    return np.clip(out + ember[..., None] * hexa("#FF4A08") * 0.8, 0, 1), np.clip(light, 0, 1)


def diamond():
    pts = loose(130, 27, 5)
    e, i, d = edge(pts)
    rng = np.random.default_rng(8)
    tilt = rng.normal(size=(130, 3))
    shade = np.sum((P - pts[i]) * tilt[i], -1) * 3.2 + rng.random(130)[i]
    out = ramp(0.15 + 0.75 * np.clip(shade, 0, 1), [(0, "#4D8FC9"), (0.35, "#A9DBF7"), (0.7, "#EAF8FF"), (1, "#FFFFFF")])
    hue = hsv(np.mod(rng.random(130)[i] + P[..., 0] * 0.4, 1), np.full((H, W), 0.55), np.ones((H, W)))
    out = mix(out, hue, 0.22 * (rng.random(130)[i] > 0.55))
    line = step(0.010, 0.003, e)
    v = d[..., 2] - d[..., 0]
    spark = np.exp(-((v / 0.020) ** 2))
    return mix(out, WHITE, np.clip(line + spark, 0, 1)), np.clip(line * 0.35 + spark, 0, 1)[..., None] * hexa("#DFF4FF")


def phoenix():
    down, across, rnd = scales(8, 17)
    barb = np.abs(np.sin(down * 34 - across * 16))
    t = np.clip(1.15 - 0.95 * down + 0.22 * rnd - 0.10 * barb, 0, 1)
    out = ramp(t, [(0, "#3A0210"), (0.3, "#B40D18"), (0.58, "#FF5A0C"), (0.82, "#FFC02A"), (1, "#FFF6B8")])
    quill = step(0.05, 0.02, across) * step(0.95, 0.7, down)
    out = mix(out, hexa("#FFF0A8"), quill * 0.8)
    rim = step(0.86, 0.98, across)
    out = out * (1 - 0.55 * rim)[..., None]
    light = out * (step(0.35, 0.90, t) * 0.95)[..., None]
    return out, np.clip(light, 0, 1)


def solar():
    q = warp(warp(P, 0.35, 1.8, 4), 0.20, 4.5, 8)
    a = 1 - np.abs(fbm(q * 2.2, 2, 5)) * 3.4
    b = 1 - np.abs(fbm(q * 5.0, 9, 4)) * 3.4
    heat = np.clip(0.60 * np.clip(a, 0, 1) ** 1.6 + 0.45 * np.clip(b, 0, 1) ** 2, 0, 1)
    spot = step(0.20, 0.42, fbm(P * 1.5, 21))
    heat = heat * (1 - 0.75 * spot)
    out = ramp(heat, [(0, "#5A0A00"), (0.3, "#D43A00"), (0.6, "#FF9A0A"), (0.85, "#FFE24A"), (1, "#FFFCE0")])
    return out, out * (0.30 + 0.70 * heat)[..., None]


def starfall():
    night = ramp(0.5 + fbm(warp(P, 0.5, 1.2, 3) * 1.5, 5) * 1.15, [(0, "#02031A"), (0.45, "#0F1650"), (0.75, "#3B1E8C"), (1, "#8A3FC8")])
    d, i = cells(loose(1300, 2, 1))
    size = 0.0035 + 0.0055 * np.random.default_rng(1).random(1300)[i[..., 0]] ** 3
    light = np.exp(-((d[..., 0] / size) ** 2))[..., None] * hexa("#EAF1FF")
    rng = np.random.default_rng(33)
    for c in loose(22, 33):
        way = np.cross(c, rng.normal(size=3))
        way /= np.linalg.norm(way)
        long = rng.uniform(0.35, 0.75)
        along = np.arctan2(P @ way, P @ c) / long
        off = np.abs(P @ np.cross(c, way))
        tail = step(0, 1, along) * (along <= 1) * np.exp(-((off / (0.002 + 0.011 * np.clip(along, 0, 1) ** 2)) ** 2)) * (P @ c > -0.2)
        head = np.exp(-(np.linalg.norm(P - (c * np.cos(long) + way * np.sin(long)), axis=-1) / 0.020) ** 2)
        tint = hexa(["#8FE9FF", "#FFD98A", "#FF9AE0"][rng.integers(0, 3)])
        light = light + tail[..., None] * tint * 0.85 + head[..., None] * WHITE
    return np.clip(night + light, 0, 1), np.clip(light, 0, 1)


ALL = [blossom, leopard, zebra, tiger, honeycomb, watermelon, koi, candy, harlequin, glass, circuit, neon, deepsea, aurora, damascus, filigree, kintsugi, storm, opal, peacock, molten, dragon, diamond, phoenix, solar, starfall]


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    only = sys.argv[1:]
    for make in ALL:
        if only and make.__name__ not in only:
            continue
        paint, glow = make()
        Image.fromarray((np.clip(paint, 0, 1) * 255).astype(np.uint8)).save(OUT / f"{make.__name__}.webp", quality=90, method=6)
        if glow is not None:
            Image.fromarray((np.clip(glow, 0, 1) * 255).astype(np.uint8)).resize((W // 2, H // 2), Image.LANCZOS).save(OUT / f"{make.__name__}_glow.webp", quality=88, method=6)
        print(make.__name__, flush=True)


if __name__ == "__main__":
    main()
