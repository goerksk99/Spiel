extends RefCounted

# NEON BREAKERS – VRoid-Studio-Charaktere (VRM 1.0 → Godot-Import als GLB).
# Kapselt Modell, Materialien mit Anime-Outline, Hand-Bone-Anker für Waffen
# und eine prozedurale Keyframe-Skelett-Animation (VRM-Modelle bringen keine
# Clips mit). Siehe Godot/models/vroid/README.md.

const Fx = preload("res://fx.gd")
const OUTLINE = preload("res://outline.gdshader")
const AnimFSM = preload("res://anim_fsm.gd")
const FSM_CLIPS := {
	"idle": "Idle", "walk": "Run", "dash": "Dash", "jab": "Jab", "cross": "Cross",
	"heavy": "Heavy", "kick": "Kick", "throw": "Throw", "block": "Block", "hit": "Hit", "downed": "Down"
}

# Auto-Discovery: Jede Datei "<name>.glb" oder "<name>.vrm.glb" in
# res://models/vroid/ wird automatisch dem Kämpfer mit diesem Namen zugeordnet
# (z. B. mora.glb, yuna.glb, jinx.glb, ren.glb). Fehlt eine Datei, greift der
# KayKit-Fallback in royale.gd.
static var _discovered: Dictionary = {}
static var _discovered_done := false
const ANIM_SOURCE := "res://models/vroid/Kai_anims.glb"
const ANIM_CLIPS := ["Idle", "Run", "Block", "Hit", "Down", "Dash", "Jab", "Cross", "Heavy", "Kick", "Throw"]
const ANIM_LOOPS := ["Idle", "Run", "Block", "Hit"]

const BONE_NAMES := [
	"J_Bip_C_Hips", "J_Bip_C_Spine", "J_Bip_C_Chest", "J_Bip_C_UpperChest",
	"J_Bip_C_Neck", "J_Bip_C_Head",
	"J_Bip_L_Shoulder", "J_Bip_L_UpperArm", "J_Bip_L_LowerArm", "J_Bip_L_Hand",
	"J_Bip_R_Shoulder", "J_Bip_R_UpperArm", "J_Bip_R_LowerArm", "J_Bip_R_Hand",
	"J_Bip_L_UpperLeg", "J_Bip_L_LowerLeg", "J_Bip_L_Foot",
	"J_Bip_R_UpperLeg", "J_Bip_R_LowerLeg", "J_Bip_R_Foot",
]

# Ruhepose: Arme entspannt unten, leichte Beinstellung (Grad, Modellraum).
const STAND := {
	"J_Bip_L_UpperArm": Vector3(0, 0, -64),
	"J_Bip_R_UpperArm": Vector3(0, 0, 64),
	"J_Bip_L_LowerArm": Vector3(-18, 0, 0),
	"J_Bip_R_LowerArm": Vector3(-18, 0, 0),
	"J_Bip_L_UpperLeg": Vector3(0, 0, 2.5),
	"J_Bip_R_UpperLeg": Vector3(0, 0, -2.5),
}

static func _discover_models() -> void:
	if _discovered_done:
		return
	_discovered_done = true
	var dir := DirAccess.open("res://models/vroid")
	if dir == null:
		return
	for f in dir.get_files():
		var low := String(f).to_lower()
		if low.ends_with(".vrm.glb"):
			_discovered[low.substr(0, low.length() - 8)] = "res://models/vroid/" + String(f)
		elif low.ends_with(".glb") and not low.ends_with("_anims.glb"):
			var key := low.substr(0, low.length() - 4)
			if not _discovered.has(key):
				_discovered[key] = "res://models/vroid/" + String(f)

static func model_path_for(char_key: String) -> String:
	_discover_models()
	return String(_discovered.get(char_key.to_lower(), ""))

static func has_model(char_key: String) -> bool:
	return model_path_for(char_key) != ""

static func _node_path_under(root: Node, node: Node) -> String:
	var parts: Array = []
	var cur: Node = node
	while cur != null and cur != root:
		parts.push_front(String(cur.name))
		cur = cur.get_parent()
	return "/".join(parts)

static func build(char_key: String, color: Color) -> Node3D:
	var wrapper := Node3D.new()
	wrapper.set_meta("vroid", true)
	wrapper.set_meta("rigged", false)
	var model_path := model_path_for(char_key)
	if model_path == "":
		return wrapper
	var packed = load(model_path)
	if packed == null:
		return wrapper
	var scene: Node3D = packed.instantiate()
	scene.name = "Model"
	wrapper.add_child(scene)
	scene.scale = Vector3.ONE * 1.02
	# Einheitlicher Kritika-Toon-Shader für alle VRoid-Flächen (Textur + Cel-Bänder + Rim + Outline)
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if mi.mesh == null:
			continue
		for s in range(mi.mesh.get_surface_count()):
			var mat = mi.mesh.surface_get_material(s)
			if mat is StandardMaterial3D:
				var tex: Texture2D = mat.albedo_texture
				# Materialklasse aus dem VRoid-Namen (…_HAIR, …_CLOTH, …_SKIN, …_EYE, …_FACE)
				var mname := String(mat.resource_name).to_upper()
				var ink := Color(0.84, 0.85, 0.89)   # helle Kleidung leicht abdunkeln (kein Ausbrennen)
				var rim := 0.66
				var rough := 0.80
				var gloss := 0.06
				if mname.contains("HAIR"):
					ink = Color(0.93, 0.93, 0.96)
					rim = 0.85
					rough = 0.35
					gloss = 0.55
				elif mname.contains("CLOTH"):
					ink = Color(0.84, 0.85, 0.89)
					rim = 0.62
					rough = 0.80
					gloss = 0.06
				elif mname.contains("SKIN"):
					ink = Color(0.94, 0.92, 0.91)
					rim = 0.5
					rough = 0.68
					gloss = 0.12
				elif mname.contains("EYE"):
					ink = Color(1.0, 1.0, 1.0)
					rim = 0.35
					rough = 0.30
					gloss = 0.45
				elif mname.contains("FACE"):
					ink = Color(0.94, 0.94, 0.95)
					rim = 0.4
					rough = 0.72
					gloss = 0.08
				var copy := Fx.toon_textured_material(ink, tex, 0.0, rim, color.lightened(0.25), false)
				copy.set_shader_parameter("roughness", rough)
				copy.set_shader_parameter("gloss", gloss)
				var outl := ShaderMaterial.new()
				outl.shader = OUTLINE
				outl.set_shader_parameter("thickness", 0.007)
				copy.next_pass = outl
				mi.set_surface_override_material(s, copy)
	# Skelett + Hand-Anker für Loot-Waffen
	var sk: Skeleton3D = scene.find_child("Skeleton3D", true, false)
	if sk != null:
		for side in [["RightGlove", "J_Bip_R_Hand"], ["LeftGlove", "J_Bip_L_Hand"]]:
			var bone_name: String = side[1]
			if sk.find_bone(bone_name) < 0:
				continue
			var attach := BoneAttachment3D.new()
			attach.name = side[0]
			sk.add_child(attach)
			attach.bone_name = bone_name
			var grip := Node3D.new()
			grip.name = "Grip"
			grip.position = Vector3(0.0, 0.02, 0.0)
			grip.rotation = Vector3(0.0, 0.0, PI / 2.0)
			attach.add_child(grip)
		# Cache für Animations-Bones
		var cache := {"sk": sk, "idx": {}, "parent_inv": {}, "parent_basis": {}, "rest": {}}
		for bone_name2 in BONE_NAMES:
			var idx := sk.find_bone(bone_name2)
			if idx < 0:
				continue
			cache.idx[bone_name2] = idx
			cache.rest[bone_name2] = sk.get_bone_rest(idx).basis.get_rotation_quaternion()
			var parent := sk.get_bone_parent(idx)
			var parent_basis := Basis.IDENTITY
			if parent >= 0:
				parent_basis = sk.get_bone_global_rest(parent).basis
			cache.parent_inv[bone_name2] = parent_basis.inverse()
			cache.parent_basis[bone_name2] = parent_basis
		wrapper.set_meta("vroid_cache", cache)
		_setup_animations(wrapper, scene, _node_path_under(scene, sk))
	# Dünner, halbtransparenter Team-Ring mit Puls
	Fx.foot_ring(wrapper, color, 1.45)
	Fx.add_blob_shadow(wrapper, 0.62)
	return wrapper

# Lädt die in Blender gebackenen Clips (Kai_anims.glb) und hängt sie als
# AnimationPlayer an den Wrapper; Track-Pfade werden auf das Modell-Skelett umgeschrieben.
static func _setup_animations(wrapper: Node3D, model: Node3D, sk_path: String) -> void:
	if not ResourceLoader.exists(ANIM_SOURCE):
		return
	var packed = load(ANIM_SOURCE)
	if packed == null:
		return
	var src: Node = packed.instantiate()
	var src_ap: AnimationPlayer = src.find_child("AnimationPlayer", true, false)
	if src_ap == null:
		src.free()
		return
	var lib := AnimationLibrary.new()
	for clip in ANIM_CLIPS:
		if not src_ap.has_animation(clip):
			continue
		var anim: Animation = src_ap.get_animation(clip).duplicate(true)
		for i in range(anim.get_track_count()):
			var path := anim.track_get_path(i)
			var bone := String(path.get_concatenated_subnames())
			if bone == "":
				continue
			anim.track_set_path(i, NodePath(sk_path + ":" + bone))
		anim.loop_mode = Animation.LOOP_LINEAR if clip in ANIM_LOOPS else Animation.LOOP_NONE
		lib.add_animation(clip, anim)
	src.free()
	var ap := AnimationPlayer.new()
	ap.name = "VroidAnim"
	model.add_child(ap)
	ap.root_node = NodePath("..")
	ap.add_animation_library("", lib)
	wrapper.set_meta("vroid_anim_player", ap)
	AnimFSM.attach(wrapper, model, ap, FSM_CLIPS)

static func _clip_name_for(state: String) -> String:
	match state:
		"idle": return "Idle"
		"run": return "Run"
		"block": return "Block"
		"hit": return "Hit"
		"down": return "Down"
		"dash": return "Dash"
	if state.begins_with("move:"):
		var mv := state.substr(5)
		if mv in ["Cross", "Slipstream", "Relay Strike", "False Start"]:
			return "Cross"
		if mv in ["Comet Step", "Rising Heel", "Wrong Way", "Fault Line", "Weapon Light"]:
			return "Kick"
		if mv in ["Sign Throw", "Chain Snare", "Concrete Embrace"]:
			return "Throw"
		if mv in ["Heavy", "Weapon Heavy", "Weapon Break", "Redline Finish", "Iron Cathedral", "Falling Constellation", "Anchor Drop", "Corner Rush", "Orbit Break"]:
			return "Heavy"
		return "Jab"
	return "Idle"

static func _animate_with_clips(wrapper: Node3D, ap: AnimationPlayer, state: String, t: float, frame: int) -> void:
	# AnimationTree-StateMachine mit Blend-Übergängen
	var fsm_state := ""
	match _clip_name_for(state):
		"Idle": fsm_state = "idle"
		"Run": fsm_state = "walk"
		"Block": fsm_state = "block"
		"Hit": fsm_state = "hit"
		"Down": fsm_state = "downed"
		"Dash": fsm_state = "dash"
		"Jab": fsm_state = "jab"
		"Cross": fsm_state = "cross"
		"Heavy": fsm_state = "heavy"
		"Kick": fsm_state = "kick"
		"Throw": fsm_state = "throw"
		_: fsm_state = "idle"
	var prev_fsm := String(wrapper.get_meta("vroid_fsm_state", ""))
	var prev_frame := int(wrapper.get_meta("vroid_fsm_frame", -1))
	var restart: bool = fsm_state != prev_fsm or (state.begins_with("move:") and frame <= prev_frame)
	wrapper.set_meta("vroid_fsm_state", fsm_state)
	wrapper.set_meta("vroid_fsm_frame", frame)
	AnimFSM.play(wrapper, fsm_state, restart)
	var lunge := 0.0
	var bob := 0.0
	if state.begins_with("move:"):
		var mv_name := state.substr(5)
		var sampled := _sample(_clip(mv_name), frame)
		lunge = float(sampled.get("_lunge", 0.0))
	elif state == "dash":
		lunge = 0.12
	elif state == "hit":
		lunge = -0.06
	elif state == "run":
		bob = absf(sin(t * 11.5)) * 0.035
	_set_lunge(wrapper, lunge, bob)

# ---------------------------------------------------------------- Animation

static func _q(axis: Vector3, angle_rad: float) -> Quaternion:
	return Quaternion(axis, angle_rad)

static func _euler_q(deg: Vector3) -> Quaternion:
	# Reihenfolge: Z (heben/senken) → X (vor/zurück) → Y (drehen)
	var r := deg * (PI / 180.0)
	return Quaternion(Vector3.UP, r.y) * Quaternion(Vector3.RIGHT, r.x) * Quaternion(Vector3.BACK, r.z)

# Setzt eine Modellraum-Rotation D auf den Bone (relativ zur Ruhepose).
static func _pose(cache: Dictionary, bone: String, delta: Quaternion) -> void:
	if not cache.idx.has(bone):
		return
	var idx: int = int(cache.idx[bone])
	var p_inv: Basis = cache.parent_inv[bone]
	var p_basis: Basis = cache.parent_basis[bone]
	var rest: Quaternion = cache.rest[bone]
	var local_basis: Basis = p_inv * Basis(delta) * p_basis
	cache.sk.set_bone_pose_rotation(idx, local_basis.get_rotation_quaternion() * rest)

static func _reset(cache: Dictionary) -> void:
	var sk: Skeleton3D = cache.sk
	for bone in cache.idx.keys():
		sk.set_bone_pose_rotation(int(cache.idx[bone]), cache.rest[bone])

static func _merge(base: Dictionary, over: Dictionary) -> Dictionary:
	var out := base.duplicate()
	for k in over.keys():
		out[k] = over[k]
	return out

static func _lerp_pose(a: Dictionary, b: Dictionary, u: float) -> Dictionary:
	var out := {}
	for k in a.keys():
		if not String(k).begins_with("_"):
			out[k] = a[k]
	for k in b.keys():
		if not String(k).begins_with("_") and not out.has(k):
			out[k] = b[k]
	for k in out.keys():
		var va: Vector3 = a.get(k, Vector3.ZERO)
		var vb: Vector3 = b.get(k, Vector3.ZERO)
		out[k] = va.lerp(vb, u)
	out["_lunge"] = lerpf(float(a.get("_lunge", 0.0)), float(b.get("_lunge", 0.0)), u)
	return out

static func _sample(keys: Array, frame: int) -> Dictionary:
	var f := float(frame)
	if f <= float(keys[0][0]):
		return keys[0][1]
	var last: Array = keys[keys.size() - 1]
	if f >= float(last[0]):
		return last[1]
	for i in range(keys.size() - 1):
		var k0: Array = keys[i]
		var k1: Array = keys[i + 1]
		if f >= float(k0[0]) and f <= float(k1[0]):
			var u := clampf((f - float(k0[0])) / maxf(float(k1[0]) - float(k0[0]), 0.001), 0.0, 1.0)
			u = u * u * (3.0 - 2.0 * u)
			return _lerp_pose(k0[1], k1[1], u)
	return last[1]

static func _apply_pose(cache: Dictionary, pose: Dictionary) -> void:
	_reset(cache)
	for k in pose.keys():
		if String(k).begins_with("_"):
			continue
		var euler: Vector3 = pose[k]
		_pose(cache, String(k), _euler_q(euler))

static func _set_lunge(wrapper: Node3D, lunge: float, bob := 0.0) -> void:
	var model: Node3D = wrapper.get_node_or_null("Model")
	if model != null:
		model.position = Vector3(0.0, bob, lunge)

static func animate(wrapper: Node3D, state: String, t: float, frame: int) -> void:
	var cache = wrapper.get_meta("vroid_cache", null)
	if cache == null:
		return
	if wrapper.has_meta("vroid_anim_player"):
		_animate_with_clips(wrapper, wrapper.get_meta("vroid_anim_player"), state, t, frame)
		return
	var pose := {}
	var lunge := 0.0
	var bob := 0.0
	if state == "idle":
		var breath := sin(t * 2.1)
		pose = _merge(STAND, {
			"J_Bip_C_Spine": Vector3(1.6 * breath, 0, 0),
			"J_Bip_C_Chest": Vector3(1.4 * sin(t * 2.1 + 0.4), 0, 0),
			"J_Bip_C_Head": Vector3(-1.6 * breath, 0, 0),
			"J_Bip_L_UpperArm": Vector3(2.0 * breath, 0, -64),
			"J_Bip_R_UpperArm": Vector3(2.0 * breath, 0, 64),
		})
	elif state == "run":
		var p := t * 11.5
		pose = _merge(STAND, {
			"J_Bip_C_Hips": Vector3(7, 0, 0),
			"J_Bip_C_Spine": Vector3(8, 5 * sin(p), 0),
			"J_Bip_C_Head": Vector3(-7, 0, 0),
			"J_Bip_L_UpperLeg": Vector3(-36 * sin(p) + 3, 0, 2),
			"J_Bip_R_UpperLeg": Vector3(36 * sin(p) + 3, 0, -2),
			"J_Bip_L_LowerLeg": Vector3(14 + 43 * maxf(0.0, sin(p + 0.5)), 0, 0),
			"J_Bip_R_LowerLeg": Vector3(14 + 43 * maxf(0.0, -sin(p + 0.5)), 0, 0),
			"J_Bip_L_UpperArm": Vector3(-32 * sin(p), 0, -64),
			"J_Bip_R_UpperArm": Vector3(32 * sin(p), 0, 64),
			"J_Bip_L_LowerArm": Vector3(-32, 0, 0),
			"J_Bip_R_LowerArm": Vector3(-32, 0, 0),
		})
		bob = absf(sin(p)) * 0.035
	elif state == "block":
		var k := 1.5 * sin(t * 8.0)
		pose = _merge(STAND, {
			"J_Bip_C_Hips": Vector3(6, 0, 0),
			"J_Bip_C_Spine": Vector3(7 + k * 0.4, 0, 0),
			"J_Bip_L_UpperArm": Vector3(0, -49, -20),
			"J_Bip_R_UpperArm": Vector3(0, 49, 20),
			"J_Bip_L_LowerArm": Vector3(0, -72, 0),
			"J_Bip_R_LowerArm": Vector3(0, 72, 0),
			"J_Bip_L_UpperLeg": Vector3(-14, 0, 4.5),
			"J_Bip_R_UpperLeg": Vector3(-14, 0, -4.5),
			"J_Bip_L_LowerLeg": Vector3(28, 0, 0),
			"J_Bip_R_LowerLeg": Vector3(28, 0, 0),
		})
	elif state == "hit":
		var sh := 3.0 * sin(t * 38.0)
		pose = _merge(STAND, {
			"J_Bip_C_Hips": Vector3(-10, 0, sh * 0.4),
			"J_Bip_C_Spine": Vector3(-15, 0, sh * 0.6),
			"J_Bip_C_Head": Vector3(-18, 0, sh),
			"J_Bip_L_UpperArm": Vector3(20, 0, -42),
			"J_Bip_R_UpperArm": Vector3(20, 0, 42),
			"J_Bip_L_LowerArm": Vector3(-26, 0, 0),
			"J_Bip_R_LowerArm": Vector3(-26, 0, 0),
			"J_Bip_L_UpperLeg": Vector3(6, 0, 4),
			"J_Bip_R_UpperLeg": Vector3(6, 0, -4),
		})
		lunge = -0.06
	elif state == "down":
		pose = _merge(STAND, {
			"J_Bip_L_UpperArm": Vector3(0, 0, -28),
			"J_Bip_R_UpperArm": Vector3(0, 0, 28),
			"J_Bip_L_LowerArm": Vector3(-10, 0, 0),
			"J_Bip_R_LowerArm": Vector3(-10, 0, 0),
			"J_Bip_L_UpperLeg": Vector3(0, 0, 10),
			"J_Bip_R_UpperLeg": Vector3(0, 0, -10),
			"J_Bip_L_LowerLeg": Vector3(12, 0, 0),
			"J_Bip_R_LowerLeg": Vector3(12, 0, 0),
		})
	elif state == "dash":
		pose = _merge(STAND, {
			"J_Bip_C_Hips": Vector3(32, 0, 0),
			"J_Bip_C_Spine": Vector3(20, 0, 0),
			"J_Bip_C_Head": Vector3(-28, 0, 0),
			"J_Bip_L_UpperArm": Vector3(55, 0, -55),
			"J_Bip_R_UpperArm": Vector3(55, 0, 55),
			"J_Bip_L_LowerArm": Vector3(-35, 0, 0),
			"J_Bip_R_LowerArm": Vector3(-35, 0, 0),
			"J_Bip_L_UpperLeg": Vector3(-68, 0, 2),
			"J_Bip_R_UpperLeg": Vector3(52, 0, -2),
			"J_Bip_L_LowerLeg": Vector3(18, 0, 0),
			"J_Bip_R_LowerLeg": Vector3(48, 0, 0),
		})
		lunge = 0.12
	elif state.begins_with("move:"):
		var clip := _clip(state.substr(5))
		pose = _sample(clip, frame)
		lunge = float(pose.get("_lunge", 0.0))
	else:
		pose = STAND
	_apply_pose(cache, pose)
	_set_lunge(wrapper, lunge, bob)
	cache.sk.force_update_all_bone_transforms()

# Keyframe-Clips (Frames bei 60 Hz). Jede Pose startet von STAND und überschreibt.
static func _clip(move_name: String) -> Array:
	var s := STAND
	match move_name:
		"Dash":
			return [[0, _merge(s, {
				"J_Bip_C_Hips": Vector3(32, 0, 0), "J_Bip_C_Spine": Vector3(20, 0, 0), "J_Bip_C_Head": Vector3(-28, 0, 0),
				"J_Bip_L_UpperArm": Vector3(55, 0, -55), "J_Bip_R_UpperArm": Vector3(55, 0, 55),
				"J_Bip_L_LowerArm": Vector3(-35, 0, 0), "J_Bip_R_LowerArm": Vector3(-35, 0, 0),
				"J_Bip_L_UpperLeg": Vector3(-68, 0, 2), "J_Bip_R_UpperLeg": Vector3(52, 0, -2),
				"J_Bip_L_LowerLeg": Vector3(18, 0, 0), "J_Bip_R_LowerLeg": Vector3(48, 0, 0), "_lunge": 0.12})]]
		"Jab", "Volt Upper", "Rubberneck", "Palm Reversal", "Bodyguard", "Broken Panel", "Silent Frame":
			return [
				[0, s],
				[4, _merge(s, {
					"J_Bip_R_UpperArm": Vector3(-12, -14, 54), "J_Bip_R_LowerArm": Vector3(-98, 0, 0),
					"J_Bip_L_UpperArm": Vector3(-25, 0, -50), "J_Bip_L_LowerArm": Vector3(-95, 0, 0),
					"J_Bip_C_Spine": Vector3(0, -8, 0), "J_Bip_C_Chest": Vector3(0, -8, 0), "J_Bip_C_Hips": Vector3(2, -5, 0),
					"_lunge": -0.06})],
				[7, _merge(s, {
					"J_Bip_R_UpperArm": Vector3(-6, 88, 0), "J_Bip_R_LowerArm": Vector3(-4, 0, 0),
					"J_Bip_L_UpperArm": Vector3(-30, 0, -50), "J_Bip_L_LowerArm": Vector3(-105, 0, 0),
					"J_Bip_C_Chest": Vector3(2, 22, 0), "J_Bip_C_Spine": Vector3(4, 10, 0), "J_Bip_C_Hips": Vector3(4, 8, 0),
					"J_Bip_C_Head": Vector3(0, -14, 0),
					"J_Bip_L_UpperLeg": Vector3(-12, 0, 2.5), "J_Bip_R_UpperLeg": Vector3(10, 0, -2.5), "_lunge": 0.34})],
				[10, _merge(s, {
					"J_Bip_R_UpperArm": Vector3(-8, 92, 0), "J_Bip_R_LowerArm": Vector3(-4, 0, 0),
					"J_Bip_L_UpperArm": Vector3(-30, 0, -50), "J_Bip_L_LowerArm": Vector3(-105, 0, 0),
					"J_Bip_C_Chest": Vector3(3, 24, 0), "J_Bip_C_Spine": Vector3(5, 11, 0), "J_Bip_C_Hips": Vector3(5, 9, 0),
					"J_Bip_C_Head": Vector3(0, -16, 0),
					"J_Bip_L_UpperLeg": Vector3(-14, 0, 2.5), "J_Bip_R_UpperLeg": Vector3(12, 0, -2.5), "_lunge": 0.36})],
				[18, s],
			]
		"Cross", "Slipstream", "Relay Strike", "False Start":
			return [
				[0, s],
				[5, _merge(s, {
					"J_Bip_L_UpperArm": Vector3(-12, 14, -54), "J_Bip_L_LowerArm": Vector3(-98, 0, 0),
					"J_Bip_R_UpperArm": Vector3(-20, 0, 50), "J_Bip_R_LowerArm": Vector3(-95, 0, 0),
					"J_Bip_C_Spine": Vector3(0, 10, 0), "J_Bip_C_Chest": Vector3(0, 10, 0), "J_Bip_C_Hips": Vector3(2, 6, 0),
					"_lunge": -0.08})],
				[9, _merge(s, {
					"J_Bip_L_UpperArm": Vector3(-6, -88, 0), "J_Bip_L_LowerArm": Vector3(-4, 0, 0),
					"J_Bip_R_UpperArm": Vector3(-30, 0, 50), "J_Bip_R_LowerArm": Vector3(-105, 0, 0),
					"J_Bip_C_Chest": Vector3(3, -24, 0), "J_Bip_C_Spine": Vector3(5, -12, 0), "J_Bip_C_Hips": Vector3(5, -10, 0),
					"J_Bip_C_Head": Vector3(0, 14, 0),
					"J_Bip_R_UpperLeg": Vector3(-12, 0, -2.5), "J_Bip_L_UpperLeg": Vector3(10, 0, 2.5), "_lunge": 0.38})],
				[12, _merge(s, {
					"J_Bip_L_UpperArm": Vector3(-8, -92, 0), "J_Bip_L_LowerArm": Vector3(-4, 0, 0),
					"J_Bip_R_UpperArm": Vector3(-30, 0, 50), "J_Bip_R_LowerArm": Vector3(-105, 0, 0),
					"J_Bip_C_Chest": Vector3(4, -26, 0), "J_Bip_C_Spine": Vector3(6, -13, 0), "J_Bip_C_Hips": Vector3(6, -11, 0),
					"J_Bip_C_Head": Vector3(0, 16, 0),
					"J_Bip_R_UpperLeg": Vector3(-14, 0, -2.5), "J_Bip_L_UpperLeg": Vector3(12, 0, 2.5), "_lunge": 0.40})],
				[22, s],
			]
		"Heavy", "Weapon Heavy", "Weapon Break", "Redline Finish", "Iron Cathedral", "Falling Constellation", "Anchor Drop", "Corner Rush", "Orbit Break":
			return [
				[0, s],
				[10, _merge(s, {
					"J_Bip_L_UpperArm": Vector3(-150, 0, -30), "J_Bip_R_UpperArm": Vector3(-150, 0, 30),
					"J_Bip_L_LowerArm": Vector3(-25, 0, 0), "J_Bip_R_LowerArm": Vector3(-25, 0, 0),
					"J_Bip_C_Spine": Vector3(-18, 0, 0), "J_Bip_C_Chest": Vector3(-8, 0, 0), "J_Bip_C_Hips": Vector3(-8, 0, 0),
					"J_Bip_C_Head": Vector3(10, 0, 0),
					"J_Bip_L_UpperLeg": Vector3(8, 0, 3), "J_Bip_R_UpperLeg": Vector3(-12, 0, -3),
					"J_Bip_R_LowerLeg": Vector3(18, 0, 0), "J_Bip_L_LowerLeg": Vector3(8, 0, 0), "_lunge": -0.10})],
				[16, _merge(s, {
					"J_Bip_L_UpperArm": Vector3(-158, 0, -28), "J_Bip_R_UpperArm": Vector3(-158, 0, 28),
					"J_Bip_L_LowerArm": Vector3(-22, 0, 0), "J_Bip_R_LowerArm": Vector3(-22, 0, 0),
					"J_Bip_C_Spine": Vector3(-20, 0, 0), "J_Bip_C_Chest": Vector3(-9, 0, 0), "J_Bip_C_Hips": Vector3(-9, 0, 0),
					"J_Bip_C_Head": Vector3(12, 0, 0),
					"J_Bip_L_UpperLeg": Vector3(8, 0, 3), "J_Bip_R_UpperLeg": Vector3(-12, 0, -3),
					"J_Bip_R_LowerLeg": Vector3(18, 0, 0), "J_Bip_L_LowerLeg": Vector3(8, 0, 0), "_lunge": -0.12})],
				[23, _merge(s, {
					"J_Bip_L_UpperArm": Vector3(-52, 0, -8), "J_Bip_R_UpperArm": Vector3(-52, 0, 8),
					"J_Bip_L_LowerArm": Vector3(-8, 0, 0), "J_Bip_R_LowerArm": Vector3(-8, 0, 0),
					"J_Bip_C_Spine": Vector3(38, 0, 0), "J_Bip_C_Chest": Vector3(14, 0, 0), "J_Bip_C_Hips": Vector3(16, 0, 0),
					"J_Bip_C_Head": Vector3(-25, 0, 0),
					"J_Bip_L_UpperLeg": Vector3(-48, 0, 3), "J_Bip_L_LowerLeg": Vector3(55, 0, 0),
					"J_Bip_R_UpperLeg": Vector3(32, 0, -3), "J_Bip_R_LowerLeg": Vector3(20, 0, 0), "_lunge": 0.60})],
				[27, _merge(s, {
					"J_Bip_L_UpperArm": Vector3(-30, 0, -20), "J_Bip_R_UpperArm": Vector3(-30, 0, 20),
					"J_Bip_L_LowerArm": Vector3(-15, 0, 0), "J_Bip_R_LowerArm": Vector3(-15, 0, 0),
					"J_Bip_C_Spine": Vector3(30, 0, 0), "J_Bip_C_Chest": Vector3(10, 0, 0), "J_Bip_C_Hips": Vector3(12, 0, 0),
					"J_Bip_L_UpperLeg": Vector3(-38, 0, 3), "J_Bip_L_LowerLeg": Vector3(42, 0, 0),
					"J_Bip_R_UpperLeg": Vector3(24, 0, -3), "J_Bip_R_LowerLeg": Vector3(16, 0, 0), "_lunge": 0.58})],
				[34, s],
			]
		"Comet Step", "Rising Heel", "Wrong Way", "Fault Line", "Weapon Light":
			return [
				[0, s],
				[6, _merge(s, {
					"J_Bip_R_UpperLeg": Vector3(-55, 0, -14), "J_Bip_R_LowerLeg": Vector3(95, 0, 0),
					"J_Bip_L_UpperLeg": Vector3(4, 0, 2), "J_Bip_C_Hips": Vector3(-6, -8, 0), "J_Bip_C_Spine": Vector3(-8, -8, 0),
					"J_Bip_L_UpperArm": Vector3(-10, 0, -48), "J_Bip_R_UpperArm": Vector3(10, 0, 48),
					"J_Bip_L_LowerArm": Vector3(-70, 0, 0), "J_Bip_R_LowerArm": Vector3(-70, 0, 0), "_lunge": -0.05})],
				[12, _merge(s, {
					"J_Bip_R_UpperLeg": Vector3(-96, 0, -18), "J_Bip_R_LowerLeg": Vector3(6, 0, 0),
					"J_Bip_L_UpperLeg": Vector3(6, 0, 2), "J_Bip_L_LowerLeg": Vector3(10, 0, 0),
					"J_Bip_C_Hips": Vector3(-24, -14, 0), "J_Bip_C_Spine": Vector3(-22, -12, 0), "J_Bip_C_Chest": Vector3(-6, -10, 0),
					"J_Bip_L_UpperArm": Vector3(18, 0, -42), "J_Bip_R_UpperArm": Vector3(18, 0, 44),
					"J_Bip_L_LowerArm": Vector3(-40, 0, 0), "J_Bip_R_LowerArm": Vector3(-40, 0, 0), "_lunge": 0.30})],
				[16, _merge(s, {
					"J_Bip_R_UpperLeg": Vector3(-92, 0, -18), "J_Bip_R_LowerLeg": Vector3(10, 0, 0),
					"J_Bip_L_UpperLeg": Vector3(6, 0, 2), "J_Bip_L_LowerLeg": Vector3(10, 0, 0),
					"J_Bip_C_Hips": Vector3(-20, -12, 0), "J_Bip_C_Spine": Vector3(-18, -10, 0),
					"J_Bip_L_UpperArm": Vector3(14, 0, -46), "J_Bip_R_UpperArm": Vector3(14, 0, 48),
					"J_Bip_L_LowerArm": Vector3(-45, 0, 0), "J_Bip_R_LowerArm": Vector3(-45, 0, 0), "_lunge": 0.28})],
				[28, s],
			]
		"Sign Throw", "Chain Snare", "Concrete Embrace":
			return [
				[0, s],
				[8, _merge(s, {
					"J_Bip_R_UpperArm": Vector3(-165, 0, 20), "J_Bip_R_LowerArm": Vector3(-30, 0, 0),
					"J_Bip_L_UpperArm": Vector3(-40, -55, -30), "J_Bip_L_LowerArm": Vector3(-20, 0, 0),
					"J_Bip_C_Spine": Vector3(-10, -16, 0), "J_Bip_C_Chest": Vector3(-6, -14, 0), "J_Bip_C_Hips": Vector3(-4, -8, 0),
					"J_Bip_R_UpperLeg": Vector3(12, 0, -3), "J_Bip_L_UpperLeg": Vector3(-10, 0, 3), "_lunge": -0.08})],
				[13, _merge(s, {
					"J_Bip_R_UpperArm": Vector3(-68, 62, 4), "J_Bip_R_LowerArm": Vector3(-4, 0, 0),
					"J_Bip_L_UpperArm": Vector3(10, 20, -52), "J_Bip_L_LowerArm": Vector3(-85, 0, 0),
					"J_Bip_C_Spine": Vector3(16, 20, 0), "J_Bip_C_Chest": Vector3(8, 18, 0), "J_Bip_C_Hips": Vector3(10, 12, 0),
					"J_Bip_C_Head": Vector3(0, -12, 0),
					"J_Bip_L_UpperLeg": Vector3(-28, 0, 3), "J_Bip_R_UpperLeg": Vector3(18, 0, -3), "_lunge": 0.40})],
				[18, _merge(s, {
					"J_Bip_R_UpperArm": Vector3(-30, 40, 30), "J_Bip_R_LowerArm": Vector3(-20, 0, 0),
					"J_Bip_L_UpperArm": Vector3(5, 10, -56), "J_Bip_L_LowerArm": Vector3(-60, 0, 0),
					"J_Bip_C_Spine": Vector3(10, 10, 0), "J_Bip_C_Hips": Vector3(6, 6, 0), "_lunge": 0.36})],
				[30, s],
			]
	# Fallback: kurzer gerader Schlag
	return [
		[0, s],
		[5, _merge(s, {"J_Bip_R_UpperArm": Vector3(-8, 70, 10), "J_Bip_R_LowerArm": Vector3(-8, 0, 0), "_lunge": 0.2})],
		[14, s],
	]
