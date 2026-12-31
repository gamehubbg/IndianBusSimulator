#!/usr/bin/env python3
"""Generate lightweight, royalty-free procedural WAV audio and PNG textures
for Indian Bus Simulator (optimized for low/mid-end PCs including i7-2600S).
Uses only Python standard library (zero external dependencies).
"""
import math
import os
import random
import struct
import wave
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOUNDS_DIR = os.path.join(ROOT, "assets", "sounds")
TEX_DIR = os.path.join(ROOT, "assets", "textures")
UI_DIR = os.path.join(ROOT, "assets", "ui")

for d in (SOUNDS_DIR, TEX_DIR, UI_DIR):
    os.makedirs(d, exist_ok=True)


def write_wav(path, samples, sample_rate=22050):
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        data = bytearray()
        for s in samples:
            val = max(-1.0, min(1.0, s))
            data += struct.pack("<h", int(val * 32767))
        wf.writeframes(bytes(data))


def write_png(path, width, height, pixels_rgba):
    """pixels_rgba: bytes of length width * height * 4."""
    def chunk(ctype, cdata):
        c = ctype + cdata
        return struct.pack("!I", len(cdata)) + c + struct.pack("!I", zlib.crc32(c) & 0xFFFFFFFF)

    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)
        raw.extend(pixels_rgba[y * stride:(y + 1) * stride])

    ihdr = struct.pack("!IIBBBBB", width, height, 8, 6, 0, 0, 0)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n")
        f.write(chunk(b"IHDR", ihdr))
        f.write(chunk(b"IDAT", zlib.compress(bytes(raw), 6)))
        f.write(chunk(b"IEND", b""))


def gen_sounds():
    sr = 22050
    rng = random.Random(42)

    # 1. Diesel engine loop (deep heavy idle/rumble)
    dur = 2.0
    n = int(sr * dur)
    samples = []
    for i in range(n):
        t = i / sr
        f0 = 38.0
        s = (
            0.35 * math.sin(2 * math.pi * f0 * t)
            + 0.25 * math.sin(2 * math.pi * f0 * 2.0 * t + 0.4)
            + 0.16 * math.sin(2 * math.pi * f0 * 3.0 * t + 1.0)
            + 0.08 * math.sin(2 * math.pi * f0 * 4.0 * t)
            + 0.08 * (math.sin(2 * math.pi * 12.0 * t) * 0.5 + 0.5) * (rng.uniform(-1, 1) * 0.6)
        )
        samples.append(s * 0.65)
    write_wav(os.path.join(SOUNDS_DIR, "engine_diesel.wav"), samples, sr)

    # 2. Indian dual-tone pressure horn
    dur = 1.0
    n = int(sr * dur)
    samples = []
    for i in range(n):
        t = i / sr
        env = min(1.0, t / 0.03) * min(1.0, (dur - t) / 0.06)
        s = (
            0.35 * math.sin(2 * math.pi * 392.0 * t)
            + 0.25 * math.sin(2 * math.pi * 493.88 * t)
            + 0.15 * math.sin(2 * math.pi * 784.0 * t)
            + 0.10 * math.sin(2 * math.pi * 987.77 * t)
        ) * env
        samples.append(max(-0.9, min(0.9, s * 1.15)))
    write_wav(os.path.join(SOUNDS_DIR, "horn_indian.wav"), samples, sr)

    # 3. Air brake hiss
    dur = 0.75
    n = int(sr * dur)
    samples = []
    last = 0.0
    for i in range(n):
        t = i / sr
        env = math.exp(-t * 4.2) * min(1.0, t / 0.015)
        w = rng.uniform(-1.0, 1.0)
        hp = w - last * 0.72
        last = w
        samples.append(hp * env * 0.55)
    write_wav(os.path.join(SOUNDS_DIR, "air_brake.wav"), samples, sr)

    # 4. Indicator relay tick
    dur = 0.08
    n = int(sr * dur)
    samples = []
    for i in range(n):
        t = i / sr
        env = math.exp(-t * 85.0)
        s = math.sin(2 * math.pi * 1250.0 * t) * 0.7 + math.sin(2 * math.pi * 620.0 * t) * 0.3
        samples.append(s * env * 0.55)
    write_wav(os.path.join(SOUNDS_DIR, "indicator_tick.wav"), samples, sr)

    # 5. Door pneumatic open/close hiss + clunk
    dur = 0.9
    n = int(sr * dur)
    samples = []
    last = 0.0
    for i in range(n):
        t = i / sr
        env = math.sin(math.pi * min(1.0, t / dur)) ** 0.7
        w = rng.uniform(-1.0, 1.0)
        hp = w - last * 0.65
        last = w
        clunk = math.exp(-((t - 0.78) * 35.0) ** 2) * math.sin(2 * math.pi * 140.0 * t) * 0.6
        samples.append(hp * env * 0.32 + clunk)
    write_wav(os.path.join(SOUNDS_DIR, "door_pneumatic.wav"), samples, sr)

    # 6. Gear shift clunk
    dur = 0.22
    n = int(sr * dur)
    samples = []
    for i in range(n):
        t = i / sr
        env = math.exp(-t * 28.0)
        s = math.sin(2 * math.pi * 185.0 * t) * 0.6 + math.sin(2 * math.pi * 410.0 * t) * 0.3
        s += rng.uniform(-0.2, 0.2) * math.exp(-t * 50.0)
        samples.append(s * env * 0.65)
    write_wav(os.path.join(SOUNDS_DIR, "gear_shift.wav"), samples, sr)

    # 7. Rain loop
    dur = 3.0
    n = int(sr * dur)
    samples = []
    lp = 0.0
    for i in range(n):
        w = rng.uniform(-1.0, 1.0)
        lp = lp * 0.78 + w * 0.22
        hp = w - lp
        samples.append((hp * 0.20 + lp * 0.12))
    write_wav(os.path.join(SOUNDS_DIR, "rain_loop.wav"), samples, sr)

    # 8. Road / traffic ambience loop
    dur = 3.0
    n = int(sr * dur)
    samples = []
    lp = 0.0
    for i in range(n):
        t = i / sr
        w = rng.uniform(-1.0, 1.0)
        lp = lp * 0.94 + w * 0.06
        hum = 0.08 * math.sin(2 * math.pi * 65.0 * t) + 0.04 * math.sin(2 * math.pi * 112.0 * t)
        samples.append((lp * 0.28 + hum))
    write_wav(os.path.join(SOUNDS_DIR, "road_ambience.wav"), samples, sr)


def gen_textures():
    rng = random.Random(101)

    # 1. App icon (128x128) - Saffron/White/Green Indian Bus badge
    w = h = 128
    px = bytearray(w * h * 4)
    for y in range(h):
        for x in range(w):
            idx = (y * w + x) * 4
            cx, cy = x - 64, y - 64
            r = math.hypot(cx, cy)
            if r < 60:
                if y < 44:
                    col = (255, 145, 25, 255)  # Saffron
                elif y < 84:
                    col = (245, 248, 250, 255)  # White
                else:
                    col = (19, 136, 8, 255)  # Green
                # Bus silhouette
                if 28 <= x <= 100 and 38 <= y <= 88:
                    col = (28, 48, 92, 255)
                    if 36 <= x <= 92 and 46 <= y <= 66:
                        col = (135, 206, 245, 255)
                    if (38 <= x <= 48 or 80 <= x <= 90) and 74 <= y <= 82:
                        col = (255, 235, 120, 255)
                px[idx:idx + 4] = bytes(col)
            else:
                px[idx:idx + 4] = b"\x00\x00\x00\x00"
    write_png(os.path.join(UI_DIR, "icon.png"), w, h, px)

    # 2. Asphalt road texture with Indian left-hand lane dashes (256x256)
    w = h = 256
    px = bytearray(w * h * 4)
    for y in range(h):
        for x in range(w):
            idx = (y * w + x) * 4
            n = rng.randint(-12, 12)
            base = 62 + n
            r, g, b = base, base, base + 2
            # White outer edge lines
            if x < 10 or x > 245:
                r, g, b = 228, 228, 224
            # Center double yellow line (divider mark)
            elif 122 <= x <= 125 or 130 <= x <= 133:
                r, g, b = 235, 195, 45
            # Left/right lane dashed lines
            elif (64 <= x <= 68 or 188 <= x <= 192) and (y % 64) < 34:
                r, g, b = 230, 230, 225
            px[idx:idx + 4] = bytes((max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b)), 255))
    write_png(os.path.join(TEX_DIR, "road_asphalt.png"), w, h, px)

    # 3. Grass/ground terrain texture (128x128)
    w = h = 128
    px = bytearray(w * h * 4)
    for y in range(h):
        for x in range(w):
            idx = (y * w + x) * 4
            patch = math.sin(x * 0.14) * math.cos(y * 0.14) * 14
            n = rng.randint(-9, 9)
            r = int(max(0, min(255, 76 + patch * 0.6 + n)))
            g = int(max(0, min(255, 118 + patch + n)))
            b = int(max(0, min(255, 52 + patch * 0.4 + n)))
            px[idx:idx + 4] = bytes((r, g, b, 255))
    write_png(os.path.join(TEX_DIR, "ground_grass.png"), w, h, px)

    # 4. Indian dusty dirt/village road texture (128x128)
    w = h = 128
    px = bytearray(w * h * 4)
    for y in range(h):
        for x in range(w):
            idx = (y * w + x) * 4
            n = rng.randint(-14, 14)
            r = int(max(0, min(255, 148 + n)))
            g = int(max(0, min(255, 116 + n)))
            b = int(max(0, min(255, 78 + n)))
            px[idx:idx + 4] = bytes((r, g, b, 255))
    write_png(os.path.join(TEX_DIR, "road_village.png"), w, h, px)


if __name__ == "__main__":
    gen_sounds()
    gen_textures()
    print("Generated audio and texture assets successfully.")
