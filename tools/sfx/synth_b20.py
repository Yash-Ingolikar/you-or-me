"""Build 20 sounds made in code (original, public domain like the rest): Ana's shock-chain zap, the light
gun's shot and the ice shards; plus Hampi's thunder and rain cut from the CC0 "Rain + Long Thunder" recording.
Run: python3 tools/sfx/synth_b20.py <rain-thunder.ogg> <game/assets/sfx>"""
import os, subprocess, sys, tempfile, wave
import numpy as np

SR = 44100
rng = np.random.default_rng(20)


def t_axis(sec):
    return np.arange(int(SR * sec)) / SR


def bandnoise(n, lo, hi):
    f = np.fft.rfft(rng.standard_normal(n))
    fr = np.fft.rfftfreq(n, 1 / SR)
    f[(fr < lo) | (fr > hi)] = 0
    y = np.fft.irfft(f, n)
    return y / (np.abs(y).max() + 1e-9)


def zap(seed):
    r = np.random.default_rng(seed)
    t = t_axis(0.5)
    n = len(t)
    gate = np.zeros(n)  # crackle: many tiny random bursts, thinning out
    k = 0
    while k < n:
        L = int(SR * r.uniform(0.0008, 0.004))
        gate[k:k + L] = r.uniform(0.3, 1.0) * np.hanning(min(L, n - k) * 2)[:min(L, n - k)] if L > 1 else 0
        k += L + int(SR * r.uniform(0.002, 0.012) * (1 + 3 * k / n))
    crackle = bandnoise(n, 1800, 9000) * gate
    f0 = r.uniform(85, 120)  # the buzz under it
    ph = 2 * np.pi * np.cumsum(f0 * (1 + 0.04 * np.sin(2 * np.pi * 31 * t))) / SR
    buzz = 2 * ((ph / (2 * np.pi)) % 1.0) - 1
    buzz = buzz * (0.55 + 0.45 * np.clip(gate * 3, 0, 1))
    snap = bandnoise(n, 800, 12000) * np.exp(-t / 0.008)
    y = 0.9 * crackle + 0.35 * buzz + 1.0 * snap
    return y * np.minimum(1, t / 0.002) * np.exp(-t / 0.16)


def pew(seed):
    r = np.random.default_rng(seed)
    t = t_axis(0.16)
    f = r.uniform(1500, 2100) * np.exp(-t / 0.045) + 380
    ph = 2 * np.pi * np.cumsum(f) / SR
    tone = np.sin(ph) + 0.35 * np.sin(2 * ph) + 0.15 * np.sign(np.sin(ph))
    click = bandnoise(len(t), 2000, 12000) * np.exp(-t / 0.004)
    return (0.8 * tone * np.exp(-t / 0.05) + 0.7 * click) * np.minimum(1, t / 0.001)


def shards(seed):
    r = np.random.default_rng(seed)
    t = t_axis(0.45)
    y = np.zeros_like(t)
    for base in (2350, 3710, 5230, 6900, 8800):
        f = base * r.uniform(0.94, 1.06)
        d = r.uniform(0.06, 0.2)
        start = r.uniform(0.0, 0.03)
        tt = np.clip(t - start, 0, None)
        y += np.sin(2 * np.pi * f * tt) * np.exp(-tt / d) * (t >= start) * r.uniform(0.4, 1.0)
    whoosh = bandnoise(len(t), 1200, 5000) * np.sin(np.pi * np.clip(t / 0.18, 0, 1)) ** 2 * 0.35
    crack = bandnoise(len(t), 3000, 14000) * np.exp(-t / 0.006) * 0.8
    return (0.5 * y + whoosh + crack) * np.minimum(1, t / 0.001)


def write(path, y, peak=0.89):
    y = y / (np.abs(y).max() + 1e-9) * peak
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as f:
        w = wave.open(f.name, "wb")
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((y * 32767).astype(np.int16).tobytes())
        w.close()
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", f.name, "-c:a", "libvorbis", "-q:a", "5", path], check=True)
    os.unlink(f.name)


def load(src):
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as f:
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", src, "-ac", "1", "-ar", str(SR), f.name], check=True)
        w = wave.open(f.name)
        x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768
    os.unlink(f.name)
    return x


def fade(x, a, b):
    x = x.copy()
    x[:int(SR * a)] *= np.linspace(0, 1, int(SR * a))
    x[-int(SR * b):] *= np.linspace(1, 0, int(SR * b))
    return x


if __name__ == "__main__":
    src, out = sys.argv[1], sys.argv[2]
    for bank, fn, n in (("zap", zap, 3), ("gun", pew, 3), ("ice", shards, 3)):
        d = os.path.join(out, bank)
        for f in os.listdir(d):
            if f.endswith(".ogg") or f.endswith(".ogg.import"):
                os.remove(os.path.join(d, f))
        for k in range(n):
            write(os.path.join(d, "%s_%d.ogg" % (bank, k + 1)), fn(100 * k + 7))
    x = load(src)
    os.makedirs(os.path.join(out, "thunder"), exist_ok=True)
    for k, (a, b) in enumerate(((21.0, 31.5), (24.9, 35.4))):  # the long thunder, in two rolls
        write(os.path.join(out, "thunder", "thunder_%d.ogg" % (k + 1)), fade(x[int(SR * a):int(SR * b)], 0.02, 3.0), 0.95)
    rain = x[int(SR * 0.5):int(SR * 20.5)]  # the rain alone, looped with a 2 s crossfade
    c = int(SR * 2.0)
    loop = rain[:-c].copy()
    loop[:c] = loop[:c] * np.linspace(0, 1, c) + rain[-c:] * np.linspace(1, 0, c)
    loop = loop / (np.sqrt(np.mean(loop ** 2)) + 1e-9) * 10 ** (-23 / 20)
    write(os.path.join(out, "amb_rain", "amb_rain.ogg"), loop, min(0.95, np.abs(loop).max()))
