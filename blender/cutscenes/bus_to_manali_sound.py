"""Sound cues for the bus to Manali: the game's own CC0 effects, no music. finish.py calls sounds()."""


def sounds(put, bed, META, END):
    s = META["start"]
    turn, brake, gone, eyes = META["turn"], META["brake"], META["gone"], META["eyes"]
    inside, frost, trek, fig, drv, walk = s["chai"], s["frost"], s["trekkers"], s["figure"], s["driver"], s["walk"]
    bed("amb_wind/amb_wind", [(0, 0), (.9, .40), (inside - .05, .42), (inside, .14), (trek - .05, .16), (trek, .30), (fig, .24), (gone, .30), (drv, .50), (walk - .05, .5), (walk, .80), (END - 1, 1.0), (END, 0)])
    t, i = .2, 0
    while t < brake + .5:                   # the old engine and the bad road: a low, uneven thudding
        v = .16 if t < inside else .11 if t < trek else .08 if t < fig else .15
        put(f"thud/thud_{i % 4 + 1}", t, v * (1.5 if i % 7 == 3 else 1), .50 + .03 * (i % 3), .15 * (-1) ** i)
        t, i = t + (.31 if t < trek else .46 if t < fig else .27), i + 1
    put("clang/clang_1", inside + 1.1, .10, 1.7, .2)            # the steel cup
    for k, d in enumerate((.35, 2.7)):                          # the pages of the notebook
        put("card/card_1", s["page"] + d - .3, .22, .75 + .1 * k)
    for k in range(5):                                          # her hand on the frost
        put(f"ice/ice_{k % 4 + 1}", frost + .45 + k * .22, .10, 1.5, -.3)
    for k, d in enumerate((0, .12, .22, .4, .5)):               # necks that crack like ice
        put(f"ice/ice_{k % 4 + 1}", turn + d, .30, .62 + .07 * k, .35 * (-1) ** k)
    put("boom/boom_2", turn + .25, .40, .45)
    put("boom/boom_1", brake - .02, .55, .60)                   # the brakes
    put("crumble/crumble_2", brake + .05, .50, .80)
    put("villain/villain_1", brake + .9, .42, .62)
    put("portal/portal_1", brake + 1.7, .22, .55)
    for k, d in enumerate((-.02, .2, .5)):                      # the headlights fail
        put(f"zap/zap_{k % 2 + 1}", gone + d, .28, 1.1 + .1 * k)
    put("boom/boom_2", gone, .60, .42)
    put("clang/clang_1", drv + .15, .22, .60, .5)               # the door, loose in the wind
    put("clang/clang_1", drv + 2.3, .14, .66, .5)
    for k in range(11):                                         # boots in the snow
        put(f"thud/thud_{k % 4 + 1}", walk + .2 + k * .62, .13, 1.45, .18 * (-1) ** k)
    put("wolf/wolf_1", walk + 2.4, .22, .78, -.5)
    put("boom/boom_2", eyes, .45, .45)
    put("zombie/zombie_2", eyes + .35, .45, .72, -.35)
    put("zombie/zombie_3", eyes + 1.5, .55, .76, .4)
    put("wolf/wolf_1", eyes + 2.2, .40, .85, .5)
