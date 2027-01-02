extends RefCounted

# NEON BREAKERS – KayKit-Adventurers-Charaktere (CC0, geriggt + 76 Animationen).
# Kapselt Modell, Toon-Material, Hand-Bone-Attachments (RightGlove/LeftGlove)
# und den AnimationPlayer. Siehe Godot/models/rigged/README.md.

const Fx = preload("res://fx.gd")
const OUTLINE = preload("res://outline.gdshader")
const AnimFSM = preload("res://anim_fsm.gd")

const FSM_CLIPS := {
	"idle": "Unarmed_Idle", "walk": "Running_A", "dash": "Dodge_Forward",
	"jab": "Unarmed_Melee_Attack_Punch_A", "cross": "Unarmed_Melee_Attack_Punch_B",
	"heavy": "2H_Melee_Attack_Chop", "kick": "Unarmed_Melee_Attack_Kick",
	"throw": "Throw", "block": "Blocking", "hit": "Hit_A", "downed": "Lie_Idle"
}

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
	# Einheitlicher Kritika-Toon (royale_toon.gdshader) + dunkle Outline + Rim in Charakterfarbe
	var tint := Color(1, 1, 1, 1).lerp(color, 0.08)
	var material := Fx.toon_textured_material(tint, texture, 0.0, 0.5, color.lightened(0.35), false)
	var outline := ShaderMaterial.new()
	outline.shader = OUTLINE
	outline.set_shader_parameter("thickness", 0.035)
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
		AnimFSM.attach(wrapper, scene, anim, FSM_CLIPS)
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
	# Dünner, halbtransparenter Team-Ring mit Puls
	Fx.foot_ring(wrapper, color, 1.55)
	Fx.add_blob_shadow(wrapper, 0.66)
	return wrapper

static func play(wrapper: Node3D, state: String, clip: String, speed := 1.0) -> void:
	# Übergänge laufen über die AnimationTree-StateMachine (Blend ~0.1 s).
	var prev := String(wrapper.get_meta("last_raw_state", ""))
	var restart := state == prev and state.begins_with("move:")
	wrapper.set_meta("last_raw_state", state)
	AnimFSM.play(wrapper, state, restart)

static func find_weapon_anchor(wrapper: Node3D, right := true) -> Node3D:
	var name := "RightGlove" if right else "LeftGlove"
	var node := wrapper.find_child(name, true, false)
	if node == null:
		return null
	var grip := node.find_child("Grip", false, false)
	if grip is Node3D:
		return grip as Node3D
	return node as Node3D
