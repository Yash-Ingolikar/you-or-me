# Character stills (three.js, headless Chromium)

```
npm install
ln -s ../../build/characters models     # the GLBs from blender/build_all.sh
node serve.cjs &                         # http://127.0.0.1:8099
node shot.cjs out.png "ash:Idle_Loop:0.5,ana:Walk_Loop:0.3" threequarter 1600 900 2
```
Cast entries are `model:clip:seconds`. Views: front, back, threequarter, close, game.
Needs Playwright's Chromium (software WebGL via SwiftShader is fine).

## Arena stills and the live fps page

```
ln -s ../../build/places/cubbon.glb models/   # plus the character GLBs
node serve.cjs &
# open http://127.0.0.1:8099/arena.html?view=wide&curse=0.5   (views: wide, game, plaza, north, close)
# add &cast=ash:Idle_Loop:0.5@x,z,deg;ana:... to place characters, &live=1 for the fps test page
```
`curse` runs 0 (golden morning) to 1 (cursed night); the looks live in `look.js`.
