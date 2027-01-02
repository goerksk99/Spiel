extends RefCounted

# NEON BREAKERS – Handschrift der fünf Kämpfer: Effekte ihrer Skills und die Ultimate-Szenen.
#   Kai Blitze · Mora Ketten und Anker · Yuna Sterne · Jinx Störbilder · Ren Schnitte und Stille
#
# Alles hier ist reine Darstellung. Ausgelöst wird über (Angriff, Frame) – dadurch sehen
# Online-Clients dieselben Effekte wie der Host, ohne dass zusätzliche Daten gesendet werden.

const Fx = preload("res://fx.gd")
const BattleFx = preload("res://battle_fx.gd")
const RIBBON = preload("res://fx/ribbon.gdshader")
const GLYPH = preload("res://fx/glyph.gdshader")
const DOMAIN = preload("res://fx/domain.gdshader")
const MAX_LIVE := 190
const STAR := 0
const BRUSH := 1
const PANEL := 2
const GEAR := 3
const ORBIT := 4
const VOLT := 5
const PINK := Color("#ff2f8e")
const CYAN := Color("#2fe6ff")

# Angriff -> [[Frame, Effekt], ...]
const CUES := {
	"Slipstream": [[1, "kai_slip"], [5, "kai_slip"], [9, "kai_cross"]],
	"Volt Upper": [[2, "kai_gather"], [14, "kai_tower"], [19, "kai_spiral"]],
	"Corner Rush": [[2, "kai_gather"], [13, "kai_flurry"], [16, "kai_flurry"], [19, "kai_flurry"], [22, "kai_flurry"], [25, "kai_flurry"], [29, "kai_cross"]],
	"Redline Finish": [[1, "kai_gather"], [8, "kai_slip"], [13, "kai_cross"]],
	"Chain Snare": [[13, "mora_chain"], [20, "mora_yank"]],
	"Concrete Embrace": [[6, "mora_ring"], [23, "mora_cage"], [36, "mora_quake"]],
	"Anchor Drop": [[4, "mora_ring"], [11, "mora_anchor"], [21, "mora_quake"]],
	"Iron Cathedral": [[1, "mora_ring"], [15, "mora_cage"]],
	"Rising Heel": [[3, "yuna_dust"], [15, "yuna_pillar"]],
	"Comet Step": [[6, "yuna_dust"], [10, "yuna_comet"], [14, "yuna_comet"], [18, "yuna_comet"]],
	"Orbit Break": [[5, "yuna_orbit"], [17, "yuna_nova"]],
	"Falling Constellation": [[2, "yuna_orbit"], [11, "yuna_kick"], [17, "yuna_kick"], [23, "yuna_nova"]],
	"False Start": [[1, "jinx_ghost"], [4, "jinx_decoy"], [7, "jinx_ghost"]],
	"Rubberneck": [[2, "jinx_ghost"], [11, "jinx_panel"]],
	"Wrong Way": [[1, "jinx_sign"], [6, "jinx_ghost"], [11, "jinx_ghost"], [17, "jinx_panel"]],
	"Broken Panel": [[1, "jinx_decoy"], [11, "jinx_ghost"], [12, "jinx_panel"]],
	"Palm Reversal": [[1, "ren_circle"]],
	"Fault Line": [[3, "ren_calm"], [11, "ren_low"]],
	"Bodyguard": [[1, "ren_wall"]],
	"Silent Frame": [[1, "ren_calm"], [9, "ren_cut"]],
}

# Effekt -> Klang (Audio-Autoload). Effekte ohne Eintrag sind stumm.
const SOUND := {
	"kai_slip": "dash", "kai_cross": "kai", "kai_gather": "kai", "kai_tower": "kai_thunder", "kai_judgement": "kai_thunder", "kai_flurry": "kai", "kai_punch": "hit", "kai_clap": "hit_heavy", "kai_awaken": "kai_thunder",
	"mora_chain": "mora_chains", "mora_yank": "mora", "mora_cage": "mora_chains", "mora_bind": "mora_chains", "mora_anchor": "mora_anchor", "mora_titan": "mora_anchor", "mora_quake": "crash", "mora_lash": "mora", "mora_awaken": "mora_chains",
	"yuna_pillar": "yuna_comet", "yuna_comet": "yuna_comet", "yuna_orbit": "yuna_stars", "yuna_nova": "yuna_stars", "yuna_kick": "yuna", "yuna_burst": "hit_heavy", "yuna_lines": "yuna_stars", "yuna_fall": "yuna_comet", "yuna_rain": "yuna_comet", "yuna_awaken": "yuna_stars",
	"jinx_ghost": "jinx", "jinx_decoy": "jinx_glitch", "jinx_sign": "jinx_glitch", "jinx_panel": "jinx_glitch", "jinx_hit": "hit_heavy", "jinx_wall": "jinx_glitch", "jinx_collapse": "jinx_collapse", "jinx_awaken": "jinx_glitch",
	"ren_calm": "ren_ring", "ren_circle": "ren_ring", "ren_wall": "ren_ring", "ren_low": "ren_cut", "ren_cut": "ren_cut", "ren_through": "ren_cut", "ren_line": "ren", "ren_shatter": "ren_cut", "ren_awaken": "ren_ring",
}

# Ultimate-Szenen. Koordinaten in Metern aus Sicht des Angreifers: x links, y hoch, z nach vorn
# (das Ziel steht bei z = 1.3).
#   shots: [Beginn, Kamera von, Kamera bis, Blick von, Blick bis, Brennweite (FOV), Neigung]
#   cues:  [Zeit, Effekt]     foe: [Zeit, Zustand, Versatz]   blast: Zeitpunkt des Einschlags
const SCENES := {
	"Kai": {
		"theme": 0,
		"awaken": {"len": 1.9, "shots": [
			[0.0, [0.9, 1.25, 1.5], [0.35, 1.30, 1.15], [0, 1.25, 0], [0, 1.28, 0], 40, 0.10],
			[0.95, [-1.3, 0.35, 2.4], [-1.7, 0.30, 3.3], [0, 1.15, 0], [0, 1.45, 0], 52, -0.12]],
			"cues": [[0.46, "kai_clap"], [0.62, "kai_gather"], [0.80, "kai_gather"], [1.0, "kai_awaken"], [1.25, "kai_spiral"], [1.5, "kai_spiral"]]},
		"ult": {"len": 2.95, "blast": 2.0, "shots": [
			[0.0, [2.3, 1.35, 0.3], [2.0, 1.25, 1.0], [0, 1.15, 0.6], [0, 1.15, 0.8], 48, 0.08],
			[0.70, [-1.5, 1.0, -0.5], [-1.15, 1.25, -0.2], [0, 1.15, 1.1], [0, 1.2, 1.1], 50, -0.10],
			[1.38, [0.75, 0.55, 1.25], [0.55, 0.60, 1.05], [0, 0.95, 0], [0, 0.95, 0], 42, 0.16],
			[1.93, [-2.9, 0.35, 2.3], [-3.6, 0.45, 2.7], [0, 1.2, 0.6], [0, 3.3, 0.6], 62, 0.06]],
			"cues": [[0.02, "kai_slip"], [0.16, "kai_punch"], [0.29, "kai_punch"], [0.42, "kai_punch"], [0.55, "kai_punch"], [0.68, "kai_punch"], [0.81, "kai_punch"], [0.94, "kai_punch"], [1.07, "kai_punch"], [1.2, "kai_punch"],
				[1.45, "kai_gather"], [1.60, "kai_gather"], [1.75, "kai_gather"], [1.95, "kai_tower"], [2.0, "kai_judgement"], [2.2, "kai_judgement"], [2.45, "kai_spiral"], [2.6, "kai_judgement"]],
			"foe": [[0.0, "hit", [0, 0, 1.3]], [1.2, "hit", [0, 0, 1.55]], [1.94, "hit", [0, 0, 1.35]], [1.98, "launched", [0, 0.4, 1.35]], [2.6, "launched", [0, 2.7, 1.5]], [2.95, "launched", [0, 2.9, 1.6]]]}},
	"Mora": {
		"theme": 1,
		"awaken": {"len": 2.0, "shots": [
			[0.0, [0.5, 0.30, 1.7], [0.3, 0.35, 1.45], [0, 0.55, 0], [0, 1.0, 0], 44, 0.06],
			[0.98, [1.2, 0.5, 2.9], [0.3, 0.55, 3.5], [0, 1.15, 0], [0, 1.25, 0], 52, -0.08]],
			"cues": [[0.42, "mora_quake"], [0.55, "mora_bind"], [1.08, "mora_awaken"], [1.15, "mora_ring"]]},
		"ult": {"len": 3.05, "blast": 2.08, "shots": [
			[0.0, [2.5, 1.0, -0.4], [2.3, 1.2, 0.0], [0, 1.1, 0.8], [0, 1.2, 0.9], 50, 0.06],
			[0.55, [-2.6, 0.5, 4.9], [-2.1, 0.5, 4.6], [0, 1.5, 0.5], [0, 2.0, 0.6], 60, -0.08],
			[1.30, [0.75, 0.75, 1.55], [0.55, 0.65, 1.25], [0, 1.25, -0.55], [0, 1.55, -0.55], 50, 0.10],
			[1.72, [3.6, 1.1, 2.6], [3.9, 0.9, 2.9], [0, 3.0, 1.2], [0, 1.0, 1.1], 60, -0.05]],
			"cues": [[0.30, "mora_lash"], [0.42, "mora_lash"], [0.54, "mora_lash"], [0.66, "mora_lash"], [0.78, "mora_lash"], [0.90, "mora_lash"], [1.0, "mora_ring"], [1.40, "mora_ring"], [1.82, "mora_titan"], [2.08, "mora_quake"], [2.16, "mora_quake"]],
			"foe": [[0.0, "hit", [0, 0, 1.3]], [0.55, "launched", [0, 0.3, 1.3]], [1.05, "launched", [0, 1.6, 1.3]], [1.95, "launched", [0, 1.75, 1.3]], [2.08, "down", [0, 0.0, 1.3]], [3.05, "down", [0, 0.0, 1.3]]]}},
	"Yuna": {
		"theme": 2,
		"awaken": {"len": 2.0, "shots": [
			[0.0, [-0.9, 0.8, 1.6], [-0.7, 0.9, 1.5], [0, 0.8, 0], [0, 1.0, 0], 44, 0.08],
			[0.62, [1.0, 0.5, 2.8], [0.5, 1.2, 3.3], [0, 1.3, 0], [0, 2.1, 0], 54, -0.10]],
			"cues": [[0.35, "yuna_dust"], [0.50, "yuna_orbit"], [0.70, "yuna_pillar"], [1.05, "yuna_awaken"], [1.4, "yuna_dust"]]},
		"ult": {"len": 3.05, "blast": 2.24, "shots": [
			[0.0, [1.9, 0.5, 1.6], [2.0, 0.6, 1.5], [0, 1.0, 0.7], [0, 1.9, 0.8], 54, 0.08],
			[0.60, [-2.5, 2.5, 1.9], [-2.0, 3.1, 1.7], [0, 2.9, 0.8], [0, 3.1, 0.8], 50, -0.08],
			[1.36, [3.4, 4.6, 1.9], [3.0, 5.2, 1.5], [0, 4.5, 0.4], [0, 4.9, 0.4], 48, 0.12],
			[2.04, [3.4, 0.7, 3.2], [3.7, 0.8, 3.5], [0, 2.4, 0.9], [0, 0.8, 1.1], 60, -0.06]],
			"cues": [[0.14, "yuna_pillar"], [0.50, "yuna_dust"], [0.72, "yuna_burst"], [0.90, "yuna_burst"], [1.08, "yuna_burst"], [1.26, "yuna_burst"], [1.45, "yuna_lines"], [1.72, "yuna_orbit"], [2.06, "yuna_fall"], [2.24, "yuna_rain"], [2.30, "yuna_rain"]],
			"foe": [[0.0, "hit", [0, 0, 1.3]], [0.15, "launched", [0, 0.2, 1.3]], [0.60, "launched", [0, 2.3, 1.2]], [1.30, "launched", [0, 2.6, 1.2]], [2.15, "launched", [0, 1.9, 1.2]], [2.24, "down", [0, 0.0, 1.3]], [3.05, "down", [0, 0.0, 1.3]]]}},
	"Jinx": {
		"theme": 3,
		"awaken": {"len": 2.0, "shots": [
			[0.0, [0.5, 1.15, 1.4], [0.25, 1.2, 1.1], [0, 1.15, 0.1], [0, 1.25, 0], 42, 0.20],
			[0.60, [-0.7, 1.0, 1.5], [-0.5, 1.05, 1.3], [0, 1.3, 0], [0, 1.3, 0], 42, -0.24],
			[1.06, [0.9, 0.5, 2.7], [0.6, 0.6, 3.2], [0, 1.15, 0], [0, 1.25, 0], 54, 0.14]],
			"cues": [[0.10, "jinx_ghost"], [0.60, "jinx_ghost"], [0.78, "jinx_ghost"], [0.94, "jinx_ghost"], [1.06, "jinx_awaken"], [1.4, "jinx_sign"]]},
		"ult": {"len": 3.05, "blast": 2.22, "shots": [
			[0.0, [1.9, 1.3, 0.2], [1.8, 1.25, 0.4], [0, 1.1, 0.8], [0, 1.1, 0.9], 48, 0.14],
			[0.34, [-1.6, 1.2, -0.2], [-1.5, 1.2, 0.1], [0.3, 1.0, 1.3], [0.3, 1.0, 1.3], 50, -0.18],
			[0.66, [2.0, 0.7, 2.4], [1.8, 0.8, 2.3], [-0.3, 1.2, 1.3], [-0.3, 0.8, 1.3], 50, 0.20],
			[0.98, [-1.9, 1.0, 0.6], [-1.8, 1.0, 0.9], [0, 1.0, 1.9], [0, 1.0, 1.9], 50, -0.14],
			[1.32, [0.7, 1.15, -2.6], [0.45, 1.25, -2.15], [0, 1.15, -0.4], [0, 1.25, -0.6], 44, 0.08],
			[2.20, [3.3, 0.9, -1.9], [3.9, 1.0, -2.4], [0, 1.2, 0.5], [0, 1.1, 0.7], 58, -0.10]],
			"cues": [[0.14, "jinx_hit"], [0.34, "jinx_ghost"], [0.46, "jinx_hit"], [0.66, "jinx_ghost"], [0.80, "jinx_hit"], [0.98, "jinx_ghost"], [1.12, "jinx_hit"], [1.32, "jinx_ghost"], [1.45, "jinx_wall"], [1.65, "jinx_wall"], [1.85, "jinx_wall"], [2.22, "jinx_collapse"]],
			"foe": [[0.0, "hit", [0, 0, 1.3]], [0.46, "hit", [-0.15, 0, 1.3]], [0.80, "hit", [0.15, 0, 1.3]], [1.12, "hit", [0, 0, 1.2]], [2.22, "hit", [0, 0, 1.3]], [2.34, "launched", [0, 0.6, 1.4]], [3.05, "launched", [0, 1.3, 2.0]]]}},
	"Ren": {
		"theme": 4,
		"awaken": {"len": 2.0, "shots": [
			[0.0, [0.25, 1.45, 1.1], [0.18, 1.45, 0.95], [0, 1.42, 0], [0, 1.42, 0], 34, 0.0],
			[0.98, [1.6, 0.9, 2.6], [1.9, 0.9, 3.1], [0, 1.15, 0], [0, 1.15, 0.1], 50, 0.0]],
			"cues": [[0.30, "ren_calm"], [1.05, "ren_awaken"], [1.15, "ren_circle"]]},
		"ult": {"len": 3.10, "blast": 2.24, "shots": [
			[0.0, [1.5, 1.0, 1.0], [1.3, 1.0, 0.8], [0, 1.0, -0.3], [0, 1.0, -0.3], 42, 0.0],
			[0.76, [3.4, 1.0, 1.4], [3.5, 1.0, 1.6], [0, 1.0, 1.4], [0, 1.0, 1.6], 52, 0.0],
			[1.28, [-0.9, 1.25, 5.3], [-0.75, 1.3, 5.0], [0.15, 1.2, 2.6], [0.15, 1.2, 2.6], 44, 0.05],
			[2.20, [-2.6, 0.7, 4.8], [-3.0, 0.8, 5.3], [0, 1.1, 1.8], [0, 1.1, 1.8], 54, -0.04]],
			"cues": [[0.15, "ren_calm"], [0.80, "ren_through"], [1.35, "ren_line"], [1.47, "ren_line"], [1.58, "ren_line"], [1.68, "ren_line"], [1.77, "ren_line"], [1.85, "ren_line"], [1.92, "ren_line"], [1.98, "ren_line"], [2.03, "ren_line"], [2.24, "ren_shatter"]],
			"foe": [[0.0, "hit", [0, 0, 1.3]], [0.80, "stance", [0, 0, 1.3]], [2.22, "stance", [0, 0, 1.3]], [2.26, "launched", [0, 0.3, 1.2]], [3.10, "launched", [0, 1.2, 0.5]]]}},
}

# ---------------------------------------------------------------- Ablauf

# Prüft je Bild, welche Effekte des laufenden Angriffs seit dem letzten Bild fällig wurden.
static func update(r: Node3D, f: Dictionary) -> void:
	var move := String(f.move)
	var frame := int(f.frame)
	if move != String(f.get("sig_move", "")) or frame < int(f.get("sig_frame", 0)):
		f.sig_move = move
		f.sig_frame = 0
	var last := int(f.get("sig_frame", 0))
	f.sig_frame = frame
	# Overdrive gezündet?
	var od := float(f.od_ticks) > 0.0
	if od and not bool(f.get("sig_od", false)) and r._near_player(f.pos, 20.0):
		fire(r, f, {"Kai": "kai_awaken", "Mora": "mora_awaken", "Yuna": "yuna_awaken", "Jinx": "jinx_awaken", "Ren": "ren_awaken"}.get(String(f.char), ""))
	f.sig_od = od
	if move == "" or frame <= last or not r._near_player(f.pos, 15.0):
		return
	for cue in CUES.get(move, []):
		if int(cue[0]) > last and int(cue[0]) <= frame:
			fire(r, f, String(cue[1]))
	var data: Array = r._move_data(f, move)
	var strike := int(data[0]) + 1
	if int(data[3]) > 0 and strike > last and strike <= frame:
		swing(r, f, int(data[4]) >= 4)

# Deckkraft der Effekte: in den Szenen voll, im Kampf zurückhaltend
static func _strength(parent: Node3D) -> float:
	return 1.0 if float(parent.get("cinematic_timer")) > 0.0 else 0.58

static func scene_for(char_key: String, phase: String) -> Dictionary:
	return SCENES[char_key][phase] if SCENES.has(char_key) else {}

# Ort und Zustand des Gegners in der Ultimate-Szene
static func foe_at(scene: Dictionary, t: float) -> Array:
	var track: Array = scene.foe
	var i := 0
	while i < track.size() - 1 and t >= float(track[i + 1][0]):
		i += 1
	var at := _vec(track[i][2])
	if i < track.size() - 1:
		var u := clampf((t - float(track[i][0])) / maxf(float(track[i + 1][0]) - float(track[i][0]), 0.001), 0.0, 1.0)
		at = at.lerp(_vec(track[i + 1][2]), u * (2.0 - u) if float(track[i + 1][2][1]) > at.y else u * u)
	return [String(track[i][1]), at]

# [Kameraort, Blickpunkt, FOV, Neigung] zum Zeitpunkt t, relativ zum Angreifer
static func shot_at(scene: Dictionary, t: float) -> Array:
	var shots: Array = scene.shots
	var i := 0
	while i < shots.size() - 1 and t >= float(shots[i + 1][0]):
		i += 1
	var s: Array = shots[i]
	var till := float(shots[i + 1][0]) if i < shots.size() - 1 else float(scene.len)
	var u := clampf((t - float(s[0])) / maxf(till - float(s[0]), 0.01), 0.0, 1.0)
	u = 1.0 - pow(1.0 - u, 2.2)
	return [_vec(s[1]).lerp(_vec(s[2]), u), _vec(s[3]).lerp(_vec(s[4]), u), float(s[5]), float(s[6])]

static func _vec(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

# ---------------------------------------------------------------- Bausteine

static func _ready_for(parent: Node3D) -> bool:
	return parent != null and parent.is_inside_tree() and DisplayServer.get_name() != "headless" and BattleFx._live < MAX_LIVE

static func _after(parent: Node3D, seconds: float, what: Callable) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	parent.create_tween().tween_callback(what).set_delay(seconds)

static func _view(parent: Node3D, at: Vector3) -> Vector3:
	var cam := parent.get_viewport().get_camera_3d()
	return (cam.global_position - at).normalized() if cam != null else Vector3.BACK

# Band durch mehrere Punkte, zur Kamera gedreht
static func ribbon(parent: Node3D, points: PackedVector3Array, width: float, color: Color, life: float, opt := {}) -> MeshInstance3D:
	if not _ready_for(parent) or points.size() < 2:
		return null
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var n := points.size()
	for i in range(n):
		var along := (points[mini(i + 1, n - 1)] - points[maxi(i - 1, 0)]).normalized()
		var side := along.cross(_view(parent, points[i])).normalized() * width * 0.5
		verts.append(points[i] - side)
		verts.append(points[i] + side)
		uvs.append(Vector2(0, float(i) / float(n - 1)))
		uvs.append(Vector2(1, float(i) / float(n - 1)))
		if i < n - 1:
			var a := i * 2
			idx.append_array(PackedInt32Array([a, a + 1, a + 2, a + 1, a + 3, a + 2]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := ShaderMaterial.new()
	mat.shader = RIBBON
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("flicker", float(opt.get("flicker", 0.0)))
	mat.set_shader_parameter("taper", float(opt.get("taper", 0.0)))
	mat.set_shader_parameter("strength", _strength(parent))
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	BattleFx._own(parent, node, life)
	var tween := node.create_tween()
	var draw := float(opt.get("draw", 0.0))
	if draw > 0.0:
		mat.set_shader_parameter("grow", 0.0)
		tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("grow", v), 0.0, 1.0, draw)
	var hold := maxf(life * 0.45 - draw, 0.0)
	tween.tween_interval(maxf(hold, 0.001))
	tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("fade", v), 1.0, 0.0, maxf(life - draw - hold, 0.02))
	return node

# Gezackter Blitz mit Seitenästen
static func bolt(parent: Node3D, from: Vector3, to: Vector3, color: Color, width := 0.16, life := 0.16, jag := 0.22, forks := 2) -> void:
	if not _ready_for(parent):
		return
	var steps := clampi(int(from.distance_to(to) * 3.2), 4, 22)
	var points := PackedVector3Array()
	for i in range(steps + 1):
		var at := from.lerp(to, float(i) / float(steps))
		if i > 0 and i < steps:
			at += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * jag
		points.append(at)
	ribbon(parent, points, width, color, life, {"flicker": 0.6})
	for k in range(forks):
		var start := points[randi_range(1, steps - 1)]
		var end := start + Vector3(randf_range(-1, 1), randf_range(-0.7, 0.5), randf_range(-1, 1)) * (0.35 + from.distance_to(to) * 0.16)
		bolt(parent, start, end, color, width * 0.55, life * 0.85, jag * 0.7, 0)

static func sky_bolt(parent: Node3D, at: Vector3, color: Color, width := 0.5) -> void:
	if not _ready_for(parent):
		return
	var top := at + Vector3(randf_range(-2.0, 2.0), 13.0, randf_range(-2.0, 2.0))
	bolt(parent, top, at, color, width, 0.28, 0.55, 4)
	bolt(parent, top, at, Color.WHITE, width * 0.4, 0.2, 0.5, 0)
	flash(parent, at + Vector3.UP * 1.2, color, 2.4, 8.0, 0.25)

static func flash(parent: Node3D, at: Vector3, color: Color, energy := 3.0, radius := 6.0, life := 0.25) -> void:
	if not _ready_for(parent):
		return
	var light := OmniLight3D.new()
	light.light_color = color.lightened(0.25)
	light.light_energy = energy
	light.omni_range = radius
	light.position = at
	BattleFx._own(parent, light, life)
	light.create_tween().tween_property(light, "light_energy", 0.0, life)

# Zeichen auf einem Quad: opt = flat (liegt am Boden), yaw (steht, schaut in diese Richtung), turn, spin, rise
static func glyph(parent: Node3D, at: Vector3, shape: int, size: float, color: Color, life: float, opt := {}) -> MeshInstance3D:
	if not _ready_for(parent):
		return null
	var mat := ShaderMaterial.new()
	mat.shader = GLYPH
	mat.set_shader_parameter("shape", shape)
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("seed", randf() * 30.0)
	mat.set_shader_parameter("strength", _strength(parent))
	var fixed: bool = bool(opt.get("flat", false)) or opt.has("yaw")
	mat.set_shader_parameter("billboard", not fixed)
	var node := BattleFx._quad(1.0, mat)
	node.position = at
	if bool(opt.get("flat", false)):
		node.rotation = Vector3(-PI / 2.0, 0, 0)
		node.position.y = maxf(at.y, 0.09)
	elif opt.has("yaw"):
		node.rotation = Vector3(0, float(opt.yaw), float(opt.get("turn", 0.0)))
	BattleFx._own(parent, node, life)
	var turn := float(opt.get("turn", 0.0))
	var spin := float(opt.get("spin", 0.0))
	var from := float(opt.get("from", 0.3))
	node.scale = Vector3.ONE * maxf(size * from, 0.01)
	var tween := node.create_tween().set_parallel(true)
	tween.tween_property(node, "scale", Vector3.ONE * size, life * 0.4).set_trans(Tween.TRANS_BACK if bool(opt.get("pop", false)) else Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(v: float) -> void:
		mat.set_shader_parameter("progress", minf(v * 2.2, 1.0))
		mat.set_shader_parameter("fade", clampf((1.0 - v) * 2.2, 0.0, 1.0))
		mat.set_shader_parameter("turn", turn + spin * v), 0.0, 1.0, life)
	if fixed and spin != 0.0:
		tween.tween_property(node, "rotation", node.rotation + (Vector3(0, spin, 0) if bool(opt.get("flat", false)) else Vector3(0, 0, spin)), life)
	if opt.has("rise"):
		tween.tween_property(node, "position", at + Vector3(opt.rise), life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return node

static func stars(parent: Node3D, at: Vector3, color: Color, count := 10, speed := 5.0, life := 0.7, up := 0.4) -> void:
	if not _ready_for(parent):
		return
	var p := CPUParticles3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.34, 0.34)
	var mat := ShaderMaterial.new()
	mat.shader = GLYPH
	mat.set_shader_parameter("shape", STAR)
	mat.set_shader_parameter("color", color)
	mesh.material = mat
	p.mesh = mesh
	p.amount = count
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = lerpf(180.0, 25.0, clampf(up, 0.0, 1.0))
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed
	p.damping_min = speed * 0.8
	p.damping_max = speed * 1.4
	p.gravity = Vector3(0, -2.0, 0)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.3
	p.scale_amount_curve = BattleFx._shrink_curve()
	p.position = at
	BattleFx._own(parent, p, life + 0.2)
	p.emitting = true

# ---- Ketten und Anker

static var _link_mesh: TorusMesh = null
static var _iron: Dictionary = {}

static func _metal(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not _iron.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("#8d8088").lerp(color, 0.25)
		mat.metallic = 0.75
		mat.roughness = 0.34
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 0.22
		_iron[key] = mat
	return _iron[key]

# Kette, die in `out` Sekunden ausfährt, hält und wieder verschwindet
static func chain(parent: Node3D, from: Vector3, to: Vector3, color: Color, out := 0.10, life := 0.6, size := 1.0, sag := 0.0, bulge := 0.0) -> void:
	if not _ready_for(parent):
		return
	if _link_mesh == null:
		_link_mesh = TorusMesh.new()
		_link_mesh.inner_radius = 0.045
		_link_mesh.outer_radius = 0.085
		_link_mesh.rings = 10
		_link_mesh.ring_segments = 6
	var length := from.distance_to(to)
	var count := clampi(int(length / (0.155 * size)), 3, 90)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = _link_mesh
	multi.instance_count = count
	var along := (to - from) / maxf(length, 0.01)
	var side := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	var third := along.cross(side)
	for i in range(count):
		var u := (float(i) + 0.5) / float(count)
		# Glieder abwechselnd um 90° gedreht, in Zugrichtung gestreckt
		var a := side if i % 2 == 0 else third
		var b := third if i % 2 == 0 else -side
		multi.set_instance_transform(i, Transform3D(Basis(a * size, b * size, along * size * 1.45), from.lerp(to, u) + (Vector3.DOWN * sag + along.cross(Vector3.UP) * bulge) * sin(u * PI)))
	multi.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = _metal(color)
	BattleFx._own(parent, node, life)
	var tween := node.create_tween()
	tween.tween_method(func(v: float) -> void: multi.visible_instance_count = int(v), 0.0, float(count), out)
	tween.tween_interval(maxf(life - out - 0.12, 0.01))
	tween.tween_method(func(v: float) -> void: multi.visible_instance_count = int(v), float(count), 0.0, 0.1)
	ribbon(parent, PackedVector3Array([from, to]), 0.26 * size, color, minf(life, 0.3), {"draw": out, "taper": 0.6})

static func _anchor_node(size: float, color: Color) -> Node3D:
	var root := Node3D.new()
	var mat := _metal(color)
	var add := func(mesh: Mesh, at: Vector3, rot: Vector3) -> void:
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.material_override = mat
		part.position = at
		part.rotation = rot
		root.add_child(part)
	var shank := CylinderMesh.new()
	shank.top_radius = 0.07
	shank.bottom_radius = 0.11
	shank.height = 1.7
	add.call(shank, Vector3(0, 0.95, 0), Vector3.ZERO)
	var bar := CylinderMesh.new()
	bar.top_radius = 0.06
	bar.bottom_radius = 0.06
	bar.height = 0.95
	add.call(bar, Vector3(0, 1.55, 0), Vector3(0, 0, PI / 2.0))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.10
	ring.outer_radius = 0.17
	add.call(ring, Vector3(0, 1.94, 0), Vector3(PI / 2.0, 0, 0))
	# Arme: Bogen aus Segmenten, an den Enden die Flunken
	for side in [-1.0, 1.0]:
		for i in range(5):
			var a := float(i) / 4.0 * 1.15
			var seg := BoxMesh.new()
			seg.size = Vector3(0.26, 0.15 - 0.012 * i, 0.15 - 0.012 * i)
			add.call(seg, Vector3(side * sin(a) * 0.85, 0.95 - cos(a) * 0.85, 0), Vector3(0, 0, side * a))
		var fluke := PrismMesh.new()
		fluke.size = Vector3(0.42, 0.46, 0.13)
		add.call(fluke, Vector3(side * 0.84, 0.74, 0), Vector3(0, 0, side * 0.35))
	root.scale = Vector3.ONE * size
	return root

static func anchor(parent: Node3D, at: Vector3, color: Color, size := 1.0, fall := 0.16, stay := 1.0) -> void:
	if not _ready_for(parent):
		return
	var root := _anchor_node(size, color)
	BattleFx._own(parent, root, fall + stay + 0.3)
	root.position = at + Vector3(0, 9.0, 0)
	root.rotation = Vector3(0.10, randf() * 0.6 - 0.3, 0.12)
	var tween := root.create_tween()
	tween.tween_property(root, "position", at + Vector3(0, -0.16 * size, 0), fall).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_interval(stay)
	tween.tween_property(root, "position", at + Vector3(0, -2.4 * size, 0), 0.28).set_ease(Tween.EASE_IN)
	chain(parent, at + Vector3(0, 11.0, 0), at + Vector3(0, 1.9 * size, 0), color, fall * 0.7, fall + stay * 0.7, 1.0 + size * 0.5)

# ---- Jinx: farbversetzte Nachbilder und Tafeln

static func split_ghost(parent: Node3D, rig: Node3D, life := 0.3, spread := 0.16) -> void:
	if not _ready_for(parent):
		return
	var side := rig.global_transform.basis.x
	var home := rig.position
	for entry in [[PINK, -spread], [CYAN, spread]]:
		rig.position = home + side * float(entry[1]) + Vector3.UP * randf_range(-0.03, 0.05)
		rig.force_update_transform()
		BattleFx.afterimage(parent, rig, entry[0], life)
	rig.position = home
	rig.force_update_transform()

static func panels(parent: Node3D, at: Vector3, count: int, radius: float, size: float, color: Color, life := 0.45) -> void:
	for i in range(count):
		var a := TAU * float(i) / float(maxi(count, 1)) + randf() * 0.7
		var out := Vector3(sin(a), randf_range(-0.35, 0.75), cos(a)) * radius
		glyph(parent, at + out * 0.45, PANEL, size * randf_range(0.5, 1.15), [color, PINK, CYAN][i % 3], life * randf_range(0.7, 1.2), {"turn": randf_range(-0.7, 0.7), "rise": out * 0.8, "spin": randf_range(-1.2, 1.2), "pop": true})

# ---- Ren: hauchdünne, sehr lange Schnitte

static func cut(parent: Node3D, at: Vector3, dir: Vector3, length: float, color: Color, life := 0.35, width := 0.10) -> void:
	var half := dir.normalized() * length * 0.5
	ribbon(parent, PackedVector3Array([at - half, at - half * 0.33, at + half * 0.33, at + half]), width * 2.6, color, life, {"draw": 0.045, "taper": 1.0})
	ribbon(parent, PackedVector3Array([at - half, at, at + half]), width, Color.WHITE, life * 0.9, {"draw": 0.045, "taper": 1.0})

# ---- Bühne einer Ultimate-Szene

static func open_domain(parent: Node3D, at: Vector3, theme: int, color: Color) -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.radius = 11.5
	ball.height = 23.0
	ball.radial_segments = 48
	ball.rings = 24
	var mat := ShaderMaterial.new()
	mat.shader = DOMAIN
	mat.set_shader_parameter("theme", theme)
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("open", 0.0)
	var node := MeshInstance3D.new()
	node.mesh = ball
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Spiegelnder Boden und farbiges Gegenlicht
	var ground := CylinderMesh.new()
	ground.top_radius = 11.4
	ground.bottom_radius = 11.4
	ground.height = 0.01
	ground.radial_segments = 48
	var plate := MeshInstance3D.new()
	plate.mesh = ground
	plate.material_override = mat.duplicate()
	plate.material_override.set_shader_parameter("floor_mode", true)
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plate.position.y = 0.012
	node.add_child(plate)
	for side in [-1.0, 1.0]:
		var rim := OmniLight3D.new()
		rim.light_color = color
		rim.light_energy = 1.0
		rim.omni_range = 8.0
		rim.position = Vector3(3.4 * side, 2.6, 2.4 * side)
		node.add_child(rim)
	parent.add_child(node)
	node.position = Vector3(at.x, 0.0, at.z)
	return node

# ---------------------------------------------------------------- Auslöser

static func _frame_of(f: Dictionary) -> Dictionary:
	var rig: Node3D = f.node
	var fwd := rig.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3(f.facing)
	return {"rig": rig, "at": rig.position, "fwd": fwd, "side": fwd.cross(Vector3.UP), "color": BattleFx.energy_color(Color(f.color))}

static func _bone(rig: Node3D, bone: String, fallback: Vector3) -> Vector3:
	var cache = rig.get_meta("vroid_cache", null)
	if cache == null or not cache.idx.has(bone):
		return fallback
	return cache.sk.global_transform * cache.sk.get_bone_global_pose(int(cache.idx[bone])).origin

# Wo der Gegner steht, auf den der Angriff zielt
static func _aim(r: Node3D, f: Dictionary, reach: float, fallback: Vector3) -> Vector3:
	var scene_foe: Variant = r.cine_foe() if r.has_method("cine_foe") else null
	if scene_foe is Dictionary and int(scene_foe.id) != int(f.id):
		return scene_foe.node.position
	var foe = r._nearest_enemy(f, reach)
	return foe.node.position if foe != null else fallback

static func swing(r: Node3D, f: Dictionary, heavy: bool) -> void:
	if not r._near_player(f.pos, 14.0):
		return
	var o := _frame_of(f)
	var move := String(f.move)
	var c: Color = o.color
	var at: Vector3 = o.at + Vector3.UP * 1.15 + o.fwd * 0.35
	var fist := _bone(o.rig, "J_Bip_R_Hand", at)
	r._sfx("swing_heavy" if heavy else "swing", f.pos)
	match String(f.char):
		"Kai":      # kurzer, harter Strich plus Funken an der Faust
			ribbon(r, PackedVector3Array([at - o.fwd * 0.7, at + o.fwd * 1.05]), 0.42 if heavy else 0.26, c, 0.16, {"taper": 1.0, "draw": 0.03})
			for k in range(3 if heavy else 1):
				bolt(r, fist, at + o.fwd * randf_range(0.7, 1.4) + Vector3(randf_range(-0.5, 0.5), randf_range(-0.5, 0.5), randf_range(-0.5, 0.5)), c, 0.09, 0.14, 0.12, 1)
		"Mora":      # breiter, schwerer Bogen mit Staub
			Fx.slash_arc(r, at, o.fwd, c, 1.9 if heavy else 1.35, 190.0 if heavy else 130.0, 12.0 if move != "Smash" else 86.0, 0.30)
			if heavy:
				BattleFx.dust(r, o.at + o.fwd * 0.8, 6, 0.9, 3.4, 0.6)
		"Yuna":      # Mondsichel in Trittrichtung, Sterne lösen sich
			var tilt: float = {"Jab": 76.0, "Cross": 8.0, "Roundhouse": -8.0, "Smash": 88.0, "Heavy": 22.0, "Launcher": 84.0, "Rising Heel": 86.0, "Comet Step": 4.0, "Orbit Break": 0.0}.get(move, 30.0)
			Fx.slash_arc(r, at, o.fwd, c, 2.0 if heavy else 1.5, 320.0 if move in ["Roundhouse", "Heavy", "Orbit Break"] else 190.0, tilt, 0.28)
			stars(r, at + o.fwd * 0.9, c.lightened(0.35), 8 if heavy else 4, 4.0, 0.5, 0.0)
		"Jinx":      # zweifarbig versetzter Bogen
			var lean := randf_range(-60.0, 60.0)
			Fx.slash_arc(r, at + o.side * 0.09, o.fwd, PINK, 1.6 if heavy else 1.2, 150.0, lean, 0.2)
			Fx.slash_arc(r, at - o.side * 0.09, o.fwd, CYAN, 1.5 if heavy else 1.15, 150.0, lean + 7.0, 0.2)
			if heavy:
				panels(r, at + o.fwd * 0.8, 3, 0.7, 0.42, c, 0.3)
		"Ren":      # ein einziger feiner Schnitt
			var slope := randf_range(-0.5, 0.5)
			cut(r, at + o.fwd * 0.75, o.side + Vector3.UP * slope, 3.6 if heavy else 2.1, c, 0.3 if heavy else 0.2, 0.07)
		_:
			Fx.slash_arc(r, at, o.fwd, c, 1.7 if heavy else 1.25, 150.0, 18.0, 0.24)

# Zusatz zum allgemeinen Trefferstern, in der Sprache des Angreifers
static func hit(r: Node3D, f: Dictionary, at: Vector3, dir: Vector3, power: float) -> void:
	var c: Color = BattleFx.energy_color(Color(f.color))
	var strong := power >= 1.0
	r._sfx(String(f.char).to_lower(), at)
	match String(f.char):
		"Kai":
			for k in range(4 if strong else 2):
				bolt(r, at, at + Vector3(randf_range(-1, 1), randf_range(-0.8, 1), randf_range(-1, 1)).normalized() * (1.3 if strong else 0.7), c, 0.10 if strong else 0.06, 0.18, 0.14, 1)
		"Mora":
			if strong:
				glyph(r, at, GEAR, 2.2, c, 0.35, {"spin": 1.6, "from": 0.2})
				BattleFx.rocks(r, at, 6, 5.0)
		"Yuna":
			stars(r, at, c.lightened(0.3), 12 if strong else 5, 6.0, 0.6, 0.0)
			if strong:
				glyph(r, at, STAR, 2.0, c, 0.24, {"turn": 0.4, "spin": 0.5})
		"Jinx":
			panels(r, at, 5 if strong else 2, 0.9 if strong else 0.5, 0.5 if strong else 0.3, c, 0.35)
		"Ren":
			cut(r, at, Vector3(randf_range(-1, 1), randf_range(-0.8, 0.8), randf_range(-1, 1)), 4.2 if strong else 2.0, c, 0.26, 0.08)

static func fire(r: Node3D, f: Dictionary, cue: String) -> void:
	if cue == "" or not _ready_for(r):
		return
	var o := _frame_of(f)
	var sound := String(SOUND.get(cue, ""))
	if sound != "":
		r._sfx(sound, f.pos)
	var at: Vector3 = o.at
	var fwd: Vector3 = o.fwd
	var c: Color = o.color
	var rig: Node3D = o.rig
	var chest := at + Vector3.UP * 1.15
	var ground := Vector3(at.x, 0.0, at.z)
	match cue:
		# ------------------------------------------------ Kai
		"kai_slip":
			BattleFx.afterimage(r, rig, c, 0.32)
			ribbon(r, PackedVector3Array([chest - fwd * 2.2, chest]), 0.5, c, 0.22, {"taper": 1.0})
			bolt(r, at - fwd * 1.5 + Vector3.UP * 0.3, chest, c, 0.10, 0.18, 0.2, 2)
		"kai_cross":
			for k in range(3):
				bolt(r, _bone(rig, "J_Bip_R_Hand", chest), chest + fwd * 2.4 + Vector3(randf_range(-0.7, 0.7), randf_range(-0.5, 0.6), randf_range(-0.7, 0.7)), c, 0.16, 0.2, 0.2, 2)
			glyph(r, chest + fwd * 0.9, VOLT, 1.9, c, 0.22, {"yaw": atan2(fwd.x, fwd.z), "from": 0.3})
			flash(r, chest + fwd, c, 2.4, 5.0)
		"kai_gather":
			var fist := _bone(rig, "J_Bip_R_Hand", chest)
			for k in range(4):
				var a := randf() * TAU
				bolt(r, ground + Vector3(sin(a), 0.05, cos(a)) * randf_range(0.8, 1.5), fist, c, 0.08, 0.2, 0.16, 1)
			flash(r, fist, c, 1.6, 3.5, 0.2)
		"kai_tower", "kai_judgement":
			var aim := _aim(r, f, 3.0, ground + fwd * 1.0)
			var foot := Vector3(aim.x, 0.0, aim.z)
			sky_bolt(r, foot, c, 0.7 if cue == "kai_judgement" else 0.5)
			if cue == "kai_judgement":
				for k in range(3):
					var a := randf() * TAU
					sky_bolt(r, foot + Vector3(sin(a), 0, cos(a)) * randf_range(1.8, 4.0), c, 0.28)
			glyph(r, foot, VOLT, 4.2, c, 0.45, {"flat": true})
			BattleFx.rocks(r, foot, 8, 7.0)
		"kai_spiral":
			var coil := PackedVector3Array()
			for i in range(25):
				var a := float(i) * 0.62
				coil.append(ground + Vector3(sin(a) * 0.8, float(i) * 0.11 + maxf(at.y - 0.6, 0.0), cos(a) * 0.8))
			ribbon(r, coil, 0.15, c, 0.42, {"draw": 0.16, "flicker": 0.3})
		"kai_flurry", "kai_punch":
			var aim := _aim(r, f, 2.8, ground + fwd * 1.2) + Vector3(randf_range(-0.25, 0.25), randf_range(0.8, 1.45), randf_range(-0.25, 0.25))
			ribbon(r, PackedVector3Array([chest + Vector3(randf_range(-0.3, 0.3), randf_range(-0.2, 0.2), 0), aim]), 0.34, c, 0.13, {"taper": 1.0})
			bolt(r, aim, aim + Vector3(randf_range(-1, 1), randf_range(-0.6, 0.9), randf_range(-1, 1)), c, 0.08, 0.14, 0.14, 1)
			if cue == "kai_punch":
				BattleFx.hit(r, aim, c, fwd, 0.7)
				r.punch = maxf(r.punch, 0.35)
		"kai_clap":
			glyph(r, chest + fwd * 0.45, VOLT, 2.2, c, 0.3, {"from": 0.1})
			BattleFx.sparks(r, chest + fwd * 0.45, c, Vector3.UP, 22, 9.0, 180.0, 0.35)
			flash(r, chest + fwd * 0.6, c, 3.0, 5.0)
		"kai_awaken":
			for k in range(6):
				var a := TAU * float(k) / 6.0
				bolt(r, chest, ground + Vector3(sin(a), 0.05, cos(a)) * 3.0, c, 0.11, 0.3, 0.3, 1)
			sky_bolt(r, ground - fwd * 0.9, c, 0.6)
			glyph(r, ground, VOLT, 7.0, c, 0.7, {"flat": true, "spin": 0.8})
		# ------------------------------------------------ Mora
		"mora_chain":
			var hand := _bone(rig, "J_Bip_R_Hand", chest + fwd * 0.5)
			var aim := _aim(r, f, 6.4, ground + fwd * 6.0) + Vector3.UP * 1.1
			for side in [-1.0, 1.0]:      # zwei Ketten, die sich um das Ziel schließen
				chain(r, hand, aim, c, 0.07, 0.5, 1.1, -0.35, 0.85 * side)
			glyph(r, aim, GEAR, 1.3, c, 0.4, {"spin": 2.0})
		"mora_yank":
			var aim := _aim(r, f, 3.0, ground + fwd * 1.3)
			BattleFx.dust(r, aim, 8, 1.0, 3.5, 0.6)
			BattleFx.sparks(r, aim + Vector3.UP, c, -fwd, 14, 9.0, 40.0, 0.3)
		"mora_ring":
			glyph(r, ground, GEAR, 4.4, c, 0.75, {"flat": true, "spin": 1.3, "from": 0.5})
		"mora_cage", "mora_bind":
			var centre := _aim(r, f, 3.0, ground + fwd * 1.1) if cue == "mora_cage" else ground
			for k in range(5):
				var a := TAU * float(k) / 5.0 + 0.3
				var b := a + 2.2
				chain(r, Vector3(centre.x + sin(a) * 1.7, 0.0, centre.z + cos(a) * 1.7), Vector3(centre.x + sin(b) * 0.28, 0.75 + 0.22 * k, centre.z + cos(b) * 0.28), c, 0.09, 0.6, 0.85)
		"mora_anchor":
			anchor(r, ground + fwd * 1.5, c, 1.5, 0.16, 0.75)
		"mora_titan":
			anchor(r, _aim(r, f, 4.0, ground + fwd * 1.3), c, 2.7, 0.26, 1.4)
		"mora_quake":
			var aim := _aim(r, f, 3.0, ground + fwd * 1.2)
			BattleFx.crater(r, aim, c, 4.6, 16)
			Fx.shockwave(r, Vector3(aim.x, 0.07, aim.z), c, 0.6, 4.4, 0.45)
			for k in range(7):
				var a := TAU * float(k) / 7.0
				BattleFx.rocks(r, aim + Vector3(sin(a), 0, cos(a)) * 1.3, 3, 6.5)
			r.impact = maxf(r.impact, 0.9)
		"mora_lash":
			var aim := _aim(r, f, 4.0, ground + fwd * 1.3)
			var a := randf() * TAU
			var high := randf() < 0.5
			chain(r, Vector3(aim.x + sin(a) * (4.5 if high else 2.6), 7.0 if high else 0.0, aim.z + cos(a) * (4.5 if high else 2.6)), aim + Vector3(0, randf_range(0.6, 1.4), 0), c, 0.09, 1.55, 1.25)
			BattleFx.sparks(r, aim + Vector3.UP, c, Vector3.UP, 12, 8.0, 90.0, 0.3)
			r.punch = maxf(r.punch, 0.3)
		"mora_awaken":
			for k in range(8):
				var a := TAU * float(k) / 8.0
				var foot := ground + Vector3(sin(a), 0, cos(a)) * 1.5
				chain(r, foot, foot + Vector3(sin(a) * 2.4, 4.0, cos(a) * 2.4), c, 0.12, 0.9, 1.3)
				BattleFx.dust(r, foot, 2, 0.8, 2.0, 0.6)
			glyph(r, ground, GEAR, 7.5, c, 1.0, {"flat": true, "spin": 1.2})
		# ------------------------------------------------ Yuna
		"yuna_dust":
			stars(r, ground + Vector3.UP * 0.3, c.lightened(0.3), 10, 4.0, 0.7, 0.9)
			BattleFx.dust(r, ground, 5, 0.6, 2.5, 0.45)
		"yuna_pillar":
			var foot := ground + fwd * 0.7
			for k in range(3):
				ribbon(r, PackedVector3Array([foot + Vector3(0.18 * (k - 1), 0.1, 0), foot + Vector3(0.3 * (k - 1), 3.4 + 0.5 * k, 0)]), 0.24, c if k != 1 else c.lightened(0.5), 0.34, {"draw": 0.07, "taper": 1.0})
			glyph(r, foot + Vector3.UP * 2.6, STAR, 2.0, c, 0.4, {"spin": 0.8})
			stars(r, foot + Vector3.UP, c.lightened(0.4), 14, 8.0, 0.7, 0.95)
		"yuna_comet":
			BattleFx.afterimage(r, rig, c, 0.3)
			ribbon(r, PackedVector3Array([chest - fwd * 2.6 + Vector3.UP * 0.5, chest - fwd * 1.0 + Vector3.UP * 0.18, chest + fwd * 0.5]), 0.75, c, 0.32, {"taper": 1.0})
			glyph(r, chest + fwd * 0.9, STAR, 1.9, c.lightened(0.3), 0.24, {"turn": randf()})
			stars(r, chest - fwd * 0.6, c.lightened(0.4), 5, 2.5, 0.6, 0.0)
		"yuna_orbit":
			glyph(r, ground, ORBIT, 5.0, c, 0.9, {"flat": true, "spin": 1.4, "from": 0.5})
		"yuna_nova":
			for k in range(2):
				Fx.slash_arc(r, ground + Vector3.UP * (0.55 + 0.5 * k), fwd.rotated(Vector3.UP, PI * k), c if k == 0 else Color("#6fb4ff"), 2.6, 340.0, 6.0 - 12.0 * k, 0.36)
			for k in range(6):
				var a := TAU * float(k) / 6.0
				glyph(r, ground + Vector3(sin(a) * 1.0, 0.7, cos(a) * 1.0), STAR, 0.6, c.lightened(0.3), 0.5, {"rise": Vector3(sin(a) * 1.7, 0.2, cos(a) * 1.7), "spin": 1.5})
			Fx.shockwave(r, Vector3(ground.x, 0.07, ground.z), c, 0.5, 3.4, 0.4)
		"yuna_kick", "yuna_burst":
			var aim := _aim(r, f, 3.0, ground + fwd * 1.1) + Vector3.UP * 1.1
			glyph(r, aim, STAR, 3.4, c, 0.26, {"turn": randf() * 1.5, "spin": 0.7})
			Fx.slash_arc(r, chest + fwd * 0.3, fwd, c, 2.0, 260.0, randf_range(-35.0, 35.0), 0.26)
			stars(r, aim, c.lightened(0.4), 10, 6.0, 0.7, 0.0)
			if cue == "yuna_burst":
				BattleFx.hit(r, aim, c, fwd, 1.0)
				r.punch = maxf(r.punch, 0.5)
		"yuna_lines":      # Sternbild um den schwebenden Gegner
			var aim := _aim(r, f, 5.0, ground + fwd * 1.3) + Vector3.UP * 1.0
			var spots: Array = []
			for k in range(7):
				var a := TAU * float(k) / 7.0
				spots.append(aim + Vector3(sin(a) * 1.7, 0.9 * sin(float(k) * 2.4), cos(a) * 1.7))
				glyph(r, spots[k], STAR, 1.0, c.lightened(0.5), 0.95, {"pop": true})
			for k in range(7):
				ribbon(r, PackedVector3Array([spots[k], spots[(k + 3) % 7]]), 0.05, c.lightened(0.3), 0.9, {"draw": 0.25})
		"yuna_fall":
			ribbon(r, PackedVector3Array([ground + Vector3.UP * 7.5, ground + Vector3.UP * 3.0, ground + fwd * 0.7]), 1.5, c, 0.5, {"draw": 0.16, "taper": 0.7})
			ribbon(r, PackedVector3Array([ground + Vector3.UP * 7.5, ground + fwd * 0.7]), 0.5, Color.WHITE, 0.45, {"draw": 0.16, "taper": 0.7})
		"yuna_rain":
			var aim := _aim(r, f, 5.0, ground + fwd)
			for k in range(7):
				var a := randf() * TAU
				var spot := Vector3(aim.x + sin(a) * randf_range(0.8, 4.2), 0.05, aim.z + cos(a) * randf_range(0.8, 4.2))
				_after(r, 0.06 * k, func() -> void:
					ribbon(r, PackedVector3Array([spot + Vector3(2.2, 8.0, 1.0), spot]), 0.4, c, 0.34, {"draw": 0.10, "taper": 0.8})
					_after(r, 0.10, func() -> void:
						stars(r, spot + Vector3.UP * 0.2, c.lightened(0.3), 7, 5.0, 0.6, 0.7)
						BattleFx.crater(r, spot, c, 1.7, 4)))
		"yuna_awaken":
			glyph(r, ground, ORBIT, 8.0, c, 1.2, {"flat": true, "spin": 1.0})
			glyph(r, chest, STAR, 6.0, c, 0.5, {"spin": 0.6})
			stars(r, chest, c.lightened(0.4), 26, 9.0, 1.1, 0.0)
		# ------------------------------------------------ Jinx
		"jinx_ghost":
			split_ghost(r, rig, 0.3, 0.18)
			r.glitch(f, 0.35)
		"jinx_decoy":      # Trugbild stürmt geradeaus weiter
			for k in range(3):
				_after(r, 0.05 * k, func() -> void:
					if not is_instance_valid(rig):
						return
					var home := rig.position
					rig.position = home + fwd * (0.9 + 0.75 * k)
					rig.force_update_transform()
					BattleFx.afterimage(r, rig, [c, PINK, CYAN][k], 0.34)
					rig.position = home
					rig.force_update_transform())
			glyph(r, chest + fwd * 2.2, PANEL, 0.9, c, 0.45, {"pop": true})
		"jinx_sign":
			glyph(r, at + Vector3.UP * 2.25, PANEL, 1.25, c, 0.8, {"pop": true, "turn": 0.12})
		"jinx_panel", "jinx_hit":
			var aim := _aim(r, f, 3.0, ground + fwd * 1.1) + Vector3.UP * 1.1
			panels(r, aim, 5, 1.1, 0.55, c, 0.4)
			split_ghost(r, rig, 0.24, 0.22)
			r.glitch(f, 0.45)
			if cue == "jinx_hit":
				BattleFx.hit(r, aim, PINK if randf() < 0.5 else CYAN, fwd, 1.0)
				r.punch = maxf(r.punch, 0.6)
		"jinx_wall":      # Tafeln stellen sich rings um den Gegner auf
			var aim := _aim(r, f, 5.0, ground + fwd * 1.3)
			for k in range(6):
				var a := TAU * (float(k) + randf() * 0.6) / 6.0
				glyph(r, aim + Vector3(sin(a) * 1.9, randf_range(0.4, 2.7), cos(a) * 1.9), PANEL, 1.15, [c, PINK, CYAN][k % 3], 1.5, {"yaw": a + PI, "pop": true, "turn": randf_range(-0.2, 0.2)})
			r.glitch(f, 0.3)
		"jinx_collapse":
			var aim := _aim(r, f, 5.0, ground + fwd * 1.3) + Vector3.UP * 1.1
			for k in range(12):
				var a := TAU * float(k) / 12.0
				var from := Vector3(sin(a) * 2.6, randf_range(-0.8, 1.9), cos(a) * 2.6)
				glyph(r, aim + from, PANEL, 1.2, [c, PINK, CYAN][k % 3], 0.3, {"rise": -from, "spin": 3.0, "from": 1.0})
			_after(r, 0.14, func() -> void:
				panels(r, aim, 14, 3.2, 1.0, c, 0.8)
				BattleFx.sparks(r, aim, PINK, Vector3.UP, 30, 15.0, 180.0, 0.5)
				BattleFx.sparks(r, aim, CYAN, Vector3.UP, 30, 15.0, 180.0, 0.5))
			r.glitch(f, 1.0)
		"jinx_awaken":
			split_ghost(r, rig, 0.5, 0.4)
			panels(r, chest, 12, 2.6, 0.9, c, 0.8)
			r.glitch(f, 0.9)
		# ------------------------------------------------ Ren
		"ren_calm":
			Fx.shockwave(r, Vector3(ground.x, 0.07, ground.z), c, 0.3, 2.6, 0.7)
		"ren_circle":
			glyph(r, chest + fwd * 0.55, BRUSH, 2.4, c, 0.6, {"yaw": atan2(fwd.x, fwd.z), "from": 0.8})
			glyph(r, ground, BRUSH, 3.4, c, 0.8, {"flat": true, "from": 0.7})
		"ren_wall":
			for k in range(3):
				glyph(r, chest + fwd * (0.55 + 0.22 * k), BRUSH, 1.9 + 0.4 * k, c, 0.5 + 0.08 * k, {"yaw": atan2(fwd.x, fwd.z), "spin": 0.5 * (k - 1)})
			flash(r, chest + fwd, c, 1.4, 4.0)
		"ren_low":
			cut(r, ground + Vector3.UP * 0.22 + fwd * 0.9, o.side, 5.5, c, 0.4, 0.12)
			for k in range(5):      # der Boden reißt in Schnittrichtung auf
				_after(r, 0.03 * k, func() -> void: BattleFx.crater(r, ground + fwd * (0.8 + 0.55 * k), c, 1.3, 3))
		"ren_cut":
			for k in range(4):
				_after(r, 0.035 * k, func() -> void: cut(r, chest + fwd * (0.9 + 0.2 * k), o.side * (1.0 if k % 2 == 0 else -1.0) + Vector3.UP * (0.8 - 0.45 * k), 7.0, c, 0.45, 0.11))
		"ren_through":
			cut(r, chest + fwd * 1.4, fwd, 11.0, c, 0.5, 0.2)
			for k in range(4):
				_after(r, 0.02 * k, func() -> void:
					if is_instance_valid(rig):
						BattleFx.afterimage(r, rig, c, 0.5))
			r.impact_frame = 0.9
		"ren_line":
			var aim := _aim(r, f, 5.0, ground) + Vector3(randf_range(-0.2, 0.2), randf_range(0.5, 1.6), randf_range(-0.2, 0.2))
			cut(r, aim, Vector3(randf_range(-1, 1), randf_range(-0.9, 0.9), randf_range(-1, 1)), 7.5, c, 1.0, 0.07)
		"ren_shatter":
			var aim := _aim(r, f, 5.0, ground) + Vector3.UP * 1.1
			for k in range(14):
				cut(r, aim, Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)), 10.0, c if k % 3 != 0 else Color.WHITE, 0.4, 0.14)
			BattleFx.sparks(r, aim, Color("#dbe9ff"), Vector3.UP, 44, 15.0, 180.0, 0.6)
			glyph(r, Vector3(aim.x, 0.1, aim.z), BRUSH, 8.0, c, 0.9, {"flat": true})
		"ren_awaken":
			glyph(r, ground, BRUSH, 7.5, c, 1.3, {"flat": true, "from": 0.85})
			for k in range(8):
				var a := TAU * float(k) / 8.0
				ribbon(r, PackedVector3Array([ground + Vector3(sin(a) * 2.6, 0.05, cos(a) * 2.6), ground + Vector3(sin(a) * 2.6, 3.2, cos(a) * 2.6)]), 0.10, c, 0.8, {"draw": 0.25, "taper": 1.0})
