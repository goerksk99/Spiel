extends RefCounted

# NEON BREAKERS – gemeinsame visuelle Effekte (Environment, Vignette, Partikel).

const TOON = preload("res://toon.gdshader")
const VIGNETTE = preload("res://vignette.gdshader")
const OUTLINE = preload("res://outline.gdshader")
const SPEEDLINES = preload("res://speedlines.gdshader")
static var _outline_material: ShaderMaterial = null

static func outline_material() -> ShaderMaterial:
	if _outline_material == null:
		_outline_material = ShaderMaterial.new()
		_outline_material.shader = OUTLINE
		_outline_material.set_shader_parameter("thickness", 0.018)
	return _outline_material

static func toon_material(color: Color, emission := 0.0, rim_strength := 0.35, rim_color := Color("#73f7e0"), outline := true) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = TOON
	mat.set_shader_parameter("ink", color)
	mat.set_shader_parameter("emission", emission)
	mat.set_shader_parameter("rim_strength", rim_strength)
	mat.set_shader_parameter("rim_color", rim_color)
	if outline:
		mat.next_pass = outline_material()
	return mat

static func add_speedlines(overlay: CanvasLayer) -> ColorRect:
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = SPEEDLINES
	mat.set_shader_parameter("intensity", 0.0)
	rect.material = mat
	overlay.add_child(rect)
	return rect

static func add_environment(parent: Node3D) -> WorldEnvironment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0b1430")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9a8fc8")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.95
	env.glow_bloom = 0.16
	env.glow_hdr_threshold = 0.82
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	parent.add_child(world_env)
	return world_env

static func add_vignette(overlay: CanvasLayer, strength := 0.62) -> ColorRect:
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = VIGNETTE
	mat.set_shader_parameter("strength", strength)
	rect.material = mat
	overlay.add_child(rect)
	return rect

static func make_spark_mesh(color: Color) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.085, 0.085, 0.085)
	mesh.material = toon_material(color.lightened(0.15), 0.85, 0.0, Color("#73f7e0"), false)
	return mesh

static func burst(parent: Node3D, pos: Vector3, color: Color, count := 14, speed := 6.5, lifetime := 0.42) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var particles := CPUParticles3D.new()
	particles.amount = count
	particles.lifetime = lifetime
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 0.22
	particles.direction = Vector3.UP
	particles.spread = 180.0
	particles.initial_velocity_min = speed * 0.35
	particles.initial_velocity_max = speed
	particles.gravity = Vector3(0.0, -13.0, 0.0)
	particles.damping_min = 2.0
	particles.damping_max = 4.5
	particles.scale_amount_min = 0.55
	particles.scale_amount_max = 1.25
	particles.mesh = make_spark_mesh(color)
	parent.add_child(particles)
	particles.position = pos
	particles.emitting = true
	parent.get_tree().create_timer(lifetime + 0.35).timeout.connect(func() -> void:
		if is_instance_valid(particles):
			particles.queue_free()
	)

static func ambient_motes(parent: Node3D, color: Color, count := 70, lifetime := 7.0, area := 20.0) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.amount = count
	particles.lifetime = lifetime
	particles.preprocess = lifetime
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(area, 2.5, area)
	particles.direction = Vector3.UP
	particles.spread = 40.0
	particles.initial_velocity_min = 0.15
	particles.initial_velocity_max = 0.5
	particles.gravity = Vector3(0.0, 0.12, 0.0)
	particles.scale_amount_min = 0.4
	particles.scale_amount_max = 1.1
	particles.mesh = make_spark_mesh(color)
	parent.add_child(particles)
	particles.position = Vector3(0.0, 2.2, 0.0)
	return particles
