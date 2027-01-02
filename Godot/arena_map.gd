extends Node3D

# NEON BREAKERS – Arena „Kurogane Grove“.
# Baut Gelände, Wald, Tempel, Ferne und Wetter aus Code auf. Die Kampffläche
# (Radius 21 m) ist eben (y = 0); alles hier ist reine Optik ohne Kollision.
# royale.gd ruft: build(), set_pushers(), strike(), leaf_burst(), set_tension(), reset().

const Fx = preload("res://fx.gd")
const FLAT := 21.0                 # bis hier bleibt der Boden eben
const TEMPLE := Vector3(0.0, 4.4, -44.5)
const POND := Vector3(29.0, -0.45, 4.0)
const POND_R := 6.4
const FALLS := Vector3(33.0, 4.0, -70.0)

# Grafikstufe (Menü → Einstellungen): 1 = hoch, 0 = niedrig
static var detail := 1

var lights: Array = []             # {"node", "base", "phase"} – Flackern in royale.gd
var env: Environment
var sun: DirectionalLight3D
var sun_dir := Vector3(0, 0.3, -1)

var _noise_tex: Texture2D
var _noise_img: Image
var _hills := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _mats := {}
var _batches := {}                 # Material -> SurfaceTool (statische Teile werden zusammengefasst)
var _grass_mat: ShaderMaterial
var _sky_mat: ShaderMaterial
var _fence: Array = []
var _lanterns: Array = []
var _debris: Array = []
var _bursts: Array = []
var _burst_next := 0
var _tension := 0.0
var _tension_goal := 0.0
var _flash := 0.0
var _flash_wait := 4.0
var _sun_base := 2.0
var _mountains: Array = []
var _ambient_base := 0.95

# ---------------------------------------------------------------- Aufbau

func build() -> void:
	name = "ArenaMap"
	_rng.seed = 4711
	_hills.seed = 12
	_hills.frequency = 0.035
	_noise_tex = load("res://art/map/noise.png")
	_noise_img = _noise_tex.get_image() if _noise_tex != null else null
	if _noise_img != null and _noise_img.is_compressed():
		_noise_img.decompress()
	_setup_atmosphere()
	_build_ground()
	_build_ring()
	_build_fence()
	_build_trees()
	_build_rocks()
	_build_grass()
	_build_temple(TEMPLE)
	_build_torii(Vector3(0, 0, -25.5), 1.0)
	_build_pagoda(Vector3(-33.0, 6.5, -60.0), 1.5)
	_build_lanterns()
	_build_banners()
	_build_pond()
	_build_backdrop()
	_build_weather()
	_flush()

func _process(delta: float) -> void:
	_update_debris(delta)
	_update_exposure(delta)
	if absf(_tension - _tension_goal) > 0.002:
		_tension = move_toward(_tension, _tension_goal, delta * 0.25)
		_apply_tension()
	if _tension > 0.6 and DisplayServer.get_name() != "headless":
		# Wetterleuchten in den letzten Sturmphasen
		_flash_wait -= delta
		if _flash_wait <= 0.0:
			_flash = 1.0
			_flash_wait = randf_range(3.5, 9.0)
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 3.2)
		if env != null:
			env.background_energy_multiplier = 1.0 + _flash * _flash * 1.1

# ---------------------------------------------------------------- Himmel, Licht, Nebel

func _setup_atmosphere() -> void:
	for node in get_parent().get_children():
		if node is WorldEnvironment:
			env = node.environment
		elif node is DirectionalLight3D and node.name == "SunsetKey":
			sun = node
	sun_dir = _sun_at(26.0)
	if sun != null:
		sun.position = sun_dir * 12.0
		sun.look_at(Vector3.ZERO, Vector3.UP)
		sun.light_color = Color("#ffcda2")
		sun.light_energy = 2.5
		sun.light_specular = 0.10      # sonst harter Glanzfleck auf nassem Pflaster im Gegenlicht
		sun.light_volumetric_fog_energy = 0.7
		sun.directional_shadow_max_distance = 78.0 if detail > 0 else 45.0
		sun.directional_shadow_split_1 = 0.09
		sun.directional_shadow_split_2 = 0.22
		sun.directional_shadow_split_3 = 0.48
		sun.directional_shadow_blend_splits = true
		_sun_base = sun.light_energy
	if env == null:
		return
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = load("res://map/sky.gdshader")
	if ResourceLoader.exists(Fx.HDRI_SKY):
		_sky_mat.set_shader_parameter("panorama", load(Fx.HDRI_SKY))
	env.sky_rotation = Vector3.ZERO
	_sky_mat.set_shader_parameter("sun_dir", _sun_at(13.0))
	_sky_mat.set_shader_parameter("noise_tex", _noise_tex)
	# Wolkenbild so drehen, dass die helle Seite des HDRI hinter der Sonne liegt
	_sky_mat.set_shader_parameter("turn", atan2(sun_dir.x, -sun_dir.z) / TAU + 0.5 - Fx.HDRI_SUN_U)
	env.sky.sky_material = _sky_mat
	env.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.ambient_light_sky_contribution = 0.35
	env.ambient_light_color = Color("#98a4d8")
	env.ambient_light_energy = 0.95
	env.tonemap_exposure = EXPOSURE
	env.adjustment_contrast = 1.10
	env.adjustment_saturation = 1.12
	env.fog_light_color = Color("#b98292")
	env.fog_light_energy = 0.75
	env.fog_sun_scatter = 0.06
	env.fog_density = 0.0024
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.25
	env.fog_height = 0.6
	env.fog_height_density = 0.02
	env.volumetric_fog_enabled = detail > 0
	env.volumetric_fog_density = 0.0024
	env.volumetric_fog_anisotropy = 0.72
	env.volumetric_fog_albedo = Color("#f3c9b0")
	env.volumetric_fog_emission_energy = 0.0
	env.volumetric_fog_length = 62.0
	env.volumetric_fog_sky_affect = 0.0

# Blende: Blickt die Kamera in die Sonne, wird das Bild dunkler und das Leuchten schwächer –
# wie ein Auge, das sich zusammenzieht. Rechnet nur aus der Blickrichtung, pumpt also nicht.
var _iris := 0.0
const EXPOSURE := 0.86

func _update_exposure(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if env == null or cam == null:
		return
	var look := -cam.global_transform.basis.z
	var into := smoothstep(0.55, 0.97, look.dot(_sun_at(13.0)))
	_iris = move_toward(_iris, into, delta * 1.6) if delta < 0.5 else into
	env.tonemap_exposure = EXPOSURE * (1.0 - 0.24 * _iris)
	env.glow_intensity = lerpf(0.55, 0.22, _iris)
	env.glow_hdr_threshold = lerpf(1.25, 1.7, _iris)

# Die Sonne steht schräg hinter dem Tempel (Gegenlicht); das Licht kommt etwas steiler als das Bild
func _sun_at(elevation: float) -> Vector3:
	var lat := deg_to_rad(elevation)
	return Vector3(-0.62 * cos(lat), sin(lat), -0.785 * cos(lat)).normalized()

func set_tension(value: float) -> void:
	_tension_goal = clampf(value, 0.0, 1.0)

func _apply_tension() -> void:
	if _sky_mat != null:
		_sky_mat.set_shader_parameter("tension", snappedf(_tension, 0.05))
	for mi in _mountains:
		mi.material_override.set_shader_parameter("tension", _tension)
	if sun != null:
		sun.light_color = Color("#ffcda2").lerp(Color("#ff6a52"), _tension)
		sun.light_energy = _sun_base * (1.0 - _tension * 0.35)
	if env != null:
		env.fog_light_color = Color("#b98292").lerp(Color("#5c2438"), _tension)
		env.ambient_light_energy = _ambient_base * (1.0 - _tension * 0.3)

# ---------------------------------------------------------------- Materialien

func _tex(path: String) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else null

func _shader(file: String, params := {}) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://map/%s.gdshader" % file)
	mat.set_shader_parameter("noise_tex", _noise_tex)
	for key in params:
		mat.set_shader_parameter(key, params[key])
	return mat

# Benannte PBR-Materialien für Bauten; triplanar, damit keine UVs nötig sind
func _mat(key: String) -> Material:
	if _mats.has(key):
		return _mats[key]
	var m: Material
	match key:
		"stone": m = _pbr("stone", 0.42, Color(0.86, 0.84, 0.88), 1.0)
		"stone_dark": m = _pbr("stone", 0.55, Color(0.46, 0.45, 0.52), 1.0)
		"wood": m = _pbr("wood", 0.55, Color(1.15, 0.85, 0.66), 1.0)
		"wood_dark": m = _pbr("wood", 0.5, Color(0.42, 0.27, 0.21), 0.9)
		"lacquer":
			m = _pbr("wood", 0.45, Color(1.0, 1.0, 1.0), 0.55)
			m.albedo_texture = null
			m.albedo_color = Color("#a3141c")
			m.metallic_specular = 0.55
			m.normal_scale = 0.45
		"plaster":
			m = StandardMaterial3D.new()
			m.albedo_color = Color("#cdb9a2")
			m.roughness = 0.95
		"gold":
			m = StandardMaterial3D.new()
			m.albedo_color = Color("#d9a24a")
			m.metallic = 0.85
			m.roughness = 0.34
		"rope":
			m = StandardMaterial3D.new()
			m.albedo_color = Color("#c49a5e")
			m.roughness = 0.95
		"paper":
			m = StandardMaterial3D.new()
			m.albedo_color = Color("#f2ece2")
			m.roughness = 0.9
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"lamp":
			m = StandardMaterial3D.new()
			m.albedo_color = Color("#ffb765")
			m.emission_enabled = true
			m.emission = Color("#ff9a3c")
			m.emission_energy_multiplier = 2.6
		"red_lamp":
			m = StandardMaterial3D.new()
			m.albedo_color = Color("#d8322a")
			m.emission_enabled = true
			m.emission = Color("#ff3b1e")
			m.emission_energy_multiplier = 1.25
		"roof": m = _shader("roof")
		"shoji": m = _shader("shoji")
		"rock":
			m = _shader("rock", {"cliff_alb": _tex("res://art/map/cliff_alb.webp"), "cliff_nrm": _tex("res://art/map/cliff_nrm.webp"), "moss_alb": _tex("res://art/map/moss_alb.webp")})
		"cliff":
			m = _shader("rock", {"cliff_alb": _tex("res://art/map/cliff_alb.webp"), "cliff_nrm": _tex("res://art/map/cliff_nrm.webp"), "moss_alb": _tex("res://art/map/moss_alb.webp"), "scale": 0.12, "moss_amount": 0.8})
	_mats[key] = m
	return m

func _pbr(kind: String, uv: float, tint: Color, rough: float) -> StandardMaterial3D:
	var base := "res://art/pbr/stone/stone_tiles" if kind == "stone" else "res://art/pbr/wood/japanese_wooden_wall"
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex(base + "_diff_2k.jpg")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = _tex(base + "_nor_gl_2k.png")
	m.roughness_texture = _tex(base + "_rough_2k.png")
	m.roughness = rough
	m.metallic_specular = 0.3
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * uv
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

# ---------------------------------------------------------------- Statische Teile sammeln

func _add(mesh: Mesh, xf: Transform3D, key: String) -> void:
	if not _batches.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_batches[key] = st
	for s in range(mesh.get_surface_count()):
		if (mesh as ArrayMesh) != null and (mesh as ArrayMesh).surface_get_array_index_len(s) == 0:
			# append_from verliert Flächen ohne Index, sobald andere Teile einen haben
			var tool := SurfaceTool.new()
			tool.create_from(mesh, s)
			tool.index()
			mesh = tool.commit()
		_batches[key].append_from(mesh, s, xf)

func _flush() -> void:
	for key in _batches:
		var mi := MeshInstance3D.new()
		mi.name = "Static_" + String(key)
		mi.mesh = _batches[key].commit()
		mi.material_override = _mat(key)
		add_child(mi)
	_batches.clear()

func _box(at: Vector3, size: Vector3, key: String, rot := Vector3.ZERO, base := Transform3D.IDENTITY) -> void:
	var m := BoxMesh.new()
	m.size = size
	_add(m, base * Transform3D(Basis.from_euler(rot), at), key)

func _cyl(at: Vector3, r0: float, r1: float, h: float, key: String, seg := 14, rot := Vector3.ZERO, base := Transform3D.IDENTITY) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = r0
	m.top_radius = r1
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	_add(m, base * Transform3D(Basis.from_euler(rot), at), key)

func _omni(at: Vector3, color: Color, energy: float, radius: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = radius
	l.omni_attenuation = 1.4
	l.light_volumetric_fog_energy = 0.6
	l.distance_fade_enabled = true
	l.distance_fade_begin = 45.0
	add_child(l)
	l.position = at
	lights.append({"node": l, "base": energy, "phase": at.x * 0.7 + at.z * 0.3})
	return l

func _multi(mesh: Mesh, xforms: Array, colors: Array, mats: Array, shadow := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
		if not colors.is_empty():
			mm.set_instance_color(i, colors[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	if mats.size() == 1:
		node.material_override = mats[0]
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

# ---------------------------------------------------------------- Gelände

func _smooth(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)

# Höhe des Geländes: eben in der Arena, außen Hügel, Tempelberg im Norden, Teichmulde im Osten
func height(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	if r <= FLAT:
		return 0.0
	var k := _smooth(FLAT, 50.0, r)
	var h := k * (2.6 + _hills.get_noise_2d(x, z) * 5.0) + _smooth(45.0, 95.0, r) * (7.0 + _hills.get_noise_2d(x + 300.0, z) * 9.0)
	# Tempelterrasse und Treppenschneise
	var t := _smooth(17.0, 12.0, absf(x - TEMPLE.x)) * _smooth(-28.0, -37.5, z) * _smooth(-61.0, -54.0, z)
	h = lerpf(h, TEMPLE.y - 0.3, t)
	var lane := _smooth(5.5, 3.2, absf(x)) * _smooth(-38.0, -37.0, z)
	h = lerpf(h, clampf((-29.0 - z) / 7.5, 0.0, 1.0) * (TEMPLE.y - 0.3) - 0.05, lane)
	var d := Vector2(x - POND.x, z - POND.z).length()
	h = lerpf(h, -0.15, _smooth(POND_R + 6.0, POND_R + 0.5, d))
	return h - _smooth(POND_R + 0.6, POND_R - 2.5, d) * 1.5

func _build_ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radii: Array = [0.0, 6.0, 12.0, 17.0]
	var r := FLAT
	while r < 125.0:
		radii.append(r)
		r += 0.8 if r < 40.0 else (1.8 if r < 62.0 else 5.0)
	var seg := 168
	for ring in radii:
		for i in range(seg + 1):
			var a := TAU * float(i) / float(seg)
			var x := cos(a) * float(ring)
			var z := sin(a) * float(ring)
			var e := 0.4
			var n := Vector3(height(x - e, z) - height(x + e, z), 2.0 * e, height(x, z - e) - height(x, z + e)).normalized()
			st.set_normal(n if float(ring) > FLAT - 0.5 else Vector3.UP)
			st.set_uv(Vector2(x, z))
			st.add_vertex(Vector3(x, height(x, z), z))
	for j in range(radii.size() - 1):
		for i in range(seg):
			var a0 := j * (seg + 1) + i
			var b0 := a0 + seg + 1
			for v in [a0, b0, a0 + 1, a0 + 1, b0, b0 + 1]:
				st.add_index(v)
	var mat := _shader("ground", {
		"stone_alb": _tex("res://art/pbr/stone/stone_tiles_diff_2k.jpg"),
		"stone_nrm": _tex("res://art/pbr/stone/stone_tiles_nor_gl_2k.png"),
		"stone_rgh": _tex("res://art/pbr/stone/stone_tiles_rough_2k.png"),
		"cliff_alb": _tex("res://art/map/cliff_alb.webp")})
	for layer in ["moss", "leaves", "gravel"]:
		mat.set_shader_parameter(layer + "_alb", _tex("res://art/map/%s_alb.webp" % layer))
		mat.set_shader_parameter(layer + "_nrm", _tex("res://art/map/%s_nrm.webp" % layer))
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	ground.mesh = st.commit()
	ground.material_override = mat
	add_child(ground)

func _sample(p: Vector2, channel: int) -> float:
	if _noise_img == null:
		return 0.5
	var s := _noise_img.get_width()
	var c := _noise_img.get_pixel(posmod(int(floor(p.x * s)), s), posmod(int(floor(p.y * s)), s))
	return c[channel]

# CPU-Gegenstück zu ground_masks() in map_common.gdshaderinc (x Pflaster, y Erde, z Laub)
func masks(x: float, z: float) -> Vector3:
	var p := Vector2(x, z)
	var r := p.length()
	var n1 := _sample(p / 46.0, 0)
	var n2 := _sample(p / 17.0, 1)
	var n3 := _sample(p / 7.0, 2)
	var plaza := 1.0 - _smooth(8.3, 8.7, r + (n3 - 0.5) * 1.5)
	var wobble := (n3 - 0.5) * 0.9
	var north := (1.0 - _smooth(1.7, 1.95, absf(x + sin(z * 0.35) * 0.3) + wobble)) if z <= -5.0 and z >= -31.0 else 0.0
	var fade := (r - 8.0) * 0.16
	var cross := (1.0 - _smooth(1.45, 1.7, minf(absf(z), absf(x) if z > 0.0 else 9.0) + wobble + fade * n2 * 1.6)) if r <= 17.5 else 0.0
	var dirt := _smooth(0.50, 0.66, n1 * 0.55 + n2 * 0.45 + (1.0 - _smooth(8.5, 13.0, r)) * 0.26 - _smooth(20.0, 28.0, r) * 0.3)
	var leaf := _smooth(0.52, 0.68, n2 * 0.5 + (1.0 - n1) * 0.42 + _smooth(12.0, 27.0, r) * 0.24)
	return Vector3(maxf(plaza, maxf(north, cross)), dirt, leaf)

# Worauf man läuft (für die Schrittgeräusche)
func surface(x: float, z: float) -> String:
	var r := Vector2(x, z).length()
	if r < 6.28:
		return "wood"
	var m := masks(x, z)
	if r > 6.8 and m.x + m.y > 0.5 and _sample(Vector2(x, z) / 14.0 + Vector2(0.31, 0.31), 1) > 0.80:
		return "wet"      # Pfütze
	if m.x > 0.5 or r < 6.8:
		return "stone"
	return "dirt" if m.y > 0.5 else "grass"

# ---------------------------------------------------------------- Kampfring

func _build_ring() -> void:
	# Holzboden als echte Scheibe (undurchsichtig), Runen leuchten schwach
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.set_tangent(Plane(1, 0, 0, 1))
	var seg := 96
	for i in range(seg):
		for v in [Vector3.ZERO, _polar(6.28, TAU * i / seg), _polar(6.28, TAU * (i + 1) / seg)]:
			st.set_uv(Vector2(v.x / 12.6 + 0.5, v.z / 12.6 + 0.5))
			st.add_vertex(v)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex("res://art/arena/ring_pbr_albedo.png")
	m.albedo_color = Color(0.86, 0.86, 0.92)
	m.normal_enabled = true
	m.normal_texture = _tex("res://art/arena/ring_pbr_normal.png")
	m.normal_scale = 1.3
	m.roughness_texture = _tex("res://art/arena/ring_pbr_rough.png")
	m.metallic_specular = 0.09
	m.emission_enabled = true
	m.emission = Color.BLACK
	m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	m.emission_energy_multiplier = 0.4
	m.emission_texture = _tex("res://art/arena/ring_emission.png")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var disc := MeshInstance3D.new()
	disc.name = "RingFloor"
	disc.mesh = st.commit()
	disc.material_override = m
	disc.position.y = 0.022
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)
	# Randsteine: einzelne, leicht versetzte Blöcke mit Fase
	var n := 30
	for i in range(n):
		var a := TAU * (float(i) + 0.5) / float(n)
		var block := _bevel_box(Vector3(TAU * 6.5 / float(n) - 0.035, 0.13 + _rng.randf() * 0.03, 0.46), 0.035)
		var basis := Basis(Vector3.UP, -a - PI / 2.0) * Basis.from_euler(Vector3(_rng.randf_range(-0.02, 0.02), _rng.randf_range(-0.02, 0.02), _rng.randf_range(-0.015, 0.015)))
		_add(block, Transform3D(basis, _polar(6.5, a) + Vector3.UP * 0.03), "stone")

func _polar(radius: float, a: float) -> Vector3:
	return Vector3(cos(a) * radius, 0.0, sin(a) * radius)

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for v in [a, b, c, a, c, d]:
		st.add_vertex(v)

func _bevel_box(size: Vector3, bevel: float) -> ArrayMesh:
	# Quader mit gefaster Oberkante (fängt Licht, wirkt behauen)
	var h := size * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var low: Array = []
	var mid: Array = []
	var top: Array = []
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		low.append(Vector3(c.x * h.x, -h.y, c.y * h.z))
		mid.append(Vector3(c.x * h.x, h.y - bevel, c.y * h.z))
		top.append(Vector3(c.x * (h.x - bevel), h.y, c.y * (h.z - bevel)))
	for i in range(4):
		var j := (i + 1) % 4
		_quad(st, low[i], low[j], mid[j], mid[i])
		_quad(st, mid[i], mid[j], top[j], top[i])
	_quad(st, top[0], top[1], top[2], top[3])
	st.generate_normals()
	return st.commit()

# ---------------------------------------------------------------- Seilzaun (zerbricht, wenn jemand hineinfliegt)

func _build_fence() -> void:
	var n := 16
	var radius := 7.25
	var post := CylinderMesh.new()
	post.bottom_radius = 0.105
	post.top_radius = 0.09
	post.height = 1.15
	post.radial_segments = 10
	for i in range(n):
		var a0 := TAU * (float(i) + 0.5) / float(n)
		var a1 := TAU * (float(i) + 1.5) / float(n)
		var part := Node3D.new()
		part.name = "Fence%d" % i
		add_child(part)
		var p0 := _polar(radius, a0)
		var p1 := _polar(radius, a1)
		_piece(part, post, p0 + Vector3.UP * 0.575, _mat("wood_dark"))
		var cap := CylinderMesh.new()
		cap.bottom_radius = 0.125
		cap.top_radius = 0.07
		cap.height = 0.13
		cap.radial_segments = 10
		_piece(part, cap, p0 + Vector3.UP * 1.2, _mat("gold"))
		# Durchgänge in den vier Himmelsrichtungen
		var open := (i + 1) % 4 == 0
		if not open:
			_piece(part, _rope_mesh(p0 + Vector3.UP * 0.98, p1 + Vector3.UP * 0.98, 0.16, 0.036), Vector3.ZERO, _mat("rope"))
			_piece(part, _rope_mesh(p0 + Vector3.UP * 0.58, p1 + Vector3.UP * 0.58, 0.08, 0.022), Vector3.ZERO, _mat("rope"))
			for k in [0.28, 0.5, 0.72]:
				var at: Vector3 = p0.lerp(p1, k) + Vector3.UP * (0.98 - 0.16 * 4.0 * k * (1.0 - k) - 0.03)
				var shide := _piece(part, _shide_mesh(), at, _mat("paper"))
				shide.rotation.y = -(a0 + a1) * 0.5 + PI / 2.0
		_fence.append({"node": part, "at": (p0 + p1) * 0.5, "broken": false, "open": open})

func _piece(parent: Node3D, mesh: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)
	return mi

func _rope_mesh(a: Vector3, b: Vector3, sag: float, radius: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 12
	var sides := 6
	var axis := (b - a).normalized()
	var side := axis.cross(Vector3.UP).normalized()
	for s in range(steps + 1):
		var k := float(s) / steps
		var c := a.lerp(b, k) + Vector3.DOWN * sag * 4.0 * k * (1.0 - k)
		for j in range(sides + 1):
			var ang := TAU * j / sides + k * 9.0      # leicht verdrillt
			var dir := side * cos(ang) + Vector3.UP * sin(ang)
			st.set_normal(dir)
			st.add_vertex(c + dir * radius * (1.0 + 0.12 * sin(ang * 3.0 + k * 90.0)))
	for s in range(steps):
		for j in range(sides):
			var q := s * (sides + 1) + j
			for v in [q, q + 1, q + sides + 1, q + 1, q + sides + 2, q + sides + 1]:
				st.add_index(v)
	return st.commit()

func _shide_mesh() -> ArrayMesh:
	# gefaltete Papierstreifen (Shide)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(3):
		var x := (float(k % 2) - 0.5) * 0.05
		var y := -0.085 * k
		st.set_normal(Vector3(0.25 if k % 2 == 0 else -0.25, 0, 1).normalized())
		_quad(st, Vector3(x - 0.045, y, 0.0), Vector3(x + 0.045, y - 0.02, 0.012), Vector3(x + 0.045, y - 0.115, 0.012), Vector3(x - 0.045, y - 0.095, 0.0))
	return st.commit()

# ---------------------------------------------------------------- Natur

func _nature_mesh(key: String) -> Dictionary:
	var packed = load("res://models/nature/%s.gltf" % key)
	if packed == null:
		return {}
	var inst: Node3D = packed.instantiate()
	var out := {}
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		out = {"mesh": mi.mesh, "xf": mi.transform}
		break
	inst.free()
	return out

func _clear_of_buildings(x: float, z: float, margin := 0.0) -> bool:
	if z < -22.0 and absf(x) < 8.0 + margin:
		return false
	if z < -30.0 and z > -56.0 and absf(x) < 17.0 + margin:
		return false
	return Vector2(x - POND.x, z - POND.z).length() > POND_R + 2.2 + margin

func _build_trees() -> void:
	var kinds := ["MapleTree_1", "MapleTree_2", "MapleTree_3", "MapleTree_5", "BirchTree_1", "BirchTree_3", "BirchTree_4"]
	var bark_mats := {}
	var lists := {}
	for key in kinds:
		lists[key] = {"xf": [], "col": []}
	# Ringe: [Radius, Streuung, Anzahl, Höhe]
	var rings := [[24.5, 2.6, 26, 7.2], [31.5, 3.4, 30, 9.0], [41.0, 4.5, 36, 10.5], [53.0, 5.5, 44, 12.0]]
	var maple_tones := [Color("#c8361a"), Color("#e0561c"), Color("#b32218"), Color("#ee7e22"), Color("#d8452a")]
	var gold_tones := [Color("#e8a81e"), Color("#f0bf34"), Color("#d68a18")]
	for ring in rings:
		for i in range(int(ring[2])):
			var a := TAU * (float(i) + _rng.randf_range(-0.32, 0.32)) / float(ring[2])
			var rad: float = ring[0] + _rng.randf_range(-1.0, 1.0) * float(ring[1])
			var x := cos(a) * rad
			var z := sin(a) * rad
			if not _clear_of_buildings(x, z, 1.5):
				continue
			if x > 20.0 and absf(z - POND.z) < 7.5 and rad < 42.0:
				continue                        # freier Blick über den Teich
			var key: String = kinds[_rng.randi() % kinds.size()]
			var gold := key.begins_with("Birch")
			var s: float = float(ring[3]) * _rng.randf_range(0.8, 1.22) / (5.6 if gold else 6.8)
			var basis := Basis(Vector3.UP, _rng.randf() * TAU) * Basis.from_euler(Vector3(_rng.randf_range(-0.05, 0.05), 0, _rng.randf_range(-0.05, 0.05)))
			lists[key].xf.append(Transform3D(basis.scaled(Vector3(s, s * _rng.randf_range(0.92, 1.1), s)), Vector3(x, height(x, z) - 0.12, z)))
			var tones: Array = gold_tones if gold else maple_tones
			lists[key].col.append(Color(tones[_rng.randi() % tones.size()]).srgb_to_linear())
	# Zwei alte Ahorne rahmen den Tempel
	for side in [-1.0, 1.0]:
		var x2: float = side * 13.5
		lists["MapleTree_3"].xf.append(Transform3D(Basis(Vector3.UP, side * 1.2).scaled(Vector3.ONE * 1.75), Vector3(x2, height(x2, -30.0) - 0.2, -30.0)))
		lists["MapleTree_3"].col.append(Color("#d23a1c").srgb_to_linear())
	for key in kinds:
		var data := _nature_mesh(key)
		if data.is_empty() or lists[key].xf.is_empty():
			continue
		var src: Mesh = data.mesh
		var mesh: ArrayMesh = src.duplicate()
		var box := src.get_aabb()
		for s in range(mesh.get_surface_count()):
			var old = src.surface_get_material(s)
			var tex: Texture2D = old.albedo_texture if old is StandardMaterial3D else null
			if tex != null and tex.resource_path.contains("Leaves"):
				mesh.surface_set_material(s, _shader("foliage", {
					"leaf_tex": tex, "crown": Vector3(box.get_center().x, box.position.y + box.size.y * 0.62, box.get_center().z),
					"crown_radius": maxf(box.size.x, box.size.z) * 0.52}))
			else:
				var path := tex.resource_path if tex != null else ""
				if not bark_mats.has(path):
					var bark := StandardMaterial3D.new()
					bark.albedo_texture = tex
					bark.albedo_color = Color(0.72, 0.62, 0.58) if key.begins_with("Maple") else Color(0.92, 0.88, 0.86)
					bark.roughness = 0.95
					bark.metallic_specular = 0.2
					bark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					bark_mats[path] = bark
				mesh.surface_set_material(s, bark_mats[path])
		_multi(mesh, lists[key].xf, lists[key].col, [])
	_build_undergrowth()

func _build_undergrowth() -> void:
	# Büsche am Waldrand und Blumen auf der Wiese
	var bush_tones := [Color("#5d7a2a"), Color("#7d8a2c"), Color("#b4632a"), Color("#47692c")]
	for spec in [["Bush", 30, 1.5], ["Bush_Large", 34, 1.9]]:
		var xf: Array = []
		var col: Array = []
		var data := _nature_mesh(spec[0])
		if data.is_empty():
			continue
		var box: AABB = data.mesh.get_aabb()
		for i in range(int(spec[1])):
			var a := _rng.randf() * TAU
			var r := _rng.randf_range(21.6, 34.0)
			var x := cos(a) * r
			var z := sin(a) * r
			if not _clear_of_buildings(x, z):
				continue
			var s: float = float(spec[2]) * _rng.randf_range(0.6, 1.15) / box.size.y
			xf.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s * 1.15, s, s * 1.15)), Vector3(x, height(x, z) - box.position.y * s - 0.15, z)))
			col.append(Color(bush_tones[_rng.randi() % bush_tones.size()]).srgb_to_linear())
		var mesh: Mesh = data.mesh
		_multi(mesh, xf, col, [_shader("foliage", {"leaf_tex": mesh.surface_get_material(0).albedo_texture, "crown": box.get_center(), "crown_radius": box.size.x * 0.55, "wind": 0.5})])
	for k in range(1, 6):
		var data := _nature_mesh("Flower_%d_Clump" % k)
		if data.is_empty():
			continue
		var xf: Array = []
		var col: Array = []
		for c in range(7):      # Blumen wachsen in Gruppen
			var a := _rng.randf() * TAU
			var r := _rng.randf_range(10.5, 23.0)
			for j in range(5):
				var x := cos(a) * r + _rng.randfn(0.0, 0.7)
				var z := sin(a) * r + _rng.randfn(0.0, 0.7)
				var m := masks(x, z)
				if m.x > 0.2 or m.y > 0.6 or not _clear_of_buildings(x, z, -2.0):
					continue
				var s := _rng.randf_range(0.45, 0.8)
				xf.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, height(x, z) - 0.02, z)))
				col.append(Color.WHITE)
		var mesh: Mesh = data.mesh
		_multi(mesh, xf, col, [_shader("foliage", {"leaf_tex": mesh.surface_get_material(0).albedo_texture, "crown": Vector3(0, 0.3, 0), "crown_radius": 0.25, "use_tint": 0.0, "wind": 1.6})], false)

func _blade_mesh() -> ArrayMesh:
	# Büschel aus neun gebogenen Halmen
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for b in range(9):
		var a := TAU * b / 9.0 + rng.randf() * 0.5
		var root := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.02, 0.13)
		var lean := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.05, 0.2)
		var h := rng.randf_range(0.26, 0.48)
		var side := Vector3(-sin(a + 0.6), 0, cos(a + 0.6)) * rng.randf_range(0.010, 0.016)
		var n := side.cross(Vector3.UP).normalized()
		st.set_normal(n)
		var pts: Array = []
		for k in [0.0, 0.5, 0.82]:
			var c: Vector3 = root + Vector3.UP * h * k + lean * k * k
			pts.append([c - side * (1.0 - k * 0.55), c + side * (1.0 - k * 0.55), k])
		for s in range(2):
			var lo: Array = pts[s]
			var hi: Array = pts[s + 1]
			for v in [[lo[0], lo[2]], [lo[1], lo[2]], [hi[1], hi[2]], [lo[0], lo[2]], [hi[1], hi[2]], [hi[0], hi[2]]]:
				st.set_uv(Vector2(0, v[1]))
				st.add_vertex(v[0])
		for v in [[pts[2][0], 0.82], [pts[2][1], 0.82], [root + Vector3.UP * h + lean, 1.0]]:
			st.set_uv(Vector2(0, v[1]))
			st.add_vertex(v[0])
	return st.commit()

func _build_grass() -> void:
	_grass_mat = _shader("grass")
	set_pushers([])
	if DisplayServer.get_name() == "headless":
		return                      # reine Optik; Server und Tests brauchen kein Gras
	var mesh := _blade_mesh()
	var greens := [Color("#6f8a2c"), Color("#8a9636"), Color("#5a7a2a"), Color("#a79a3e")]
	# In Sektoren geteilt, damit unsichtbare Flächen nicht gezeichnet werden
	var sectors: Array = []
	for i in range(16):
		sectors.append([[], []])
	var tries := 46000 if detail > 0 else 9000
	for i in range(tries):
		var r := sqrt(_rng.randf_range(8.0 * 8.0, 33.0 * 33.0))
		var a := _rng.randf() * TAU
		var x := cos(a) * r
		var z := sin(a) * r
		var m := masks(x, z)
		var d := (1.0 - m.x) * (1.0 - m.y * 0.97) * (1.0 - m.z * 0.80)
		if _rng.randf() > d * (0.35 + 0.65 * _sample(Vector2(x, z) / 9.0, 1)) * 1.25:
			continue
		if not _clear_of_buildings(x, z, -5.0) or Vector2(x - POND.x, z - POND.z).length() < POND_R - 0.1:
			continue
		var s := _rng.randf_range(0.65, 1.15) * lerpf(0.72, 1.5, _smooth(10.0, 24.0, r))
		var basis := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.8, 1.2), s))
		var sec: Array = sectors[int(a / TAU * 8.0) % 8 + (8 if r > 19.0 else 0)]
		sec[0].append(Transform3D(basis, Vector3(x, height(x, z) - 0.02, z)))
		var tone: Color = greens[int(_sample(Vector2(x, z) / 21.0, 0) * 3.99)]
		sec[1].append(tone.lerp(greens[_rng.randi() % 4], 0.35).srgb_to_linear())
	for sec in sectors:
		if not sec[0].is_empty():
			_multi(mesh, sec[0], sec[1], [_grass_mat], false)

# Positionen der Kämpfer für das Gras: Array aus Vector4(x, y, z, Stärke)
func set_pushers(list: Array) -> void:
	if _grass_mat == null:
		return
	var data := PackedVector4Array()
	data.resize(12)
	for i in range(mini(list.size(), 12)):
		data[i] = list[i]
	_grass_mat.set_shader_parameter("pushers", data)

func _rock_mesh(seed_value: int, detail_level := 3) -> ArrayMesh:
	# Unterteilter Ikosaeder, mit Rauschen verformt und hart abgeflacht -> behauene Felsform
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.9
	noise.fractal_octaves = 4
	var cell := FastNoiseLite.new()
	cell.seed = seed_value + 5
	cell.noise_type = FastNoiseLite.TYPE_CELLULAR
	cell.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	cell.frequency = 0.75
	var t := (1.0 + sqrt(5.0)) / 2.0
	var verts: Array = []
	for v in [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]:
		verts.append(v.normalized())
	var faces: Array = [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
	for step in range(detail_level):
		var cache := {}
		var next: Array = []
		for f in range(0, faces.size(), 3):
			var tri := [faces[f], faces[f + 1], faces[f + 2]]
			var mid: Array = []
			for e in range(3):
				var lo: int = mini(tri[e], tri[(e + 1) % 3])
				var hi: int = maxi(tri[e], tri[(e + 1) % 3])
				var id := lo * 100000 + hi
				if not cache.has(id):
					cache[id] = verts.size()
					verts.append(((verts[lo] + verts[hi]) * 0.5).normalized())
				mid.append(cache[id])
			next.append_array([tri[0], mid[0], mid[2], tri[1], mid[1], mid[0], tri[2], mid[2], mid[1], mid[0], mid[1], mid[2]])
		faces = next
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in verts:
		var p: Vector3 = v
		var q := p * 1.3
		var k := 1.0 + noise.get_noise_3dv(q) * 0.55 + cell.get_noise_3dv(q) * 0.28
		p *= k
		p.y = maxf(p.y * 0.82, -0.45)
		st.add_vertex(p)
	for f in faces:
		st.add_index(f)
	st.generate_normals()
	return st.commit()

func _build_rocks() -> void:
	var shapes: Array = []
	for i in range(5):
		shapes.append({"mesh": _rock_mesh(31 + i * 7), "xf": []})
	var add := func(x: float, z: float, s: float, sink := 0.25) -> void:
		var b := Basis(Vector3.UP, _rng.randf() * TAU) * Basis.from_euler(Vector3(_rng.randf_range(-0.25, 0.25), 0, _rng.randf_range(-0.25, 0.25)))
		shapes[_rng.randi() % shapes.size()].xf.append(Transform3D(b.scaled(Vector3(s * _rng.randf_range(0.85, 1.25), s * _rng.randf_range(0.75, 1.2), s)), Vector3(x, height(x, z) - s * sink + s * 0.35, z)))
	# Felsgruppen direkt hinter der Kampfgrenze: ein großer, kleinere angelehnt
	for i in range(17):
		var a := TAU * (float(i) + _rng.randf_range(-0.25, 0.25)) / 17.0
		if absf(wrapf(a + PI / 2.0, -PI, PI)) < 0.24:
			continue
		var c := _polar(_rng.randf_range(21.9, 23.0), a)
		var s := _rng.randf_range(0.75, 1.55)
		if Vector2(c.x - POND.x, c.z - POND.z).length() < POND_R + 2.5:
			s *= 0.5
		add.call(c.x, c.z, s)
		for k in range(_rng.randi_range(1, 3)):
			var o := c + _polar(s * _rng.randf_range(1.0, 1.5), _rng.randf() * TAU)
			if o.length() > 21.4:
				add.call(o.x, o.z, s * _rng.randf_range(0.28, 0.5))
	# Teichufer
	for i in range(20):
		var a := TAU * float(i) / 20.0 + _rng.randf_range(-0.1, 0.1)
		var p := POND + _polar(POND_R + _rng.randf_range(-0.2, 0.4), a)
		if Vector2(p.x, p.z).length() > 21.6:
			add.call(p.x, p.z, _rng.randf_range(0.3, 0.8), 0.1)
	# Hang und Wald
	for i in range(34):
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(27.0, 55.0)
		var p := _polar(r, a)
		if _clear_of_buildings(p.x, p.z, 1.0):
			add.call(p.x, p.z, _rng.randf_range(0.8, 3.0), 0.5)
	for side in [-1.0, 1.0]:      # Felsen stützen die Tempelterrasse
		for k in range(5):
			add.call(side * (11.5 + k * 1.3), -35.4 + _rng.randf_range(-0.8, 0.6), _rng.randf_range(1.2, 2.2), 0.4)
	for shape in shapes:
		_multi(shape.mesh, shape.xf, [], [_mat("rock")])

# ---------------------------------------------------------------- Bauten

# Geschwungenes Walmdach. half: Traufe (x, z), ridge: halbe Firstlänge, lift: hochgezogene Ecken
func _roof(at: Vector3, half: Vector2, rise: float, ridge: float, lift: float, top := 0.0) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var under := SurfaceTool.new()
	under.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 10
	var cols := 18
	var point := func(side: int, u: float, t: float) -> Vector3:
		# t: 0 First, 1 Traufe; u: -1..1 entlang der Seite
		var ex := ridge + (half.x - ridge) * lerpf(top, 1.0, t)
		var ez := half.y * lerpf(top, 1.0, t)
		var p := Vector3.ZERO
		match side:
			0: p = Vector3(u * ex, 0, ez)
			1: p = Vector3(ex, 0, -u * ez)
			2: p = Vector3(-u * ex, 0, -ez)
			3: p = Vector3(-ex, 0, u * ez)
		p.y = rise * pow(1.0 - t, 1.55) + lift * pow(absf(u), 4.0) * t * t
		return p
	for side in range(4):
		var width: float = (half.x if side % 2 == 0 else half.y)
		var slope := Vector2(half.y if side % 2 == 0 else half.x - ridge, rise).length()
		for j in range(rows):
			for i in range(cols):
				var c: Array = []
				for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
					var u: float = float(q[0]) / cols * 2.0 - 1.0
					var t: float = float(q[1]) / rows
					var p: Vector3 = point.call(side, u, t)
					var along: float = p.x if side % 2 == 0 else p.z
					var n: Vector3 = (point.call(side, minf(u + 0.02, 1.0), t) - point.call(side, maxf(u - 0.02, -1.0), t)).cross(point.call(side, u, maxf(t - 0.02, 0.0)) - point.call(side, u, minf(t + 0.02, 1.0)))
					c.append([p, Vector2(along, t * slope), n.normalized() if n.length() > 0.0001 else Vector3.UP])
				# Godot zeigt im Uhrzeigersinn gewickelte Dreiecke
				var outward: bool = (c[1][0] - c[0][0]).cross(c[2][0] - c[0][0]).dot(c[2][2]) < 0.0
				for k in ([0, 1, 2, 0, 2, 3] if outward else [0, 2, 1, 0, 3, 2]):
					st.set_normal(c[k][2])
					var tangent := Vector3.RIGHT if side % 2 == 0 else Vector3.BACK
					st.set_tangent(Plane(tangent.x, tangent.y, tangent.z, 1.0))
					st.set_uv(c[k][1])
					st.add_vertex(at + c[k][0])
				for k in ([0, 2, 1, 0, 3, 2] if outward else [0, 1, 2, 0, 2, 3]):
					under.set_normal(-c[k][2])
					under.add_vertex(at + c[k][0] + Vector3.DOWN * 0.16)
		# Traufkante
		for i in range(cols):
			var a: Vector3 = point.call(side, float(i) / cols * 2.0 - 1.0, 1.0)
			var b: Vector3 = point.call(side, float(i + 1) / cols * 2.0 - 1.0, 1.0)
			var out := (b - a).cross(Vector3.UP).normalized() * -1.0
			under.set_normal(out)
			_quad(under, at + a, at + b, at + b + Vector3.DOWN * 0.18, at + a + Vector3.DOWN * 0.18)
			_quad(under, at + b, at + a, at + a + Vector3.DOWN * 0.18, at + b + Vector3.DOWN * 0.18)
		# Gratziegel an den Ecken
		for j in range(rows):
			var a: Vector3 = point.call(side, 1.0, float(j) / rows)
			var b: Vector3 = point.call(side, 1.0, float(j + 1) / rows)
			var mid := (a + b) * 0.5
			var z_axis := (b - a).normalized()
			var x_axis := Vector3.UP.cross(z_axis).normalized()
			_box(Vector3.ZERO, Vector3(0.22, 0.2, a.distance_to(b) + 0.06), "roof", Vector3.ZERO, Transform3D(Basis(x_axis, z_axis.cross(x_axis), z_axis), at + mid + Vector3.UP * 0.05))
	_add(st.commit(), Transform3D.IDENTITY, "roof")
	_add(under.commit(), Transform3D.IDENTITY, "wood_dark")
	if ridge > 0.05 and top == 0.0:
		_box(at + Vector3(0, rise + 0.14, 0), Vector3(ridge * 2.0 + 0.7, 0.34, 0.42), "roof")
		for s in [-1.0, 1.0]:
			_box(at + Vector3(s * (ridge + 0.35), rise + 0.42, 0), Vector3(0.16, 0.62, 0.34), "gold", Vector3(0, 0, -s * 0.35))

func _shoji(at: Vector3, size: Vector2, yaw := 0.0) -> void:
	var q := QuadMesh.new()
	q.size = size
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(q, 0, Transform3D.IDENTITY)
	var arr := st.commit_to_arrays()
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	for i in range(uv.size()):
		uv[i] = uv[i] * size
	arr[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_add(m, Transform3D(Basis(Vector3.UP, yaw), at), "shoji")

func _hall(at: Vector3, half: Vector2, h: float, bays: int) -> void:
	# Fachwerkhalle: Säulen, Balken, leuchtende Shoji-Felder
	_box(at + Vector3(0, h * 0.5, 0), Vector3(half.x * 2.0 - 0.3, h, half.y * 2.0 - 0.3), "plaster")
	for face in range(4):
		var yaw := PI * 0.5 * face
		var w := half.x if face % 2 == 0 else half.y
		var d := half.y if face % 2 == 0 else half.x
		var n := bays if face % 2 == 0 else maxi(2, int(round(float(bays) * half.y / half.x)))
		var b := Transform3D(Basis(Vector3.UP, yaw), at)
		for i in range(n + 1):
			var x := lerpf(-w, w, float(i) / n)
			_cyl(Vector3(x, h * 0.5, d), 0.19, 0.17, h, "lacquer", 12, Vector3.ZERO, b)
			_cyl(Vector3(x, 0.12, d), 0.27, 0.24, 0.24, "stone_dark", 12, Vector3.ZERO, b)
			_cyl(Vector3(x, h - 0.42, d), 0.205, 0.205, 0.12, "gold", 12, Vector3.ZERO, b)
			# Konsolen unter dem Dach
			_box(Vector3(x, h + 0.10, d + 0.16), Vector3(0.62, 0.16, 0.62), "lacquer", Vector3.ZERO, b)
			_box(Vector3(x, h + 0.28, d + 0.30), Vector3(0.95, 0.16, 0.9), "wood_dark", Vector3.ZERO, b)
		for y in [0.34, h - 0.72, h - 0.1]:
			_box(Vector3(0, y, d), Vector3(w * 2.0, 0.2, 0.2), "wood_dark", Vector3.ZERO, b)
		for i in range(n):
			var x := lerpf(-w, w, (float(i) + 0.5) / n)
			var bw := w * 2.0 / n - 0.46
			if face == 2 and i % 2 == 1:
				continue
			var o: Vector3 = b * Vector3(x, 0.44 + (h - 1.26) * 0.5, d - 0.08)
			_shoji(o, Vector2(bw, h - 1.26), yaw)

func _build_temple(at: Vector3) -> void:
	# Terrasse aus Naturstein mit Geländer
	_add(_bevel_box(Vector3(25.0, 3.4, 17.0), 0.12), Transform3D(Basis.IDENTITY, at + Vector3(0, -1.7, 0)), "stone")
	_add(_bevel_box(Vector3(20.0, 0.7, 12.6), 0.08), Transform3D(Basis.IDENTITY, at + Vector3(0, 0.35, -0.8)), "stone_dark")
	_box(at + Vector3(0, 0.74, -0.8), Vector3(19.2, 0.1, 11.8), "wood")
	# Haupthalle in zwei Stufen
	var base := at + Vector3(0, 0.78, -1.4)
	_hall(base, Vector2(7.6, 4.1), 3.5, 7)
	_roof(base + Vector3(0, 3.9, 0), Vector2(10.9, 7.2), 2.1, 5.2, 0.85, 0.42)
	_hall(base + Vector3(0, 5.35, 0), Vector2(5.0, 2.5), 1.9, 5)
	_roof(base + Vector3(0, 7.55, 0), Vector2(7.9, 5.4), 3.1, 3.6, 0.95)
	# Vordach über dem Eingang
	for s in [-1.0, 1.0]:
		_cyl(base + Vector3(s * 2.3, 1.75, 6.1), 0.2, 0.18, 3.5, "lacquer", 12)
		_cyl(base + Vector3(s * 2.3, 0.1, 6.1), 0.3, 0.26, 0.3, "stone_dark", 12)
	_box(base + Vector3(0, 3.4, 6.1), Vector3(5.6, 0.32, 0.32), "lacquer")
	_roof(base + Vector3(0, 3.62, 5.7), Vector2(3.9, 2.3), 1.35, 1.9, 0.5)
	_box(base + Vector3(0, 2.95, 6.18), Vector3(1.9, 0.72, 0.12), "gold")
	_box(base + Vector3(0, 2.95, 6.25), Vector3(1.7, 0.54, 0.06), "wood_dark")
	# Shimenawa: dickes Strohseil mit Papierstreifen
	_add(_rope_mesh(base + Vector3(-2.3, 2.7, 6.3), base + Vector3(2.3, 2.7, 6.3), 0.32, 0.13), Transform3D.IDENTITY, "rope")
	# Geländer
	for s in [-1.0, 1.0]:
		for i in range(6):
			_box(at + Vector3(s * (4.0 + i * 1.62), 0.52, 8.2), Vector3(0.17, 1.05, 0.17), "lacquer")
			_box(at + Vector3(s * (4.0 + i * 1.62), 1.1, 8.2), Vector3(0.22, 0.1, 0.22), "gold")
		_box(at + Vector3(s * 8.05, 0.88, 8.2), Vector3(8.3, 0.11, 0.13), "lacquer")
		_box(at + Vector3(s * 8.05, 0.48, 8.2), Vector3(8.3, 0.08, 0.1), "lacquer")
	# Freitreppe vom Torii hinauf
	var steps := 22
	for i in range(steps):
		var k := float(i) / steps
		_add(_bevel_box(Vector3(6.6, 0.5, 0.62), 0.04), Transform3D(Basis.IDENTITY, Vector3(0, lerpf(-0.12, at.y - 0.25, k), lerpf(-28.6, -35.9, k))), "stone")
	for s in [-1.0, 1.0]:
		for i in range(8):
			var k := float(i) / 7.0
			_add(_bevel_box(Vector3(0.7, 1.2, 1.3), 0.08), Transform3D(Basis.IDENTITY, Vector3(s * 3.7, lerpf(0.25, at.y - 0.05, k), lerpf(-28.8, -35.7, k))), "stone_dark")
	# Nebengebäude
	for s in [-1.0, 1.0]:
		var c := at + Vector3(s * 9.9, 0.0, 4.6)
		_hall(c, Vector2(1.5, 1.5), 2.2, 2)
		_roof(c + Vector3(0, 2.5, 0), Vector2(2.6, 2.6), 1.5, 0.0, 0.45)
		_cyl(c + Vector3(0, 4.15, 0), 0.1, 0.03, 0.7, "gold", 8)
		_omni(c + Vector3(0, 1.4, 2.4), Color("#ff9d50"), 1.6, 6.5)
	# Lampions am Vordach und warmes Licht auf der Terrasse
	for i in range(6):
		var x := -6.3 + 2.52 * i
		_paper_lamp(base + Vector3(x, 3.05, 5.6), 0.27, "red_lamp" if i % 2 == 0 else "lamp")
	for i in range(3):
		_omni(base + Vector3(-5.0 + 5.0 * i, 2.3, 6.6), Color("#ffa050"), 2.6, 9.0)

func _paper_lamp(at: Vector3, r: float, key: String) -> void:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.3
	s.radial_segments = 12
	s.rings = 8
	_add(s, Transform3D(Basis.IDENTITY, at), key)
	_cyl(at + Vector3.UP * r * 1.12, r * 0.5, r * 0.5, 0.07, "wood_dark", 10)
	_cyl(at + Vector3.DOWN * r * 1.12, r * 0.5, r * 0.5, 0.07, "wood_dark", 10)
	_cyl(at + Vector3.UP * (r * 1.12 + 0.3), 0.012, 0.012, 0.6, "wood_dark", 4)

func _build_pagoda(at: Vector3, s: float) -> void:
	_add(_bevel_box(Vector3(9.0, 3.0, 9.0) * s, 0.1), Transform3D(Basis.IDENTITY, at - Vector3(0, 1.2, 0) * s), "stone_dark")
	var y := at.y
	for i in range(5):
		var w := (3.0 - i * 0.34) * s
		var h := (2.7 - i * 0.16) * s
		_hall(Vector3(at.x, y, at.z), Vector2(w, w), h, 3)
		_roof(Vector3(at.x, y + h + 0.34, at.z), Vector2(w + 1.9 * s, w + 1.9 * s), (1.15 if i < 4 else 2.3) * s, 0.0, 0.55 * s, 0.45 if i < 4 else 0.0)
		y += h + 0.9 * s
	_cyl(Vector3(at.x, y + 2.9 * s, at.z), 0.13 * s, 0.05 * s, 4.2 * s, "gold", 8)
	for i in range(6):
		_cyl(Vector3(at.x, y + (1.9 + i * 0.42) * s, at.z), (0.46 - i * 0.05) * s, (0.46 - i * 0.05) * s, 0.08 * s, "gold", 14)

func _build_torii(at: Vector3, s: float, lift := 0.0) -> void:
	at.y += lift
	for side in [-1.0, 1.0]:
		var tilt: float = side * 0.035
		_cyl(at + Vector3(side * 4.9 * s, 3.7 * s, 0), 0.44 * s, 0.36 * s, 7.6 * s, "lacquer", 20, Vector3(0, 0, tilt))
		_cyl(at + Vector3(side * 5.03 * s, 0.35 * s, 0), 0.62 * s, 0.52 * s, 0.9 * s, "stone_dark", 20)
		_cyl(at + Vector3(side * 5.0 * s, 0.95 * s, 0), 0.47 * s, 0.47 * s, 0.34 * s, "wood_dark", 20)
		_cyl(at + Vector3(side * 4.77 * s, 7.3 * s, 0), 0.5 * s, 0.46 * s, 0.22 * s, "wood_dark", 20)
	_box(at + Vector3(0, 5.95 * s, 0), Vector3(12.2, 0.62, 0.42) * s, "lacquer")
	for side in [-1.0, 1.0]:
		_box(at + Vector3(side * 5.45 * s, 5.95 * s, 0), Vector3(0.2, 0.9, 0.6) * s, "wood_dark")
	# Geschwungener Doppelbalken (Shimaki + Kasagi)
	var seg := 22
	for i in range(seg):
		var u := (float(i) + 0.5) / seg * 2.0 - 1.0
		var x := u * 7.5 * s
		var y := (7.72 + 0.75 * pow(absf(u), 2.6)) * s
		var rot := atan(0.75 * 2.6 * pow(absf(u), 1.6) * signf(u) / 7.5)
		var w := 15.0 / seg * s / cos(rot) + 0.03
		_box(at + Vector3(x, y, 0), Vector3(w, 0.5 * s, 0.72 * s), "lacquer", Vector3(0, 0, rot))
		_box(at + Vector3(x, y + 0.40 * s, 0), Vector3(w, 0.32 * s, 1.0 * s), "wood_dark", Vector3(0, 0, rot))
		_box(at + Vector3(x, y + 0.60 * s, 0), Vector3(w, 0.12 * s, 1.24 * s), "roof", Vector3(0, 0, rot))
	_box(at + Vector3(0, 6.85 * s, 0), Vector3(1.0, 1.3, 0.3) * s, "gold")
	_box(at + Vector3(0, 6.85 * s, 0), Vector3(0.78, 1.06, 0.36) * s, "wood_dark")
	if lift == 0.0:
		_add(_rope_mesh(at + Vector3(-4.5, 5.5, 0.35) * 1.0, at + Vector3(4.5, 5.5, 0.35), 0.75, 0.17), Transform3D.IDENTITY, "rope")
		for i in range(5):
			var k := (i + 1) / 6.0
			var p := at + Vector3(lerpf(-4.5, 4.5, k), 5.5 - 0.75 * 4.0 * k * (1.0 - k) - 0.1, 0.4)
			_add(_shide_mesh(), Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 3.0), p), "paper")

func _build_lanterns() -> void:
	# Steinlaternen (Ishidōrō) am Rand und am Weg; einzeln, weil sie zerbrechen können
	var spots: Array = []
	for i in range(8):
		var a := TAU * (float(i) + 0.5) / 8.0
		spots.append([_polar(20.95, a), 1.0])
	for z in [-21.6, -24.4]:
		for side in [-1.0, 1.0]:
			spots.append([Vector3(side * 3.1, 0, z), 0.8])
	var keep := _batches
	for spot in spots:
		_batches = {}
		var s: float = spot[1]
		_cyl(Vector3(0, 0.16, 0) * s, 0.52 * s, 0.44 * s, 0.32 * s, "stone", 6)
		_cyl(Vector3(0, 0.95, 0) * s, 0.19 * s, 0.16 * s, 1.3 * s, "stone", 10)
		_cyl(Vector3(0, 1.66, 0) * s, 0.26 * s, 0.46 * s, 0.22 * s, "stone", 6)
		_cyl(Vector3(0, 2.0, 0) * s, 0.25 * s, 0.25 * s, 0.46 * s, "lamp", 6)
		for k in range(6):
			var a := TAU * k / 6.0 + PI / 6.0
			_box(Vector3(cos(a) * 0.29, 2.0, sin(a) * 0.29) * s, Vector3(0.09, 0.48, 0.09) * s, "stone_dark", Vector3(0, -a, 0))
		_cyl(Vector3(0, 2.36, 0) * s, 0.66 * s, 0.26 * s, 0.26 * s, "stone", 6)
		_cyl(Vector3(0, 2.6, 0) * s, 0.10 * s, 0.14 * s, 0.24 * s, "stone", 8)
		_cyl(Vector3(0, 2.78, 0) * s, 0.14 * s, 0.01, 0.18 * s, "stone", 8)
		var node := Node3D.new()
		node.name = "Lantern"
		add_child(node)
		node.position = spot[0]
		node.rotation.y = _rng.randf() * TAU
		for key in _batches:
			_piece(node, _batches[key].commit(), Vector3.ZERO, _mat(key))
		var light := _omni(spot[0] + Vector3.UP * 2.05 * s, Color("#ffa654"), 2.0 * s, 6.5)
		_lanterns.append({"node": node, "at": spot[0], "light": light, "entry": lights[-1], "broken": false, "s": s})
	_batches = keep

func _build_banners() -> void:
	var spots: Array = []
	for z in [-21.4, -25.0]:
		for side in [-1.0, 1.0]:
			spots.append([Vector3(side * (4.9 if z > -22.0 else 7.4), 0, z), 0.0])
	for a in [0.55, 1.25, 1.95, 2.6]:
		var p := _polar(22.2, a)
		spots.append([p, -a + PI / 2.0 + PI])
	var cloths := [Color("#8c0d16"), Color("#1c2247"), Color("#8c0d16"), Color("#3c1450")]
	for i in range(spots.size()):
		var at: Vector3 = spots[i][0]
		at.y = height(at.x, at.z)
		var b := Transform3D(Basis(Vector3.UP, float(spots[i][1])), at)
		_cyl(Vector3(0, 2.7, 0), 0.06, 0.045, 5.6, "wood_dark", 8, Vector3.ZERO, b)
		_cyl(Vector3(0, 5.55, 0), 0.08, 0.02, 0.22, "gold", 8, Vector3.ZERO, b)
		_box(Vector3(0.55, 5.28, 0), Vector3(1.25, 0.05, 0.05), "wood_dark", Vector3.ZERO, b)
		var q := QuadMesh.new()
		q.size = Vector2(1.1, 3.7)
		q.subdivide_width = 5
		q.subdivide_depth = 16
		q.center_offset = Vector3(0.62, 3.4, 0)
		var flag := MeshInstance3D.new()
		flag.mesh = q
		flag.transform = b
		flag.material_override = _shader("banner", {"cloth": cloths[i % 4], "seed": float(i) * 1.7})
		add_child(flag)

# ---------------------------------------------------------------- Wasser und Ferne

func _build_pond() -> void:
	var disc := PlaneMesh.new()
	disc.size = Vector2(POND_R * 2.4, POND_R * 2.4)
	var water := MeshInstance3D.new()
	water.name = "Pond"
	water.mesh = disc
	water.material_override = _shader("water")
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.position = POND
	add_child(water)
	# Rote Bogenbrücke
	var seg := 16
	for i in range(seg):
		var u := (float(i) + 0.5) / seg * 2.0 - 1.0
		var x := POND.x + 0.5
		var z := POND.z + u * (POND_R + 0.9)
		var y := 0.10 + 1.25 * (1.0 - u * u)
		var rot := atan(-2.5 * u / (POND_R + 0.9)) * -1.0
		var l := (POND_R + 0.9) * 2.0 / seg / cos(rot) - 0.02
		_box(Vector3(x, y, z), Vector3(2.0, 0.1, l), "wood", Vector3(rot, 0, 0))
		for side in [-1.0, 1.0]:
			_box(Vector3(x + side * 1.0, y + 0.02, z), Vector3(0.16, 0.26, l + 0.05), "lacquer", Vector3(rot, 0, 0))
			_box(Vector3(x + side * 1.0, y + 0.86, z), Vector3(0.12, 0.1, l + 0.05), "lacquer", Vector3(rot, 0, 0))
			if i % 3 == 0:
				_box(Vector3(x + side * 1.0, y + 0.45, z), Vector3(0.13, 0.95, 0.13), "lacquer")
				_cyl(Vector3(x + side * 1.0, y + 1.0, z), 0.09, 0.03, 0.16, "gold", 8)
	for i in range(13):      # Seerosen
		var p := POND + _polar(_rng.randf_range(2.2, 5.2), _rng.randf() * TAU)
		if absf(p.x - POND.x - 0.5) < 1.5:
			p.x += 2.2
		_cyl(Vector3(p.x, POND.y + 0.02, p.z), 0.34, 0.34, 0.02, "lily", 12)
		if i % 3 == 0:
			_cyl(Vector3(p.x, POND.y + 0.10, p.z), 0.05, 0.17, 0.14, "lotus", 7)
	var lily := StandardMaterial3D.new()
	lily.albedo_color = Color("#3c6a30")
	lily.roughness = 0.6
	_mats["lily"] = lily
	var lotus := StandardMaterial3D.new()
	lotus.albedo_color = Color("#f2a6c0")
	_mats["lotus"] = lotus

func _build_backdrop() -> void:
	# Drei Bergketten mit eigener Luftperspektive
	for layer in range(3):
		var noise := FastNoiseLite.new()
		noise.seed = 70 + layer * 11
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
		noise.fractal_octaves = 4
		noise.fractal_gain = 0.42
		noise.frequency = 0.0085
		var radius: float = [150.0, 225.0, 330.0][layer]
		var depth: float = [70.0, 90.0, 120.0][layer]
		var top: float = [46.0, 88.0, 150.0][layer]
		var seg := 380
		var rows := 14
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in range(rows + 1):
			for i in range(seg + 1):
				var a := TAU * float(i % seg) / seg
				var k := float(j) / rows
				var r := radius + depth * k
				var x := cos(a) * r
				var z := sin(a) * r
				var big := noise.get_noise_2d(x * 0.55 + layer * 500.0, z * 0.55) * 0.5 + 0.5
				var h := top * pow(k, 0.85) * (0.35 + 0.8 * big) * (0.75 + 0.35 * noise.get_noise_2d(x * 1.4, z * 1.4))
				st.add_vertex(Vector3(x, h - 3.0, z))
		for j in range(rows):
			for i in range(seg):
				var q := j * (seg + 1) + i
				for v in [q, q + seg + 1, q + 1, q + 1, q + seg + 1, q + seg + 2]:
					st.add_index(v)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.name = "Mountains%d" % layer
		_mountains.append(mi)
		mi.mesh = st.commit()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.material_override = _shader("mountain", {"sun_dir": sun_dir, "top": top, "haze_amount": [0.22, 0.42, 0.58][layer], "snow": [1.2, 0.72, 0.60][layer]})
		add_child(mi)
	_build_conifers()
	_build_falls()
	# Nebelbänke vor den Bergen und im Wald
	for i in range(11):
		var a := TAU * i / 11.0 + 0.2
		var r := 66.0 if i % 2 == 0 else 92.0
		_mist(_polar(r, a) + Vector3.UP * (7.0 if i % 2 == 0 else 13.0), Vector2(74.0, 20.0), 0.55, float(i) * 0.37)
	for i in range(6):
		var a := TAU * i / 6.0 + 0.5
		_mist(_polar(34.0, a) + Vector3.UP * 2.6, Vector2(30.0, 6.0), 0.26, float(i) * 0.61 + 0.1)

func _mist(at: Vector3, size: Vector2, strength: float, seed_value: float) -> void:
	var q := QuadMesh.new()
	q.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var toward := clampf(Vector3(at.x, 0, at.z).normalized().dot(Vector3(sun_dir.x, 0, sun_dir.z).normalized()), 0.0, 1.0)
	mi.material_override = _shader("mist", {"strength": strength, "seed": seed_value, "tint": Color("#a98fb4").lerp(Color("#ffb483"), toward)})
	mi.position = at
	mi.rotation.y = atan2(-at.x, -at.z)
	add_child(mi)

func _build_conifers() -> void:
	# Dunkle Nadelbäume füllen die Hänge hinter dem Herbstwald
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for layer in range(8):
		var y0 := 1.0 + layer * 0.98
		var r0 := 2.1 - layer * 0.235
		var tip := Vector3(0, y0 + 1.9, 0)
		var n := 13
		for i in range(n):
			var a0 := TAU * i / n + layer
			var a1 := TAU * (i + 1) / n + layer
			var am := (a0 + a1) * 0.5
			var e0 := _polar(r0 * 0.66, a0) + Vector3.UP * (y0 + 0.35)
			var e1 := _polar(r0 * 0.66, a1) + Vector3.UP * (y0 + 0.35)
			var spike := _polar(r0 * rng.randf_range(0.9, 1.2), am) + Vector3.UP * (y0 - 0.1)
			for v in [tip, e1, spike, tip, spike, e0]:
				st.add_vertex(v)
	st.generate_normals()
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.WHITE
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.metallic_specular = 0.1
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var xf: Array = []
	var col: Array = []
	for i in range(620 if detail > 0 else 300):
		var r := sqrt(_rng.randf_range(54.0 * 54.0, 118.0 * 118.0))
		var a := _rng.randf() * TAU
		var x := cos(a) * r
		var z := sin(a) * r
		if Vector2(x + 33.0, z + 60.0).length() < 10.0 or Vector2(x - 33.0, z + 70.0).length() < 16.0:
			continue
		var s := _rng.randf_range(0.6, 1.35) * lerpf(1.0, 1.35, (r - 54.0) / 64.0)
		xf.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(1.0, 1.35), s)), Vector3(x, height(x, z) - 1.0, z)))
		col.append(Color("#1d3a33").lerp(Color("#3b4a2c"), _rng.randf()).srgb_to_linear())
	_multi(mesh, xf, col, [mat], false)

func _build_falls() -> void:
	# Klippe mit Wasserfall rechts hinter dem Tempel
	var c := Vector3(33.0, 0.0, -72.0)
	var ground := height(c.x, c.z)
	for i in range(9):
		var m := _rock_mesh(200 + i, 3)
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * (4.4 + (i / 2) * 3.4)
		var h := 15.0 - (i / 2) * 2.3 + _rng.randf_range(-1.0, 1.0)
		_add(m, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(4.6, h, 5.0)), c + Vector3(x, ground + h * 0.42, -3.0 - absf(x) * 0.2)), "cliff")
	_add(_rock_mesh(222, 3), Transform3D(Basis.IDENTITY.scaled(Vector3(6.5, 13.0, 4.0)), c + Vector3(0, ground + 4.0, -6.0)), "cliff")
	var falls := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(4.6, 17.0)
	falls.mesh = q
	falls.material_override = _shader("falls")
	falls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	falls.position = c + Vector3(0, ground + 7.5, -0.6)
	falls.rotation.y = atan2(-c.x, -c.z)
	add_child(falls)
	_mist(c + Vector3(-1.5, ground + 2.0, 3.0), Vector2(20.0, 9.0), 0.8, 0.77)

# ---------------------------------------------------------------- Wetter und Partikel

func _leaf_mesh() -> ArrayMesh:
	# Ein einzelnes Ahornblatt aus dem Blätter-Atlas, leicht gewölbt
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv0 := Vector2(0.35, 0.26)
	var uv1 := Vector2(0.69, 0.60)
	for s in range(2):
		var x0 := -0.5 + 0.5 * s
		var x1 := x0 + 0.5
		var z0 := 0.16 if s == 0 else 0.0
		var z1 := 0.0 if s == 0 else 0.16
		st.set_normal(Vector3(0.5 if s == 0 else -0.5, 0, 1).normalized())
		for v in [Vector3(x0, -0.5, z0), Vector3(x1, -0.5, z1), Vector3(x1, 0.5, z1), Vector3(x0, -0.5, z0), Vector3(x1, 0.5, z1), Vector3(x0, 0.5, z0)]:
			st.set_uv(Vector2(lerpf(uv0.x, uv1.x, v.x + 0.5), lerpf(uv1.y, uv0.y, v.y + 0.5)))
			st.add_vertex(v * 0.15)
	var m := st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _tex("res://models/nature/MapleTree_Leaves.png")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.8
	mat.backlight_enabled = true
	mat.backlight = Color(0.5, 0.2, 0.08)
	m.surface_set_material(0, mat)
	return m

func _leaf_colors() -> GradientTexture1D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color("#ff6a3a"), Color("#ffb03a"), Color("#e8442a")])
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	var t := GradientTexture1D.new()
	t.gradient = g
	return t

func _build_weather() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mesh := _leaf_mesh()
	var tones := _leaf_colors()
	var fall := GPUParticles3D.new()
	fall.name = "FallingLeaves"
	fall.amount = 220 if detail > 0 else 90
	fall.lifetime = 11.0
	fall.preprocess = 9.0
	fall.visibility_aabb = AABB(Vector3(-28, -9, -28), Vector3(56, 18, 56))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(24, 1.5, 24)
	pm.direction = Vector3(0.5, -1, 0.3)
	pm.spread = 20.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 0.9
	pm.gravity = Vector3(0.12, -0.10, 0.06)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.9
	pm.turbulence_noise_scale = 3.0
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.16
	pm.particle_flag_rotate_y = true
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.angular_velocity_min = -130.0
	pm.angular_velocity_max = 130.0
	pm.scale_min = 0.7
	pm.scale_max = 1.5
	pm.color_initial_ramp = tones
	fall.process_material = pm
	fall.draw_pass_1 = mesh
	fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fall)
	fall.position = Vector3(-2, 8.0, -1)
	# Vorrat für aufgewirbeltes Laub bei Dashes und Einschlägen
	for i in range(6):
		var b := GPUParticles3D.new()
		b.amount = 34
		b.lifetime = 1.9
		b.one_shot = true
		b.explosiveness = 0.92
		b.emitting = false
		b.visibility_aabb = AABB(Vector3(-8, -2, -8), Vector3(16, 9, 16))
		var bm: ParticleProcessMaterial = pm.duplicate()
		bm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		bm.emission_ring_axis = Vector3.UP
		bm.emission_ring_radius = 0.9
		bm.emission_ring_inner_radius = 0.2
		bm.emission_ring_height = 0.15
		bm.direction = Vector3.UP
		bm.spread = 62.0
		bm.initial_velocity_min = 2.0
		bm.initial_velocity_max = 6.0
		bm.radial_velocity_min = 1.0
		bm.radial_velocity_max = 3.0
		bm.orbit_velocity_min = 0.0
		bm.gravity = Vector3(0, -4.6, 0)
		bm.damping_min = 1.0
		bm.damping_max = 2.5
		b.process_material = bm
		b.draw_pass_1 = mesh
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(b)
		_bursts.append(b)
	# Lichtbahnen durch die Baumkronen
	for i in range(9):
		var side := Vector3(-sun_dir.z, 0, sun_dir.x).normalized()
		var foot := side * (-20.0 + 5.0 * i + _rng.randf_range(-1.5, 1.5)) + Vector3(sun_dir.x, 0, sun_dir.z).normalized() * _rng.randf_range(3.0, 17.0)
		var dir := _sun_at(34.0)
		var q := QuadMesh.new()
		q.size = Vector2(_rng.randf_range(2.4, 5.5), 24.0)
		var beam := MeshInstance3D.new()
		beam.mesh = q
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.material_override = _shader("shaft", {"seed": float(i) * 0.173, "strength": _rng.randf_range(0.07, 0.14)})
		add_child(beam)
		var z := dir.cross(side).normalized()
		beam.transform = Transform3D(Basis(side, dir, side.cross(dir)) if z.length() > 0.0 else Basis.IDENTITY, foot + dir * 10.0)
	Fx.ambient_motes(self, Color("#ffcf7a"), 40, 9.0, 18.0)

# Laub wirbelt auf; power 0..1
func leaf_burst(at: Vector3, power := 1.0) -> void:
	if _bursts.is_empty() or at.y > 1.2:
		return
	var b: GPUParticles3D = _bursts[_burst_next]
	_burst_next = (_burst_next + 1) % _bursts.size()
	b.position = Vector3(at.x, 0.1, at.z)
	b.amount_ratio = clampf(0.25 + power * 0.75, 0.1, 1.0)
	b.restart()

# ---------------------------------------------------------------- Zerstörung

# Ein Körper fliegt mit velocity durch at: Zaunfelder und Laternen in der Nähe zerbrechen
func strike(at: Vector3, velocity: Vector3) -> bool:
	var hit := false
	if at.y < 1.5 and absf(Vector2(at.x, at.z).length() - 7.25) < 0.75:
		for part in _fence:
			if not part.broken and Vector2(at.x - part.at.x, at.z - part.at.z).length() < 1.3:
				part.broken = true
				part.node.visible = false
				_shatter(part.at + Vector3.UP * 0.7, velocity, 9 if not part.open else 5, _mat("wood_dark"), Vector3(0.09, 0.42, 0.09), 1.1)
				hit = true
	for lamp in _lanterns:
		if not lamp.broken and Vector2(at.x - lamp.at.x, at.z - lamp.at.z).length() < 1.45:
			lamp.broken = true
			lamp.node.visible = false
			lamp.light.visible = false
			_shatter(lamp.at + Vector3.UP * 1.1, velocity, 13, _mat("stone"), Vector3(0.3, 0.26, 0.28), 0.5)
			hit = true
	if hit:
		leaf_burst(at, 1.0)
	return hit

func _shatter(at: Vector3, velocity: Vector3, count: int, mat: Material, size: Vector3, spread: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	while _debris.size() > 70:
		_debris.pop_front().node.queue_free()
	for i in range(count):
		var m := BoxMesh.new()
		m.size = size * randf_range(0.5, 1.25)
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = mat
		add_child(mi)
		mi.position = at + Vector3(randf_range(-spread, spread), randf_range(-0.5, 0.5), randf_range(-spread, spread))
		mi.rotation = Vector3(randf(), randf(), randf()) * TAU
		var v := velocity.limit_length(9.0) * randf_range(0.25, 0.8) + Vector3(randf_range(-2.4, 2.4), randf_range(1.5, 5.0), randf_range(-2.4, 2.4))
		_debris.append({"node": mi, "v": v, "spin": Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)), "t": randf_range(7.0, 10.0), "h": m.size[m.size.min_axis_index()] * 0.5})

func _update_debris(delta: float) -> void:
	for i in range(_debris.size() - 1, -1, -1):
		var d: Dictionary = _debris[i]
		var node: MeshInstance3D = d.node
		d.t = float(d.t) - delta
		if float(d.t) <= 0.0:
			node.queue_free()
			_debris.remove_at(i)
			continue
		if float(d.t) < 0.7:
			node.scale = Vector3.ONE * maxf(float(d.t) / 0.7, 0.01)
		var v: Vector3 = d.v
		if v == Vector3.ZERO:
			continue
		v.y -= 17.0 * delta
		node.position += v * delta
		node.rotation += Vector3(d.spin) * delta
		if node.position.y < float(d.h) and v.y < 0.0:
			node.position.y = float(d.h)
			v = Vector3(v.x * 0.5, -v.y * 0.28, v.z * 0.5)
			d.spin = Vector3(d.spin) * 0.4
			if v.length() < 0.6:
				v = Vector3.ZERO
		d.v = v

# Neue Runde: alles wieder heil, Himmel ruhig
func reset() -> void:
	for part in _fence:
		part.broken = false
		part.node.visible = true
	for lamp in _lanterns:
		lamp.broken = false
		lamp.node.visible = true
		lamp.light.visible = true
	for d in _debris:
		d.node.queue_free()
	_debris.clear()
	_tension_goal = 0.0
	_tension = 0.0
	_flash = 0.0
	_apply_tension()

func broken_count() -> int:
	var n := 0
	for part in _fence + _lanterns:
		n += 1 if part.broken else 0
	return n
