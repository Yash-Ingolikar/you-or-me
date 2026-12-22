"""Sound cues for portal_to_hampi.py, called by finish.py. Only the game's own CC0 effects, no music."""


def sounds(put, bed, META, END):
    s = META["start"]
    pk, fo, tw, st, tu, ar, sp, wa, wk, rd = (s[k] for k in ("peak", "found", "two", "step_in", "tunnel", "arrive", "same_place", "watcher", "wake", "ready"))
    slip, catch, change, wake = META["slip"], META["catch"], META["change"], META["wake"]
    bed("amb_wind/amb_wind", [(0, 0), (1.2, .34), (tw, .24), (st, .30), (st + 3, .95), (tu + .3, 1.0), (slip + .3, 1.15), (change, .9), (ar - .1, .8), (ar + 1.0, .22),
                              (wa, .26), (wk, .22), (rd, .30), (END - 1, .42), (END, 0)])
    for i in range(6):                                    # their steps in the snow
        put(f"thud/thud_{i % 4 + 1}", pk + .3 + i * .78, .09, 1.7, -.15 if i % 2 else .15)
    for t, v in ((.4, .20), (3.0, .26)):                  # the portal hums and breathes
        put("portal/portal_1", pk + t, v, .5)
    put("card/card_1", fo + .5, .30, .8)                  # paper stirring in the wind
    put("portal/portal_1", tw + .6, .13, .5)
    put("portal/portal_1", tw + 5.6, .15, .45)
    for i in range(4):
        put(f"thud/thud_{i % 4 + 1}", st + .5 + i * .62, .10, 1.7, -.15 if i % 2 else .15)
    put("portal/portal_1", st + .9, .55, .6)
    put("portal/portal_1", tu - .35, 1.0, .75)
    put("boom/boom_2", tu - .1, .55, .5)
    put("swing/swing_1", slip, .6, .6, -.2)               # their hands slip
    put("ana_hurt/ana_hurt_1", slip + .15, .32, 1.05, -.2)
    put("swing/swing_3", catch - .3, .5, .8, .2)
    put("thud/thud_2", catch, .55, 1.1)                   # and catch
    put("power/power_1", change - .1, .5, .8)
    put("clang/clang_1", change + .05, .22, .8)
    put("portal/portal_1", ar + .1, .7, .9)               # it closes behind them
    put("poof/poof_3", ar + 1.5, .35, .7)
    for i in range(3):                                    # boots on stone and sand
        put(f"thud/thud_{i % 4 + 1}", ar + .15 + i * .5, .20, 1.3, -.15 if i % 2 else .15)
    put("card/card_1", sp + .35, .30, .9)
    put("villain/villain_1", wa + .45, .42, .62)
    put("villain/villain_4", wa + 3.0, .30, .6)
    for i in range(4):                                    # the stone guards wake
        put(f"crumble/crumble_{i % 3 + 1}", wake - .5 + i * .32, .55, .6 + .05 * i, .3 * (-1) ** i)
        put("lantern/lantern_1", wake + i * .25, .16, .45, .25 * (-1) ** i)
    put("boom/boom_2", wake + .1, .45, .4)
    for i in range(6):                                    # heavy stone steps coming closer
        put(f"thud/thud_{i % 4 + 1}", rd + .2 + i * .85, .40 + .05 * i, .5, .4 * (-1) ** i)
    put("crumble/crumble_2", rd + 2.6, .30, .55, -.4)
    put("roar/roar_1", rd + 4.6, .35, .6)
