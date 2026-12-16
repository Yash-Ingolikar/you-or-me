# Blender build scripts

Every character is built by a Python script from the free CC0 Quaternius packs: the Universal Base
Characters body, hair recoloured, clothes and props made by script on top, and the Universal Animation
Library clips retargeted onto that body. Each GLB carries its clips as separate named animations.

```
python3.13 -m venv .venv && .venv/bin/pip install bpy==5.3.1     # Blender 5.3 as a Python module
export YOM_PACKS=/path/to/extracted/packs    # ubc/, ual1/, ual2/ ... (see lib/yom.py PATHS)
./build_all.sh                                # -> ../build/characters/<name>.glb
```

| File | What it does |
|---|---|
| `lib/yom.py` | import, retarget (world-space rotation delta from rest), NLA tracks, GLB export |
| `lib/garments.py` | body-shell clothes with clean cut edges, skirts, tubes, ribbons, recolours, weights |
| `lib/chars.py` | garment recipes sized from each skeleton (tops, pants, sneakers) |
| `characters/*.py` | one script per character |
