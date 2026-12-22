# Promo posters

Six posters for itch.io, Instagram and LinkedIn, posed from the game's own heroes and places.

```
python posters/scenes.py always --shape tall --samples 32 --out ART/always_tall.png   # about 1 to 2 minutes each on 4 cores
posters/export.sh ART OUT                                                             # every poster in every size
```

- Render `always storm manager masked walk_cubbon walk_mumbai walk_manali walk_hampi` as `tall` and `wide`, and `card_ash card_ana` as `square`.
- `poster.html` holds the wording, the crops and the layout. `laptop_screen.png` is drawn from `screen.html`.
- Fonts: Rozha One and Mukta, both under the SIL Open Font License 1.1.
- Story secrets stay out: nobody is named, and nothing says who lives.
