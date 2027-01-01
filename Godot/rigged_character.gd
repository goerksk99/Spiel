extends RefCounted

# NEON BREAKERS – KayKit-Adventurers-Charaktere (CC0, geriggt + 76 Animationen).
# Kapselt Modell, Toon-Material, Hand-Bone-Attachments (RightGlove/LeftGlove)
# und den AnimationPlayer. Siehe Godot/models/rigged/README.md.

const Fx = preload("res://fx.gd")
const TOON_SKINNED = preload("res://toon_skinned.gdshader")
const OUTLINE = preload("res://outline.gdshader")

const MODELS := {
	"Kai": "Barbarian",
	"Mora": "Knight",
	"Yuna": "Rogue",
	"Jinx": "Rogue_Hooded",
	"Ren": "Mage"
}

const LOOP_CLIPS := ["Idle", "Unarmed_Idle", "Running_A", "Running_B", "Walking_A", "Walking_B", "Walking_C", "Blocking", "Lie_Idle"]

static func model_file(char_key: String) -> String:
	return String(MODELS.get(char_key, "Rogue"))

static func build(char_key: String, color: Color) -> Node3D:
	var wrapper := Node3D.new()
	wrapper.set_meta("rigged", true)
	wrapper.name = "Rig_" + char_key
	var packed = load("res://models/rigged/%s.glb" % model_file(char_key))
	if packed == null:
		return wrapper
	var scene: Node3D = packed.instantiate()
	wrapper.add_child(scene)
	scene.name = "Model"
	# Nur die Körperteile zeigen – Zubehör (Waffen, Schilde, Hüte, Umhänge) ausblenden.
	var texture: Texture2D = null
	var keep_parts := ["_armleft", "_armright", "_body", "_head", "_legleft", "_legright"]
	for mesh_node in scene.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = mesh_node
		var lower := String(mi.name).to_lower()
		var keep := false
		for part in keep_parts:
			if lower.contains(part):
				keep = true
				break
		if not keep:
			mi.visible = false
			continue
		if mi.mesh != null:
			for surf in range(mi.mesh.get_surface_count()):
				var source := mi.mesh.surface_get_material(surf)
				if source is StandardMaterial3D and source.albedo_texture != null:
					texture = source.albedo_texture
	# Toon-Textur-Material + Anime-Outline
	var material := ShaderMaterial.new()
	material.shader = TOON_SKINNED
	if texture != null:
		material.set_shader_parameter("albedo_tex", texture)
	var tint := Color(1, 1, 1, 1).lerp(color, 0.10)
	material.set_shader_parameter("tint", tint)
	material.set_shader_parameter("rim_color", color.lightened(0.35))
	material.set_shader_parameter("rim_strength", 0.32)
	var outline := ShaderMaterial.new()
	outline.shader = OUTLINE
	outline.set_shader_parameter("thickness", 0.045)
	material.next_pass = outline
	for mesh_node in scene.find_children("*", "MeshInstance3D", true, false):
		var mi2: MeshInstance3D = mesh_node
		if mi2.visible:
			mi2.material_override = material
	# Skalierung auf Spielgröße (~1,85 m) inkl. evtl. Rig-Skalierung
	var rig_node = scene.get_node_or_null("Rig")
	var rig_scale_y := 1.0
	if rig_node is Node3D:
		rig_scale_y = absf((rig_node as Node3D).scale.y)
	var min_y := 1e9
	var max_y := -1e9
	for mesh_node in scene.find_children("*", "MeshInstance3D", true, false):
		var mi3: MeshInstance3D = mesh_node
		if mi3.visible and mi3.mesh != null:
			var box := mi3.mesh.get_aabb()
			min_y = minf(min_y, box.position.y)
			max_y = maxf(max_y, box.position.y + box.size.y)
	if min_y > max_y:
		min_y = 0.0
		max_y = 1.0
	var body_height := maxf((max_y - min_y) * rig_scale_y, 0.05)
	var factor := 1.85 / body_height
	scene.scale = Vector3.ONE * factor
	scene.position = Vector3(0, -min_y * rig_scale_y * factor, 0)
	# Animationen: Loop-Clips markieren
	var anim: AnimationPlayer = scene.find_child("AnimationPlayer", true, false)
	if anim != null:
		for clip in anim.get_animation_list():
			if LOOP_CLIPS.has(String(clip)):
				var animation := anim.get_animation(clip)
				if animation != null:
					animation.loop_mode = Animation.LOOP_LINEAR
		wrapper.set_meta("anim_player", anim)
	# Hand-Bone-Attachments für Waffen
	var skeleton: Skeleton3D = scene.find_child("Skeleton3D", true, false)
	if skeleton == null:
		var found := scene.find_children("*", "Skeleton3D", true, false)
		if not found.is_empty():
			skeleton = found[0] as Skeleton3D
	if skeleton != null:
		for side in [["RightGlove", "hand.r"], ["LeftGlove", "hand.l"]]:
			var bone_name: String = side[1]
			if skeleton.find_bone(bone_name) < 0:
				continue
			var attach := BoneAttachment3D.new()
			attach.name = side[0]
			skeleton.add_child(attach)
			attach.bone_name = bone_name
			# kleiner Offset, damit Waffen sauber in der Faust sitzen
			var grip := Node3D.new()
			grip.name = "Grip"
			grip.position = Vector3(0, 0.05, 0.02)
			attach.add_child(grip)
	# Leuchtender Team-Fußring (wie bei den prozeduralen Rigs)
	var foot := TorusMesh.new()
	foot.inner_radius = 0.50
	foot.outer_radius = 0.62
	foot.rings = 20
	foot.ring_segments = 6
	var foot_part := MeshInstance3D.new()
	foot_part.name = "FootRing"
	foot_part.mesh = foot
	foot_part.material_override = Fx.toon_material(color, 0.85, 0.15, color.lightened(0.3), false)
	wrapper.add_child(foot_part)
	foot_part.position = Vector3(0, 0.045, 0)
	Fx.add_blob_shadow(wrapper, 0.66)
	return wrapper

static func play(wrapper: Node3D, state: String, clip: String, speed := 1.0) -> void:
	if String(wrapper.get_meta("anim_state", "")) == state:
		var current: AnimationPlayer = wrapper.get_meta("anim_player", null)
		if current != null:
			current.speed_scale = speed
		return
	wrapper.set_meta("anim_state", state)
	var anim: AnimationPlayer = wrapper.get_meta("anim_player", null)
	if anim == null:
		return
	anim.speed_scale = speed
	if anim.has_animation(clip):
		anim.play(clip, 0.08)
	elif anim.has_animation("Idle"):
		anim.play("Idle", 0.08)

static func find_weapon_anchor(wrapper: Node3D, right := true) -> Node3D:
	var name := "RightGlove" if right else "LeftGlove"
	var node := wrapper.find_child(name, true, false)
	if node == null:
		return null
	var grip := node.find_child("Grip", false, false)
	if grip is Node3D:
		return grip as Node3D
	return node as Node3D
