extends RefCounted

# NEON BREAKERS – VRoid-Studio-Charaktere (VRM 1.0 → Godot-Import als GLB).
# Kapselt Modell, Materialien mit Anime-Outline, Hand-Bone-Anker für Waffen
# und eine prozedurale Keyframe-Skelett-Animation (VRM-Modelle bringen keine
# Clips mit). Siehe Godot/models/vroid/README.md.

const Fx = preload("res://fx.gd")
const HERO = preload("res://hero.gdshader")
const HERO_FACE = preload("res://hero_face.gdshader")
const HERO_OUTLINE = preload("res://hero_outline.gdshader")
const AnimFSM = preload("res://anim_fsm.gd")
const CombatClips = preload("res://combat_clips.gd")
const HeroClips = preload("res://hero_clips.gd")
const Gear = preload("res://accessories.gd")
# Zustand der StateMachine -> Clip. Die in Blender gebackenen Clips werden durch
# die Kampfposen aus combat_clips.gd ergänzt (Stance, Smash, Uppercut, …).
const FSM_CLIPS := {
	"idle": "Idle", "walk": "Run", "stance": "Stance", "dash": "Rush", "jab": "Jab", "cross": "Cross",
	"heavy": "Smash", "uppercut": "Uppercut", "slam": "Slam", "palm": "Palm", "kick": "Kick", "throw": "Throw",
	"charge": "Charge", "block": "Guard", "hit": "Flinch", "launched": "Launched", "downed": "Floor"
}
# Welche Pose ein Angriff benutzt (alles Übrige: Jab)
const MOVE_STATES := {
	"Cross": "cross", "Slipstream": "cross", "Relay Strike": "cross", "False Start": "dash", "Homing": "dash", "Dash": "dash",
	"Roundhouse": "kick", "Comet Step": "kick", "Rising Heel": "kick", "Wrong Way": "kick", "Fault Line": "kick", "Weapon Light": "kick",
	"Orbit Break": "kick", "Falling Constellation": "kick", "Vanish Strike": "kick",
	"Sign Throw": "throw", "Concrete Embrace": "throw", "Chain Snare": "palm", "Palm Reversal": "palm", "Silent Frame": "palm", "Rubberneck": "palm",
	"Launcher": "uppercut", "Volt Upper": "uppercut",
	"Anchor Drop": "slam", "Iron Cathedral": "slam", "Weapon Break": "slam", "Bodyguard": "block",
	"Heavy": "heavy", "Smash": "heavy", "Counter": "heavy", "Weapon Heavy": "heavy", "Redline Finish": "heavy", "Broken Panel": "heavy", "Corner Rush": "jab"
}
# Angriffe mit voller Körperdrehung (Umdrehungen bis zum Ende der aktiven Frames)
const SPIN_MOVES := {"Roundhouse": 1.0, "Orbit Break": 2.0, "Falling Constellation": 3.0, "Vanish Strike": 1.0, "Wrong Way": 1.0}

# Auto-Discovery: Jede Datei "<name>.glb" oder "<name>.vrm.glb" in
# res://models/vroid/ wird automatisch dem Kämpfer mit diesem Namen zugeordnet
# (z. B. mora.glb, yuna.glb, jinx.glb, ren.glb). Fehlt eine Datei, greift der
# KayKit-Fallback in royale.gd.
static var _discovered: Dictionary = {}
static var _baked_cache: Dictionary = {}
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

# Begleittextur zu einer aus dem GLB extrahierten Textur ("Kai__10.png" + 1 -> "Kai__11.png").
# Der glTF-Import lässt Normal- und Glanz-Maps der Unlit-Materialien weg, die PNGs liegen aber daneben.
static func _next_texture(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	var path := tex.resource_path
	var stem := path.get_basename()
	var cut := stem.rfind("__")
	if cut < 0:
		return null
	return _try_texture("%s__%02d.png" % [stem.substr(0, cut), int(stem.substr(cut + 2)) + 1])

static func _try_texture(path: String) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else null

# Eigener Charakter-Shader je Materialklasse (aus dem VRoid-Namen: …_HAIR, …_CLOTH, …_SKIN, …_EYE, …_FACE)
static func _apply_materials(scene: Node3D, color: Color, hero_mats: Array) -> void:
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if mi.mesh == null:
			continue
		for s in range(mi.mesh.get_surface_count()):
			var src = mi.mesh.surface_get_material(s)
			if not (src is StandardMaterial3D):
				continue
			var tex: Texture2D = src.albedo_texture
			var mname := String(src.resource_name).to_upper()
			var prefix := ""
			if tex != null and tex.resource_path.contains("__"):
				prefix = tex.resource_path.substr(0, tex.resource_path.rfind("__"))
			var mat := ShaderMaterial.new()
			mat.set_shader_parameter("albedo_tex", tex)
			mat.set_shader_parameter("rim_color", color.lightened(0.25))
			# Überlagerte Gesichtsebenen: weich geblendet, feste Reihenfolge
			var layer := 0
			if mname.contains("EYEIRIS"):
				layer = 1
			elif mname.contains("EYELINE"):
				layer = 2
			elif mname.contains("BROW"):
				layer = 3
			elif mname.contains("HIGHLIGHT"):
				layer = 4
			if layer > 0:
				mat.shader = HERO_FACE
				mat.render_priority = layer
				mat.set_shader_parameter("glow", [1.0, 0.95, 0.8, 0.8, 1.15][layer])
				mi.set_surface_override_material(s, mat)
				hero_mats.append(mat)
				continue
			mat.shader = HERO
			var line := 0.0036
			var line_dark := 0.26
			var push := 0.0
			var mask: Texture2D = null
			if mname.contains("HAIR"):
				var nrm := _try_texture(prefix + ("_N00_000_00_HairBack_00_nml.png" if mname.contains("HAIRBACK") else "_N00_000_Hair_00_nml.png"))
				if nrm != null:
					mat.set_shader_parameter("normal_tex", nrm)
					mat.set_shader_parameter("use_normal", true)
				mat.set_shader_parameter("shade_color", Color(0.70, 0.68, 0.86))
				mat.set_shader_parameter("shade_soft", 0.16)
				mat.set_shader_parameter("rim_strength", 0.9)
				if not mname.contains("HAIRBACK"):
					mat.set_shader_parameter("shine_tex", _next_texture(tex))
					mat.set_shader_parameter("shine", 0.75)
				line = 0.0026
				line_dark = 0.20
				push = 0.016
			elif mname.contains("EYEWHITE"):
				mat.set_shader_parameter("shade_shift", 0.9)
				mat.set_shader_parameter("shadow_receive", 0.3)
				mat.set_shader_parameter("rim_strength", 0.0)
				line = 0.0
			elif mname.contains("FACEMOUTH"):
				mat.set_shader_parameter("shade_shift", 0.6)
				mat.set_shader_parameter("rim_strength", 0.0)
				line = 0.0
			elif mname.contains("SKIN"):
				mat.set_shader_parameter("shade_color", Color(0.93, 0.70, 0.68))
				mat.set_shader_parameter("skin", 0.72)
				mat.set_shader_parameter("terminator", Vector3(0.07, 0.015, 0.0))
				mat.set_shader_parameter("ambient_color", Vector3(1.0, 0.93, 0.92))
				mat.set_shader_parameter("rim_strength", 0.45)
				if mname.contains("_FACE_"):
					# Gesicht: ruhiges Licht, nur Kinn/Seiten fallen in den Schatten.
					# Nase/Mund/Brauen werden aus der VRoid-Gesichtstextur deutlicher
					# hervor gehoben, ohne die normale Haut (oder den Hals) zu verfärben.
					mat.set_shader_parameter("shade_shift", 0.42)
					mat.set_shader_parameter("shade_soft", 0.07)
					mat.set_shader_parameter("shadow_receive", 0.40)
					mat.set_shader_parameter("face_line_boost", 1.0)
					mat.set_shader_parameter("face_line_ref", 0.857)
					mat.set_shader_parameter("face_line_color", Color(0.36, 0.19, 0.18))
					mask = _try_texture(prefix + "_N00_000_00_Face_00_out.png")
					line = 0.0026
				else:
					var body_nrm := _next_texture(tex)
					if body_nrm != null:
						mat.set_shader_parameter("normal_tex", body_nrm)
						mat.set_shader_parameter("use_normal", true)
					mat.set_shader_parameter("shade_soft", 0.08)
					mat.set_shader_parameter("gloss", 0.06)
				line_dark = 0.16
			else:      # Kleidung, Schuhe
				mat.set_shader_parameter("shade_color", Color(0.66, 0.69, 0.90))
				mat.set_shader_parameter("weave", 0.06)
				mat.set_shader_parameter("lift", 0.03)
				if mname.contains("SHOES"):
					mat.set_shader_parameter("gloss", 0.35)
					mat.set_shader_parameter("weave", 0.0)
			if line > 0.0:
				var outl := ShaderMaterial.new()
				outl.shader = HERO_OUTLINE
				outl.set_shader_parameter("albedo_tex", tex)
				outl.set_shader_parameter("width", line)
				outl.set_shader_parameter("darkness", line_dark)
				outl.set_shader_parameter("push_back", push)
				if mask != null:
					outl.set_shader_parameter("mask_tex", mask)
				mat.next_pass = outl
			mi.set_surface_override_material(s, mat)
			hero_mats.append(mat)

static func build(char_key: String, color: Color) -> Node3D:
	var wrapper := Node3D.new()
	wrapper.set_meta("vroid", true)
	wrapper.set_meta("rigged", false)
	var model_path := model_path_for(char_key)
	wrapper.set_meta("vroid_path", model_path)
	wrapper.set_meta("char_key", char_key)
	if model_path == "":
		return wrapper
	var packed = load(model_path)
	if packed == null:
		return wrapper
	var scene: Node3D = packed.instantiate()
	scene.name = "Model"
	wrapper.add_child(scene)
	scene.scale = Gear.build_of(char_key)
	var hero_mats: Array = []      # für Kampfspuren, Trefferblitz und Energie
	wrapper.set_meta("hero_mats", hero_mats)
	_apply_materials(scene, color, hero_mats)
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
		_setup_springs(wrapper, sk)
		Gear.attach(char_key, sk, color, hero_mats)
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		if node.find_blend_shape_by_name("Fcl_ALL_Angry") >= 0:
			wrapper.set_meta("face", node)
	# Dünner, halbtransparenter Team-Ring mit Puls
	Fx.foot_ring(wrapper, color, 1.45)
	Fx.add_blob_shadow(wrapper, 0.62)
	return wrapper

# Teamkante: Cyan fürs eigene Team, Rot für Gegner, 0 = aus (Menü, Szenen)
const TEAM_OWN := Color("#25d9ff")
const TEAM_FOE := Color("#ff2438")
const Ui = preload("res://ui_theme.gd")

static func set_team_edge(wrapper: Node3D, own: bool, amount: float) -> void:
	var look := Vector3(1.0 if own else 0.0, amount, 1.0 if Ui.color_blind else 0.0)
	if wrapper.get_meta("team_look", Vector3(-1, -1, -1)) == look:
		return
	wrapper.set_meta("team_look", look)
	var color := TEAM_OWN if own else TEAM_FOE
	if Ui.color_blind:
		color = Color("#2b8cff") if own else Color("#ff8a00")
	for mat in wrapper.get_meta("hero_mats", []):
		for target in [mat, mat.next_pass]:
			if target != null:
				target.set_shader_parameter("team_color", color)
				target.set_shader_parameter("team_edge", amount)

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
	# Die Clips stammen von Kai: Hüfthöhe auf die Beinlänge dieses Modells umrechnen,
	# sonst schweben kleinere Figuren über dem Boden.
	var own_sk: Skeleton3D = wrapper.get_meta("vroid_cache").sk
	var src_sk: Skeleton3D = src.find_child("Skeleton3D", true, false)
	var hip_scale := 1.0
	if src_sk != null and src_sk.find_bone("J_Bip_C_Hips") >= 0 and own_sk.find_bone("J_Bip_C_Hips") >= 0:
		hip_scale = own_sk.get_bone_rest(own_sk.find_bone("J_Bip_C_Hips")).origin.y / maxf(src_sk.get_bone_rest(src_sk.find_bone("J_Bip_C_Hips")).origin.y, 0.01)
	var lib := AnimationLibrary.new()
	for clip in ANIM_CLIPS:
		if not src_ap.has_animation(clip):
			continue
		var anim: Animation = src_ap.get_animation(clip).duplicate(true)
		# Nur Körperknochen übernehmen: Kais Haar-/Stoffknochen verbiegen sonst die Frisuren der anderen
		for i in range(anim.get_track_count() - 1, -1, -1):
			if not String(anim.track_get_path(i).get_concatenated_subnames()).begins_with("J_Bip_"):
				anim.remove_track(i)
		for i in range(anim.get_track_count()):
			var path := anim.track_get_path(i)
			var bone := String(path.get_concatenated_subnames())
			if bone == "":
				continue
			anim.track_set_path(i, NodePath(sk_path + ":" + bone))
			if bone == "J_Bip_C_Hips" and anim.track_get_type(i) == Animation.TYPE_POSITION_3D:
				for k in range(anim.track_get_key_count(i)):
					anim.track_set_key_value(i, k, anim.track_get_key_value(i, k) * hip_scale)
		anim.loop_mode = Animation.LOOP_LINEAR if clip in ANIM_LOOPS else Animation.LOOP_NONE
		lib.add_animation(clip, anim)
	src.free()
	# Kampfposen aus dem Code dazu (Skelett steht hier noch in Ruhepose)
	var sk: Skeleton3D = wrapper.get_meta("vroid_cache").sk
	var baked: Dictionary = _baked_cache.get(wrapper.get_meta("vroid_path"), {})
	if baked.is_empty():
		var reference: Animation = lib.get_animation("Jab") if lib.has_animation("Jab") else null
		baked = CombatClips.bake(sk, sk_path, reference, String(wrapper.get_meta("char_key")))
		_baked_cache[wrapper.get_meta("vroid_path")] = baked
	for clip_name in ["Jab", "Cross", "Kick"]:
		if lib.has_animation(clip_name):
			CombatClips.make_fists(lib.get_animation(clip_name), sk, sk_path)
	for clip_name in ["Idle", "Run"]:
		if lib.has_animation(clip_name):
			CombatClips.make_fists(lib.get_animation(clip_name), sk, sk_path, false, true)
	for clip_name in baked:
		if lib.has_animation(clip_name):      # eigene Bewegung ersetzt die gemeinsame
			lib.remove_animation(clip_name)
		lib.add_animation(clip_name, baked[clip_name])
	# Zustände der Figur: gemeinsame plus je einer pro eigenem Clip ("x:Jab" …)
	var own := HeroClips.table(String(wrapper.get_meta("char_key")))
	var states := FSM_CLIPS.duplicate()
	var impacts := {}
	for clip_name in own:
		states["x:" + clip_name] = clip_name
		impacts[clip_name] = float(own[clip_name].impact)
	wrapper.set_meta("own_impacts", impacts)
	var ap := AnimationPlayer.new()
	ap.name = "VroidAnim"
	model.add_child(ap)
	ap.root_node = NodePath("..")
	ap.add_animation_library("", lib)
	wrapper.set_meta("vroid_anim_player", ap)
	var tree := AnimFSM.attach(wrapper, model, ap, states)
	# Manuell weiterschalten: so friert die Figur im Hitstop wirklich ein und
	# der Einschlag-Frame jedes Clips trifft exakt den aktiven Frame des Angriffs.
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

# Haare, Kapuze und Kordeln schwingen mit (Werte angelehnt an die VRM-Federketten)
static func _setup_springs(wrapper: Node3D, sk: Skeleton3D) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var chains: Array = []
	for i in range(sk.get_bone_count()):
		var bone := sk.get_bone_name(i)
		var is_hair := bone.begins_with("J_Sec_Hair1_")
		if not is_hair and not (bone.begins_with("J_Sec_C_Hood_0") or bone.contains("HoodString2_0")):
			continue
		var last := i
		while not sk.get_bone_children(last).is_empty():
			last = sk.get_bone_children(last)[0]
		if last != i:
			chains.append([i, last, is_hair])
	if chains.is_empty():
		return
	var spring := SpringBoneSimulator3D.new()
	spring.name = "Springs"
	sk.add_child(spring)
	spring.setting_count = chains.size()
	for c in range(chains.size()):
		var hair: bool = chains[c][2]
		spring.set_root_bone(c, chains[c][0])
		spring.set_end_bone(c, chains[c][1])
		spring.set_stiffness(c, 1.6 if hair else 2.4)
		spring.set_drag(c, 0.45)
		spring.set_gravity(c, 0.0)
		spring.set_radius(c, 0.01)
	wrapper.set_meta("springs", spring)

# ---------------------------------------------------------------- Mimik

# Gesichtsausdruck je Zustand: [Blendshape, Gewicht] …, dazu Blinzeln
const FACES := {
	"stance": {"Fcl_ALL_Angry": 0.45}, "walk": {"Fcl_ALL_Angry": 0.3}, "idle": {"Fcl_ALL_Fun": 0.35},
	"block": {"Fcl_ALL_Angry": 0.8}, "dash": {"Fcl_ALL_Angry": 0.9}, "charge": {"Fcl_ALL_Angry": 1.0, "Fcl_MTH_A": 0.55},
	"hit": {"Fcl_EYE_Close": 0.85, "Fcl_ALL_Sorrow": 0.5, "Fcl_MTH_E": 0.6},
	"launched": {"Fcl_EYE_Close": 0.9, "Fcl_ALL_Sorrow": 0.5, "Fcl_MTH_O": 0.5},
	"downed": {"Fcl_EYE_Close": 1.0, "Fcl_ALL_Sorrow": 0.4},
	"Awaken": {"Fcl_ALL_Angry": 1.0, "Fcl_MTH_A": 0.75}, "Ult": {"Fcl_ALL_Angry": 1.0, "Fcl_MTH_E": 0.35}, "Win": {"Fcl_ALL_Fun": 0.9}
}
const ATTACK_FACE := {"Fcl_ALL_Angry": 1.0, "Fcl_MTH_A": 0.4}
const FACE_KEYS := ["Fcl_ALL_Angry", "Fcl_ALL_Fun", "Fcl_ALL_Sorrow", "Fcl_EYE_Close", "Fcl_MTH_A", "Fcl_MTH_E", "Fcl_MTH_O"]

static func _animate_face(wrapper: Node3D, fsm_state: String, is_move: bool, t: float, step: float) -> void:
	var face = wrapper.get_meta("face", null)
	if face == null:
		return
	var want: Dictionary = ATTACK_FACE if is_move else FACES.get(fsm_state, {})
	# Blinzeln alle paar Sekunden, je Figur versetzt
	var phase := fmod(t + float(wrapper.get_instance_id() % 97) * 0.13, 3.7)
	var blink := clampf(1.0 - absf(phase - 0.08) / 0.08, 0.0, 1.0) if not is_move else 0.0
	var now: Dictionary = wrapper.get_meta("face_now", {})
	for key in FACE_KEYS:
		var target := float(want.get(key, 0.0))
		var value := lerpf(float(now.get(key, 0.0)), target, clampf(step * 16.0, 0.0, 1.0))
		if absf(value - target) < 0.01:
			value = target
		now[key] = value
		var shown := maxf(value, blink) if key == "Fcl_EYE_Close" else value
		var idx: int = face.find_blend_shape_by_name(key)
		if idx >= 0 and absf(face.get_blend_shape_value(idx) - shown) > 0.004:
			face.set_blend_shape_value(idx, shown)
	wrapper.set_meta("face_now", now)

static func state_for(state: String, own := {}) -> String:
	# Angriffe ("move:…") und Szenen ("clip:Awaken") mit eigener Bewegung der Figur
	if state.begins_with("move:") or state.begins_with("clip:"):
		var wanted := state.substr(5)
		if not own.has(wanted):
			wanted = String(HeroClips.ALIAS.get(wanted, ""))
		if own.has(wanted):
			return "x:" + wanted
	match state:
		"run": return "walk"
		"down": return "downed"
	if state.begins_with("move:"):
		return String(MOVE_STATES.get(state.substr(5), "jab"))
	return state if FSM_CLIPS.has(state) else "idle"

# timing (optional): {"startup": s, "total": s, "progress": 0..1} des laufenden Angriffs
static func _animate_with_clips(wrapper: Node3D, state: String, t: float, frame: int, timing: Dictionary) -> void:
	var own: Dictionary = wrapper.get_meta("own_impacts", {})
	var fsm_state := state_for(state, own)
	var is_own := fsm_state.begins_with("x:")
	var prev_raw := String(wrapper.get_meta("vroid_raw_state", ""))
	var prev_frame := int(wrapper.get_meta("vroid_fsm_frame", -1))
	var is_move := state.begins_with("move:")
	var restart: bool = is_move and (state != prev_raw or frame < prev_frame)
	wrapper.set_meta("vroid_raw_state", state)
	wrapper.set_meta("vroid_fsm_frame", frame)
	AnimFSM.play(wrapper, fsm_state, restart)
	# Zeitschritt: Differenz der Spielzeit, im Hitstop 0
	var last_t := float(wrapper.get_meta("vroid_last_t", t))
	wrapper.set_meta("vroid_last_t", t)
	var step := clampf(t - last_t, 0.0, 0.1)
	if restart:
		wrapper.set_meta("vroid_clip_t", 0.0)
	_animate_face(wrapper, state.substr(5) if state.begins_with("clip:") else fsm_state, is_move, t, step)
	var speed := 1.0
	if fsm_state == "walk":
		speed = 1.25
	elif is_move and timing.has("startup"):
		var clip := fsm_state.substr(2) if is_own else String(FSM_CLIPS[fsm_state])
		var impact: float = float(own[clip]) if is_own else CombatClips.impact_time(clip)
		var ap: AnimationPlayer = wrapper.get_meta("vroid_anim_player")
		var length: float = ap.get_animation(clip).length
		var clip_t := float(wrapper.get_meta("vroid_clip_t", 0.0))
		if impact > 0.0 and clip_t < impact:
			speed = impact / maxf(float(timing.startup), 0.03)
		elif impact > 0.0:
			speed = clampf((length - impact) / maxf(float(timing.total) - float(timing.startup), 0.05), 0.4, 2.0)
		wrapper.set_meta("vroid_clip_t", clip_t + step * speed)
	if bool(timing.get("frozen", false)):
		speed = 0.0
	var tree: AnimationTree = wrapper.get_meta("anim_tree")
	tree.advance(step * speed)
	# Ganzkörper-Drehung für Wirbeltritte
	var spin := 0.0
	if is_move and not is_own and SPIN_MOVES.has(state.substr(5)):
		var u := clampf(float(timing.get("progress", 0.0)), 0.0, 1.0)
		spin = TAU * float(SPIN_MOVES[state.substr(5)]) * (1.0 - pow(1.0 - u, 2.0))
	var model: Node3D = wrapper.get_node_or_null("Model")
	if model != null:
		model.rotation.y = spin
	_set_lunge(wrapper, 0.0, 0.0)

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

static func animate(wrapper: Node3D, state: String, t: float, frame: int, timing: Dictionary = {}) -> void:
	var cache = wrapper.get_meta("vroid_cache", null)
	if cache == null:
		return
	if wrapper.has_meta("vroid_anim_player"):
		_animate_with_clips(wrapper, state, t, frame, timing)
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
