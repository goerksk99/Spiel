extends SceneTree

# Rendert transparente Bust-/Vollbild-Porträts aus den VRoid-Modellen.
# Aufruf (aus Repo-Wurzel):
#   godot --path Godot --script ../Tools/render_portraits.gd -- [Namen...]
# Ohne Namen werden alle Modelle in Godot/models/vroid/ gerendert.

const VroidCharacter = preload("res://vroid_character.gd")
const OUTLINE = preload("res://outline.gdshader")

const BUST_SIZE := Vector2i(512, 512)
const FULL_SIZE := Vector2i(384, 560)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var names: Array = OS.get_cmdline_user_args()
	if names.is_empty():
		names = ["Kai", "Mora", "Yuna", "Jinx", "Ren"]
	for key in names:
		await render_one(String(key))
	quit(0)

func make_model(key: String) -> Node3D:
	var path := VroidCharacter.model_path_for(key)
	if path == "":
		return null
	var packed = load(path)
	if packed == null:
		return null
	var scene: Node3D = packed.instantiate()
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if mi.mesh == null:
			continue
		for s in range(mi.mesh.get_surface_count()):
			var mat = mi.mesh.surface_get_material(s)
			if mat is StandardMaterial3D:
				var copy := StandardMaterial3D.new()
				copy.albedo_texture = mat.albedo_texture
				copy.albedo_color = Color(1, 1, 1)
				copy.roughness = 0.9
				copy.metallic = 0.0
				copy.cull_mode = BaseMaterial3D.CULL_DISABLED
				mi.set_surface_override_material(s, copy)
	# Arme in Ruhepose (wie im Spiel), damit die Bust-Porträts nicht als T-Pose wirken
	var sk: Skeleton3D = scene.find_child("Skeleton3D", true, false)
	if sk != null:
		for bone_name in VroidCharacter.STAND.keys():
			var idx := sk.find_bone(bone_name)
			if idx < 0:
				continue
			var delta := Basis.from_euler(VroidCharacter.STAND[bone_name] * PI / 180.0).get_rotation_quaternion()
			sk.set_bone_pose_rotation(idx, delta * sk.get_bone_rest(idx).basis.get_rotation_quaternion())
	return scene

func render_one(key: String) -> void:
	var model := make_model(key)
	if model == null:
		print("SKIP ", key)
		return
	var vp := SubViewport.new()
	vp.size = BUST_SIZE
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.86, 0.95)
	e.ambient_light_energy = 0.85
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	vp.add_child(env)
	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-28.0, 150.0, 0.0)
	key_light.light_energy = 1.25
	key_light.light_color = Color(1.0, 0.96, 0.92)
	vp.add_child(key_light)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-10.0, -40.0, 0.0)
	fill.light_energy = 0.45
	fill.light_color = Color(0.75, 0.85, 1.0)
	vp.add_child(fill)
	vp.add_child(model)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	cam.current = true
	# Modellmaße ermitteln
	var aabb := _model_aabb(model)
	print("AABB ", key, " ", aabb)
	var h := aabb.size.y
	var top := aabb.end.y
	var mid_x := (aabb.position.x + aabb.end.x) * 0.5
	# --- Bust: Kopf bis Taille, 512x512
	vp.size = BUST_SIZE
	cam.size = h * 0.62
	cam.position = Vector3(mid_x, top - h * 0.30, 3.0)
	cam.look_at(Vector3(mid_x, top - h * 0.30, 0.0), Vector3.UP)
	for i in range(6):
		await process_frame
	var img := vp.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://art/portraits/%s_bust.png" % key.to_lower()))
	# --- Vollbild: ganze Figur, 384x560
	vp.size = FULL_SIZE
	cam.size = h * 1.12
	cam.position = Vector3(mid_x, aabb.position.y + h * 0.5, 3.0)
	cam.look_at(Vector3(mid_x, aabb.position.y + h * 0.5, 0.0), Vector3.UP)
	for i in range(6):
		await process_frame
	img = vp.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://art/portraits/%s_full.png" % key.to_lower()))
	print("PORTRAIT ", key)
	vp.queue_free()
	await process_frame

func _model_aabb(model: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if mi.mesh == null:
			continue
		var xf := mi.global_transform
		var box: AABB = xf * mi.mesh.get_aabb()
		if first:
			result = box
			first = false
		else:
			result = result.merge(box)
	return result
