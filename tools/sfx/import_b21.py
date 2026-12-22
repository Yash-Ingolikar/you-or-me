"""Build 21: turn the packs Yash downloaded into game sound banks (game/assets/sfx/<bank>/<bank>_N.ogg).

Usage: python3 -I tools/sfx/import_b21.py <folder with the unpacked packs> game/assets/sfx
Each clip: mono, 44.1 kHz, cut, short fades, peak-normalised to -1 dB, Ogg Vorbis q5.
"""
import os
import subprocess
import sys

import numpy as np

SRC, OUT = sys.argv[1], sys.argv[2]
QUBO = "qubodupIceAndElectricitySpells/qubodupIceAndElectricitySpells/"
# bank -> [(file, start s, length s or None)]
BANKS = {
    # Ana's shock chain: qubodup's electricity hits (CC-BY 3.0) and three bursts of the charge crackle (CC0)
    "zap": [(QUBO + "qubodupElectricityDamage01.flac", 0, None), (QUBO + "qubodupElectricityDamage02.flac", 0, None),
            ("charge.wav", 0.7, 0.55), ("charge.wav", 1.85, 0.55), ("charge.wav", 3.45, 0.55)],
    # Ana's light gun: Kenney's small lasers (CC0)
    "gun": [("kenney_sci-fi-sounds/Audio/laserSmall_%03d.ogg" % i, 0, None) for i in range(5)],
    # Ana's ice shards: qubodup's ice hits (CC-BY 3.0), the shorter ones
    "ice": [(QUBO + f, 0, 0.75) for f in ["qubodupIceDamage01.flac", "qubodupIceDamage02.flac",
                                          "qubodupIceDamage03c.flac", "qubodupIceDamage03e.flac"]],
    # ice breaking: the trap ice, the reunion, Ana's ice wall melting (IgnasD, CC0)
    "shatter": [("IceShatters/IceShatters/" + f, 0, None) for f in
                ["LedasLuzta.ogg", "LedasLuzta2.ogg", "LedasLuzta33.ogg", "LedasLuzta4.ogg", "LedasLuzta5.ogg"]],
    # button presses (Kenney Interface Sounds, CC0)
    "click": [("kenney_interface-sounds/Audio/click_%03d.ogg" % i, 0, None) for i in range(1, 6)],
    # a potion falling from a defeated enemy (Kenney Interface Sounds, CC0)
    "drop": [("kenney_interface-sounds/Audio/drop_%03d.ogg" % i, 0, None) for i in range(1, 5)],
    # footsteps in Manali's snow (qubodup, CC0)
    "step_snow": [("qubodup-snow_steps_dry_0/qubodup-snow_steps_dry/snow_step_dry-%02d.flac" % i, 0, None)
                  for i in range(1, 5)],
}


def load(path, start, length):
    cmd = ["ffmpeg", "-v", "error", "-ss", str(start)]
    if length:
        cmd += ["-t", str(length)]
    cmd += ["-i", path, "-ac", "1", "-ar", "44100", "-f", "f32le", "-"]
    return np.frombuffer(subprocess.run(cmd, capture_output=True, check=True).stdout, np.float32).copy()


def trim(a, floor=0.01):
    idx = np.nonzero(np.abs(a) > floor * np.abs(a).max())[0]
    return a[max(idx[0] - 200, 0): idx[-1] + 400] if len(idx) else a


for bank, clips in BANKS.items():
    d = os.path.join(OUT, bank)
    os.makedirs(d, exist_ok=True)
    for f in os.listdir(d):  # a fresh bank: the old code-made stand-ins go
        os.remove(os.path.join(d, f))
    for n, (f, start, length) in enumerate(clips, 1):
        a = trim(load(os.path.join(SRC, f), start, length))
        fi, fo = min(220, len(a) // 8), min(2200, len(a) // 4)
        a[:fi] *= np.linspace(0, 1, fi)
        a[-fo:] *= np.linspace(1, 0, fo)
        a *= 0.891 / max(np.abs(a).max(), 1e-6)
        out = os.path.join(d, "%s_%d.ogg" % (bank, n))
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", "44100", "-ac", "1", "-i", "-",
                        "-c:a", "libvorbis", "-q:a", "5", out], input=a.tobytes(), check=True)
    print(bank, len(clips))
