extends RefCounted

# NEON BREAKERS – zusätzliche Kampf-Clips für die VRoid-Kämpfer.
# Die Posen werden als Keyframes im Code beschrieben (Grad, Modellraum, Figur
# blickt nach +Z) und beim ersten Laden in Animation-Ressourcen gebacken.
#
# Vorzeichen: Bein X negativ = nach vorn, Unterschenkel X positiv = anwinkeln,
# Rumpf X positiv = vorbeugen, Rumpf Y positiv = rechte Schulter nach vorn.
# Linke Arme: Z negativ = senken, Y negativ = nach vorn. Rechts gespiegelt.
#
# "impact" ist die Sekunde, in der der Schlag sitzt. vroid_character.gd passt das
# Abspieltempo so an, dass dieser Moment auf den ersten aktiven Frame fällt.

const FPS := 30.0

const GUARD := {
	"Spine": Vector3(8, 12, 0), "Chest": Vector3(4, 10, 0), "Head": Vector3(-6, -20, 0),
	"L_UpperArm": Vector3(0, -48, -52), "L_LowerArm": Vector3(0, -112, 0),
	"R_UpperArm": Vector3(0, 22, 58), "R_LowerArm": Vector3(0, 128, 0),
	"L_UpperLeg": Vector3(-34, 8, 7), "L_LowerLeg": Vector3(38, 0, 0), "L_Foot": Vector3(-6, 0, 0),
	"R_UpperLeg": Vector3(16, -16, -9), "R_LowerLeg": Vector3(34, 0, 0), "R_Foot": Vector3(-34, 0, 0),
	"hips": Vector3(0, -0.09, 0),
}

static func _with(over: Dictionary, base := GUARD) -> Dictionary:
	var out := base.duplicate()
	for k in over:
		out[k] = over[k]
	return out

# Name -> {"len": s, "loop": bool, "impact": s, "keys": [[Zeit, Pose], ...]}
static func table() -> Dictionary:
	var g := GUARD
	return {
		"Stance": {"len": 1.2, "loop": true, "impact": 0.0, "keys": [
			[0.0, g],
			[0.6, _with({"Spine": Vector3(11, 13, 0), "L_UpperArm": Vector3(0, -50, -55), "R_UpperArm": Vector3(0, 24, 61), "hips": Vector3(0, -0.115, 0),
				"L_UpperLeg": Vector3(-38, 8, 7), "L_LowerLeg": Vector3(44, 0, 0), "R_UpperLeg": Vector3(14, -16, -9), "R_LowerLeg": Vector3(40, 0, 0)})],
			[1.2, g]]},
		"Guard": {"len": 0.6, "loop": true, "impact": 0.0, "keys": [
			[0.0, _with({"Spine": Vector3(16, 4, 0), "Chest": Vector3(8, 0, 0), "Head": Vector3(4, 0, 0), "hips": Vector3(0, -0.14, 0),
				"L_UpperArm": Vector3(0, -74, -30), "L_LowerArm": Vector3(0, -24, 112), "R_UpperArm": Vector3(0, 74, 30), "R_LowerArm": Vector3(0, 24, -112)})],
			[0.3, _with({"Spine": Vector3(18, 4, 0), "Chest": Vector3(8, 0, 0), "Head": Vector3(4, 0, 0), "hips": Vector3(0, -0.15, 0),
				"L_UpperArm": Vector3(0, -74, -30), "L_LowerArm": Vector3(0, -24, 112), "R_UpperArm": Vector3(0, 74, 30), "R_LowerArm": Vector3(0, 24, -112)})],
			[0.6, _with({"Spine": Vector3(16, 4, 0), "Chest": Vector3(8, 0, 0), "Head": Vector3(4, 0, 0), "hips": Vector3(0, -0.14, 0),
				"L_UpperArm": Vector3(0, -74, -30), "L_LowerArm": Vector3(0, -24, 112), "R_UpperArm": Vector3(0, 74, 30), "R_LowerArm": Vector3(0, 24, -112)})]]},
		# Weit ausgeholter Schmetterschlag (Heavy / Kombo-Ende)
		"Smash": {"len": 0.66, "loop": false, "impact": 0.28, "keys": [
			[0.0, g],
			[0.14, _with({"Spine": Vector3(-6, -38, 0), "Chest": Vector3(-4, -26, 0), "Head": Vector3(0, 46, 0), "hips": Vector3(0, -0.10, -0.10),
				"R_UpperArm": Vector3(0, -38, 8), "R_LowerArm": Vector3(0, 105, 0), "L_UpperArm": Vector3(0, -82, -8), "L_LowerArm": Vector3(0, -40, 0),
				"L_UpperLeg": Vector3(-42, 0, 6), "L_LowerLeg": Vector3(30, 0, 0), "R_UpperLeg": Vector3(4, -20, -10), "R_LowerLeg": Vector3(44, 0, 0)})],
			[0.23, _with({"Spine": Vector3(-8, -44, 0), "Chest": Vector3(-4, -30, 0), "Head": Vector3(0, 54, 0), "hips": Vector3(0, -0.14, -0.12),
				"R_UpperArm": Vector3(0, -46, 2), "R_LowerArm": Vector3(0, 110, 0), "L_UpperArm": Vector3(0, -86, -4), "L_LowerArm": Vector3(0, -30, 0),
				"L_UpperLeg": Vector3(-46, 0, 6), "L_LowerLeg": Vector3(30, 0, 0), "R_UpperLeg": Vector3(0, -20, -10), "R_LowerLeg": Vector3(50, 0, 0)})],
			[0.28, _with({"Spine": Vector3(22, 40, 0), "Chest": Vector3(10, 30, 0), "Head": Vector3(-22, -54, 0), "hips": Vector3(0, -0.24, 0.22),
				"R_UpperArm": Vector3(0, 78, -24), "R_LowerArm": Vector3(0, 4, 0), "L_UpperArm": Vector3(0, 30, -50), "L_LowerArm": Vector3(0, -100, 0),
				"L_UpperLeg": Vector3(-66, 0, 6), "L_LowerLeg": Vector3(66, 0, 0), "L_Foot": Vector3(-2, 0, 0), "R_UpperLeg": Vector3(44, -8, -8), "R_LowerLeg": Vector3(14, 0, 0), "R_Foot": Vector3(-20, 0, 0)})],
			[0.44, _with({"Spine": Vector3(28, 50, 0), "Chest": Vector3(12, 36, 0), "Head": Vector3(-26, -64, 0), "hips": Vector3(0, -0.27, 0.25),
				"R_UpperArm": Vector3(0, 92, -20), "R_LowerArm": Vector3(0, 8, 0), "L_UpperArm": Vector3(0, 34, -50), "L_LowerArm": Vector3(0, -96, 0),
				"L_UpperLeg": Vector3(-70, 0, 6), "L_LowerLeg": Vector3(70, 0, 0), "L_Foot": Vector3(-2, 0, 0), "R_UpperLeg": Vector3(46, -8, -8), "R_LowerLeg": Vector3(14, 0, 0), "R_Foot": Vector3(-20, 0, 0)})],
			[0.66, g]]},
		# Aufwärtshaken aus der Hocke (Launcher)
		"Uppercut": {"len": 0.70, "loop": false, "impact": 0.26, "keys": [
			[0.0, g],
			[0.18, _with({"Spine": Vector3(34, -26, 0), "Chest": Vector3(12, -18, 0), "Head": Vector3(-30, 32, 0), "hips": Vector3(0, -0.34, 0.02),
				"R_UpperArm": Vector3(0, 0, 72), "R_LowerArm": Vector3(0, 78, 0), "L_UpperArm": Vector3(0, -62, -30), "L_LowerArm": Vector3(0, -100, 0),
				"L_UpperLeg": Vector3(-88, 4, 8), "L_LowerLeg": Vector3(96, 0, 0), "L_Foot": Vector3(-12, 0, 0), "R_UpperLeg": Vector3(-22, -14, -10), "R_LowerLeg": Vector3(92, 0, 0), "R_Foot": Vector3(-34, 0, 0)})],
			[0.26, _with({"Spine": Vector3(-14, 26, 0), "Chest": Vector3(-12, 22, 0), "Head": Vector3(-12, -36, 0), "hips": Vector3(0, 0.10, 0.10),
				"R_UpperArm": Vector3(0, 52, -58), "R_LowerArm": Vector3(0, 34, 0), "L_UpperArm": Vector3(0, 20, -62), "L_LowerArm": Vector3(0, -84, 0),
				"L_UpperLeg": Vector3(-64, 0, 4), "L_LowerLeg": Vector3(88, 0, 0), "L_Foot": Vector3(20, 0, 0), "R_UpperLeg": Vector3(12, 0, -4), "R_LowerLeg": Vector3(8, 0, 0), "R_Foot": Vector3(26, 0, 0)})],
			[0.46, _with({"Spine": Vector3(-20, 32, 0), "Chest": Vector3(-14, 28, 0), "Head": Vector3(-16, -44, 0), "hips": Vector3(0, 0.16, 0.12),
				"R_UpperArm": Vector3(0, 60, -76), "R_LowerArm": Vector3(0, 16, 0), "L_UpperArm": Vector3(0, 28, -58), "L_LowerArm": Vector3(0, -70, 0),
				"L_UpperLeg": Vector3(-58, 0, 4), "L_LowerLeg": Vector3(80, 0, 0), "L_Foot": Vector3(20, 0, 0), "R_UpperLeg": Vector3(14, 0, -4), "R_LowerLeg": Vector3(10, 0, 0), "R_Foot": Vector3(30, 0, 0)})],
			[0.70, g]]},
		# Beidhändiger Bodenhammer (Slams, AoE)
		"Slam": {"len": 0.74, "loop": false, "impact": 0.34, "keys": [
			[0.0, g],
			[0.26, _with({"Spine": Vector3(-24, 0, 0), "Chest": Vector3(-14, 0, 0), "Head": Vector3(12, 0, 0), "hips": Vector3(0, 0.26, 0),
				"L_UpperArm": Vector3(0, -62, 70), "L_LowerArm": Vector3(0, -58, 0), "R_UpperArm": Vector3(0, 62, -70), "R_LowerArm": Vector3(0, 58, 0),
				"L_UpperLeg": Vector3(-58, 0, 6), "L_LowerLeg": Vector3(104, 0, 0), "L_Foot": Vector3(26, 0, 0), "R_UpperLeg": Vector3(-20, 0, -6), "R_LowerLeg": Vector3(96, 0, 0), "R_Foot": Vector3(30, 0, 0)})],
			[0.34, _with({"Spine": Vector3(46, 0, 0), "Chest": Vector3(18, 0, 0), "Head": Vector3(-34, 0, 0), "hips": Vector3(0, -0.40, 0.10),
				"L_UpperArm": Vector3(0, -76, -34), "L_LowerArm": Vector3(0, -14, 0), "R_UpperArm": Vector3(0, 76, 34), "R_LowerArm": Vector3(0, 14, 0),
				"L_UpperLeg": Vector3(-96, 4, 10), "L_LowerLeg": Vector3(104, 0, 0), "L_Foot": Vector3(-8, 0, 0), "R_UpperLeg": Vector3(-8, -10, -10), "R_LowerLeg": Vector3(98, 0, 0), "R_Foot": Vector3(-40, 0, 0)})],
			[0.52, _with({"Spine": Vector3(50, 0, 0), "Chest": Vector3(20, 0, 0), "Head": Vector3(-38, 0, 0), "hips": Vector3(0, -0.42, 0.10),
				"L_UpperArm": Vector3(0, -76, -38), "L_LowerArm": Vector3(0, -14, 0), "R_UpperArm": Vector3(0, 76, 38), "R_LowerArm": Vector3(0, 14, 0),
				"L_UpperLeg": Vector3(-96, 4, 10), "L_LowerLeg": Vector3(106, 0, 0), "L_Foot": Vector3(-8, 0, 0), "R_UpperLeg": Vector3(-8, -10, -10), "R_LowerLeg": Vector3(100, 0, 0), "R_Foot": Vector3(-40, 0, 0)})],
			[0.74, g]]},
		# Handfläche nach vorn (Energie-/Ketten-Moves, Konter)
		"Palm": {"len": 0.60, "loop": false, "impact": 0.22, "keys": [
			[0.0, g],
			[0.15, _with({"Spine": Vector3(0, -30, 0), "Chest": Vector3(0, -22, 0), "Head": Vector3(-4, 42, 0), "hips": Vector3(0, -0.14, -0.05),
				"R_UpperArm": Vector3(0, -12, 46), "R_LowerArm": Vector3(0, 124, 0), "L_UpperArm": Vector3(0, -84, -16), "L_LowerArm": Vector3(0, -20, 0)})],
			[0.22, _with({"Spine": Vector3(14, 30, 0), "Chest": Vector3(6, 24, 0), "Head": Vector3(-14, -44, 0), "hips": Vector3(0, -0.20, 0.14),
				"R_UpperArm": Vector3(0, 84, -4), "R_LowerArm": Vector3(0, 0, 0), "R_Hand": Vector3(0, 0, -72), "L_UpperArm": Vector3(0, 30, -54), "L_LowerArm": Vector3(0, -84, 0),
				"L_UpperLeg": Vector3(-58, 0, 6), "L_LowerLeg": Vector3(60, 0, 0), "R_UpperLeg": Vector3(38, -8, -8), "R_LowerLeg": Vector3(14, 0, 0)})],
			[0.42, _with({"Spine": Vector3(15, 32, 0), "Chest": Vector3(6, 26, 0), "Head": Vector3(-14, -46, 0), "hips": Vector3(0, -0.21, 0.15),
				"R_UpperArm": Vector3(0, 86, -4), "R_LowerArm": Vector3(0, 0, 0), "R_Hand": Vector3(0, 0, -72), "L_UpperArm": Vector3(0, 32, -54), "L_LowerArm": Vector3(0, -84, 0),
				"L_UpperLeg": Vector3(-58, 0, 6), "L_LowerLeg": Vector3(60, 0, 0), "R_UpperLeg": Vector3(38, -8, -8), "R_LowerLeg": Vector3(14, 0, 0)})],
			[0.60, g]]},
		# Vorgebeugter Energie-Sprint (Homing-Rush, Dash)
		"Rush": {"len": 0.5, "loop": true, "impact": 0.0, "keys": [
			[0.0, _rush(0.0)], [0.25, _rush(1.0)], [0.5, _rush(0.0)]]},
		# Energie sammeln: breiter Stand, Fäuste geballt, Oberkörper vibriert
		"Charge": {"len": 0.24, "loop": true, "impact": 0.0, "keys": [
			[0.0, _charge(0.0)], [0.12, _charge(1.0)], [0.24, _charge(0.0)]]},
		# Weggeschleudert (rückwärts durch die Luft)
		"Launched": {"len": 0.6, "loop": true, "impact": 0.0, "keys": [
			[0.0, _launched(0.0)], [0.3, _launched(1.0)], [0.6, _launched(0.0)]]},
		# Liegt am Boden (Rotation übernimmt royale.gd)
		"Floor": {"len": 0.5, "loop": true, "impact": 0.0, "keys": [
			[0.0, _floor()], [0.5, _floor()]]},
		"Flinch": {"len": 0.36, "loop": false, "impact": 0.0, "keys": [
			[0.0, _with({"Spine": Vector3(-20, -26, 0), "Chest": Vector3(-12, -18, 0), "Head": Vector3(-22, -24, 8), "hips": Vector3(0, -0.10, -0.06),
				"L_UpperArm": Vector3(0, -20, -38), "L_LowerArm": Vector3(0, -58, 0), "R_UpperArm": Vector3(0, -10, 34), "R_LowerArm": Vector3(0, 46, 0)})],
			[0.14, _with({"Spine": Vector3(-24, -30, 0), "Chest": Vector3(-14, -20, 0), "Head": Vector3(-26, -28, 10), "hips": Vector3(0, -0.13, -0.08),
				"L_UpperArm": Vector3(0, -16, -34), "L_LowerArm": Vector3(0, -50, 0), "R_UpperArm": Vector3(0, -14, 30), "R_LowerArm": Vector3(0, 40, 0)})],
			[0.36, _with({"Spine": Vector3(14, -6, 0), "Chest": Vector3(6, -4, 0), "Head": Vector3(10, 0, 0), "hips": Vector3(0, -0.13, -0.02),
				"L_UpperArm": Vector3(0, -30, -60), "L_LowerArm": Vector3(0, -50, 0), "R_UpperArm": Vector3(0, 20, 62), "R_LowerArm": Vector3(0, 46, 0)})]]},
	}

static func _rush(k: float) -> Dictionary:
	return {
		"Hips": Vector3(36, 0, 0), "Spine": Vector3(18, 3.0 * k, 0), "Chest": Vector3(6, 0, 0), "Head": Vector3(-46, 0, 0),
		"L_UpperArm": Vector3(0, 44 + 3.0 * k, -46), "L_LowerArm": Vector3(0, -24, 0),
		"R_UpperArm": Vector3(0, -44 - 3.0 * k, 46), "R_LowerArm": Vector3(0, 24, 0),
		"L_UpperLeg": Vector3(-74 - 4.0 * k, 0, 4), "L_LowerLeg": Vector3(92, 0, 0), "L_Foot": Vector3(24, 0, 0),
		"R_UpperLeg": Vector3(20 + 4.0 * k, 0, -4), "R_LowerLeg": Vector3(28, 0, 0), "R_Foot": Vector3(36, 0, 0),
		"hips": Vector3(0, -0.06, 0),
	}

static func _charge(k: float) -> Dictionary:
	return {
		"Spine": Vector3(-4 + 1.5 * k, 0, 0), "Chest": Vector3(-8 - 1.5 * k, 0, 0), "Head": Vector3(-8 + 2.0 * k, 0, 0),
		"L_UpperArm": Vector3(0, 26, -48 + 1.5 * k), "L_LowerArm": Vector3(0, -92, 0),
		"R_UpperArm": Vector3(0, -26, 48 - 1.5 * k), "R_LowerArm": Vector3(0, 92, 0),
		"L_UpperLeg": Vector3(-34, 16, 22), "L_LowerLeg": Vector3(52, 0, 0), "L_Foot": Vector3(-16, 0, -14),
		"R_UpperLeg": Vector3(-34, -16, -22), "R_LowerLeg": Vector3(52, 0, 0), "R_Foot": Vector3(-16, 0, 14),
		"hips": Vector3(0, -0.18 - 0.006 * k, 0),
	}

static func _launched(k: float) -> Dictionary:
	return {
		"Spine": Vector3(20 + 3.0 * k, 0, 0), "Chest": Vector3(12, 0, 0), "Head": Vector3(22 - 6.0 * k, 8, 0),
		"L_UpperArm": Vector3(0, -62 - 6.0 * k, 8), "L_LowerArm": Vector3(0, -18, 0),
		"R_UpperArm": Vector3(0, 54 + 6.0 * k, -14), "R_LowerArm": Vector3(0, 24, 0),
		"L_UpperLeg": Vector3(-62 + 6.0 * k, 4, 8), "L_LowerLeg": Vector3(26, 0, 0), "L_Foot": Vector3(24, 0, 0),
		"R_UpperLeg": Vector3(-38 - 6.0 * k, -4, -8), "R_LowerLeg": Vector3(38, 0, 0), "R_Foot": Vector3(24, 0, 0),
	}

static func _floor() -> Dictionary:
	return {
		"Head": Vector3(-6, 28, 0), "Spine": Vector3(4, 6, 0),
		"L_UpperArm": Vector3(0, 6, -34), "L_LowerArm": Vector3(0, -26, 0),
		"R_UpperArm": Vector3(0, -6, 22), "R_LowerArm": Vector3(0, 48, 0),
		"L_UpperLeg": Vector3(-34, 0, 12), "L_LowerLeg": Vector3(62, 0, 0),
		"R_UpperLeg": Vector3(-4, 0, -12), "R_LowerLeg": Vector3(8, 0, 0),
	}

static func impact_time(clip: String) -> float:
	return float({"Jab": 0.10, "Cross": 0.15, "Kick": 0.20, "Smash": 0.28, "Uppercut": 0.26, "Slam": 0.34, "Palm": 0.22, "Throw": 0.22}.get(clip, 0.0))

static func _full_name(short: String) -> String:
	if short.begins_with("L_") or short.begins_with("R_"):
		return "J_Bip_" + short
	return "J_Bip_C_" + short

static func _euler(deg: Vector3) -> Quaternion:
	var r := deg * (PI / 180.0)
	return Quaternion(Vector3.UP, r.y) * Quaternion(Vector3.RIGHT, r.x) * Quaternion(Vector3.BACK, r.z)

static func _smooth(u: float) -> float:
	return u * u * (3.0 - 2.0 * u)

static func bones() -> Array:
	return ["Hips", "Spine", "Chest", "Head", "L_UpperArm", "L_LowerArm", "L_Hand", "R_UpperArm", "R_LowerArm", "R_Hand",
		"L_UpperLeg", "L_LowerLeg", "L_Foot", "R_UpperLeg", "R_LowerLeg", "R_Foot"]

# Backt alle Clips für ein konkretes Skelett (Ruhepose unterscheidet sich je Modell).
# reference liefert Finger-/Haar-Spuren (Hand geschlossen), damit sie nicht in T-Pose stehen.
static func bake(sk: Skeleton3D, sk_path: String, reference: Animation) -> Dictionary:
	var out := {}
	var clips := table()
	var names := bones()
	var hips_idx := sk.find_bone("J_Bip_C_Hips")
	for clip_name in clips:
		var def: Dictionary = clips[clip_name]
		var anim := Animation.new()
		anim.length = float(def.len)
		anim.loop_mode = Animation.LOOP_LINEAR if bool(def.loop) else Animation.LOOP_NONE
		var keys: Array = def.keys
		var steps := int(round(float(def.len) * FPS))
		for short in names:
			var bone := _full_name(short)
			var idx := sk.find_bone(bone)
			if idx < 0:
				continue
			var parent := sk.get_bone_parent(idx)
			var pb := Basis.IDENTITY
			if parent >= 0:
				pb = sk.get_bone_global_rest(parent).basis.orthonormalized()
			var rest := sk.get_bone_rest(idx).basis.get_rotation_quaternion()
			var track := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(track, NodePath(sk_path + ":" + bone))
			for s in range(steps + 1):
				var t := minf(float(s) / FPS, float(def.len))
				var q := _sample(keys, short, t)
				anim.rotation_track_insert_key(track, t, (pb.inverse() * Basis(q) * pb).get_rotation_quaternion() * rest)
		if hips_idx >= 0:
			var ptrack := anim.add_track(Animation.TYPE_POSITION_3D)
			anim.track_set_path(ptrack, NodePath(sk_path + ":J_Bip_C_Hips"))
			var base := sk.get_bone_rest(hips_idx).origin
			for key in keys:
				anim.position_track_insert_key(ptrack, float(key[0]), base + Vector3(key[1].get("hips", Vector3.ZERO)))
		make_fists(anim, sk, sk_path, clip_name in ["Palm", "Launched", "Floor", "Flinch"])
		if reference != null:
			_copy_secondary(anim, reference)
		out[clip_name] = anim
	return out

static func _sample(keys: Array, bone: String, t: float) -> Quaternion:
	for i in range(keys.size() - 1):
		var t0 := float(keys[i][0])
		var t1 := float(keys[i + 1][0])
		if t <= t1:
			var u := _smooth(clampf((t - t0) / maxf(t1 - t0, 0.001), 0.0, 1.0))
			return _euler(keys[i][1].get(bone, Vector3.ZERO)).slerp(_euler(keys[i + 1][1].get(bone, Vector3.ZERO)), u)
	return _euler(keys[keys.size() - 1][1].get(bone, Vector3.ZERO))

# Übernimmt alle Spuren (Finger, Haare, Bänder), die der Clip nicht selbst setzt, als Standbild.
static func _copy_secondary(anim: Animation, reference: Animation) -> void:
	var own := {}
	for i in range(anim.get_track_count()):
		own[String(anim.track_get_path(i)) + str(anim.track_get_type(i))] = true
	for i in range(reference.get_track_count()):
		var type := reference.track_get_type(i)
		if type != Animation.TYPE_ROTATION_3D:
			continue
		var path := reference.track_get_path(i)
		if own.has(String(path) + str(type)) or reference.track_get_key_count(i) == 0:
			continue
		var track := anim.add_track(type)
		anim.track_set_path(track, path)
		anim.rotation_track_insert_key(track, 0.0, reference.rotation_track_interpolate(i, 0.0))

# Ballt beide Hände zur Faust (open_hands: nur leicht gekrümmte Finger).
static func make_fists(anim: Animation, sk: Skeleton3D, sk_path: String, open_hands := false, relaxed := false) -> void:
	var curl := [72.0, 92.0, 60.0]
	if open_hands:
		curl = [14.0, 14.0, 14.0]
	elif relaxed:      # locker gekrümmte Finger statt Bretthand
		curl = [24.0, 36.0, 22.0]
	for side in ["L", "R"]:
		var dir := -1.0 if side == "L" else 1.0
		for finger in ["Index", "Middle", "Ring", "Little", "Thumb"]:
			for joint in [1, 2, 3]:
				var bone := "J_Bip_%s_%s%d" % [side, finger, joint]
				var idx := sk.find_bone(bone)
				if idx < 0:
					continue
				var path := NodePath(sk_path + ":" + bone)
				var old := anim.find_track(path, Animation.TYPE_ROTATION_3D)
				if old >= 0:
					anim.remove_track(old)
				var euler := Vector3(0, 0, dir * float(curl[joint - 1]) * (1.0 + 0.14 * float(["Index", "Middle", "Ring", "Little", "Thumb"].find(finger)) if relaxed else 1.0))
				if finger == "Thumb":
					euler = Vector3.ZERO if open_hands else Vector3(0, -dir * 26.0, dir * 18.0) * (0.45 if relaxed else 1.0)
				var pb := sk.get_bone_global_rest(sk.get_bone_parent(idx)).basis.orthonormalized()
				var rest := sk.get_bone_rest(idx).basis.get_rotation_quaternion()
				var track := anim.add_track(Animation.TYPE_ROTATION_3D)
				anim.track_set_path(track, path)
				anim.rotation_track_insert_key(track, 0.0, (pb.inverse() * Basis(_euler(euler)) * pb).get_rotation_quaternion() * rest)
