"""Sound cues of the Hampi finale films (see hampi_finale.py). Only the game's own CC0 effects, no music."""


def sounds(put, bed, META, END):
    s, gone = META["start"], META["gone"]
    film = META["film"]
    stays = "ana" if gone == "ash" else "ash"

    def storm(rain=0.55, wind=0.30, until=None):
        e = END if until is None else until
        bed("amb_rain/amb_rain", [(0, 0), (0.8, rain), (e - 1.0, rain), (e, 0), (END + 1, 0)])
        bed("amb_wind/amb_wind", [(0, 0), (0.8, wind), (e - 1.0, wind), (e, 0.05 if until else 0), (END + 1, 0)])
        for i, t in enumerate(META["lightning"]):
            if t < END:
                put(f"thunder/thunder_{i % 2 + 1}", t + 0.12, 0.55, 0.9 + 0.08 * (i % 3), -0.3 if i % 2 else 0.3)

    def voice(t, k=1, vol=0.42):          # he has no voice yet: a low stone growl under his words
        put(f"villain/villain_{k}", t, vol, 0.62)

    def beats(t0, t1, vol=0.5, gap=1.05):
        t = t0
        while t < t1:
            put("thud/thud_1", t, vol, 0.55)
            put("thud/thud_2", t + 0.22, vol * 0.7, 0.55)
            t += gap

    def motes(t, vol=0.4):
        put("lantern/lantern_1", t, vol, 0.8)
        put("lantern/lantern_2", t + 0.7, vol * 0.8, 0.9, 0.2)

    if film == "choice":
        storm()
        put("roar/roar_1", 0.7, 0.45, 0.6)
        k = META["kneel"]
        put("boom/boom_1", k, 0.95, 0.6)
        put("boom/boom_2", k + 0.05, 0.6, 0.5)
        for i in range(5):
            put(f"crumble/crumble_{i % 3 + 1}", k + 0.05 + i * 0.16, 0.55 - 0.08 * i, 0.7, 0.3 * (-1) ** i)
        voice(s["knees"] + 0.7, 1)
        voice(s["knees"] + 3.1, 4, 0.34)
        voice(s["locket"] + 0.6, 2, 0.36)
        put("card/card_2", s["locket"] + 0.3, 0.25, 0.7)
        beats(s["close"], s["ask"], 0.34)
        put("pickup/pickup_1", s["hands"] + 1.1, 0.22, 0.7)
        beats(s["ask"], END - 0.6, 0.6, 0.95)
        voice(s["ask"] + 0.7, 1, 0.5)
    elif film == "sacrifice":
        storm(0.48, 0.26)
        put("swing/swing_2", s["let_go"] + 0.15, 0.25, 0.7)
        beats(s["forehead"] + 0.5, s["walk"], 0.30, 1.15)
        for i in range(7):
            put(f"thud/thud_{i % 4 + 1}", s["walk"] + 0.3 + i * 0.62, 0.20, 1.4, 0.1 * (-1) ** i)
        voice(s["give"] + 0.5, 3, 0.40)
        for i in range(3):
            put(f"crumble/crumble_{i + 1}", s["give"] + 0.2 + i * 0.7, 0.28, 0.6)
        motes(s["give"] + 3.8)
        put("heal/heal_1", s["give"] + 4.8, 0.45, 0.7)
        put("power/power_1", s["light"] - 0.2, 0.55, 0.6)
        put("revive/revive_1", META["impact"] - 0.4, 0.6, 0.7)
        put("boom/boom_2", META["impact"], 0.6, 0.55)
        put(f"{gone}_down/{gone}_down_1", META["impact"] + 0.25, 0.40)
        put("thud/thud_3", META["impact"] + 0.7, 0.5, 0.8)
        motes(s["spirit"] + 0.3, 0.5)
        put("heal/heal_2", s["spirit"] + 0.5, 0.35, 0.8)
    elif film == "farewell":
        storm(0.42, 0.24, until=META["break"] + 1.6)
        b = META["break"]
        for i in range(6):
            put(f"crumble/crumble_{i % 3 + 1}", 0.6 + i * 0.75, 0.22 + 0.06 * i, 0.6, 0.3 * (-1) ** i)
        voice(s["crack"] + 1.1, 5, 0.34)
        put("villain_die/villain_die_1", b - 0.3, 0.45, 0.7)
        put("boom/boom_1", b, 0.85, 0.55)
        for i in range(9):
            put(f"crumble/crumble_{i % 3 + 1}", b + 0.1 + i * 0.13, 0.8 - 0.07 * i, 0.65 + 0.04 * i, 0.4 * (-1) ** i)
        motes(b + 0.8)
        put("card/card_1", s["rest"] + 0.3, 0.35, 0.8)
        put("lantern/lantern_3", s["rest"] + 1.4, 0.35, 0.8)
        cups = s["two_cups"]
        bed("amb_wind/amb_wind", [(0, 0), (s["rest"], 0), (s["rest"] + 1, 0.17), (cups - 0.1, 0.17), (cups, 0.18), (END - 1, 0.16), (END, 0)])
        motes(s["bench"] + 2.5, 0.45)
        motes(s["smile"] + 4.9, 0.5)
        put("heal/heal_3", s["smile"] + 5.2, 0.35, 0.7)
        for i in range(8):
            put(f"thud/thud_{i % 4 + 1}", s["star"] + 0.3 + i * 0.7, 0.12, 1.6, 0.1 * (-1) ** i)
        put("lantern/lantern_1", s["star"] + 1.4, 0.5, 1.1)
        bed("amb_fire/amb_fire", [(0, 0), (cups - 0.1, 0), (cups + 0.2, 1.6), (END - 1, 1.6), (END, 0)])
    elif film == "puppets":
        storm(0.52, 0.36)
        voice(s["plead"] + 0.9, 1, 0.5)
        voice(s["name"] + 0.7, 4, 0.55)
        voice(s["name"] + 2.6, 2, 0.45)
        t = META["turn"]
        put("portal/portal_1", t - 0.3, 0.6, 0.55)
        put("zap/zap_1", t, 0.25, 0.7)
        put("boom/boom_2", t + 0.05, 0.6, 0.5)
        beats(s["reach"] + 0.3, s["reach"] + 3.0, 0.40, 1.25)      # two hearts, and then none
        a = s["army"]
        for i in range(4):
            put(f"zombie/zombie_{i + 1}", a + 0.4 + i * 1.2, 0.40, 0.75, 0.5 * (-1) ** i)
        voice(a + 1.0, 1, 0.55)
        put("roar/roar_2", a + 5.0, 0.35, 0.55)
    elif film == "together":
        storm(0.52, 0.32)
        beats(0.6, META["blow"] - 0.6, 0.34, 1.05)
        b = META["blow"]
        put("roar/roar_1", b - 1.2, 0.5, 0.6)
        put("swing/swing_1", b - 0.25, 0.7, 0.5)
        put("boom/boom_1", b, 1.0, 0.5)
        put("boom/boom_3", b + 0.05, 0.7, 0.45)
        for i in range(6):
            put(f"crumble/crumble_{i % 3 + 1}", b + 0.1 + i * 0.15, 0.6 - 0.07 * i, 0.7, 0.4 * (-1) ** i)
        put("thud/thud_1", s["still"] + 1.0, 0.30, 0.5)            # one last heartbeat
        put("thud/thud_2", s["still"] + 1.25, 0.20, 0.5)
        put("card/card_2", s["keepsake"] + 0.5, 0.35, 0.7)
        voice(s["keepsake"] + 0.9, 3, 0.38)
        voice(s["alone"] + 1.3, 5, 0.40)
