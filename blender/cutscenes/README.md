# Story cutscenes

Each cutscene is one Python script that builds its sets, poses the game's own heroes and renders with Cycles.
Nothing is keyframed: the scene is a function of time, so any frame can be rendered alone and a stopped
render carries on where it left off (finished frames are skipped).

```
python cutscenes/manali_trap.py --out /tmp/trap [--trapped ash] --scale 0.75 --samples 5   # frames, speech anchors
python cutscenes/finish.py /tmp/trap out/manali_trap_ana                                   # glow, bubbles, sound -> .mp4 + .ogv
```

- On a PC with a graphics card, use its Blender: set `YOM_GPU=1`, then `blender -b --factory-startup -P cutscenes/cubbon_morning.py -- --out DIR ...`.
- `--frames 60,200` renders a few stills; `--from/--to/--step` split the work.
- `--scale 1.5 --samples 32` is the high-quality setting (1080p); it wants a GPU.
- The characters, wolves and pines come from `game/assets`, so no asset packs are needed.
- `../lib/film.py`: actors (clip mixing, two-bone reach, blinking and brows), close-up wardrobe, snow, fire, ice, fog.
- A new scene keeps its sound cues in `cutscenes/<scene>_sound.py`: `def sounds(put, bed, META, END)`. `finish.py` finds it by the scene name in `meta.json`.
- Sounds are the game's own CC0 effects. No music is added (project rule).

| Scene | Plays | Status |
|---|---|---|
| `cubbon_morning.py` | Start of a new game, before Cubbon Park | storyboard |
| `manali_trap.py` | Manali stage 2, when a hero is pinned (`--trapped ana` or `ash`) | story approved |
| `train_to_mumbai.py` | Between Cubbon Park and Mumbai | storyboard |
| `hampi_finale.py --film choice` | Hampi, before the final choice cards (`final_choice`) | story approved |
| `hampi_finale.py --film sacrifice --gone ash\|ana` | After matching answers, before the last blow (`sacrifice_ash`, `sacrifice_ana`) | story approved |
| `hampi_finale.py --film farewell --gone ash\|ana` | After the last blow, before the ending words (`ending_ash_dies`, `ending_ana_dies`) | story approved |
| `hampi_finale.py --film puppets` / `together` | After the players win as the villain (`ending_puppets`, `ending_both_die`) | story approved |
