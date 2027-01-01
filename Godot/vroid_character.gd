extends RefCounted

# NEON BREAKERS – VRoid-Studio-Charaktere (VRM 1.0 → Godot-Import als GLB).
# Kapselt Modell, Materialien mit Anime-Outline, Hand-Bone-Anker für Waffen
# und eine prozedurale Skelett-Animation (VRM-Modelle bringen keine Clips mit).
# Siehe Godot/models/vroid/README.md.

const Fx = preload("res://fx.gd")
const OUTLINE = preload("res://outline.gdshader")

const MODELS := {
	"Kai": "res://models/vroid/Kai.vrm.glb",
}

const BONE_NAMES := [
	"J_Bip_C_Hips", "J_Bip_C_Spine", "J_Bip_C_Chest", "J_Bip_C_UpperChest",
	"J_Bip_C_Neck", "J_Bip_C_Head",
	"J_Bip_L_Shoulder", "J_Bip_L_UpperArm", "J_Bip_L_LowerArm", "J_Bip_L_Hand",
	"J_Bip_R_Shoulder", "J_Bip_R_UpperArm", "J_Bip_R_LowerArm", "J_Bip_R_Hand",
	"J_Bip_L_UpperLeg", "J_Bip_L_LowerLeg", "J_Bip_L_Foot",
	"J_Bip_R_UpperLeg", "J_Bip_R_LowerLeg", "J_Bip_R_Foot",
]

static func has_model(char_key: String) -> bool:
	return MODELS.has(char_key)

static func build(char_key: String, color: Color) -> Node3D:
	var wrapper := Node3D.new()
	wrapper.set_meta("vroid", true)
	wrapper.set_meta("rigged", false)
	if not MODELS.has(char_key):
		return wrapper
	var packed = load(MODELS[char_key])
	if packed == null:
		return wrapper
	var scene: Node3D = packed.instantiate()
	wrapper.add_child(scene)
	scene.scale = Vector3.ONE * 1.02
	# Anime-Outline über next_pass, Materialien bleiben texturiert/unshaded wie aus VRoid
	var outline := ShaderMaterial.new()
	outline.shader = OUTLINE
	outline.set_shader_parameter("thickness", 0.008)
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if mi.mesh == null:
			continue
		for s in range(mi.mesh.get_surface_count()):
			var mat = mi.mesh.surface_get_material(s)
			if mat is StandardMaterial3D:
				var copy: StandardMaterial3D = mat.duplicate()
				copy.next_pass = outline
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
		var cache := {"sk": sk, "idx": {}, "parent_inv": {}, "rest": {}}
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
			cache["parent_basis_" + bone_name2] = parent_basis
		wrapper.set_meta("vroid_cache", cache)
	# Leuchtender Team-Fußring
	var foot := TorusMesh.new()
	foot.inner_radius = 0.46
	foot.outer_radius = 0.56
	foot.rings = 20
	foot.ring_segments = 6
	var foot_part := MeshInstance3D.new()
	foot_part.name = "FootRing"
	foot_part.mesh = foot
	foot_part.material_override = Fx.toon_material(color, 0.85, 0.15, color.lightened(0.3), false)
	wrapper.add_child(foot_part)
	foot_part.position = Vector3(0, 0.045, 0)
	return wrapper

# ---------------------------------------------------------------- Animation

static func _q(axis: Vector3, angle: float) -> Quaternion:
	return Quaternion(axis, angle)

# Setzt eine Modellraum-Rotation D auf den Bone (relativ zur Ruhepose).
static func _pose(cache: Dictionary, bone: String, delta: Quaternion) -> void:
	if not cache.idx.has(bone):
		return
	var idx: int = int(cache.idx[bone])
	var p_inv: Basis = cache.parent_inv[bone]
	var p_basis: Basis = cache["parent_basis_" + bone]
	var rest: Quaternion = cache.rest[bone]
	var local_basis: Basis = p_inv * Basis(delta) * p_basis
	var q: Quaternion = local_basis.get_rotation_quaternion() * rest
	cache.sk.set_bone_pose_rotation(idx, q)

static func _reset(cache: Dictionary) -> void:
	var sk: Skeleton3D = cache.sk
	for bone in cache.idx.keys():
		sk.set_bone_pose_rotation(int(cache.idx[bone]), cache.rest[bone])

static func _arms_down(cache: Dictionary, l_swing := 0.0, r_swing := 0.0, bend := 0.15, sway := 0.0) -> void:
	var x: Vector3 = Vector3.RIGHT
	var y: Vector3 = Vector3.UP
	var z: Vector3 = Vector3.BACK
	_pose(cache, "J_Bip_L_UpperArm", _q(x, l_swing) * _q(z, -1.12 + sway))
	_pose(cache, "J_Bip_R_UpperArm", _q(x, r_swing) * _q(z, 1.12 - sway))
	_pose(cache, "J_Bip_L_LowerArm", _q(x, -bend))
	_pose(cache, "J_Bip_R_LowerArm", _q(x, -bend))

static func animate(wrapper: Node3D, state: String, t: float, frame: int) -> void:
	var cache = wrapper.get_meta("vroid_cache", null)
	if cache == null:
		return
	_reset(cache)
	var sk: Skeleton3D = cache.sk
	var x: Vector3 = Vector3.RIGHT
	var y: Vector3 = Vector3.UP
	var z: Vector3 = Vector3.BACK
	var breath := sin(t * 2.1)
	if state == "idle":
		_pose(cache, "J_Bip_C_Spine", _q(x, 0.03 * breath))
		_pose(cache, "J_Bip_C_Chest", _q(x, 0.025 * sin(t * 2.1 + 0.4)))
		_pose(cache, "J_Bip_C_Head", _q(x, -0.03 * breath))
		_arms_down(cache, 0.04 * breath, 0.04 * breath, 0.3)
		_pose(cache, "J_Bip_L_UpperLeg", _q(z, 0.04))
		_pose(cache, "J_Bip_R_UpperLeg", _q(z, -0.04))
	elif state == "run":
		var p := t * 11.5
		_pose(cache, "J_Bip_C_Hips", _q(x, 0.12))
		_pose(cache, "J_Bip_C_Spine", _q(x, 0.14) * _q(y, 0.09 * sin(p)))
		_pose(cache, "J_Bip_C_Head", _q(x, -0.12))
		_pose(cache, "J_Bip_L_UpperLeg", _q(x, -0.62 * sin(p) + 0.06))
		_pose(cache, "J_Bip_R_UpperLeg", _q(x, 0.62 * sin(p) + 0.06))
		_pose(cache, "J_Bip_L_LowerLeg", _q(x, 0.25 + 0.75 * maxf(0.0, sin(p + 0.5))))
		_pose(cache, "J_Bip_R_LowerLeg", _q(x, 0.25 + 0.75 * maxf(0.0, -sin(p + 0.5))))
		_pose(cache, "J_Bip_L_UpperArm", _q(x, -0.55 * sin(p)) * _q(z, -1.12))
		_pose(cache, "J_Bip_R_UpperArm", _q(x, 0.55 * sin(p)) * _q(z, 1.12))
		_pose(cache, "J_Bip_L_LowerArm", _q(x, -0.55))
		_pose(cache, "J_Bip_R_LowerArm", _q(x, -0.55))
	elif state == "block":
		_pose(cache, "J_Bip_C_Hips", _q(x, 0.1))
		_pose(cache, "J_Bip_C_Spine", _q(x, 0.12))
		_pose(cache, "J_Bip_L_UpperArm", _q(y, -0.85) * _q(z, -0.35))
		_pose(cache, "J_Bip_R_UpperArm", _q(y, 0.85) * _q(z, 0.35))
		_pose(cache, "J_Bip_L_LowerArm", _q(y, -1.25))
		_pose(cache, "J_Bip_R_LowerArm", _q(y, 1.25))
		_pose(cache, "J_Bip_L_UpperLeg", _q(x, -0.25) * _q(z, 0.08))
		_pose(cache, "J_Bip_R_UpperLeg", _q(x, -0.25) * _q(z, -0.08))
		_pose(cache, "J_Bip_L_LowerLeg", _q(x, 0.5))
		_pose(cache, "J_Bip_R_LowerLeg", _q(x, 0.5))
	elif state == "hit":
		_pose(cache, "J_Bip_C_Hips", _q(x, -0.18))
		_pose(cache, "J_Bip_C_Spine", _q(x, -0.25))
		_pose(cache, "J_Bip_C_Head", _q(x, -0.3))
		_pose(cache, "J_Bip_L_UpperArm", _q(x, 0.35) * _q(z, -0.75))
		_pose(cache, "J_Bip_R_UpperArm", _q(x, 0.35) * _q(z, 0.75))
		_pose(cache, "J_Bip_L_LowerArm", _q(x, -0.45))
		_pose(cache, "J_Bip_R_LowerArm", _q(x, -0.45))
	elif state == "down":
		_pose(cache, "J_Bip_L_UpperArm", _q(z, -0.5))
		_pose(cache, "J_Bip_R_UpperArm", _q(z, 0.5))
		_pose(cache, "J_Bip_L_UpperLeg", _q(z, 0.18))
		_pose(cache, "J_Bip_R_UpperLeg", _q(z, -0.18))
	elif state.begins_with("move:"):
		_animate_move(cache, state.substr(5), frame, t)
	# Nach dem Setzen einmal aktualisieren, damit BoneAttachments (Waffen) folgen
	sk.force_update_all_bone_transforms()

static func _ext(frame: int, startup: float, active: float, recovery: float) -> float:
	var total := startup + active + recovery
	var f := float(frame)
	if f < startup:
		return clampf(f / maxf(startup, 0.01), 0.0, 1.0)
	if f <= startup + active:
		return 1.0
	return clampf(1.0 - (f - startup - active) / maxf(recovery, 0.01), 0.0, 1.0)

static func _animate_move(cache: Dictionary, move_name: String, frame: int, t: float) -> void:
	var x: Vector3 = Vector3.RIGHT
	var y: Vector3 = Vector3.UP
	var z: Vector3 = Vector3.BACK
	match move_name:
		"Jab", "Volt Upper", "Rubberneck", "Palm Reversal", "Bodyguard", "Broken Panel", "Silent Frame":
			var ext := _ext(frame, 6.0, 4.0, 8.0)
			_pose(cache, "J_Bip_C_Spine", _q(y, 0.12 * ext) * _q(x, 0.06 * ext))
			_pose(cache, "J_Bip_C_Chest", _q(y, 0.2 * ext))
			_pose(cache, "J_Bip_R_UpperArm", _q(y, 1.5 * ext) * _q(z, 1.12 * (1.0 - ext)) * _q(x, -0.1))
			_pose(cache, "J_Bip_R_LowerArm", _q(x, -0.3 * (1.0 - ext)) * _q(y, 0.15 * ext))
			_pose(cache, "J_Bip_L_UpperArm", _q(x, -0.5) * _q(z, -1.05))
			_pose(cache, "J_Bip_L_LowerArm", _q(x, -1.15))
			_pose(cache, "J_Bip_L_UpperLeg", _q(x, -0.18 * ext) * _q(z, 0.05))
			_pose(cache, "J_Bip_R_UpperLeg", _q(x, 0.12 * ext) * _q(z, -0.05))
		"Cross", "Slipstream", "Relay Strike", "False Start":
			var ext2 := _ext(frame, 4.0, 4.0, 10.0)
			_pose(cache, "J_Bip_C_Spine", _q(y, -0.12 * ext2) * _q(x, 0.06 * ext2))
			_pose(cache, "J_Bip_C_Chest", _q(y, -0.22 * ext2))
			_pose(cache, "J_Bip_L_UpperArm", _q(y, -1.5 * ext2) * _q(z, -1.12 * (1.0 - ext2)) * _q(x, -0.1))
			_pose(cache, "J_Bip_L_LowerArm", _q(x, -0.3 * (1.0 - ext2)) * _q(y, -0.15 * ext2))
			_pose(cache, "J_Bip_R_UpperArm", _q(x, -0.5) * _q(z, 1.05))
			_pose(cache, "J_Bip_R_LowerArm", _q(x, -1.15))
			_pose(cache, "J_Bip_R_UpperLeg", _q(x, -0.18 * ext2) * _q(z, -0.05))
			_pose(cache, "J_Bip_L_UpperLeg", _q(x, 0.12 * ext2) * _q(z, 0.05))
		"Heavy", "Weapon Heavy", "Weapon Break", "Redline Finish", "Iron Cathedral", "Falling Constellation", "Anchor Drop", "Corner Rush", "Orbit Break":
			var raise := smoothstep(0.0, 10.0, float(frame)) * (1.0 - smoothstep(10.0, 17.0, float(frame)))
			var slam := smoothstep(9.0, 16.0, float(frame)) * (1.0 - smoothstep(22.0, 34.0, float(frame)))
			var up := 2.55 * raise
			_pose(cache, "J_Bip_C_Hips", _q(x, 0.08 + 0.14 * slam - 0.08 * raise))
			_pose(cache, "J_Bip_C_Spine", _q(x, -0.25 * raise + 0.42 * slam))
			_pose(cache, "J_Bip_C_Head", _q(x, 0.1 * raise - 0.15 * slam))
			_pose(cache, "J_Bip_L_UpperArm", _q(x, -up - 0.6 * slam) * _q(z, -1.12))
			_pose(cache, "J_Bip_R_UpperArm", _q(x, -up - 0.6 * slam) * _q(z, 1.12))
			_pose(cache, "J_Bip_L_LowerArm", _q(x, -0.35 * (1.0 - slam)))
			_pose(cache, "J_Bip_R_LowerArm", _q(x, -0.35 * (1.0 - slam)))
			_pose(cache, "J_Bip_L_UpperLeg", _q(x, -0.35 * slam) * _q(z, 0.06))
			_pose(cache, "J_Bip_R_UpperLeg", _q(x, 0.22 * slam) * _q(z, -0.06))
			_pose(cache, "J_Bip_R_LowerLeg", _q(x, 0.35 * slam))
		"Comet Step", "Rising Heel", "Wrong Way", "Fault Line", "Weapon Light":
			var ext3 := _ext(frame, 6.0, 4.0, 10.0)
			_pose(cache, "J_Bip_C_Hips", _q(x, -0.22 * ext3))
			_pose(cache, "J_Bip_C_Spine", _q(x, -0.18 * ext3))
			_pose(cache, "J_Bip_R_UpperLeg", _q(x, -1.55 * ext3) * _q(z, -0.04))
			_pose(cache, "J_Bip_R_LowerLeg", _q(x, 0.15 * ext3))
			_pose(cache, "J_Bip_L_UpperLeg", _q(x, 0.18 * ext3) * _q(z, 0.08))
			_pose(cache, "J_Bip_L_LowerLeg", _q(x, 0.3 * ext3))
			_pose(cache, "J_Bip_L_UpperArm", _q(x, 0.3 * ext3) * _q(z, -0.95))
			_pose(cache, "J_Bip_R_UpperArm", _q(x, -0.3 * ext3) * _q(z, 0.95))
			_pose(cache, "J_Bip_L_LowerArm", _q(x, -0.6))
			_pose(cache, "J_Bip_R_LowerArm", _q(x, -0.6))
		"Sign Throw", "Chain Snare", "Concrete Embrace":
			var ext4 := _ext(frame, 8.0, 4.0, 10.0)
			_pose(cache, "J_Bip_C_Spine", _q(y, 0.16 * ext4) * _q(x, 0.05))
			_pose(cache, "J_Bip_C_Chest", _q(y, 0.22 * ext4))
			_pose(cache, "J_Bip_R_UpperArm", _q(x, -2.0 * (1.0 - ext4)) * _q(z, 1.1 * (1.0 - 0.65 * ext4)))
			_pose(cache, "J_Bip_R_LowerArm", _q(x, -0.35))
			_pose(cache, "J_Bip_L_UpperArm", _q(y, -0.8 * ext4) * _q(z, -1.05 * (1.0 - 0.6 * ext4)))
			_pose(cache, "J_Bip_L_LowerArm", _q(x, -0.35))
			_pose(cache, "J_Bip_L_UpperLeg", _q(x, -0.22 * ext4) * _q(z, 0.06))
			_pose(cache, "J_Bip_R_UpperLeg", _q(x, 0.16 * ext4) * _q(z, -0.06))
		"Dash":
			_pose(cache, "J_Bip_C_Hips", _q(x, 0.34))
			_pose(cache, "J_Bip_C_Spine", _q(x, 0.2))
			_pose(cache, "J_Bip_C_Head", _q(x, -0.28))
			_pose(cache, "J_Bip_L_UpperArm", _q(x, 0.55) * _q(z, -1.05))
			_pose(cache, "J_Bip_R_UpperArm", _q(x, 0.55) * _q(z, 1.05))
			_pose(cache, "J_Bip_L_LowerArm", _q(x, -0.6))
			_pose(cache, "J_Bip_R_LowerArm", _q(x, -0.6))
			_pose(cache, "J_Bip_L_UpperLeg", _q(x, -0.6))
			_pose(cache, "J_Bip_R_UpperLeg", _q(x, 0.45))
			_pose(cache, "J_Bip_L_LowerLeg", _q(x, 0.6))
			_pose(cache, "J_Bip_R_LowerLeg", _q(x, 0.25))
		_:
			_arms_down(cache, 0.0, 0.0, 0.3)
