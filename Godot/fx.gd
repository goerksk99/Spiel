extends RefCounted

# NEON BREAKERS – gemeinsame visuelle Effekte (Environment, Vignette, Partikel).

const TOON = preload("res://toon.gdshader")
const ROYALE_TOON = preload("res://royale_toon.gdshader")
const FOOT_RING = preload("res://foot_ring.gdshader")
const VIGNETTE = preload("res://vignette.gdshader")
const OUTLINE = preload("res://outline.gdshader")
const SPEEDLINES = preload("res://speedlines.gdshader")
const SLASH = preload("res://slash.gdshader")
const RING = preload("res://ring.gdshader")
const GHOST = preload("res://ghost.gdshader")
static var _outline_material: ShaderMaterial = null

static func outline_material() -> ShaderMaterial:
	if _outline_material == null:
		_outline_material = ShaderMaterial.new()
		_outline_material.shader = OUTLINE
		_outline_material.set_shader_parameter("thickness", 0.018)
	return _outline_material

static func toon_material(color: Color, emission := 0.0, rim_strength := 0.35, rim_color := Color("#73f7e0"), outline := true) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = ROYALE_TOON
	mat.set_shader_parameter("ink", color)
	mat.set_shader_parameter("emission", emission)
	mat.set_shader_parameter("rim_strength", rim_strength)
	mat.set_shader_parameter("rim_color", rim_color)
	mat.set_shader_parameter("use_texture", false)
	if outline:
		mat.next_pass = outline_material()
	return mat

static func toon_textured_material(color: Color, texture: Texture2D, emission := 0.0, rim_strength := 0.5, rim_color := Color("#73f7e0"), outline := true) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = ROYALE_TOON
	mat.set_shader_parameter("ink", color)
	mat.set_shader_parameter("rim_color", rim_color)
	mat.set_shader_parameter("rim_strength", rim_strength)
	mat.set_shader_parameter("emission", emission)
	if texture != null:
		mat.set_shader_parameter("use_texture", true)
		mat.set_shader_parameter("albedo_tex", texture)
	else:
		mat.set_shader_parameter("use_texture", false)
	if outline:
		mat.next_pass = outline_material()
	return mat

static func foot_ring(rig: Node3D, color: Color, diameter := 1.55) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(diameter, diameter)
	var mat := ShaderMaterial.new()
	mat.shader = FOOT_RING
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("pulse", 0.6)
	var node := MeshInstance3D.new()
	node.name = "FootRing"
	node.mesh = quad
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.rotation.x = -PI / 2.0
	node.position = Vector3(0.0, 0.035, 0.0)
	rig.add_child(node)
	return node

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

# HDRI-Panorama (Poly Haven "Belfast Sunset", 2K EXR) + Sonnenposition darin.
# Sonne liegt bei u~0.62, v~0.474 (knapp über dem Horizont) -> Weltrichtung:
const HDRI_SKY := "res://art/pbr/hdri/belfast_sunset_2k.exr"
const HDRI_SUN_U := 0.62
# Himmel so gedreht, dass die untergehende Sonne hinter dem Torii/Tempel (Norden) steht
const HDRI_SKY_ROT_Y := 156.0

# Weltrichtung der Sonne (Licht leicht höher als der Horizont-Sonnenfleck,
# damit die Arena nicht komplett im Streiflicht versinkt).
static func hdri_sun_direction(elev_deg := 27.0) -> Vector3:
	var lon := deg_to_rad((HDRI_SUN_U - 0.5) * 360.0 + HDRI_SKY_ROT_Y)
	var lat := deg_to_rad(elev_deg)
	return Vector3(sin(lon) * cos(lat), sin(lat), cos(lon) * cos(lat)).normalized()

static func add_environment(parent: Node3D) -> WorldEnvironment:
	var env := Environment.new()
	# Dämmerungs-HDRI als Panorama-Himmel + Reflexionsquelle
	var sky_mat := PanoramaSkyMaterial.new()
	if ResourceLoader.exists(HDRI_SKY):
		sky_mat.panorama = load(HDRI_SKY)
	sky_mat.energy_multiplier = 0.62
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.sky_rotation = Vector3(0.0, deg_to_rad(HDRI_SKY_ROT_Y), 0.0)
	# Umgebungslicht aus dem HDRI-Himmel
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.85
	env.ambient_light_color = Color("#c8a8bc")
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.82
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.16
	env.adjustment_saturation = 1.18
	# Bloom / Glow: hoher Threshold, damit nur Laternen/Funken/Emissives leuchten
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_strength = 1.0
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.2
	env.glow_hdr_scale = 1.6
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	# SSAO für saubere Kontaktschatten an Boden, Kante und unter den Füßen
	env.ssao_enabled = true
	env.ssao_radius = 1.8
	env.ssao_intensity = 2.4
	env.ssao_power = 1.5
	env.ssao_detail = 0.6
	# Dezenter Horizontnebel für Tiefe
	env.fog_enabled = true
	env.fog_light_color = Color("#9a6472")
	env.fog_light_energy = 0.85
	env.fog_density = 0.0028
	env.fog_sky_affect = 0.18
	env.fog_aerial_perspective = 0.4
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0014
	env.volumetric_fog_albedo = Color("#e8bfb4")
	env.volumetric_fog_emission = Color("#3a2233")
	env.volumetric_fog_emission_energy = 0.1
	env.volumetric_fog_length = 70.0
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	parent.add_child(world_env)
	# Sonnenlicht: auf den warmen Dämmerungswinkel des HDRIs abgestimmt
	var key := DirectionalLight3D.new()
	key.name = "SunsetKey"
	var sun_dir := hdri_sun_direction()
	parent.add_child(key)
	key.position = sun_dir * 12.0
	key.look_at(Vector3.ZERO, Vector3.UP)
	key.light_color = Color("#ffbe8c")
	key.light_energy = 2.0
	key.light_angular_distance = 1.2
	key.shadow_enabled = true
	key.shadow_normal_bias = 2.4
	key.shadow_blur = 1.3
	key.directional_shadow_max_distance = 55.0
	# Kühles Himmels-Gegenlicht
	var fill := DirectionalLight3D.new()
	fill.name = "SkyFill"
	fill.rotation_degrees = Vector3(-42.0, -70.0, 0.0)
	fill.light_color = Color("#8fb0ff")
	fill.light_energy = 0.5
	fill.shadow_enabled = false
	parent.add_child(fill)
	return world_env

static func add_blob_shadow(rig: Node3D, radius := 0.62) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(radius * 2.0, radius * 2.0)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://blob.gdshader")
	var shadow := MeshInstance3D.new()
	shadow.name = "BlobShadow"
	shadow.mesh = quad
	shadow.material_override = mat
	shadow.rotation.x = -PI / 2.0
	shadow.position = Vector3(0.0, 0.025, 0.0)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(shadow)
	return shadow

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

static func slash_arc(parent: Node3D, pos: Vector3, facing: Vector3, color: Color, radius := 1.25, span_deg := 150.0, tilt_deg := 0.0, lifetime := 0.22) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var segs := 14
	var inner := radius * 0.42
	var outer := radius
	var half := deg_to_rad(span_deg) * 0.5
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var ang := -half + t * deg_to_rad(span_deg)
		var dir := Vector3(sin(ang), 0.0, cos(ang))
		verts.append(dir * inner)
		verts.append(dir * outer)
		uvs.append(Vector2(0.0, t))
		uvs.append(Vector2(1.0, t))
	for i in range(segs):
		var a := i * 2
		indices.append_array(PackedInt32Array([a, a + 1, a + 2, a + 1, a + 3, a + 2]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := ShaderMaterial.new()
	mat.shader = SLASH
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("fade", 1.0)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	parent.add_child(node)
	node.position = pos
	var dir2 := Vector3(facing.x, 0.0, facing.z)
	if dir2.length() > 0.01:
		node.rotation.y = atan2(dir2.x, dir2.z)
	node.rotation.z = deg_to_rad(tilt_deg)
	node.scale = Vector3.ONE * 0.6
	var tween := node.create_tween()
	tween.set_parallel(true)
	tween.tween_property(node, "scale", Vector3.ONE * 1.2, lifetime).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("fade", v), 1.0, 0.0, lifetime).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(func() -> void:
		if is_instance_valid(node):
			node.queue_free()
	)

static func shockwave(parent: Node3D, pos: Vector3, color: Color, start_radius := 0.5, end_radius := 2.4, lifetime := 0.36) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	var mat := ShaderMaterial.new()
	mat.shader = RING
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("fade", 1.0)
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position = Vector3(pos.x, 0.07, pos.z)
	node.rotation.x = -PI / 2.0
	node.scale = Vector3.ONE * start_radius
	var tween := node.create_tween()
	tween.set_parallel(true)
	tween.tween_property(node, "scale", Vector3.ONE * end_radius, lifetime).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("fade", v), 1.0, 0.0, lifetime).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(func() -> void:
		if is_instance_valid(node):
			node.queue_free()
	)

static func ghost_afterimage(parent: Node3D, pos: Vector3, color: Color, size := Vector3(0.72, 1.8, 0.72), lifetime := 0.28) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var shape := CapsuleMesh.new()
	shape.radius = size.x * 0.5
	shape.height = size.y
	shape.radial_segments = 10
	shape.rings = 4
	var mat := ShaderMaterial.new()
	mat.shader = GHOST
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("fade", 1.0)
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position = pos + Vector3(0, size.y * 0.5, 0)
	var tween := node.create_tween()
	tween.set_parallel(true)
	tween.tween_property(node, "scale", Vector3(1.06, 1.04, 1.06), lifetime)
	tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("fade", v), 1.0, 0.0, lifetime).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(func() -> void:
		if is_instance_valid(node):
			node.queue_free()
	)

static func beam(parent: Node3D, from: Vector3, to: Vector3, color: Color, radius := 0.06, lifetime := 0.22) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var delta := to - from
	var length := delta.length()
	if length < 0.05:
		return
	var axis := delta / length
	var helper := Vector3.RIGHT if absf(axis.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
	var bx := axis.cross(helper).normalized()
	var bz := bx.cross(axis).normalized()
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = length
	shape.radial_segments = 8
	shape.rings = 1
	var mat := ShaderMaterial.new()
	mat.shader = GHOST
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("fade", 1.0)
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.transform = Transform3D(Basis(bx, axis, bz), (from + to) * 0.5)
	var tween := node.create_tween()
	tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("fade", v), 1.0, 0.0, lifetime).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		if is_instance_valid(node):
			node.queue_free()
	)

static func embers(parent: Node3D, pos: Vector3, color: Color, amount := 16) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.amount = amount
	particles.lifetime = 2.4
	particles.preprocess = 1.2
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 0.28
	particles.direction = Vector3.UP
	particles.spread = 22.0
	particles.initial_velocity_min = 0.7
	particles.initial_velocity_max = 1.9
	particles.gravity = Vector3(0.0, 0.9, 0.0)
	particles.scale_amount_min = 0.25
	particles.scale_amount_max = 0.65
	particles.mesh = make_spark_mesh(color)
	parent.add_child(particles)
	particles.position = pos
	return particles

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
	# kleine runde Lichtpunkte statt Würfel
	var mote := SphereMesh.new()
	mote.radius = 0.022
	mote.height = 0.044
	mote.radial_segments = 6
	mote.rings = 3
	mote.material = toon_material(color, 1.1, 0.0, color, false)
	particles.mesh = mote
	parent.add_child(particles)
	particles.position = Vector3(0.0, 2.2, 0.0)
	return particles
