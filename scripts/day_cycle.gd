class_name DayCycle
## The light over the empire at any time of day. `t` runs 0..1 from midnight to
## midnight. Colors are mixed between the key moments below, so day turns into
## night without a jump. At SUNRISE and SUNSET the sun and the moon change
## places, so there their light and the shadows must be 0.

## t; sky color and strength; sun (or moon) color and strength on flat ground;
## tint of the screen on the west and the east side; darkness of the corners;
## strength of shadows; lamps in the windows.
const KEYS := [
	[0.00, Color(0.5, 0.58, 1.0), 0.2, Color(0.62, 0.72, 1.0), 0.07, Color(0.92, 0.94, 1.0), Color(0.82, 0.84, 1.0), 0.32, 0.5, 1.0],
	[0.19, Color(0.5, 0.58, 1.0), 0.2, Color(0.62, 0.72, 1.0), 0.06, Color(0.92, 0.94, 1.0), Color(0.82, 0.84, 1.0), 0.32, 0.5, 1.0],
	[0.23, Color(0.72, 0.7, 1.0), 0.36, Color(1.0, 0.72, 0.7), 0.0, Color(0.9, 0.88, 1.0), Color(1.0, 0.86, 0.86), 0.3, 0.0, 0.8],
	[0.29, Color(0.9, 0.88, 1.0), 0.46, Color(1.0, 0.82, 0.74), 0.4, Color(0.92, 0.9, 1.0), Color(1.0, 0.94, 0.88), 0.22, 1.0, 0.2],
	[0.38, Color(0.94, 0.96, 1.0), 0.44, Color(1.0, 0.98, 0.94), 0.48, Color(1.0, 1.0, 1.0), Color(0.97, 0.98, 1.0), 0.14, 1.0, 0.0],
	[0.62, Color(0.94, 0.96, 1.0), 0.44, Color(1.0, 0.98, 0.94), 0.48, Color(1.0, 1.0, 1.0), Color(0.97, 0.98, 1.0), 0.14, 1.0, 0.0],
	[0.73, Color(0.9, 0.9, 1.0), 0.46, Color(1.0, 0.82, 0.62), 0.46, Color(1.0, 0.95, 0.88), Color(0.84, 0.79, 0.97), 0.26, 1.0, 0.25],
	[0.79, Color(0.8, 0.7, 1.0), 0.36, Color(1.0, 0.6, 0.55), 0.24, Color(1.0, 0.86, 0.84), Color(0.78, 0.74, 0.98), 0.3, 0.9, 0.7],
	[0.83, Color(0.62, 0.6, 1.0), 0.32, Color(0.9, 0.6, 0.8), 0.0, Color(0.96, 0.86, 0.96), Color(0.8, 0.8, 1.0), 0.32, 0.0, 0.95],
	[0.89, Color(0.5, 0.58, 1.0), 0.2, Color(0.62, 0.72, 1.0), 0.06, Color(0.92, 0.94, 1.0), Color(0.82, 0.84, 1.0), 0.32, 0.5, 1.0],
	[1.00, Color(0.5, 0.58, 1.0), 0.2, Color(0.62, 0.72, 1.0), 0.07, Color(0.92, 0.94, 1.0), Color(0.82, 0.84, 1.0), 0.32, 0.5, 1.0],
]
const SUNRISE := 0.23
const SUNSET := 0.83
## The sun never gets lower than this over the map, so shadows stay readable.
const LOWEST := 22.0


static func at(t: float) -> Dictionary:
	t = fposmod(t, 1.0)
	var k := 0
	while k < KEYS.size() - 2 and t >= KEYS[k + 1][0]:
		k += 1
	var a: Array = KEYS[k]
	var b: Array = KEYS[k + 1]
	var f := smoothstep(0.0, 1.0, inverse_lerp(a[0], b[0], t))

	# Sun by day, moon by night: each rises on the right and sets on the left.
	var day := t >= SUNRISE and t < SUNSET
	var way := inverse_lerp(SUNRISE, SUNSET, t) if day else fposmod(t - SUNSET, 1.0) / (1.0 - SUNSET + SUNRISE)
	var height := deg_to_rad(LOWEST + (48.0 if day else 30.0) * sin(way * PI))
	var direction := Vector2(-cos(way * PI), 0.45 + 0.55 * sin(way * PI)).normalized()

	var sky: Color = a[1].lerp(b[1], f)
	var sun: Color = a[3].lerp(b[3], f)
	var sky_energy := lerpf(a[2], b[2], f)
	var sun_energy := lerpf(a[4], b[4], f)
	var strength := lerpf(a[8], b[8], f)
	var linear_sky := sky.srgb_to_linear()
	var linear_sun := sun.srgb_to_linear()
	var ambient := Vector3(linear_sky.r, linear_sky.g, linear_sky.b) * sky_energy
	var total := ambient + Vector3(linear_sun.r, linear_sun.g, linear_sun.b) * sun_energy
	return {
		"sky": sky, "sky_energy": sky_energy,
		"sun": sun, "sun_energy": sun_energy / sin(height),
		"height": height, "direction": direction,
		## Strength of the shadows, 0..1.
		"strength": strength,
		## Shadow of a point one unit up.
		"reach": direction / tan(height),
		## Light on flat ground, and in a shadow, as colors.
		"total": _as_color(total), "shade": _as_color(total.lerp(ambient, strength)),
		"west": a[5].lerp(b[5], f), "east": a[6].lerp(b[6], f), "corners": lerpf(a[7], b[7], f),
		"lamps": lerpf(a[9], b[9], f),
		## How far the names have turned to their night color, 0..1.
		"night": 1.0 - smoothstep(0.25, 0.285, t) + smoothstep(0.75, 0.785, t), "dawn": t < 0.5,
	}


static func _as_color(linear: Vector3) -> Color:
	return Color(linear.x, linear.y, linear.z).linear_to_srgb()
