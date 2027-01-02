extends RefCounted

# NEON BREAKERS – Kampf-Effekte im Stil großer Anime-Arena-Brawler:
# Auren, Trefferstern + Funkenstreifen, Krater, Trümmer, Staub, Teleport, Nachbilder.
# Alles prozedural (keine Texturen); Aufrufe ohne Szenenbaum bzw. headless sind No-ops.

const AURA = preload("res://aura.gdshader")
const IMPACT = preload("res://impact.gdshader")
const PUFF = preload("res://puff.gdshader")
const CRATER = preload("res://crater.gdshader")
const GHOST = preload("res://ghost.gdshader")
const SCREEN = preload("res://screen_fx.gdshader")
const MAX_LIVE := 90          # Obergrenze gleichzeitig lebender Effektknoten

static var _live := 0
static var _spark_meshes: Dictionary = {}
static var _puff_mesh: QuadMesh = null
static var _rock_mesh: BoxMesh = null

static func _ready_for(parent: Node3D) -> bool:
	return parent != null and parent.is_inside_tree() and DisplayServer.get_name() != "headless" and _live < MAX_LIVE

static func _own(parent: Node3D, node: Node3D, seconds: float) -> void:
	_live += 1
	node.tree_exited.connect(func() -> void: _live -= 1, CONNECT_ONE_SHOT)
	parent.add_child(node)
	var tween := node.create_tween()
	tween.tween_interval(seconds)
	tween.tween_callback(node.queue_free)

static func _quad(size: float, mat: Material) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(size, size)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

# ---------------------------------------------------------------- Bildschirm

static func add_screen_fx(overlay: CanvasLayer) -> ShaderMaterial:
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = SCREEN
	rect.material = mat
	overlay.add_child(rect)
	return mat

# ---------------------------------------------------------------- Aura

# Kräftige Energiefarbe: sehr helle/blasse Kämpferfarben (z. B. Ren) werden zu sattem Blau.
static func energy_color(color: Color) -> Color:
	if color.s < 0.25:
		return Color("#3f9bff")
	return Color.from_hsv(color.h, clampf(color.s * 1.15, 0.6, 0.95), 1.0)

# Hängt eine (zunächst unsichtbare) Aura an eine Figur. Stärke über set_aura().
static func add_aura(rig: Node3D, color: Color) -> Node3D:
	var root := Node3D.new()
	root.name = "Aura"
	rig.add_child(root)
	var mats: Array = []
	for layer in range(2):
		var mat := ShaderMaterial.new()
		mat.shader = AURA
		mat.set_shader_parameter("tint", energy_color(color) if layer == 0 else energy_color(color).lightened(0.2))
		mat.set_shader_parameter("seed", float(layer) * 5.3 + float(rig.get_instance_id() % 97))
		var mesh := QuadMesh.new()
		mesh.size = Vector2(2.5, 3.3) if layer == 0 else Vector2(1.8, 2.5)
		mesh.center_offset = Vector3(0, mesh.size.y * 0.5 - 0.12, 0)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3(-1.5, -0.3, -1.5), Vector3(3, 4, 3))
		root.add_child(node)
		mats.append(mat)
	var rise := CPUParticles3D.new()
	rise.name = "Rise"
	rise.amount = 22
	rise.lifetime = 0.75
	rise.emitting = false
	rise.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	rise.emission_ring_axis = Vector3.UP
	rise.emission_ring_radius = 0.85
	rise.emission_ring_inner_radius = 0.35
	rise.emission_ring_height = 0.2
	rise.direction = Vector3.UP
	rise.spread = 4.0
	rise.gravity = Vector3(0, 3.0, 0)
	rise.initial_velocity_min = 2.2
	rise.initial_velocity_max = 5.0
	rise.particle_flag_align_y = true
	rise.scale_amount_min = 0.5
	rise.scale_amount_max = 1.2
	rise.mesh = spark_mesh(energy_color(color))
	root.add_child(rise)
	var light := OmniLight3D.new()
	light.name = "Glow"
	light.light_color = energy_color(color)
	light.light_energy = 0.0
	light.omni_range = 5.0
	light.shadow_enabled = false
	light.position = Vector3(0, 1.0, 0)
	root.add_child(light)
	root.set_meta("mats", mats)
	root.set_meta("level", 0.0)
	root.visible = false
	return root

static func set_aura(root: Node3D, target: float, delta: float, size := 1.0, light := 1.0) -> void:
	var level := move_toward(float(root.get_meta("level")), target, delta * (7.0 if target > 0.0 else 4.0))
	root.set_meta("level", level)
	root.visible = level > 0.01
	(root.get_node("Rise") as CPUParticles3D).emitting = level > 0.3
	if not root.visible:
		return
	root.scale = Vector3.ONE * (0.75 + 0.25 * level) * size
	for mat in root.get_meta("mats"):
		mat.set_shader_parameter("level", level)
	(root.get_node("Glow") as OmniLight3D).light_energy = level * 1.3 * light

# ---------------------------------------------------------------- Treffer

static func spark_mesh(color: Color) -> Mesh:
	var key := color.to_html()
	if not _spark_meshes.has(key):
		var mesh := CylinderMesh.new()      # dünne Nadel, Y entlang der Flugrichtung
		mesh.top_radius = 0.0
		mesh.bottom_radius = 0.013
		mesh.height = 0.38
		mesh.radial_segments = 4
		mesh.rings = 1
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(color.r * 1.7 + 0.15, color.g * 1.7 + 0.15, color.b * 1.7 + 0.15)
		mesh.material = mat
		_spark_meshes[key] = mesh
	return _spark_meshes[key]

static func _shrink_curve() -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(0.5, 0.7))
	curve.add_point(Vector2(1, 0))
	return curve

static func sparks(parent: Node3D, pos: Vector3, color: Color, dir: Vector3, count := 16, speed := 11.0, spread := 60.0, lifetime := 0.34) -> void:
	if not _ready_for(parent):
		return
	var p := CPUParticles3D.new()
	p.amount = count
	p.lifetime = lifetime
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = dir if dir.length() > 0.01 else Vector3.UP
	p.spread = spread
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed
	p.damping_min = speed * 0.8
	p.damping_max = speed * 1.6
	p.gravity = Vector3(0, -9, 0)
	p.particle_flag_align_y = true
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	p.scale_amount_curve = _shrink_curve()
	p.mesh = spark_mesh(color)
	p.position = pos
	_own(parent, p, lifetime + 0.2)
	p.emitting = true

# power: 0.5 leicht · 1 schwer · 1.8 Finisher
static func hit(parent: Node3D, pos: Vector3, color: Color, dir: Vector3, power := 1.0) -> void:
	if not _ready_for(parent):
		return
	var mat := ShaderMaterial.new()
	mat.shader = IMPACT
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("seed", randf() * 10.0)
	mat.set_shader_parameter("rays", 9.0 if power < 0.8 else 15.0)
	var star := _quad(1.0, mat)
	star.position = pos
	star.scale = Vector3.ONE * (1.0 + power * 1.0)
	var life := 0.16 + power * 0.10
	_own(parent, star, life)
	var tween := star.create_tween()
	tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("progress", v), 0.0, 1.0, life)
	sparks(parent, pos, color, dir + Vector3.UP * 0.35, int(8 + power * 14), 8.0 + power * 6.0, 55.0, 0.26 + power * 0.1)
	sparks(parent, pos, Color(1.0, 0.86, 0.55), dir, int(5 + power * 8), 6.0 + power * 7.0, 80.0, 0.3)
	if power >= 0.9:
		var light := OmniLight3D.new()
		light.light_color = color.lightened(0.3)
		light.light_energy = 1.3 * power
		light.omni_range = 4.0 + power * 2.0
		light.position = pos
		_own(parent, light, 0.2)
		light.create_tween().tween_property(light, "light_energy", 0.0, 0.18)

# ---------------------------------------------------------------- Boden

static func dust(parent: Node3D, pos: Vector3, count := 8, size := 1.0, speed := 2.6, lifetime := 0.75) -> void:
	if not _ready_for(parent):
		return
	if _puff_mesh == null:
		_puff_mesh = QuadMesh.new()
		var mat := ShaderMaterial.new()
		mat.shader = PUFF
		_puff_mesh.material = mat
	var p := CPUParticles3D.new()
	p.amount = count
	p.lifetime = lifetime
	p.one_shot = true
	p.explosiveness = 0.92
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.35 * size
	p.emission_ring_inner_radius = 0.0
	p.emission_ring_height = 0.1
	p.direction = Vector3.UP
	p.spread = 84.0
	p.flatness = 0.3
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.damping_min = speed * 0.7
	p.damping_max = speed * 1.2
	p.gravity = Vector3(0, 0.7, 0)
	p.scale_amount_min = 0.55 * size
	p.scale_amount_max = 1.15 * size
	var grow := Curve.new()
	grow.max_value = 1.5
	grow.add_point(Vector2(0, 0.45))
	grow.add_point(Vector2(1, 1.4))
	p.scale_amount_curve = grow
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.62))
	ramp.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = ramp
	p.mesh = _puff_mesh
	p.position = Vector3(pos.x, maxf(pos.y, 0.12), pos.z)
	_own(parent, p, lifetime + 0.2)
	p.emitting = true

static func crater(parent: Node3D, pos: Vector3, color: Color, size := 3.0, debris := 10) -> void:
	if not _ready_for(parent):
		return
	var mat := ShaderMaterial.new()
	mat.shader = CRATER
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("seed", randf() * 20.0)
	var mark := _quad(size, mat)
	mark.rotation.x = -PI / 2.0
	mark.position = Vector3(pos.x, 0.055, pos.z)
	_own(parent, mark, 4.2)
	var tween := mark.create_tween()
	tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("glow", v), 1.0, 0.0, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(1.9)
	tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("fade", v), 1.0, 0.0, 1.2)
	dust(parent, pos, int(6 + size * 2.0), size * 0.36, 2.0 + size, 0.95)
	if debris > 0:
		rocks(parent, pos, debris, 4.0 + size)

static func rocks(parent: Node3D, pos: Vector3, count: int, speed: float) -> void:
	if not _ready_for(parent):
		return
	if _rock_mesh == null:
		_rock_mesh = BoxMesh.new()
		_rock_mesh.size = Vector3(0.17, 0.12, 0.14)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("#6d625f")
		mat.roughness = 1.0
		_rock_mesh.material = mat
	var p := CPUParticles3D.new()
	p.amount = count
	p.lifetime = 0.95
	p.one_shot = true
	p.explosiveness = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.4
	p.direction = Vector3.UP
	p.spread = 48.0
	p.initial_velocity_min = speed * 0.45
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -17, 0)
	p.particle_flag_rotate_y = true
	p.angular_velocity_min = -500.0
	p.angular_velocity_max = 500.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.7
	p.mesh = _rock_mesh
	p.position = Vector3(pos.x, 0.15, pos.z)
	_own(parent, p, 1.1)
	p.emitting = true

# ---------------------------------------------------------------- Tempo

# Standbild der echten Pose als leuchtende Silhouette (Dash, Vanish, Rush).
static func afterimage(parent: Node3D, rig: Node3D, color: Color, lifetime := 0.26) -> void:
	if not _ready_for(parent):
		return
	var source: Skeleton3D = rig.find_child("Skeleton3D", true, false)
	if source == null:
		return
	var copy: Skeleton3D = source.duplicate(0)
	for child in copy.get_children():
		if not child is MeshInstance3D:
			copy.remove_child(child)
			child.free()
	var mat := ShaderMaterial.new()
	mat.shader = GHOST
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("fade", 0.45)
	for mesh in copy.get_children():
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in range(mesh.get_surface_override_material_count()):
			mesh.set_surface_override_material(s, null)
		mesh.material_override = mat
	_own(parent, copy, lifetime)
	copy.global_transform = source.global_transform
	copy.create_tween().tween_method(func(v: float) -> void: mat.set_shader_parameter("fade", v), 0.45, 0.0, lifetime)

# Verschwinden/Auftauchen: senkrechte Lichtstriche + Staubring.
static func vanish(parent: Node3D, pos: Vector3, color: Color) -> void:
	if not _ready_for(parent):
		return
	sparks(parent, pos + Vector3.UP * 0.9, color, Vector3.UP, 16, 9.0, 12.0, 0.28)
	sparks(parent, pos + Vector3.UP * 0.9, color, Vector3.DOWN, 10, 9.0, 12.0, 0.28)
	dust(parent, pos, 6, 0.7, 3.0, 0.45)
