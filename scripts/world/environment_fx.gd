class_name EnvironmentFx
extends Node2D
## Light and mood: time of day, season, weather behind the windows, lamps, sun patches on the floor.

const ROOMS := {
	"bedroom": [Rect2(20, 20, 257, 232), Vector2(155, 140), 1.9],
	"bath": [Rect2(44, 251, 158, 113), Vector2(118, 308), 1.15],
	"living": [Rect2(277, 50, 258, 190), Vector2(400, 150), 2.1],
	"kitchen": [Rect2(204, 236, 400, 128), Vector2(470, 300), 2.0],
	"hall": [Rect2(178, 364, 200, 100), Vector2(265, 390), 1.6],
}
const WARM := Color(1.0, 0.8, 0.56)
const SUN := {"winter": [8.0, 17.0], "spring": [6.5, 19.5], "summer": [5.0, 21.5], "autumn": [7.0, 18.5]}
const TREES := {"winter": Color("dbe4f2"), "spring": Color("9cc487"), "summer": Color("6fa062"), "autumn": Color("cf8f52")}

var fridge := false
var night := 0.0
var people: Array = []          # filled by the game scene

var _flat: Apartment
var _mod := CanvasModulate.new()
var _glass := Sprite2D.new()
var _mat := ShaderMaterial.new()
var _lights := {}
var _rays: Array[Polygon2D] = []
var _lamp_off: Array[Sprite2D] = []
var _t := 0.0
var _was_dark := false
var _w := {"clouds": 0.0, "rain": 0.0, "snow": 0.0, "fog": 0.0}


func setup(flat: Apartment) -> void:
	_flat = flat
	add_child(_mod)
	_mat.shader = load("res://shaders/window.gdshader")
	_glass.texture = load("res://assets/world/glass_mask.png")
	_glass.centered = false
	_glass.material = _mat
	_glass.z_index = -19
	add_child(_glass)
	var tex := GradientTexture2D.new()
	tex.width = 128; tex.height = 128
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5); tex.fill_to = Vector2(0.5, 0.0)
	tex.gradient = Gradient.new()
	tex.gradient.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
	tex.gradient.colors = PackedColorArray([Color(1, 1, 1), Color(0.55, 0.55, 0.55), Color(0.15, 0.15, 0.15), Color(0, 0, 0)])
	for r: String in ROOMS:
		_light("room_" + r, ROOMS[r][1], ROOMS[r][2] * 1.5, Color(1.0, 0.86, 0.68), tex)
	_light("lamp0", Vector2(91, 66), 1.3, WARM, tex)
	_light("lamp1", Vector2(212, 66), 1.3, WARM, tex)
	_light("candles", Vector2(412, 262), 0.8, Color(1.0, 0.7, 0.4), tex)
	_light("shelf", Vector2(283, 104), 0.6, Color(1.0, 0.7, 0.4), tex)
	_light("tree", Apartment.TREE_POINT, 1.1, Color(1.0, 0.76, 0.5), tex)
	_light("garland", Vector2(300, 30), 0.7, WARM, tex)
	_light("garland2", Vector2(586, 30), 1.1, WARM, tex)
	_light("garland3", Vector2(616, 168), 0.6, WARM, tex)
	_light("tv", Vector2(500, 184), 1.3, Color(0.7, 0.85, 1.0), tex)
	_light("monitor", Vector2(562, 238), 0.6, Color(0.75, 0.88, 1.0), tex)
	for q: Array in [[109, 135], [139, 166], [310, 357], [366, 427], [437, 481]]:   # sun through the windows
		var p := Polygon2D.new()
		p.polygon = PackedVector2Array([Vector2(q[0], 58), Vector2(q[1], 58), Vector2(q[1] + 42, 150), Vector2(q[0] + 42, 150)])
		p.vertex_colors = PackedColorArray([Color(1, 0.93, 0.74, 0.30), Color(1, 0.93, 0.74, 0.30), Color(1, 0.93, 0.74, 0.02), Color(1, 0.93, 0.74, 0.02)])
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		p.material = m
		p.z_index = -4
		add_child(p)
		_rays.append(p)
	for i in 2:
		var s := Sprite2D.new()
		s.texture = load("res://assets/props/lamp_off.png")
		s.position = [Vector2(91.5, 65.5), Vector2(212, 66)][i]
		s.z_index = -9
		add_child(s)
		_lamp_off.append(s)
	_was_dark = _daylight() < 0.5


func _light(id: String, pos: Vector2, size: float, color: Color, tex: Texture2D) -> void:
	var l := PointLight2D.new()
	l.texture = tex
	l.position = pos
	l.texture_scale = size
	l.color = color
	l.energy = 0.0
	l.enabled = false
	add_child(l)
	_lights[id] = l


func _daylight() -> float:
	var s: Array = SUN[Weather.season()]
	var h := Clock.hours_f()
	return smoothstep(s[0] - 1.0, s[0] + 0.8, h) * (1.0 - smoothstep(s[1] - 0.8, s[1] + 1.2, h))


func _process(delta: float) -> void:
	if _flat == null:
		return
	_t += delta
	var season := Weather.season()
	var s: Array = SUN[season]
	var h := Clock.hours_f()
	var day := _daylight()
	night = 1.0 - day
	var dusk := maxf(1.0 - absf(h - s[0] - 0.2) / 1.6, 1.0 - absf(h - s[1]) / 1.8)
	dusk = clampf(dusk, 0.0, 1.0)
	var k := minf(1.0, delta * 0.8)
	var kind := Weather.kind
	for w: Array in [["clouds", 0.15 if kind == Weather.Kind.SUN else (0.7 if kind == Weather.Kind.FOG else 1.0)], ["rain", 1.0 if kind == Weather.Kind.RAIN else 0.0],
			["snow", 1.0 if kind == Weather.Kind.SNOW else 0.0], ["fog", 1.0 if kind == Weather.Kind.FOG else 0.0]]:
		_w[w[0]] = lerpf(_w[w[0]], w[1], k)
	var gloom: float = _w.clouds * 0.5 + _w.rain * 0.3
	var col := Color(0.40, 0.40, 0.62).lerp(Color(1.0, 0.99, 0.97), day)
	col = col.lerp(Color(1.0, 0.80, 0.70) * (0.55 + 0.45 * day), dusk * 0.45 * (1.0 - gloom * 0.6))
	col = col.lerp(col * Color(0.86, 0.90, 0.97), gloom * day)
	if season == "winter":
		col *= Color(0.98, 0.99, 1.02)
	elif season == "autumn":
		col *= Color(1.0, 0.98, 0.94)
	col.a = 1.0
	_mod.color = _mod.color.lerp(col, minf(1.0, delta * 3.0)) if _t > 0.2 else col

	var top := Color("16183a").lerp(Color("7fb0e6"), day).lerp(Color("8a7ab8"), dusk * 0.6)
	var low := Color("2c2f5c").lerp(Color("cfe3f7"), day).lerp(Color("f7b48c"), dusk * 0.8)
	top = top.lerp(Color(0.62, 0.68, 0.78).lerp(Color("1b1c33"), night), _w.clouds * 0.7)
	low = low.lerp(Color(0.78, 0.82, 0.88).lerp(Color("26283f"), night), _w.clouds * 0.7)
	var fire := Clock.month == 1 and Clock.day == 1 and h < 2.0 or Clock.month == 12 and Clock.day == 31 and h >= 23.0
	for u: Array in [["sky_top", top], ["sky_low", low], ["tree_col", TREES[season]], ["night", night], ["t", fmod(_t, 1000.0)], ["fireworks", 1.0 if fire else 0.0],
			["clouds", _w.clouds], ["rain", _w.rain], ["snow", _w.snow], ["fog", _w.fog]]:
		_mat.set_shader_parameter(u[0], u[1])
	for p in _rays:
		p.modulate.a = day * (1.0 - gloom * 1.2) * (0.7 + 0.3 * dusk)
		p.visible = p.modulate.a > 0.02

	_update_lights(delta)
	Audio.loop("rain", "rain", 0.32 * _w.rain if _w.rain > 0.3 and Clock.running else 0.0)
	Audio.loop("wind", "wind", 0.16 if _w.snow > 0.5 and Clock.running else 0.0)


func _update_lights(delta: float) -> void:
	var st := _flat.state
	var dark := night > 0.5
	if dark != _was_dark:      # lamps follow the evening, the player may still switch them
		_was_dark = dark
		st.lamps = [dark, dark]
	var awake_in := {}
	var asleep := 0
	for p: Person in people:
		if p.is_asleep():
			asleep += 1
			continue
		for r: String in ROOMS:
			if (ROOMS[r][0] as Rect2).has_point(p.position):
				awake_in[r] = true
	if asleep == 2:
		st.lamps = [false, false]
	var flick := 0.9 + 0.1 * sin(_t * 9.0) * sin(_t * 5.3)
	var garland := 0.75 + 0.25 * sin(_t * 1.7)
	var target := {
		"lamp0": 0.85 * night if st.lamps[0] else 0.0, "lamp1": 0.85 * night if st.lamps[1] else 0.0,
		"candles": (0.35 + 0.5 * night) * flick if asleep < 2 else 0.0, "shelf": 0.5 * night * flick if asleep < 2 else 0.0,
		"tree": (0.15 + 0.75 * night) * garland if _flat.tree_time() and st.garland else 0.0,
		"garland": 0.6 * night, "garland2": 0.7 * night, "garland3": 0.5 * night,
		"tv": (0.15 + 0.65 * night) * (0.85 + 0.15 * sin(_t * 6.0)) if st.tv else 0.0,
		"monitor": 0.2 + 0.6 * night if _flat._monitor.visible else (0.5 if false else 0.0),
	}
	for r: String in ROOMS:
		target["room_" + r] = 0.62 * night if awake_in.has(r) and not (r == "bedroom" and (asleep > 0 or st.lamps[0] or st.lamps[1])) else 0.0
	if fridge:
		target["room_kitchen"] = maxf(target["room_kitchen"], 0.3)
	for id: String in _lights:
		var l: PointLight2D = _lights[id]
		l.energy = lerpf(l.energy, target[id], minf(1.0, delta * 4.0))
		l.enabled = l.energy > 0.01
	(_lights.tv as PointLight2D).color = _flat._screen.glow
	for i in 2:
		_lamp_off[i].visible = not st.lamps[i]
