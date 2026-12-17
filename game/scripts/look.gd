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
