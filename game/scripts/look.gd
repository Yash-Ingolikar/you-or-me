class_name Look
## Lighting looks per place, ported from the browser test (tools/stills/look.js).
## `curse` runs 0 (golden morning) -> 0.5 (amber dusk) -> 1 (cursed night); values blend between stops.

const CUBBON := [
	{ # 0: golden morning greens
		"sun_color": Color("ffe2b4"), "sun": 1.35, "sun_elev": 30.0, "sun_azim": 140.0,
		"sky_top": Color("5d97d4"), "sky_horizon": Color("f6e2bd"), "ground": Color("a8b48c"),
		"fog": Color("e9dcbc"), "fog_near": 60.0, "fog_far": 210.0, "fog_amount": 0.55,
		"ambient": 0.75, "exposure": 1.0, "saturation": 0.92, "glow": 0.25, "lamps": 0.0,
	},
	{ # 0.5: amber dusk, lamps come on
		"sun_color": Color("ffa060"), "sun": 1.15, "sun_elev": 15.0, "sun_azim": 115.0,
		"sky_top": Color("34406e"), "sky_horizon": Color("ee9a63"), "ground": Color("6a5a4a"),
		"fog": Color("b98b72"), "fog_near": 45.0, "fog_far": 160.0, "fog_amount": 0.7,
		"ambient": 1.15, "exposure": 1.1, "saturation": 0.85, "glow": 0.55, "lamps": 0.7,
	},
	{ # 1: cursed night, grey-purple
		"sun_color": Color("b7a9ff"), "sun": 0.75, "sun_elev": 38.0, "sun_azim": 200.0,
		"sky_top": Color("150f26"), "sky_horizon": Color("4a3c5e"), "ground": Color("231d2c"),
		"fog": Color("3b3550"), "fog_near": 25.0, "fog_far": 110.0, "fog_amount": 0.85,
		"ambient": 2.0, "exposure": 1.35, "saturation": 0.55, "glow": 0.75, "lamps": 1.1,
	},
]

## Mumbai: hazy orange evening rush hour -> streetlights and blue screens -> the lab's neon night.
const MUMBAI := [
	{ # 0: hazy orange evening, smog in the air
		"sun_color": Color("ffd0a8"), "sun": 1.15, "sun_elev": 18.0, "sun_azim": 250.0,
		"sky_top": Color("4c6694"), "sky_horizon": Color("efbc95"), "ground": Color("5d5650"),
		"fog": Color("c4a593"), "fog_near": 45.0, "fog_far": 160.0, "fog_amount": 0.65,
		"ambient": 0.9, "exposure": 1.05, "saturation": 0.95, "glow": 0.45, "lamps": 0.6,
	},
	{ # 0.5: dusk, orange streetlights on, screens glowing blue
		"sun_color": Color("ff8a5c"), "sun": 0.8, "sun_elev": 8.0, "sun_azim": 255.0,
		"sky_top": Color("1d2550"), "sky_horizon": Color("b8607a"), "ground": Color("3a3340"),
		"fog": Color("8a6878"), "fog_near": 35.0, "fog_far": 130.0, "fog_amount": 0.7,
		"ambient": 1.4, "exposure": 1.2, "saturation": 0.95, "glow": 0.7, "lamps": 1.0,
	},
	{ # 1: night, the lab's cyan and magenta neon
		"sun_color": Color("9fbcff"), "sun": 0.85, "sun_elev": 42.0, "sun_azim": 200.0,
		"sky_top": Color("0c1230"), "sky_horizon": Color("5a2f78"), "ground": Color("2a2440"),
		"fog": Color("4a3a7a"), "fog_near": 30.0, "fog_far": 120.0, "fog_amount": 0.7,
		"ambient": 2.6, "exposure": 1.45, "saturation": 1.08, "glow": 1.0, "lamps": 1.4,
	},
]
## Manali: a cold grey-blue afternoon in the snow -> the blizzard at dusk -> a dark blizzard night on the peak.
const MANALI := [
	{ # 0: cold bright afternoon, soft snow light
		"sun_color": Color("e6eeff"), "sun": 1.2, "sun_elev": 24.0, "sun_azim": 150.0,
		"sky_top": Color("7f9cc4"), "sky_horizon": Color("dfe7f2"), "ground": Color("c9d3e0"),
		"fog": Color("d8e0ec"), "fog_near": 30.0, "fog_far": 130.0, "fog_amount": 0.75,
		"ambient": 0.6, "exposure": 0.78, "saturation": 0.85, "glow": 0.25, "lamps": 0.3,
	},
	{ # 0.5: the blizzard rolls in, lanterns lit
		"sun_color": Color("aebfe8"), "sun": 0.75, "sun_elev": 12.0, "sun_azim": 120.0,
		"sky_top": Color("2f3e5e"), "sky_horizon": Color("8a98b4"), "ground": Color("6d7890"),
		"fog": Color("9aa6bf"), "fog_near": 14.0, "fog_far": 80.0, "fog_amount": 0.9,
		"ambient": 0.85, "exposure": 0.85, "saturation": 0.75, "glow": 0.5, "lamps": 0.9,
	},
	{ # 1: night blizzard on the peak, blue and violet
		"sun_color": Color("8f9cff"), "sun": 0.45, "sun_elev": 40.0, "sun_azim": 200.0,
		"sky_top": Color("0b1024"), "sky_horizon": Color("2c3352"), "ground": Color("1e2236"),
		"fog": Color("2a3150"), "fog_near": 10.0, "fog_far": 65.0, "fog_amount": 0.9,
		"ambient": 1.2, "exposure": 0.85, "saturation": 0.7, "glow": 0.85, "lamps": 1.3,
	},
]

## Hampi: golden dusk on the granite -> red-violet twilight with torches -> the thunderstorm night of the finale.
const HAMPI := [
	{ # 0: golden dusk, long warm light on the boulders
		"sun_color": Color("ffc27a"), "sun": 1.4, "sun_elev": 12.0, "sun_azim": 255.0,
		"sky_top": Color("4a5f93"), "sky_horizon": Color("f4a96a"), "ground": Color("8a6a4c"),
		"fog": Color("d79c72"), "fog_near": 40.0, "fog_far": 170.0, "fog_amount": 0.6,
		"ambient": 0.85, "exposure": 1.05, "saturation": 1.0, "glow": 0.4, "lamps": 0.6,
	},
	{ # 0.5: twilight, torches burning
		"sun_color": Color("ff8a5c"), "sun": 1.0, "sun_elev": 6.0, "sun_azim": 260.0,
		"sky_top": Color("2a2250"), "sky_horizon": Color("b0606a"), "ground": Color("4a3a40"),
		"fog": Color("86606a"), "fog_near": 30.0, "fog_far": 130.0, "fog_amount": 0.65,
		"ambient": 1.6, "exposure": 1.2, "saturation": 0.95, "glow": 0.7, "lamps": 1.1,
	},
	{ # 1: thunderstorm night: cold blue-grey, rain, lightning (game.gd flashes it)
		"sun_color": Color("a4b4ff"), "sun": 0.55, "sun_elev": 45.0, "sun_azim": 210.0,
		"sky_top": Color("080b16"), "sky_horizon": Color("2c3346"), "ground": Color("1c1e26"),
		"fog": Color("2e3448"), "fog_near": 16.0, "fog_far": 85.0, "fog_amount": 0.85,
		"ambient": 2.1, "exposure": 1.35, "saturation": 0.7, "glow": 0.9, "lamps": 1.4,
	},
]
const PLACES := [CUBBON, MUMBAI, MANALI, HAMPI]

static func at(stops: Array, curse: float) -> Dictionary:
	var x := clampf(curse, 0.0, 1.0) * (stops.size() - 1)
	var i := mini(int(floor(x)), stops.size() - 2)
	var t := x - i
	var a: Dictionary = stops[i]
	var b: Dictionary = stops[i + 1]
	var out := {}
	for k in a:
		if a[k] is Color:
			out[k] = (a[k] as Color).lerp(b[k], t)
		else:
			out[k] = lerpf(a[k], b[k], t)
	return out

## Apply a look to the world environment, the sun and the lamp glow materials.
static func apply(look: Dictionary, env: Environment, sun: DirectionalLight3D, lamp_mats: Array) -> void:
	var sky_mat: ProceduralSkyMaterial = env.sky.sky_material
	sky_mat.sky_top_color = look.sky_top
	sky_mat.sky_horizon_color = look.sky_horizon
	sky_mat.ground_horizon_color = look.sky_horizon
	sky_mat.ground_bottom_color = look.ground
	env.ambient_light_energy = look.ambient
	env.fog_light_color = look.fog
	env.fog_depth_begin = look.fog_near
	env.fog_depth_end = look.fog_far
	env.fog_density = look.fog_amount
	env.tonemap_exposure = look.exposure
	env.adjustment_saturation = look.saturation
	env.glow_intensity = look.glow
	sun.light_color = look.sun_color
	sun.light_energy = look.sun
	sun.rotation_degrees = Vector3(-look.sun_elev, look.sun_azim, 0.0)
	for m in lamp_mats:
		(m as BaseMaterial3D).emission_energy_multiplier = 0.4 + look.lamps * 4.0
