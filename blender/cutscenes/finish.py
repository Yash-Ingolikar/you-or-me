"""Finish a rendered cutscene: glow, vignette, fades, speech bubbles and sound effects, then encode.

  python cutscenes/finish.py FRAMES_DIR OUT_NAME [--fps-step 1]     -> OUT_NAME.mp4 (to share) and OUT_NAME.ogv (for Godot)

Needs Pillow, numpy and ffmpeg. Sounds come from game/assets/sfx (CC0, see its CREDITS.md). No music, by rule."""
import argparse
import importlib
import json
import os
import subprocess
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont

ap = argparse.ArgumentParser()
ap.add_argument("frames")
ap.add_argument("out")
ap.add_argument("--fps-step", type=int, default=1)
ap.add_argument("--only", default="", help="write these frames as stills instead of a video")
A = ap.parse_args()
W, H = 1280, 720
HERE = os.path.dirname(os.path.abspath(__file__))
SFX = os.path.join(HERE, "..", "..", "game", "assets", "sfx")
META = json.load(open(os.path.join(A.frames, "meta.json")))
FPS, TOTAL, START = META["fps"], META["total"], META["start"]
END = TOTAL / FPS
SS = 2  # bubbles are drawn at twice the size, then scaled down
FONTS = os.environ.get("YOM_FONTS", "/usr/share/fonts/opentype/inter")
FONT = ImageFont.truetype(os.path.join(FONTS, "Inter-SemiBold.otf"), 25 * SS)
NAME = ImageFont.truetype(os.path.join(FONTS, "Inter-Bold.otf"), 16 * SS)
CAPTION = ImageFont.truetype(os.path.join(FONTS, "InterDisplay-MediumItalic.otf"), 30 * SS)
CREAM, INK = (250, 243, 228), (43, 34, 32)
TINT = {"Ana": (178, 34, 52), "Ash": (45, 92, 150), "Man": (96, 44, 150), "Kylian": (96, 44, 150)}
SHOWN = {"Man": "The masked man"}
SCENE = META.get("scene", "manali_trap")
LINES = [(START[s] + a, START[s] + b, w, txt, s) for s, a, b, w, txt in META["lines"]]


def ease(a, b, t):
    x = min(1.0, max(0.0, (t - a) / max(1e-6, b - a)))
    return x * x * (3 - 2 * x)


def heads(f, shot):
    first = round(START[shot] * FPS)
    last = first + round(dict(META["shots"])[shot] * FPS) - 1
    for d in range(TOTAL):  # the nearest frame of the same shot that has been rendered
        for g in (min(last, max(first, f - d)), min(last, max(first, f + d))):
            p = os.path.join(A.frames, f"f{g:05d}.json")
            if os.path.exists(p):
                return json.load(open(p))
    return {n: (0.5, 0.4, 2.0) for n in TINT}  # stills only: this shot has no frames yet


def wrap(txt, font, width):
    rows, cur = [], ""
    for w in txt.split():
        t = (cur + " " + w).strip()
        if font.getlength(t) > width and cur:
            rows.append(cur)
            cur = w
        else:
            cur = t
    return rows + [cur]


def balanced(txt, font, width):
    """Wrap without leaving one lonely word on the last row."""
    n = len(wrap(txt, font, width))
    while width > 120 * SS and len(wrap(txt, font, width - 8 * SS)) == n:
        width -= 8 * SS
    return wrap(txt, font, width)


def anchor(line):
    """One steady place per line (the middle of its head's path), so a bubble never jitters."""
    t0, t1, who, _, shot = line
    pts = [heads(int(t * FPS), shot)[who] for t in np.linspace(t0, t1, 5)]
    return tuple(sum(p[i] for p in pts) / 5 for i in range(3))


def bubble(who, txt, at):
    """A cream story card with a tail towards the speaker. Returns an RGBA layer at full frame size."""
    im = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    lh, pad = 32 * SS, 20 * SS

    def size(width):
        rows = balanced(txt, FONT, width)
        tw = max(max(FONT.getlength(r) for r in rows), NAME.getlength(SHOWN.get(who, who)))
        return rows, tw + pad * 2, lh * len(rows) + pad * 1.5 + 20 * SS

    rows, bw, bh = size(400 * SS)
    hx, hy = at[0] * W * SS, at[1] * H * SS
    hat = 0.21 / max(0.5, at[2]) * W * SS  # how far the head and hat reach round the anchor
    side = -1 if at[0] < 0.5 else 1
    cx = hx + side * (bw * 0.5 + 70 * SS)   # beside the head, never over a face
    cx = min(max(cx, bw / 2 + 28 * SS), W * SS - bw / 2 - 28 * SS)
    cy = min(max(hy - bh * 0.75, bh / 2 + 28 * SS), H * SS - bh / 2 - 60 * SS)
    if abs(cx - hx) < bw / 2 + hat * 0.8:  # no room beside: go above the hat, or to the inner side
        if hy - hat - bh > 28 * SS:
            cy = hy - hat - bh / 2 - 10 * SS
        else:
            rows, bw, bh = size(300 * SS)
            cx, cy = hx - side * (bw / 2 + hat * 0.8), bh / 2 + 26 * SS
    x0, y0, x1, y1 = cx - bw / 2, cy - bh / 2, cx + bw / 2, cy + bh / 2
    edge = x1 if hx > x1 else x0 if hx < x0 else None
    if edge is not None:
        s = 1 if edge == x1 else -1
        gap = min(abs(hx - edge) - 34 * SS, 44 * SS)
        gap = max(gap, 14 * SS)
        tail = [(edge - s * 6 * SS, cy + 2 * SS), (edge + s * gap, cy + min(max(hy - cy, -30 * SS), 34 * SS)), (edge - s * 6 * SS, cy + 26 * SS)]
    else:
        tail = [(hx - 14 * SS, y1 - 4 * SS), (hx, y1 + 24 * SS), (hx + 14 * SS, y1 - 4 * SS)]
    sh = Image.new("L", (W * SS // 4, H * SS // 4), 0)
    ImageDraw.Draw(sh).rounded_rectangle([v / 4 for v in (x0, y0 + 8 * SS, x1, y1 + 8 * SS)], 5 * SS, fill=110)
    im.putalpha(sh.filter(ImageFilter.GaussianBlur(5)).resize(im.size, Image.BILINEAR))
    d = ImageDraw.Draw(im)
    d.polygon(tail, fill=CREAM + (255,))
    d.rounded_rectangle((x0, y0, x1, y1), 18 * SS, fill=CREAM + (255,))
    d.text((x0 + pad, y0 + 11 * SS), SHOWN.get(who, who), font=NAME, fill=TINT[who])
    for i, r in enumerate(rows):
        d.text((x0 + pad, y0 + 33 * SS + i * lh), r, font=FONT, fill=INK)
    return im.resize((W, H), Image.LANCZOS)


def caption(txt):
    im = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
    ImageDraw.Draw(im).text((W * SS - 64 * SS, H * SS - 64 * SS), txt, anchor="rs", font=CAPTION, fill=(255, 244, 224, 255), stroke_width=2, stroke_fill=(20, 24, 40, 160))
    return im.resize((W, H), Image.LANCZOS)


def init():
    global LAYERS, CAP, VIG
    LAYERS = [bubble(w, txt, anchor(l)) for l in LINES for _, _, w, txt, _ in [l]]
    CAP = caption(META.get("caption", "A quiet night above Manali"))
    y, x = np.mgrid[0:H // 4, 0:W // 4]
    r = np.hypot((x / (W / 4) - .5) * 1.15, y / (H / 4) - .5)
    VIG = Image.fromarray((255 * (1 - 0.42 * np.clip((r - .34) / .42, 0, 1) ** 1.6)).astype("uint8")).resize((W, H), Image.BICUBIC).convert("RGB")


def paste(im, layer, k):
    if k <= 0:
        return im
    if k < 1:
        layer = layer.copy()
        layer.putalpha(layer.getchannel("A").point(lambda v: int(v * k)))
    im.paste(layer, (0, 0), layer)
    return im


def frame(f):
    t = f / FPS
    im = Image.open(os.path.join(A.frames, f"f{f:05d}.jpg")).convert("RGB").resize((W, H), Image.LANCZOS)
    small = im.resize((W // 4, H // 4), Image.BILINEAR).point(lambda v: max(0, v - 165) * 2)
    glow = small.filter(ImageFilter.GaussianBlur(7)).resize((W, H), Image.BILINEAR).point(lambda v: int(v * 0.55))
    im = ImageChops.screen(im, glow)
    im = ImageEnhance.Contrast(ImageEnhance.Color(im).enhance(1.08)).enhance(1.06)
    im = ImageChops.multiply(im, VIG)
    hit = t - META.get("impact", 1e9)
    if 0 <= hit < 0.35:  # the ice lands: a cold flash
        im = Image.blend(im, Image.new("RGB", (W, H), (225, 240, 255)), 0.6 * (1 - hit / 0.35) ** 2)
    im = paste(im, CAP, ease(0.9, 1.7, t) * (1 - ease(3.9, 4.6, t)))
    for (a, b, *_), lay in zip(LINES, LAYERS):
        im = paste(im, lay, ease(a, a + 0.18, t) * (1 - ease(b - 0.18, b, t)))
    k = ease(0, 0.9, t)
    if k < 1:
        im = Image.blend(Image.new("RGB", (W, H)), im, k)
    k = ease(END - 0.75, END - 0.08, t)
    if k > 0:  # out through white snow (or black), into the fight
        im = Image.blend(im, Image.new("RGB", (W, H), (236, 243, 250) if META.get("end", "snow") == "snow" else (0, 0, 0)), k)
    return im.tobytes()


# ------------------------------------------------------------------ sound
SR = 44100


def load(name):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(SFX, name + ".ogg"), "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, "<f4").reshape(-1, 2).copy()


def trap_sounds(put, bed):
    s = START
    fo, gl, wi, mm, ce, sh, iw, ha, wo, st = (s[k] for k in ("fire_out", "green_light", "walk_in", "masked_man", "ceiling", "shove", "ice_wall", "hands", "wolves", "stand"))
    hit = META["impact"]
    bed("amb_fire/amb_fire", [(0, 0), (1, 1.5), (fo - .1, 1.5), (fo, 2.4), (fo + .9, 2.2), (fo + 1.7, 0), (END, 0)])
    bed("amb_wind/amb_wind", [(0, 0), (1, .16), (fo, .18), (fo + 1.3, .95), (gl + 4.3, .85), (wi, .5), (wi + 4, .32), (mm, .22), (sh, .25), (wo - .1, .22), (wo, .55), (st, .35), (END - .8, .5), (END, 0)])
    put("poof/poof_3", fo + 1.35, .7, .7)
    put("portal/portal_1", gl + .1, .28, .55)
    put("portal/portal_1", mm + 3.05, .4, .7)
    for i in range(8):  # steps on ice
        put(f"thud/thud_{i % 4 + 1}", wi + .25 + i * .5, .16, 1.5, -.2 if i % 2 else .2)
    put("villain/villain_1", mm + .55, .45, .62)
    put("villain/villain_4", mm + 2.2, .35, .6)
    for i, t in enumerate((3.6, 3.9, 4.3, 4.7)):
        put(f"ice/ice_{i % 4 + 1}", mm + t, .5, .6)
    for i, t in enumerate((.1, .3, .45, .7, .85, 1.1, 1.25)):
        put(f"ice/ice_{i % 4 + 1}", ce + t, .7, .5 + .06 * i, .3 * (-1) ** i)
    put("crumble/crumble_2", ce + .5, .7, .6)
    put("swing/swing_1", sh + .5, .7, .7)
    vic, sav = (("ana", "ash") if META["trapped"] == "ana" else ("ash", "ana"))
    put(f"{sav}_hurt/{sav}_hurt_1", sh + .68, .7)
    put("boom/boom_1", hit, 1.0, .62)
    put("boom/boom_2", hit + .06, .7, .5)
    for i in range(8):
        put(f"crumble/crumble_{i % 3 + 1}", hit + .05 + i * .11, .75 - i * .06, .7 + .05 * i, .4 * (-1) ** i)
        put(f"ice/ice_{i % 4 + 1}", hit + .1 + i * .17, .6 - i * .05, .7 + .08 * i, -.4 * (-1) ** i)
    put("thud/thud_3", sh + 1.15, .8, .8)
    for i in range(3):
        put(f"thud/thud_{i + 1}", iw + 1.3 + i * .45, .7, .75)
    put("ice/ice_2", ha + 6.0, .25, .7)
    put("wolf/wolf_1", ha + 9.1, .35, .8, -.4)
    put("wolf/wolf_1", wo + .7, .7, .72, .2)
    put("wolf/wolf_1", st + .1, .35, .9, .5)
    put("swing/swing_4", st + .35, .5, .6)
    put("wolf/wolf_1", st + 3.6, .6, 1.0, .1)


def train_sounds(put, bed):
    s = START
    dark, rise = META["dark"], META["rise"]
    inside, tun, end = s["seat"], s["tunnel"], s["next_stop"]
    bed("amb_wind/amb_wind", [(0, 0), (.8, .30), (inside - .05, .34), (inside, .13), (dark - .1, .16), (dark + .2, .55), (rise, .5), (END - 1, .6), (END, 0)])
    t, gap = 0.4, 0.74
    while t < END - .8:  # the rail joints: two pairs of wheels, softer inside the coach
        v = .20 if t < inside else .26 if t < dark else .42
        for i, dt in enumerate((0, .13)):
            put(f"thud/thud_{i + 1}", t + dt, v, .62 + .08 * i, .15 * (-1) ** i)
        t += gap
    for i in range(3):
        put("pz_ok/pz_ok_1", s["phone"] + .25 + i * 1.1, .22)
    put("boom/boom_2", dark, .55, .45)
    for i, d in enumerate((.95, 1.15, 1.5, 2.1, 2.6)):
        put(f"zap/zap_{i % 2 + 1}", dark + d, .16, 1.3)
    put("zombie/zombie_1", rise - .2, .45, .7, -.3)
    put("zombie/zombie_2", rise + .5, .55, .75, .35)
    put("zombie/zombie_3", end + 1.8, .45, .8, -.4)
    put("zombie/zombie_1", end + 3.7, .7, .85, .2)


def park_sounds(put, bed):
    s = START
    grab, cur, rise = META["grab"], META["curse"], META["rise"]
    run, dark, jog, rdy = s["runaway"], s["dark"], s["jogger"], s["ready"]
    bed("amb_crowd/amb_crowd", [(0, 0), (1.5, .22), (s["walk"], .16), (grab, .16), (cur - .2, .12), (cur + .6, 0), (END, 0)])
    bed("amb_wind/amb_wind", [(0, 0), (1.5, .05), (cur - .2, .06), (cur + .9, .55), (dark + 1.5, .34), (rdy, .30), (END - 1, .42), (END, 0)])
    for i in range(int(s["photo"] / .667)):   # their steps on gravel
        put(f"thud/thud_{i % 4 + 1}", .35 + i * .667, .05 if i * .667 < s["walk"] else .11, 1.7, -.15 if i % 2 else .15)
    put("pickup/pickup_1", s["photo"] + 2.7, .30, 1.3)      # the photo
    for i in range(20):                                    # the thief's running feet: near, past, away
        t = grab - 1.9 + i * .28
        put(f"thud/thud_{i % 4 + 1}", t, .50 * max(.12, 1 - abs(t - grab) / 2.2), 1.35, .3)
    put("swing/swing_2", grab - .08, .7, 1.1, .3)
    for i in range(9):
        put(f"thud/thud_{i % 4 + 1}", run + 1.0 + i * .27, .20, 1.5, -.2 if i % 2 else .2)
    put("villain/villain_1", s["watcher"] + .5, .35, .62)
    put("portal/portal_1", cur - .15, .7, .55)
    put("boom/boom_2", cur + .1, .9, .45)
    put("poof/poof_3", cur + .4, .6, .55)
    for i, t in enumerate((1.2, 1.35, 1.75)):               # the lamps stutter on
        put(f"zap/zap_{i % 2 + 1}", dark + t, .18, 1.4)
    for i in range(5):
        put(f"thud/thud_{i % 4 + 1}", jog + .1 + i * .3, .22, 1.4)
    put("zombie/zombie_2", rise - .1, .8, .8)
    put("boom/boom_1", rise, .35, .5)
    put("swing/swing_1", rdy + .15, .45, .8, -.2)
    put("card/card_1", rdy + 2.5, .6, 1.0, .2)
    put("zombie/zombie_1", rdy + 1.8, .4, .75, -.4)
    put("zombie/zombie_3", rdy + 4.7, .7, .8, .4)


def soundtrack(path):
    n = int(END * SR)
    out = np.zeros((n, 2), "f4")
    T = np.arange(n) / SR

    def put(name, t, vol=1.0, speed=1.0, pan=0.0):
        s = load(name)
        if speed != 1.0:
            i = np.arange(0, len(s) - 1, speed)
            s = np.stack([np.interp(i, np.arange(len(s)), s[:, c]) for c in (0, 1)], 1)
        s = s * vol * np.array([min(1, 1 - pan), min(1, 1 + pan)], "f4")
        a = int(t * SR)
        s = s[: max(0, n - a)]
        out[a:a + len(s)] += s

    def bed(name, keys):
        s = load(name)
        x = SR // 2  # overlap the ends so the loop has no click
        r = np.linspace(0, 1, x)[:, None]
        body = s[:-x].copy()
        body[:x] = body[:x] * r + s[-x:] * (1 - r)
        s = np.tile(body, (n // len(body) + 1, 1))[:n]
        out[:] += s * np.interp(T, [k[0] for k in keys], [k[1] for k in keys])[:, None]

    ours = {"manali_trap": trap_sounds, "train_to_mumbai": train_sounds, "cubbon_morning": park_sounds}
    if SCENE in ours:
        ours[SCENE](put, bed)
    else:       # every other scene keeps its cues beside it, in <scene>_sound.py
        sys.path.insert(0, HERE)
        importlib.import_module(SCENE + "_sound").sounds(put, bed, META, END)
    out = np.tanh(out * 0.95)
    out *= 0.89 / max(1e-6, np.abs(out).max())
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "2", "-ar", str(SR), "-i", "-", path], input=out.astype("<f4").tobytes(), check=True)


if __name__ == "__main__":
    if A.only:
        init()
        for f in map(int, A.only.split(",")):
            Image.frombytes("RGB", (W, H), frame(f)).save(f"{A.out}_{f:05d}.jpg", quality=90)
        raise SystemExit
    wav = A.out + ".wav"
    soundtrack(wav)
    fr = range(0, TOTAL, A.fps_step)
    master = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS / A.fps_step), "-i", "-", "-i", wav,
                               "-map", "0:v", "-map", "1:a", "-c:v", "libx264", "-preset", "medium", "-crf", "17", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", A.out + ".mp4",
                               "-map", "0:v", "-map", "1:a", "-c:v", "libtheora", "-q:v", "8", "-pix_fmt", "yuv420p", "-c:a", "libvorbis", "-q:a", "5", A.out + ".ogv"], stdin=subprocess.PIPE)
    with Pool(initializer=init) as p:
        for b in p.imap(frame, fr, chunksize=4):
            master.stdin.write(b)
    master.stdin.close()
    raise SystemExit(master.wait())
