# Gate G11: aiming for the Mumbai weapons, music, title screen (build 15)

PASS, 2026-12-18.

- Laser is now a travelling bolt (speed 40, pierce 3) with a swept hit test (a 2 m tick no longer skips enemies).
  Aim: red sight ribbon to range or 3rd hit, red rings under the enemies in line. Shock: cyan lock-on ring on the
  first target plus chain preview (same rules as Combat.act); range cone when nothing is in reach.
- Music: scripts/music.gd, one playlist folder per scene under assets/music (README + CREDITS there), crossfade
  1.8 s, single tracks loop, several play in turn. ResourceLoader.list_directory lists tracks inside the exported
  pack (checked with --main-pack). Tracks levelled with ffmpeg (fights -16 LUFS, menu -18, camp -19), Ogg q3, 38 MB.
  Game over is silent until Yash picks a track. M mutes (saved).
- Title screen (no command-line args, or --title): level pick (unlocked by Save.furthest), Play solo, Host/Join
  stays on top; the host's pick is used when a partner joins. scripts/save.gd = user://save.json.
- Team share bar under the wave pill (snap[11], [12]).
- Tests: ALL PASS (laser travel + pierce, save/unlock, empty music folder). Online stage-3 Mumbai run: both
  reached the campfire, 0 script errors. Stills: build-15-aiming.jpg, build-15-title.jpg. Exe 220 MB.
