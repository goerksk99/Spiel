extends RefCounted

# NEON BREAKERS – eigene Bewegungen je Kämpfer.
#   Kai   Boxer: Doppeldeckung, Pendeln, Haken
#   Mora  Grapplerin: breiter Stand, offene Griffe, Würfe
#   Yuna  Kickerin: tänzelt, kämpft nur mit den Beinen, Salti
#   Jinx  Trickser: schwankt, täuscht, schlägt aus unmöglichen Lagen
#   Ren   Konterkämpfer: offene Hand, eine Hand am Rücken, kaum Bewegung
#
# Eine Pose ist _p(Rumpf, linker Arm, rechter Arm, linkes Bein, rechtes Bein, Extras).
# Arme/Beine sind benannte Vorlagen (ARMS: rechter Arm, LEGS: linkes Bein; die
# Gegenseite wird gespiegelt). Rumpf in Grad: x vorbeugen, y rechte Schulter vor, z kippen.
# Extras: p = [x, Höhe über Boden, z], b = Hüftdrehung, spin/flip = Ganzkörperdrehung
# um Hoch-/Querachse (bleibt für Folgeposen stehen), h = Kopf, e = Übergang (l, i, o),
# dazu einzelne Knochen (la lf lh ra rf rh / ll ls lt rl rs rt).
# Die Füße setzt der Bäcker selbst auf den Boden (_ground in combat_clips.gd).

const ARMS := {
	"hang": [[0, 8, 72], [0, 16, 0]], "loose": [[0, 18, 62], [0, 45, 0]], "guard": [[0, 24, 56], [0, 128, 0]],
	"high": [[0, 52, 50], [0, 138, 0]], "low": [[0, 20, 64], [0, 74, 0]], "cock": [[0, -42, 8], [0, 110, 0]],
	"hip": [[0, -38, 52], [0, 96, 0]], "punch": [[0, 86, -5], [0, 3, 0]], "body": [[0, 80, 34], [0, 6, 0]],
	"hook": [[0, 74, -4], [0, 78, 0]], "upper": [[0, 60, -66], [0, 20, 0]], "wind": [[0, -6, 72], [0, 80, 0]],
	"up": [[0, 10, -80], [0, 8, 0]], "over": [[0, 62, -70], [0, 58, 0]], "out": [[0, 0, 2], [0, 6, 0]],
	"outlow": [[0, -8, 36], [0, 14, 0]], "outup": [[0, 2, -34], [0, 14, 0]], "back": [[0, -50, 46], [0, 16, 0]],
	"palm": [[0, 86, -4], [0, 2, 0], [0, 0, -72]], "palmlow": [[0, 66, 40], [0, 24, 0], [0, 0, -60]],
	"palmup": [[0, 62, -40], [0, 16, 0], [0, 0, -50]], "slam": [[0, 76, 36], [0, 14, 0]],
	"cross": [[0, 64, 36], [0, 108, 0]], "pocket": [[0, -22, 66], [0, 52, 0]], "face": [[0, 74, 14], [0, 128, 0]],
	"claw": [[0, 12, 24], [0, 74, 0], [0, 0, -30]], "behind": [[34, 0, 66], [0, 78, 0]], "flex": [[0, 10, -6], [0, 0, -100]],
	"blade": [[0, 30, 4], [0, 52, 0]], "fold": [[0, 46, 62], [0, 104, 0]],
}
const LEGS := {
	"stand": [[-2, 6, 5], [4, 0, 0], [-2, 0, 0]], "wide": [[-34, 16, 22], [52, 0, 0], [-16, 0, -14]],
	"front": [[-34, 8, 7], [38, 0, 0], [-6, 0, 0]], "back": [[16, 16, 9], [34, 0, 0], [-34, 0, 0]],
	"lunge": [[-68, 0, 6], [68, 0, 0], [-2, 0, 0]], "drive": [[44, 8, 8], [14, 0, 0], [-22, 0, 0]],
	"deep": [[-94, 6, 11], [102, 0, 0], [-10, 0, 0]], "kneel": [[-4, 10, 9], [96, 0, 0], [-40, 0, 0]],
	"knee": [[-98, 0, 4], [102, 0, 0], [22, 0, 0]], "kick": [[-94, 0, 2], [5, 0, 0], [6, 0, 0]],
	"khigh": [[-138, 0, 2], [3, 0, 0], [16, 0, 0]], "side": [[-12, 0, 86], [5, 0, 0], [0, 0, 0]],
	"sidec": [[-70, 0, 58], [112, 0, 0], [10, 0, 0]], "tuck": [[-106, 0, 6], [118, 0, 0], [22, 0, 0]],
	"trail": [[24, 0, 4], [42, 0, 0], [34, 0, 0]], "split": [[72, 0, 6], [22, 0, 0], [32, 0, 0]],
	"tip": [[0, 3, 3], [5, 0, 0], [24, 0, 0]], "cat": [[-32, 0, 4], [50, 0, 0], [18, 0, 0]],
	"post": [[8, 0, 5], [12, 0, 0], [-8, 0, 0]], "low": [[-62, 0, 48], [8, 0, 0], [0, 0, 0]],
	"air": [[-46, 0, 5], [78, 0, 0], [26, 0, 0]], "x": [[-14, 0, -12], [12, 0, 0], [0, 0, 0]],
}
const RAW := {
	"b": "Hips", "h": "Head", "la": "L_UpperArm", "lf": "L_LowerArm", "lh": "L_Hand", "ra": "R_UpperArm", "rf": "R_LowerArm", "rh": "R_Hand",
	"ll": "L_UpperLeg", "ls": "L_LowerLeg", "lt": "L_Foot", "rl": "R_UpperLeg", "rs": "R_LowerLeg", "rt": "R_Foot"
}
# Diese Armhaltungen zielen: sie gelten relativ zur Blickrichtung, egal wie der Rumpf steht
const AIMED := ["punch", "body", "hook", "upper", "palm", "palmlow", "palmup", "slam", "blade"]
# Angriffe ohne eigenen Clip leihen sich einen der Figur
const ALIAS := {"Relay Strike": "Cross", "Counter": "Heavy", "Vanish Strike": "Smash"}

static func _v(a: Array, flip := false) -> Vector3:
	return Vector3(a[0], -a[1], -a[2]) if flip else Vector3(a[0], a[1], a[2])

static func _p(t: Array, l_arm: String, r_arm: String, l_leg: String, r_leg: String, x := {}) -> Dictionary:
	var torso := _v(t)
	var out := {"Spine": torso * 0.55, "Chest": torso * 0.45, "Head": Vector3(-torso.x * 0.75, -torso.y * 0.9, -torso.z * 0.6)}
	for side in [["L", l_arm, true], ["R", r_arm, false]]:
		var arm: Array = ARMS[side[1]]
		for i in range(arm.size()):
			out[side[0] + ["_UpperArm", "_LowerArm", "_Hand"][i]] = _v(arm[i], side[2])
	for side in [["L", l_leg, false], ["R", r_leg, true]]:
		var leg: Array = LEGS[side[1]]
		for i in range(3):
			out[side[0] + ["_UpperLeg", "_LowerLeg", "_Foot"][i]] = _v(leg[i], side[2])
	for key in x:
		if RAW.has(key):
			out[RAW[key]] = _v(x[key])
		elif key == "p":
			out["hips"] = _v(x.p)
		else:
			out[key] = x[key]
	var untwist := (_turn(out["Spine"]) * _turn(out["Chest"])).inverse()
	for side in [["L_UpperArm", l_arm], ["R_UpperArm", r_arm]]:
		if side[1] in AIMED:
			out[side[0]] = untwist * _turn(out[side[0]])
	return out

static func _turn(deg: Vector3) -> Quaternion:
	return Quaternion(Vector3.UP, deg_to_rad(deg.y)) * Quaternion(Vector3.RIGHT, deg_to_rad(deg.x)) * Quaternion(Vector3.BACK, deg_to_rad(deg.z))

static func _c(impact: float, keys: Array, loop := false, hands := "fist") -> Dictionary:
	# spin/flip gelten weiter, bis eine Pose sie ändert
	var spin := 0.0
	var turn := 0.0
	for key in keys:
		key[1] = key[1].duplicate()      # dieselbe Grundhaltung steckt in vielen Clips
		spin = float(key[1].get("spin", spin))
		turn = float(key[1].get("flip", turn))
		key[1]["spin"] = spin
		key[1]["flip"] = turn
	return {"len": float(keys[keys.size() - 1][0]), "loop": loop, "impact": impact, "hands": hands, "ground": true, "keys": keys}

# Laufzyklus: Vorlage aus Rumpfneigung, Schrittweite, Armhaltung und Federn
static func _run(seconds: float, lean: float, stride: float, flex: float, bounce: float, arms: String, twist: float, swing: float) -> Dictionary:
	var keys: Array = []
	for i in range(13):
		var a := TAU * float(i) / 12.0
		var s := sin(a)
		var pose := _p([lean, twist * s, 0], arms, arms, "stand", "stand", {
			"ll": [-stride * s - 6.0, 0, 3], "rl": [stride * s - 6.0, 0, -3],
			"ls": [12.0 + flex * maxf(0.0, sin(a + 1.1)), 0, 0], "rs": [12.0 + flex * maxf(0.0, -sin(a + 1.1)), 0, 0],
			"lt": [8.0 - 16.0 * s, 0, 0], "rt": [8.0 + 16.0 * s, 0, 0],
			"p": [0, bounce * absf(s), 0], "b": [lean * 0.35, -twist * 0.5 * s, 0], "e": "l"})
		pose["L_UpperArm"] += Vector3(swing * s, 0, 0)
		pose["R_UpperArm"] += Vector3(-swing * s, 0, 0)
		keys.append([seconds * float(i) / 12.0, pose])
	return _c(0.0, keys, true, "fist" if arms in ["guard", "high", "low"] else "relaxed")

static func _tremble(a: Dictionary, b: Dictionary, seconds := 0.24) -> Dictionary:
	return _c(0.0, [[0.0, a], [seconds * 0.5, b], [seconds, a]], true)

static var _tables: Dictionary = {}

static func table(char_key: String) -> Dictionary:
	if not _tables.has(char_key):
		match char_key:
			"Kai": _tables[char_key] = _kai()
			"Mora": _tables[char_key] = _mora()
			"Yuna": _tables[char_key] = _yuna()
			"Jinx": _tables[char_key] = _jinx()
			"Ren": _tables[char_key] = _ren()
			_: return {}
	return _tables[char_key]

# ---------------------------------------------------------------- Kai: Boxer

static func _kai() -> Dictionary:
	var g := _p([16, 14, 0], "high", "high", "front", "back")
	var flurry: Array = [[0.0, _p([20, -30, 0], "high", "cock", "lunge", "drive", {"p": [0, 0, -0.1]})]]
	for i in range(9):
		var right := i % 2 == 0
		var low: bool = i in [2, 5]
		var y := 42.0 if right else -38.0
		flurry.append([0.16 + 0.13 * i, _p([16 + (8 if low else 0), y, 0], "high" if right else ("body" if low else "punch"), ("body" if low else "punch") if right else "high", "front", "back", {"p": [0, 0, 0.14 + 0.02 * (i % 3)], "e": "i"})])
	return {
		"Idle": _c(0.0, [[0.0, _p([4, 4, 0], "low", "low", "stand", "stand", {"b": [0, -8, 0]})], [0.9, _p([7, 2, 3], "loose", "low", "stand", "cat", {"b": [0, -6, 0]})],
			[1.8, _p([4, 8, -2], "low", "loose", "cat", "stand", {"b": [0, -8, 0]})], [2.6, _p([4, 4, 0], "low", "low", "stand", "stand", {"b": [0, -8, 0]})]], true),
		"Stance": _c(0.0, [[0.0, g], [0.22, _p([20, 4, -9], "high", "high", "front", "back", {"p": [0.05, 0.035, 0]})], [0.44, _p([26, 10, -4], "high", "high", "front", "back", {"p": [0.02, 0, 0.03]})],
			[0.66, _p([20, 22, 9], "high", "high", "front", "back", {"p": [-0.05, 0.035, 0]})], [0.88, g]], true),
		"Run": _run(0.56, 14, 44, 74, 0.05, "guard", 12, 14),
		"Guard": _tremble(_p([24, 0, 0], "high", "high", "front", "back", {"la": [0, -66, -38], "ra": [0, 66, 38]}), _p([27, 0, 0], "high", "high", "front", "back", {"la": [0, -68, -36], "ra": [0, 68, 36]}), 0.5),
		"Charge": _tremble(_p([10, 0, 0], "flex", "flex", "wide", "wide", {"la": [0, -34, -42], "lf": [0, -112, 0], "ra": [0, 34, 42], "rf": [0, 112, 0], "h": [-16, 0, 0]}),
			_p([14, 0, 0], "flex", "flex", "wide", "wide", {"la": [0, -36, -45], "lf": [0, -114, 0], "ra": [0, 36, 45], "rf": [0, 114, 0], "h": [-20, 0, 0]})),
		"Rush": _tremble(_p([34, -16, 0], "guard", "hip", "knee", "drive", {"b": [26, 0, 0], "p": [0, 0.06, 0]}), _p([36, -18, 0], "guard", "hip", "knee", "drive", {"b": [28, 0, 0], "p": [0, 0.08, 0]}), 0.3),
		"Jab": _c(0.10, [[0.0, g], [0.05, _p([14, 26, 0], "guard", "high", "front", "back", {"p": [0, 0, -0.05]})], [0.10, _p([14, -34, 0], "punch", "high", "lunge", "drive", {"p": [0, 0, 0.16], "e": "i"})],
			[0.16, _p([14, -36, 0], "punch", "high", "lunge", "drive", {"p": [0, 0, 0.17]})], [0.30, g]]),
		"Cross": _c(0.15, [[0.0, g], [0.08, _p([18, -30, 0], "high", "cock", "front", "back", {"p": [0, 0, -0.06]})], [0.15, _p([22, 62, 0], "high", "punch", "lunge", "drive", {"p": [0, 0, 0.26], "e": "i"})],
			[0.25, _p([24, 66, 0], "high", "punch", "lunge", "drive", {"p": [0, 0, 0.28]})], [0.44, g]]),
		# Leberhaken aus der tiefen Pendelbewegung
		"Roundhouse": _c(0.18, [[0.0, g], [0.10, _p([40, 46, -16], "hip", "high", "deep", "kneel", {"p": [0.10, 0, 0]})], [0.18, _p([24, -52, 10], "hook", "high", "lunge", "drive", {"p": [0, 0, 0.2], "la": [0, -74, -22], "e": "i"})],
			[0.28, _p([20, -66, 10], "hook", "high", "lunge", "drive", {"p": [0, 0, 0.2]})], [0.46, g]]),
		# Überkopf-Gerade im Sprung
		"Smash": _c(0.28, [[0.0, g], [0.12, _p([24, -40, 0], "high", "cock", "deep", "kneel")], [0.21, _p([-12, -52, 0], "punch", "cock", "air", "trail", {"p": [0, 0.34, 0.1], "ra": [0, -30, -34]})],
			[0.28, _p([44, 58, 0], "hip", "body", "lunge", "drive", {"p": [0, 0, 0.32], "e": "i"})], [0.44, _p([48, 64, 0], "hip", "body", "lunge", "drive", {"p": [0, 0, 0.34]})], [0.68, g]]),
		"Heavy": _c(0.28, [[0.0, g], [0.14, _p([18, -60, 0], "punch", "cock", "front", "kneel", {"p": [0, 0, -0.16]})], [0.23, _p([20, -68, 0], "punch", "cock", "front", "kneel", {"p": [0, 0, -0.2]})],
			[0.28, _p([26, 74, 0], "hip", "punch", "lunge", "split", {"p": [0, 0, 0.42], "e": "i"})], [0.46, _p([28, 78, 0], "hip", "punch", "lunge", "split", {"p": [0, 0, 0.44]})], [0.68, g]]),
		"Launcher": _c(0.26, [[0.0, g], [0.17, _p([46, -40, 0], "high", "wind", "deep", "kneel")], [0.26, _p([-16, 44, 0], "high", "upper", "knee", "tip", {"p": [0, 0.22, 0.12], "e": "i"})],
			[0.44, _p([-22, 54, 0], "high", "up", "air", "trail", {"p": [0, 0.30, 0.12]})], [0.70, g]]),
		# Slipstream: unter dem Schlag wegtauchen, Körpertreffer
		"Slipstream": _c(0.20, [[0.0, g], [0.09, _p([62, 34, -26], "high", "high", "deep", "kneel", {"p": [0.24, 0, 0.1]})], [0.15, _p([50, -44, 18], "high", "hip", "deep", "drive", {"p": [-0.16, 0, 0.2]})],
			[0.20, _p([38, 66, 0], "high", "body", "lunge", "split", {"p": [0, 0, 0.36], "e": "i"})], [0.34, _p([40, 72, 0], "high", "body", "lunge", "split", {"p": [0, 0, 0.38]})], [0.56, g]]),
		# Volt Upper: Korkenzieher-Aufwärtshaken
		"Volt Upper": _c(0.24, [[0.0, g], [0.16, _p([52, -46, 0], "high", "wind", "deep", "kneel", {"spin": -50})], [0.24, _p([-14, 46, 0], "high", "upper", "knee", "tip", {"p": [0, 0.3, 0.1], "spin": 20, "e": "i"})],
			[0.55, _p([-18, 40, 0], "hip", "up", "tuck", "trail", {"p": [0, 0.95, 0.1], "spin": 620, "e": "o"})], [0.72, _p([10, 0, 0], "high", "low", "deep", "kneel", {"spin": 720})], [0.9, g.merged({"spin": 720})]]),
		"Corner Rush": _c(0.14, [[0.0, g], [0.14, _p([18, -36, 0], "punch", "cock", "lunge", "drive", {"p": [0, 0, 0.1], "e": "i"})], [0.20, _p([18, 50, 0], "cock", "punch", "lunge", "drive", {"p": [0, 0, 0.14], "e": "i"})],
			[0.26, _p([20, -48, 0], "hook", "cock", "lunge", "drive", {"p": [0, 0, 0.16], "e": "i"})], [0.32, _p([26, 50, 0], "cock", "body", "lunge", "drive", {"p": [0, 0, 0.2], "e": "i"})],
			[0.38, _p([18, -40, 0], "punch", "cock", "lunge", "drive", {"p": [0, 0, 0.22], "e": "i"})], [0.46, _p([22, 70, 0], "hip", "punch", "lunge", "split", {"p": [0, 0, 0.32], "e": "i"})], [0.70, g]]),
		"Redline Finish": _c(0.24, [[0.0, g], [0.14, _p([30, -66, 0], "punch", "cock", "deep", "kneel", {"p": [0, 0, -0.2]})], [0.24, _p([24, 72, 0], "hip", "punch", "lunge", "split", {"p": [0, 0, 0.5], "e": "i"})], [0.42, _p([26, 76, 0], "hip", "punch", "lunge", "split", {"p": [0, 0, 0.5]})], [0.66, g]]),
		"Awaken": _c(0.0, [[0.0, _p([10, 0, 0], "outlow", "outlow", "stand", "stand")], [0.35, _p([14, 0, 0], "out", "out", "front", "back", {"lf": [0, -40, 0], "rf": [0, 40, 0]})],
			[0.46, _p([20, 0, 0], "fold", "fold", "front", "back", {"la": [0, -70, -18], "lf": [0, -74, 0], "ra": [0, 70, 18], "rf": [0, 74, 0], "e": "i"})], [0.85, _p([38, 0, 0], "fold", "fold", "wide", "wide", {"la": [0, -70, -24], "lf": [0, -74, 0], "ra": [0, 70, 24], "rf": [0, 74, 0]})],
			[1.0, _p([-18, 0, 0], "outlow", "outlow", "wide", "wide", {"la": [0, 20, -38], "ra": [0, -20, 38], "h": [-26, 0, 0], "e": "i"})], [1.9, _p([-22, 0, 0], "outlow", "outlow", "wide", "wide", {"la": [0, 24, -36], "ra": [0, -24, 36], "h": [-30, 0, 0]})]]),
		"Ult": _c(0.0, flurry + [[1.42, _p([20, 0, 0], "high", "high", "front", "back", {"p": [0, 0, -0.1]})], [1.62, _p([56, -50, 0], "high", "wind", "deep", "kneel", {"p": [0, 0, -0.05]})], [1.86, _p([60, -56, 0], "high", "wind", "deep", "kneel", {"p": [0, 0, -0.05]})],
			[1.94, _p([-14, 48, 0], "high", "upper", "knee", "tip", {"p": [0, 0.4, 0.2], "e": "i"})], [2.5, _p([-18, 44, 0], "hip", "up", "tuck", "trail", {"p": [0, 2.0, 0.2], "spin": 1080, "e": "o"})], [3.0, _p([-16, 40, 0], "hip", "up", "tuck", "trail", {"p": [0, 2.15, 0.2], "e": "o"})]]),
		"Win": _c(0.0, [[0.0, g], [0.18, _p([14, -34, 0], "punch", "high", "front", "back")], [0.32, _p([18, 56, 0], "high", "punch", "front", "back")], [0.5, _p([20, 0, 0], "high", "high", "front", "back")],
			[0.95, _p([-8, 10, 0], "hip", "up", "stand", "stand", {"h": [-12, 0, 0]})], [3.5, _p([-10, 12, 0], "hip", "up", "stand", "stand", {"h": [-16, 0, 0]})]]),
	}

# ---------------------------------------------------------------- Mora: Ketten-Grapplerin

static func _mora() -> Dictionary:
	var g := _p([26, 6, 0], "claw", "claw", "wide", "wide", {"b": [0, -12, 0], "ll": [-46, 18, 24], "ls": [70, 0, 0], "rl": [-34, -18, -26], "rs": [66, 0, 0]})
	return {
		"Idle": _c(0.0, [[0.0, _p([2, 0, 0], "fold", "fold", "wide", "wide", {"ll": [-8, 10, 14], "ls": [10, 0, 0], "lt": [-2, 0, -12], "rl": [-8, -10, -14], "rs": [10, 0, 0], "rt": [-2, 0, 12]})],
			[1.5, _p([5, 0, 0], "fold", "fold", "wide", "wide", {"ll": [-8, 10, 14], "ls": [10, 0, 0], "lt": [-2, 0, -12], "rl": [-8, -10, -14], "rs": [10, 0, 0], "rt": [-2, 0, 12], "h": [-6, 10, 0]})],
			[3.0, _p([2, 0, 0], "fold", "fold", "wide", "wide", {"ll": [-8, 10, 14], "ls": [10, 0, 0], "lt": [-2, 0, -12], "rl": [-8, -10, -14], "rs": [10, 0, 0], "rt": [-2, 0, 12]})]], true),
		"Stance": _c(0.0, [[0.0, g], [0.8, _p([32, -6, 4], "claw", "claw", "wide", "wide", {"b": [0, -12, 0], "ll": [-52, 18, 24], "ls": [80, 0, 0], "rl": [-38, -18, -26], "rs": [72, 0, 0], "la": [0, -22, -34], "ra": [0, 4, 14], "p": [0.05, 0, 0]})], [1.6, g]], true, "open"),
		"Run": _run(0.74, 22, 38, 52, 0.03, "low", 20, 26),
		"Guard": _tremble(_p([18, 0, 0], "cross", "cross", "wide", "wide", {"la": [0, -78, -10], "lf": [0, -84, 0], "ra": [0, 78, 26], "rf": [0, 84, 0]}), _p([21, 0, 0], "cross", "cross", "wide", "wide", {"la": [0, -80, -8], "lf": [0, -84, 0], "ra": [0, 80, 24], "rf": [0, 84, 0]}), 0.6),
		"Charge": _tremble(_p([28, 0, 0], "claw", "claw", "wide", "wide", {"la": [0, -10, -30], "lf": [0, -70, 0], "ra": [0, 10, 30], "rf": [0, 70, 0], "h": [-30, 0, 0]}), _p([33, 0, 0], "claw", "claw", "wide", "wide", {"la": [0, -14, -34], "lf": [0, -74, 0], "ra": [0, 14, 34], "rf": [0, 74, 0], "h": [-34, 0, 0]})),
		# Schulter voran
		"Rush": _tremble(_p([40, 54, 0], "hip", "fold", "knee", "drive", {"b": [22, 0, 0], "h": [-30, -50, 0]}), _p([43, 56, 0], "hip", "fold", "knee", "drive", {"b": [24, 0, 0], "h": [-32, -50, 0], "p": [0, 0.03, 0]}), 0.3),
		# Unterarm-Ramme
		"Jab": _c(0.12, [[0.0, g], [0.06, _p([10, 30, 0], "claw", "claw", "wide", "wide")], [0.12, _p([24, -46, 0], "hook", "hip", "lunge", "drive", {"la": [0, -66, -4], "lf": [0, -112, 0], "p": [0, 0, 0.22], "e": "i"})],
			[0.20, _p([26, -50, 0], "hook", "hip", "lunge", "drive", {"la": [0, -68, -4], "lf": [0, -112, 0], "p": [0, 0, 0.23]})], [0.36, g]]),
		# Lariat
		"Cross": _c(0.18, [[0.0, g], [0.10, _p([4, -60, 0], "claw", "out", "front", "back", {"ra": [0, -46, 0]})], [0.18, _p([20, 50, 0], "hip", "out", "lunge", "drive", {"ra": [0, 46, -4], "rf": [0, 16, 0], "p": [0, 0, 0.26], "e": "i"})],
			[0.30, _p([24, 84, 0], "hip", "out", "lunge", "drive", {"ra": [0, 62, 6], "rf": [0, 20, 0], "p": [0, 0, 0.28]})], [0.52, g]], false, "open"),
		# Griff in den Nacken und Knie
		"Roundhouse": _c(0.18, [[0.0, g], [0.09, _p([-4, 0, 0], "palm", "palm", "back", "front")], [0.18, _p([34, 10, 0], "slam", "slam", "post", "knee", {"p": [0, 0.08, 0.24], "e": "i"})], [0.30, _p([36, 10, 0], "slam", "slam", "post", "knee", {"p": [0, 0.08, 0.25]})], [0.50, g]], false, "open"),
		# Doppelaxt
		"Smash": _c(0.30, [[0.0, g], [0.22, _p([-34, 0, 0], "over", "over", "wide", "wide", {"p": [0, 0, -0.05]})], [0.30, _p([62, 0, 0], "slam", "slam", "deep", "kneel", {"p": [0, 0, 0.2], "e": "i"})], [0.50, _p([66, 0, 0], "slam", "slam", "deep", "kneel", {"p": [0, 0, 0.2]})], [0.78, g]]),
		# Kopfstoß mit Anlauf
		"Heavy": _c(0.28, [[0.0, g], [0.18, _p([-38, 0, 0], "claw", "claw", "back", "front", {"h": [-20, 0, 0], "p": [0, 0, -0.14]})], [0.28, _p([46, 0, 0], "back", "back", "lunge", "split", {"h": [24, 0, 0], "p": [0, 0, 0.42], "e": "i"})],
			[0.46, _p([48, 0, 0], "back", "back", "lunge", "split", {"h": [22, 0, 0], "p": [0, 0, 0.42]})], [0.72, g]]),
		# Beidhändiger Aushebler
		"Launcher": _c(0.28, [[0.0, g], [0.18, _p([64, 0, 0], "slam", "slam", "deep", "wide", {"la": [0, -60, -66], "ra": [0, 60, 66]})], [0.28, _p([-26, 0, 0], "up", "up", "wide", "wide", {"la": [0, -40, 66], "ra": [0, 40, -66], "p": [0, 0.06, 0.1], "e": "i"})],
			[0.48, _p([-32, 0, 0], "up", "up", "wide", "wide", {"p": [0, 0, 0.1]})], [0.74, g]], false, "open"),
		# Kette werfen … und mit beiden Händen heranreißen
		"Chain Snare": _c(0.26, [[0.0, g], [0.15, _p([0, -56, 0], "punch", "cock", "front", "back", {"ra": [0, -40, -30]})], [0.26, _p([24, 50, 0], "hip", "punch", "lunge", "drive", {"p": [0, 0, 0.24], "e": "i"})],
			[0.34, _p([24, 50, 0], "body", "punch", "lunge", "drive", {"p": [0, 0, 0.24]})], [0.48, _p([-26, -46, 0], "hip", "hip", "front", "kneel", {"p": [0, 0, -0.22], "e": "i"})], [0.60, _p([-28, -50, 0], "hip", "hip", "front", "kneel", {"p": [0, 0, -0.24]})], [0.80, g]]),
		# Umklammern, ausheben, rückwärts überwerfen
		"Concrete Embrace": _c(0.34, [[0.0, g], [0.20, _p([10, 0, 0], "out", "out", "wide", "wide", {"la": [0, -14, 20], "ra": [0, 14, -20]})], [0.34, _p([26, 0, 0], "hook", "hook", "lunge", "drive", {"p": [0, 0, 0.3], "la": [0, -60, -14], "ra": [0, 60, 14], "e": "i"})],
			[0.50, _p([-8, 0, 0], "hook", "hook", "wide", "wide", {"la": [0, -60, 10], "ra": [0, 60, -10]})], [0.68, _p([-62, 0, 0], "over", "over", "wide", "wide", {"b": [-46, 0, 0], "h": [-30, 0, 0], "ll": [30, 10, 20], "ls": [70, 0, 0], "rl": [30, -10, -20], "rs": [70, 0, 0], "e": "i"})],
			[0.84, _p([-62, 0, 0], "over", "over", "wide", "wide", {"b": [-48, 0, 0], "h": [-30, 0, 0], "ll": [30, 10, 20], "ls": [70, 0, 0], "rl": [30, -10, -20], "rs": [70, 0, 0]})], [1.1, g]], false, "open"),
		"Anchor Drop": _c(0.36, [[0.0, g], [0.12, _p([40, 0, 0], "wind", "wind", "deep", "deep")], [0.28, _p([-36, 0, 0], "over", "over", "tuck", "trail", {"p": [0, 0.95, 0.05]})], [0.36, _p([66, 0, 0], "slam", "slam", "deep", "kneel", {"p": [0, 0, 0.15], "e": "i"})],
			[0.58, _p([70, 0, 0], "slam", "slam", "deep", "kneel", {"p": [0, 0, 0.15]})], [0.86, g]]),
		"Iron Cathedral": _c(0.26, [[0.0, g], [0.16, _p([0, 0, 0], "out", "out", "wide", "wide", {"la": [0, -10, 24], "ra": [0, 10, -24]})], [0.26, _p([30, 0, 0], "palm", "palm", "lunge", "drive", {"p": [0, 0, 0.34], "e": "i"})], [0.44, _p([32, 0, 0], "hook", "hook", "lunge", "drive", {"p": [0, 0, 0.34]})], [0.74, g]], false, "open"),
		"Awaken": _c(0.0, [[0.0, _p([6, 0, 0], "hang", "hang", "stand", "stand")], [0.30, _p([-6, 0, 0], "hang", "cross", "wide", "knee", {"rl": [-80, -10, -16]})], [0.42, _p([30, 0, 0], "cross", "cross", "wide", "wide", {"e": "i"})], [0.95, _p([40, 0, 0], "cross", "cross", "wide", "wide")],
			[1.08, _p([-16, 0, 0], "out", "out", "wide", "wide", {"la": [0, 16, -12], "ra": [0, -16, 12], "h": [-20, 0, 0], "e": "i"})], [2.0, _p([-20, 0, 0], "out", "out", "wide", "wide", {"la": [0, 20, -10], "ra": [0, -20, 10], "h": [-24, 0, 0]})]]),
		"Ult": _c(0.0, [[0.0, _p([30, 0, 0], "palm", "palm", "lunge", "drive", {"p": [0, 0, 0.1]})], [0.35, _p([10, 0, 0], "outlow", "outlow", "wide", "wide", {"p": [0, 0, -0.5]})], [0.70, _p([-22, 0, 0], "outup", "outup", "wide", "wide", {"p": [0, 0, -0.5], "h": [-10, 0, 0]})],
			[1.05, _p([-10, 0, 0], "flex", "flex", "wide", "wide", {"p": [0, 0, -0.55]})], [1.45, _p([-24, -10, 0], "fold", "up", "wide", "wide", {"p": [0, 0, -0.55], "h": [-26, 0, 0]})], [1.95, _p([-28, -14, 0], "fold", "up", "wide", "wide", {"p": [0, 0, -0.55], "h": [-30, 0, 0]})],
			[2.06, _p([54, 20, 0], "hip", "slam", "deep", "kneel", {"p": [0, 0, -0.4], "e": "i"})], [2.6, _p([56, 20, 0], "hip", "slam", "deep", "kneel", {"p": [0, 0, -0.4]})], [3.1, _p([6, 0, 0], "fold", "fold", "wide", "wide", {"p": [0, 0, -0.4]})]], false, "open"),
		"Win": _c(0.0, [[0.0, g], [0.5, _p([-16, 0, 0], "flex", "flex", "wide", "wide")], [1.2, _p([-18, 0, 0], "flex", "flex", "wide", "wide")], [1.7, _p([0, 0, 0], "fold", "fold", "wide", "wide", {"ll": [-8, 10, 14], "ls": [10, 0, 0], "rl": [-8, -10, -14], "rs": [10, 0, 0]})], [3.6, _p([-3, 0, 0], "fold", "fold", "wide", "wide", {"ll": [-8, 10, 14], "ls": [10, 0, 0], "rl": [-8, -10, -14], "rs": [10, 0, 0], "h": [-8, 0, 0]})]]),
	}

# ---------------------------------------------------------------- Yuna: Kicks und Salti

static func _yuna() -> Dictionary:
	var g := _p([4, 20, 0], "low", "loose", "cat", "back", {"b": [0, -24, 0]})
	return {
		"Idle": _c(0.0, [[0.0, _p([0, 0, 4], "pocket", "hang", "stand", "x", {"b": [0, 0, -3]})], [1.2, _p([2, 6, 2], "pocket", "loose", "stand", "x", {"b": [0, 0, -3], "h": [0, 10, 8]})], [2.4, _p([0, 0, 4], "pocket", "hang", "stand", "x", {"b": [0, 0, -3]})]], true, "relaxed"),
		# Tänzeln auf den Fußballen, vorderes Bein federt hoch
		"Stance": _c(0.0, [[0.0, g], [0.2, _p([0, 26, -4], "loose", "low", "knee", "tip", {"b": [0, -26, 0], "p": [0, 0.07, 0], "ll": [-58, 0, 6], "ls": [74, 0, 0]})], [0.4, g], [0.6, _p([6, 12, 4], "low", "low", "cat", "tip", {"b": [0, -18, 0], "p": [0.03, 0.06, 0]})], [0.8, g]], true, "relaxed"),
		"Run": _run(0.52, 10, 56, 84, 0.09, "back", 8, 10),
		"Guard": _tremble(_p([-4, 30, 0], "guard", "guard", "knee", "post", {"b": [0, -30, 0]}), _p([-6, 30, 0], "guard", "guard", "knee", "post", {"b": [0, -30, 0]}), 0.5),
		"Charge": _tremble(_p([-10, 0, 0], "outup", "outup", "knee", "tip", {"p": [0, 0.16, 0], "h": [-14, 0, 0]}), _p([-13, 0, 0], "outup", "outup", "knee", "tip", {"p": [0, 0.19, 0], "h": [-16, 0, 0]}), 0.5),
		"Rush": _tremble(_p([14, 0, 0], "back", "back", "kick", "trail", {"b": [22, 0, 0], "p": [0, 0.25, 0], "ll": [-84, 0, 2]}), _p([17, 0, 0], "back", "back", "kick", "trail", {"b": [24, 0, 0], "p": [0, 0.28, 0], "ll": [-86, 0, 2]}), 0.3),
		# Schnappkick
		"Jab": _c(0.11, [[0.0, g], [0.05, _p([-4, 0, 0], "low", "low", "knee", "post")], [0.11, _p([-16, -10, 0], "low", "back", "kick", "post", {"p": [0, 0, 0.12], "e": "i"})], [0.17, _p([-16, -10, 0], "low", "back", "kick", "post", {"p": [0, 0, 0.12]})], [0.32, g]], false, "relaxed"),
		# Seitkick
		"Cross": _c(0.16, [[0.0, g], [0.08, _p([6, 0, 0], "low", "low", "post", "sidec", {"spin": 60, "h": [0, -56, 0]})], [0.16, _p([0, 0, -44], "low", "outlow", "post", "side", {"spin": 86, "h": [0, -76, 20], "p": [0, 0, 0.16], "e": "i"})],
			[0.27, _p([0, 0, -46], "low", "outlow", "post", "side", {"spin": 86, "h": [0, -76, 20], "p": [0, 0, 0.16]})], [0.46, g.merged({"spin": 0.0})]], false, "relaxed"),
		# Doppelte Drehung, Ferse voran
		"Roundhouse": _c(0.20, [[0.0, g], [0.10, _p([10, 0, 0], "fold", "fold", "post", "sidec", {"spin": -190, "e": "i"})], [0.20, _p([0, 0, -34], "outlow", "out", "post", "side", {"spin": -274, "p": [0, 0.12, 0.14], "h": [0, -70, 10], "e": "l"})],
			[0.32, _p([0, 0, -30], "outlow", "out", "post", "side", {"spin": -345, "p": [0, 0.06, 0.14], "e": "o"})], [0.48, g.merged({"spin": -360.0})]], false, "relaxed"),
		# Axtkick
		"Smash": _c(0.28, [[0.0, g], [0.20, _p([-20, 0, 0], "outlow", "outlow", "post", "khigh", {"p": [0, 0.14, 0.1]})], [0.28, _p([26, 0, 0], "back", "back", "kneel", "kick", {"rl": [-62, 0, -2], "p": [0, 0, 0.28], "e": "i"})], [0.44, _p([30, 0, 0], "back", "back", "kneel", "lunge", {"p": [0, 0, 0.3]})], [0.68, g]], false, "relaxed"),
		# Tornado-Kick 540°
		"Heavy": _c(0.28, [[0.0, g], [0.12, _p([20, -30, 0], "wind", "wind", "deep", "kneel", {"spin": 40})], [0.28, _p([0, 0, -40], "out", "outup", "air", "side", {"spin": -274, "p": [0, 0.62, 0.3], "h": [0, -60, 10], "e": "l"})],
			[0.40, _p([0, 0, -30], "out", "outlow", "trail", "side", {"spin": -380, "p": [0, 0.45, 0.34], "e": "o"})], [0.54, _p([30, 0, 0], "outlow", "back", "deep", "low", {"spin": -360})], [0.74, g]], false, "relaxed"),
		# Flash Kick: Rückwärtssalto
		"Launcher": _c(0.26, [[0.0, g], [0.14, _p([30, 0, 0], "back", "back", "deep", "deep")], [0.26, _p([-14, 0, 0], "up", "up", "trail", "kick", {"flip": -62, "p": [0, 0.55, 0.05], "e": "i"})], [0.38, _p([-20, 0, 0], "up", "up", "khigh", "split", {"flip": -180, "p": [0, 1.0, -0.05], "e": "l"})],
			[0.52, _p([20, 0, 0], "outlow", "outlow", "tuck", "tuck", {"flip": -300, "p": [0, 0.6, -0.1], "e": "l"})], [0.62, _p([34, 0, 0], "outlow", "outlow", "deep", "kneel", {"flip": -360})], [0.80, g]], false, "relaxed"),
		# Rising Heel: Handstand, Ferse schießt nach oben
		"Rising Heel": _c(0.25, [[0.0, g], [0.12, _p([64, 0, 0], "slam", "slam", "lunge", "drive", {"flip": 30, "p": [0, 0, 0.1]})], [0.25, _p([14, 0, 0], "up", "up", "split", "air", {"flip": 158, "ll": [34, 0, 4], "ls": [0, 0, 0], "p": [0, 0, 0.35], "h": [-30, 0, 0], "e": "i"})],
			[0.40, _p([8, 0, 0], "up", "up", "split", "kick", {"flip": 178, "spin": 90, "ll": [10, 0, 4], "ls": [0, 0, 0], "p": [0, 0.1, 0.35]})], [0.60, _p([20, 0, 0], "outlow", "outlow", "tuck", "tuck", {"flip": 320, "spin": 180, "p": [0, 0.35, 0.2], "e": "l"})], [0.74, g.merged({"flip": 360.0, "spin": 360.0})]], false, "relaxed"),
		# Comet Step: gesprungener Seitkick
		"Comet Step": _c(0.26, [[0.0, g], [0.12, _p([20, 0, 0], "wind", "wind", "deep", "drive", {"spin": 20})], [0.20, _p([10, 0, 0], "fold", "fold", "tuck", "sidec", {"spin": 84, "h": [0, -70, 0], "p": [0, 0.5, 0.1]})], [0.26, _p([0, 0, -56], "outlow", "back", "tuck", "side", {"spin": 88, "h": [0, -76, 20], "p": [0, 0.5, 0.3], "e": "i"})],
			[0.42, _p([0, 0, -56], "outlow", "back", "tuck", "side", {"spin": 88, "h": [0, -76, 20], "p": [0, 0.42, 0.34]})], [0.54, _p([30, 0, 0], "outlow", "back", "deep", "low", {"spin": 40})], [0.74, g.merged({"spin": 0.0})]], false, "relaxed"),
		# Orbit Break: Windmühle im Kopfstand
		"Orbit Break": _c(0.28, [[0.0, g], [0.12, _p([60, 0, 0], "slam", "slam", "lunge", "drive", {"flip": 40})], [0.24, _p([10, 0, 0], "up", "up", "side", "side", {"flip": 176, "spin": 140, "h": [-30, 0, 0], "e": "l"})], [0.48, _p([10, 0, 0], "up", "up", "side", "side", {"flip": 180, "spin": 760, "h": [-30, 0, 0], "e": "l"})],
			[0.62, _p([10, 0, 0], "up", "up", "side", "side", {"flip": 180, "spin": 980, "h": [-30, 0, 0], "e": "o"})], [0.80, _p([26, 0, 0], "outlow", "outlow", "deep", "deep", {"flip": 360, "spin": 1080, "p": [0, 0.1, 0]})], [0.94, g.merged({"flip": 360.0, "spin": 1080.0})]], false, "relaxed"),
		"Falling Constellation": _c(0.18, [[0.0, g], [0.10, _p([10, 0, 0], "fold", "fold", "post", "sidec", {"spin": 40})], [0.18, _p([0, 0, -40], "low", "outlow", "post", "side", {"spin": 86, "h": [0, -70, 10], "e": "i"})], [0.26, _p([0, 0, -44], "low", "outlow", "post", "side", {"spin": 86, "h": [0, -70, 10], "rl": [0, 0, -118], "e": "i"})],
			[0.34, _p([0, 0, -30], "outlow", "out", "post", "side", {"spin": 446, "h": [0, -70, 10], "p": [0, 0.2, 0.1], "e": "i"})], [0.46, _p([20, 0, 0], "back", "back", "deep", "kneel", {"spin": 360})], [0.70, g]], false, "relaxed"),
		"Awaken": _c(0.0, [[0.0, _p([20, 0, 0], "fold", "fold", "deep", "kneel")], [0.35, _p([30, 0, 0], "fold", "fold", "deep", "kneel", {"spin": -40})], [0.85, _p([-8, 0, 0], "up", "up", "tip", "air", {"spin": 1080, "p": [0, 0.9, 0], "e": "l"})], [1.1, _p([-16, 0, 0], "outup", "outup", "knee", "tip", {"p": [0, 1.1, 0], "e": "o"})], [2.0, _p([-20, 0, 0], "outup", "outup", "knee", "tip", {"p": [0, 1.15, 0]})]], false, "relaxed"),
		"Ult": _c(0.0, [[0.0, _p([10, 0, 0], "low", "low", "deep", "kneel")], [0.14, _p([-26, 0, 0], "outlow", "outlow", "post", "khigh", {"p": [0, 0, 0.1], "e": "i"})], [0.34, _p([-28, 0, 0], "outlow", "outlow", "post", "khigh", {"p": [0, 0, 0.1]})], [0.46, _p([36, 0, 0], "back", "back", "deep", "deep", {"p": [0, 0, 0]})],
			[0.72, _p([0, 0, -36], "outlow", "out", "air", "side", {"spin": 86, "h": [0, -70, 10], "p": [0, 2.0, 0.1], "e": "o"})], [0.90, _p([0, 0, -36], "out", "outlow", "side", "air", {"spin": 274, "h": [0, 70, -10], "p": [0.1, 2.15, 0.1], "e": "l"})], [1.08, _p([0, 0, -36], "outlow", "out", "air", "side", {"spin": 446, "h": [0, -70, 10], "p": [-0.1, 2.3, 0.1], "e": "l"})],
			[1.26, _p([0, 0, -36], "out", "outlow", "side", "air", {"spin": 634, "h": [0, 70, -10], "p": [0.1, 2.45, 0.1], "e": "l"})], [1.50, _p([-10, 0, 0], "outup", "outup", "tuck", "tuck", {"spin": 720, "flip": 180, "p": [0, 3.4, 0.2], "e": "o"})], [1.72, _p([-24, 0, 0], "outup", "outup", "trail", "khigh", {"flip": 360, "p": [0, 3.9, 0.3], "e": "o"})], [2.05, _p([-26, 0, 0], "outup", "outup", "trail", "khigh", {"p": [0, 4.0, 0.3]})],
			[2.24, _p([40, 0, 0], "back", "back", "kneel", "kick", {"p": [0, 0, 0.7], "rl": [-66, 0, -2], "e": "i"})], [2.5, _p([34, 0, 0], "outup", "outup", "kneel", "lunge", {"p": [0, 0, 0.6]})], [3.1, _p([10, 0, 0], "outup", "outup", "kneel", "lunge", {"p": [0, 0, 0.6]})]], false, "relaxed"),
		"Win": _c(0.0, [[0.0, g], [0.25, _p([20, 0, 0], "back", "back", "deep", "deep")], [0.50, _p([10, 0, 0], "outlow", "outlow", "tuck", "tuck", {"flip": -180, "p": [0, 0.9, 0], "e": "l"})], [0.75, _p([26, 0, 0], "outlow", "outlow", "deep", "deep", {"flip": -360, "e": "l"})], [1.2, _p([-4, 0, 8], "pocket", "up", "stand", "x", {"rf": [0, 0, -96], "ra": [0, 20, -12], "h": [0, 0, 12]})], [3.6, _p([-4, 0, 11], "pocket", "up", "stand", "x", {"rf": [0, 0, -100], "ra": [0, 20, -12], "h": [0, 0, 15]})]], false, "relaxed"),
	}

# ---------------------------------------------------------------- Jinx: Trickser

static func _jinx() -> Dictionary:
	var g := _p([14, -16, 12], "loose", "hang", "front", "x", {"h": [-4, 14, 16]})
	return {
		"Idle": _c(0.0, [[0.0, _p([-6, 0, 6], "pocket", "pocket", "stand", "stand", {"b": [-4, 0, 4], "h": [4, -10, 14]})], [0.9, _p([-4, 10, -6], "pocket", "pocket", "stand", "cat", {"b": [-4, 0, -4], "h": [4, 10, -14]})], [1.3, _p([-10, 0, -4], "pocket", "flex", "stand", "stand", {"ra": [0, 30, 30], "h": [-6, 0, -10]})],
			[1.9, _p([-10, 0, 0], "pocket", "flex", "stand", "stand", {"ra": [0, 34, 26], "h": [-6, 6, 10]})], [2.6, _p([-6, 0, 6], "pocket", "pocket", "stand", "stand", {"b": [-4, 0, 4], "h": [4, -10, 14]})]], true, "relaxed"),
		# Betrunkenes Schwanken
		"Stance": _c(0.0, [[0.0, g], [0.35, _p([-10, 12, -16], "outlow", "loose", "x", "front", {"p": [0.10, 0, -0.06], "h": [6, -10, -18]})], [0.7, _p([26, 24, -6], "hang", "low", "front", "stand", {"p": [0.02, 0, 0.08], "h": [-16, 0, 10]})], [1.05, _p([-6, -20, 16], "low", "outlow", "stand", "x", {"p": [-0.12, 0, 0], "h": [4, 20, 16]})], [1.4, g]], true, "relaxed"),
		"Run": _run(0.60, 4, 52, 66, 0.07, "outlow", 26, 34),
		"Guard": _tremble(_p([-22, 0, 10], "palm", "face", "stand", "knee", {"rl": [-50, 0, -4]}), _p([-26, 0, 13], "palm", "face", "stand", "knee", {"rl": [-54, 0, -4]}), 0.5),
		"Charge": _tremble(_p([-30, 0, 8], "flex", "flex", "wide", "wide", {"la": [0, -14, 20], "ra": [0, 14, -20], "h": [-20, 0, 22]}), _p([-26, 0, -8], "flex", "flex", "wide", "wide", {"la": [0, -18, 10], "ra": [0, 10, -28], "h": [-20, 0, -22]}), 0.36),
		"Rush": _tremble(_p([-10, 0, 10], "back", "outup", "kick", "trail", {"b": [-20, 0, 0], "p": [0, 0.1, 0], "ll": [-66, 0, 8], "ls": [10, 0, 0]}), _p([-10, 0, -10], "outup", "back", "kick", "trail", {"b": [-20, 0, 0], "p": [0, 0.14, 0], "ll": [-70, 0, 8], "ls": [10, 0, 0]}), 0.24),
		# Handrücken-Schelle
		"Jab": _c(0.11, [[0.0, g], [0.05, _p([0, 40, 0], "fold", "hang", "front", "back")], [0.11, _p([4, -30, 8], "out", "pocket", "lunge", "drive", {"la": [0, -60, 10], "p": [0, 0, 0.14], "h": [0, 20, 16], "e": "i"})], [0.18, _p([4, -50, 8], "out", "pocket", "lunge", "drive", {"la": [0, -40, 10], "p": [0, 0, 0.14], "h": [0, 40, 16]})], [0.34, g]], false, "relaxed"),
		# Windmühlen-Schwinger
		"Cross": _c(0.16, [[0.0, g], [0.05, _p([-10, -40, 0], "punch", "back", "front", "back")], [0.10, _p([-16, -30, 0], "punch", "up", "front", "back", {"e": "l"})], [0.16, _p([30, 56, 0], "back", "body", "lunge", "trail", {"p": [0, 0.04, 0.24], "e": "i"})], [0.28, _p([44, 70, 10], "back", "slam", "lunge", "trail", {"p": [0.08, 0.03, 0.28]})], [0.50, g]]),
		# Dreht sich weg und tritt nach hinten aus
		"Roundhouse": _c(0.20, [[0.0, g], [0.11, _p([20, 0, 0], "fold", "fold", "post", "knee", {"spin": 180})], [0.20, _p([62, 0, 0], "outlow", "outlow", "post", "split", {"spin": 180, "rl": [88, 0, -4], "rs": [4, 0, 0], "h": [-40, 30, 0], "p": [0, 0, 0.12], "e": "i"})], [0.32, _p([64, 0, 0], "outlow", "outlow", "post", "split", {"rl": [90, 0, -4], "rs": [4, 0, 0], "h": [-40, 30, 0], "p": [0, 0, 0.12]})], [0.50, g.merged({"spin": 360.0})]], false, "relaxed"),
		# Sprung mit dem Ellenbogen voran
		"Smash": _c(0.28, [[0.0, g], [0.18, _p([-20, -40, 0], "outup", "flex", "tuck", "trail", {"p": [0, 0.75, 0.1], "spin": 120, "e": "o"})], [0.28, _p([58, 40, 0], "out", "high", "deep", "split", {"spin": 360, "ra": [0, 70, 10], "p": [0, 0, 0.3], "e": "i"})], [0.46, _p([62, 44, 0], "out", "high", "deep", "split", {"ra": [0, 70, 10], "p": [0, 0, 0.3]})], [0.70, g]], false, "relaxed"),
		# Radschlag-Kick
		"Heavy": _c(0.28, [[0.0, g], [0.13, _p([20, 0, -50], "up", "outup", "lunge", "side", {"spin": 70, "b": [0, 0, -40]})], [0.28, _p([0, 0, -10], "up", "up", "side", "side", {"spin": 86, "b": [0, 0, -165], "p": [0, 0, 0.36], "h": [0, 0, 20], "e": "i"})], [0.44, _p([0, 0, 20], "up", "out", "side", "post", {"spin": 88, "b": [0, 0, 110], "p": [0, 0, 0.5], "e": "l"})], [0.58, _p([20, 0, 0], "outlow", "outlow", "deep", "kneel", {"spin": 40, "b": [0, 0, 0]})], [0.76, g.merged({"spin": 0.0})]], false, "relaxed"),
		# „Stolpert“ – und tritt im Fallen nach oben
		"Launcher": _c(0.28, [[0.0, g], [0.14, _p([50, 0, 10], "outup", "outup", "x", "drive", {"flip": 26, "p": [0, 0, 0.1]})], [0.28, _p([30, 0, 0], "up", "up", "kick", "kick", {"flip": 166, "ll": [20, 0, 4], "rl": [6, 0, -4], "p": [0, 0, 0.2], "h": [-36, 0, 0], "e": "i"})], [0.42, _p([26, 0, 0], "up", "up", "kick", "kick", {"flip": 178, "ll": [6, 0, 12], "rl": [2, 0, -12], "p": [0, 0.15, 0.2]})],
			[0.60, _p([30, 0, 0], "outlow", "outlow", "tuck", "tuck", {"flip": 340, "p": [0, 0.15, 0.1], "e": "l"})], [0.80, g.merged({"flip": 360.0})]], false, "relaxed"),
		# Fehlstart: sieht wie ein Angriff aus, springt zur Seite
		"False Start": _c(0.09, [[0.0, g], [0.05, _p([20, -50, 0], "punch", "cock", "lunge", "drive")], [0.09, _p([-6, 0, -30], "outup", "flex", "side", "tip", {"ll": [-10, 0, 46], "p": [-0.1, 0.12, 0], "h": [0, 0, 24], "e": "i"})], [0.18, _p([-6, 0, -24], "flex", "flex", "side", "post", {"ll": [-10, 0, 40], "h": [0, 0, 24]})], [0.30, g]], false, "relaxed"),
		# Rubberneck: Limbo unter dem Schlag, dann schnellt der Kopf vor
		"Rubberneck": _c(0.22, [[0.0, g], [0.13, _p([-60, 0, 0], "outlow", "outlow", "wide", "wide", {"b": [-34, 0, 0], "h": [-30, 0, 0], "ll": [20, 10, 18], "ls": [72, 0, 0], "rl": [20, -10, -18], "rs": [72, 0, 0]})], [0.22, _p([50, 0, 0], "back", "back", "lunge", "drive", {"h": [26, 0, 0], "p": [0, 0, 0.4], "e": "i"})], [0.34, _p([48, 0, 0], "back", "back", "lunge", "drive", {"h": [20, 0, 12], "p": [0, 0, 0.4]})], [0.54, g]], false, "relaxed"),
		# Wrong Way: rollt am Gegner vorbei und tritt rückwärts
		"Wrong Way": _c(0.32, [[0.0, g], [0.10, _p([70, 0, 0], "slam", "slam", "deep", "deep", {"flip": 70})], [0.20, _p([80, 0, 0], "fold", "fold", "tuck", "tuck", {"flip": 280, "h": [40, 0, 0], "p": [0, 0.12, 0.1], "e": "l"})], [0.26, _p([40, 0, 0], "fold", "fold", "deep", "knee", {"flip": 360, "spin": 180})], [0.32, _p([70, 0, 0], "outlow", "outlow", "post", "split", {"spin": 180, "rl": [100, 0, -4], "rs": [2, 0, 0], "h": [-40, 30, 0], "e": "i"})], [0.48, _p([72, 0, 0], "outlow", "outlow", "post", "split", {"rl": [102, 0, -4], "rs": [2, 0, 0], "h": [-40, 30, 0]})], [0.74, g.merged({"spin": 360.0, "flip": 360.0})]], false, "relaxed"),
		"Broken Panel": _c(0.20, [[0.0, g], [0.12, _p([-16, -56, 0], "punch", "cock", "front", "back", {"h": [0, 40, 20]})], [0.20, _p([30, 66, 0], "pocket", "punch", "lunge", "split", {"p": [0, 0, 0.3], "h": [-10, -50, 16], "e": "i"})], [0.38, _p([32, 70, 0], "pocket", "punch", "lunge", "split", {"p": [0, 0, 0.3], "h": [-10, -50, 16]})], [0.62, g]]),
		"Awaken": _c(0.0, [[0.0, _p([30, 0, 14], "hang", "hang", "stand", "x", {"h": [20, 0, 20]})], [0.5, _p([44, 0, 0], "hang", "face", "stand", "stand", {"h": [20, 0, -10]})], [0.62, _p([-34, 0, 16], "outlow", "face", "stand", "stand", {"h": [-24, 0, 26], "e": "i"})], [0.78, _p([-38, 0, -14], "outlow", "face", "stand", "stand", {"h": [-24, 0, -26]})], [0.94, _p([-34, 0, 12], "outlow", "face", "stand", "stand", {"h": [-24, 0, 24]})],
			[1.08, _p([-8, 0, -10], "outup", "outup", "wide", "wide", {"h": [-4, 0, 24], "e": "i"})], [2.0, _p([-12, 0, 10], "outup", "outup", "wide", "wide", {"h": [-4, 0, -20]})]], false, "relaxed"),
		# Springt um das Ziel herum: jede Position ein Treffer, zum Schluss ein Fingerschnippen
		"Ult": _c(0.0, [[0.0, _p([20, -50, 0], "punch", "cock", "lunge", "drive")], [0.14, _p([26, 60, 0], "pocket", "punch", "lunge", "drive", {"p": [0, 0, 0.2], "e": "i"})], [0.34, _p([26, 64, 0], "pocket", "punch", "lunge", "drive", {"p": [0, 0, 0.2]})],
			[0.35, _p([0, 0, 0], "fold", "fold", "post", "sidec", {"p": [1.25, 0.2, 1.3], "spin": 270, "e": "l"})], [0.46, _p([-16, -10, 0], "outlow", "back", "kick", "post", {"p": [1.1, 0, 1.3], "spin": 270, "e": "i"})], [0.66, _p([-16, -10, 0], "outlow", "back", "kick", "post", {"p": [1.1, 0, 1.3], "spin": 270})],
			[0.67, _p([-20, 0, 0], "over", "over", "tuck", "trail", {"p": [-1.1, 0.9, 1.3], "spin": 90, "e": "l"})], [0.80, _p([56, 0, 0], "slam", "slam", "deep", "kneel", {"p": [-1.0, 0, 1.3], "spin": 90, "e": "i"})], [0.98, _p([58, 0, 0], "slam", "slam", "deep", "kneel", {"p": [-1.0, 0, 1.3], "spin": 90})],
			[0.99, _p([20, 0, 0], "fold", "fold", "post", "knee", {"p": [0, 0, 2.5], "spin": 0, "e": "l"})], [1.12, _p([62, 0, 0], "outlow", "outlow", "post", "split", {"rl": [94, 0, -4], "rs": [4, 0, 0], "p": [0, 0, 2.4], "spin": 0, "e": "i"})], [1.32, _p([64, 0, 0], "outlow", "outlow", "post", "split", {"rl": [96, 0, -4], "rs": [4, 0, 0], "p": [0, 0, 2.4]})],
			[1.33, _p([-8, 0, 8], "pocket", "pocket", "stand", "stand", {"p": [0.1, 0, -0.9], "spin": 180, "h": [0, 20, 14], "e": "l"})], [1.75, _p([-10, 0, 8], "pocket", "flex", "stand", "x", {"p": [0.1, 0, -0.9], "h": [0, 30, 16]})], [2.14, _p([-12, 0, 6], "pocket", "flex", "stand", "x", {"p": [0.1, 0, -0.9], "ra": [0, 20, -20], "h": [0, 34, 18]})], [2.22, _p([2, 0, 0], "pocket", "flex", "stand", "x", {"p": [0.1, 0, -0.9], "ra": [0, 24, 4], "h": [0, 36, 18], "e": "i"})], [3.1, _p([-6, 0, 8], "pocket", "outup", "stand", "x", {"p": [0.1, 0, -0.9], "h": [0, 36, 18]})]], false, "relaxed"),
		"Win": _c(0.0, [[0.0, g], [0.4, _p([-14, 0, 14], "flex", "flex", "stand", "x", {"la": [0, -10, -40], "lf": [0, -30, 60], "ra": [0, 10, 40], "rf": [0, 30, -60], "h": [0, 0, 20]})], [1.0, _p([-14, 0, -14], "flex", "flex", "x", "stand", {"la": [0, -10, -34], "lf": [0, -30, 66], "ra": [0, 10, 34], "rf": [0, 30, -66], "h": [0, 0, -20]})], [1.5, _p([36, 0, 0], "outup", "fold", "x", "stand", {"h": [0, 0, 0]})], [2.2, _p([40, 0, 0], "outup", "fold", "x", "stand", {"h": [0, 0, 0]})], [3.6, _p([-10, 0, 10], "pocket", "flex", "stand", "x", {"h": [0, 10, 18]})]], false, "relaxed"),
	}

# ---------------------------------------------------------------- Ren: Konterkämpfer

static func _ren() -> Dictionary:
	var g := _p([2, -46, 0], "palmlow", "behind", "cat", "stand", {"b": [0, 20, 0], "la": [0, -56, -24], "lf": [0, -34, 0]})
	return {
		"Idle": _c(0.0, [[0.0, _p([-2, 0, 0], "behind", "behind", "stand", "stand")], [1.8, _p([0, 0, 0], "behind", "behind", "stand", "stand", {"h": [6, 0, 0]})], [3.6, _p([-2, 0, 0], "behind", "behind", "stand", "stand")]], true, "relaxed"),
		"Stance": _c(0.0, [[0.0, g], [1.3, _p([4, -42, 0], "palmlow", "behind", "cat", "stand", {"b": [0, 20, 0], "la": [0, -60, -16], "lf": [0, -28, 0]})], [2.6, g]], true, "open"),
		# Gleitender Lauf, Arme hinten
		"Run": _run(0.62, 30, 46, 50, 0.015, "back", 4, 3),
		"Guard": _tremble(_p([6, -30, 0], "palm", "palmlow", "front", "back", {"ra": [0, 60, 10], "rf": [0, 60, 0]}), _p([8, -32, 0], "palm", "palmlow", "front", "back", {"ra": [0, 62, 8], "rf": [0, 60, 0]}), 0.8),
		"Charge": _tremble(_p([0, 0, 0], "fold", "fold", "stand", "stand", {"la": [0, -56, -40], "lf": [0, -92, 0], "ra": [0, 56, 40], "rf": [0, 92, 0], "h": [12, 0, 0]}), _p([1, 0, 0], "fold", "fold", "stand", "stand", {"la": [0, -56, -40], "lf": [0, -92, 0], "ra": [0, 56, 40], "rf": [0, 92, 0], "h": [12, 0, 0]}), 1.2),
		"Rush": _tremble(_p([38, -14, 0], "back", "behind", "lunge", "split", {"b": [12, 0, 0]}), _p([40, -14, 0], "back", "behind", "lunge", "split", {"b": [12, 0, 0]}), 0.4),
		"Jab": _c(0.10, [[0.0, g], [0.05, _p([0, -20, 0], "fold", "behind", "front", "back")], [0.10, _p([8, -50, 0], "palm", "behind", "lunge", "drive", {"p": [0, 0, 0.14], "e": "i"})], [0.18, _p([8, -52, 0], "palm", "behind", "lunge", "drive", {"p": [0, 0, 0.14]})], [0.34, g]], false, "open"),
		# Handkante
		"Cross": _c(0.16, [[0.0, g], [0.09, _p([-4, -60, 0], "palmlow", "flex", "front", "back", {"ra": [0, 20, -30], "rf": [0, 90, 0]})], [0.16, _p([14, 46, 0], "hip", "blade", "lunge", "drive", {"ra": [0, 56, 4], "rf": [0, 8, 0], "p": [0, 0, 0.22], "e": "i"})], [0.28, _p([16, 62, 0], "hip", "blade", "lunge", "drive", {"ra": [0, 60, 24], "rf": [0, 8, 0], "p": [0, 0, 0.22]})], [0.48, g]], false, "open"),
		# Kreisschritt: dreht sich ein und stößt mit dem Rücken der Hand
		"Roundhouse": _c(0.20, [[0.0, g], [0.10, _p([6, 20, 0], "fold", "fold", "front", "x", {"spin": -170, "e": "i"})], [0.20, _p([6, -30, 0], "out", "out", "front", "back", {"spin": -350, "la": [0, -60, 0], "ra": [0, -30, 20], "p": [0, 0, 0.16], "e": "l"})], [0.32, _p([6, -50, 0], "out", "outlow", "front", "back", {"spin": -360, "la": [0, -50, 2], "p": [0, 0, 0.16], "e": "o"})], [0.52, g]], false, "open"),
		# Doppelte Handfläche
		"Smash": _c(0.28, [[0.0, g], [0.20, _p([-6, 0, 0], "hip", "hip", "front", "kneel", {"p": [0, 0, -0.14]})], [0.28, _p([20, 0, 0], "palm", "palm", "lunge", "split", {"ra": [0, 84, 12], "la": [0, -84, 8], "p": [0, 0, 0.34], "e": "i"})], [0.48, _p([22, 0, 0], "palm", "palm", "lunge", "split", {"ra": [0, 84, 12], "la": [0, -84, 8], "p": [0, 0, 0.34]})], [0.72, g]], false, "open"),
		# Langes Ausholen, dann ein einziger Stoß
		"Heavy": _c(0.28, [[0.0, g], [0.22, _p([4, -70, 0], "palm", "hip", "cat", "kneel", {"p": [0, 0, -0.1]})], [0.28, _p([18, 70, 0], "behind", "palm", "lunge", "split", {"p": [0, 0, 0.42], "e": "i"})], [0.52, _p([18, 72, 0], "behind", "palm", "lunge", "split", {"p": [0, 0, 0.42]})], [0.74, g]], false, "open"),
		# Hebt den Gegner mit der Handfläche aus
		"Launcher": _c(0.26, [[0.0, g], [0.16, _p([34, -40, 0], "palmlow", "palmlow", "deep", "kneel", {"ra": [0, 30, 66]})], [0.26, _p([-8, 50, 0], "behind", "palmup", "front", "tip", {"p": [0, 0.04, 0.16], "e": "i"})], [0.46, _p([-12, 56, 0], "behind", "up", "front", "tip", {"rh": [0, 0, -60], "p": [0, 0.04, 0.16]})], [0.72, g]], false, "open"),
		# Kreis mit offener Hand: wartet auf den Angriff
		"Palm Reversal": _c(0.06, [[0.0, g], [0.06, _p([0, 0, 0], "palm", "palmlow", "front", "back")], [0.18, _p([0, -30, 0], "palmup", "palmlow", "front", "back", {"e": "l"})], [0.34, _p([2, -40, 0], "palm", "fold", "front", "back")], [0.60, _p([2, -40, 0], "palm", "fold", "front", "back")]], false, "open"),
		# Tiefer Feger
		"Fault Line": _c(0.18, [[0.0, g], [0.09, _p([30, 20, 0], "outlow", "palmlow", "deep", "knee", {"spin": -60})], [0.18, _p([34, 0, -10], "outlow", "slam", "deep", "low", {"spin": 50, "p": [0, 0, 0.1], "h": [-20, -40, 0], "e": "i"})], [0.32, _p([34, 0, -10], "outlow", "slam", "deep", "low", {"spin": 110, "p": [0, 0, 0.1], "h": [-20, -90, 0], "e": "o"})], [0.54, g.merged({"spin": 0.0})]], false, "open"),
		"Bodyguard": _c(0.05, [[0.0, g], [0.05, _p([10, 0, 0], "cross", "cross", "lunge", "drive", {"p": [0, 0, 0.14]})], [0.20, _p([8, 0, 0], "palm", "palm", "lunge", "drive", {"p": [0, 0, 0.14]})], [0.36, g]], false, "open"),
		# Silent Frame: aus der Ruhe an der Hüfte gezogen
		"Silent Frame": _c(0.16, [[0.0, _p([20, -60, 0], "hip", "fold", "deep", "drive", {"ra": [0, 60, 54], "rf": [0, 90, 0]})], [0.11, _p([24, -66, 0], "hip", "fold", "deep", "drive", {"ra": [0, 60, 54], "rf": [0, 90, 0]})], [0.16, _p([20, 50, 0], "back", "out", "lunge", "split", {"ra": [0, 20, -6], "p": [0, 0, 0.5], "e": "i"})], [0.40, _p([20, 60, 0], "back", "out", "lunge", "split", {"ra": [0, 4, -10], "p": [0, 0, 0.5]})], [0.70, g]], false, "open"),
		"Awaken": _c(0.0, [[0.0, _p([-2, 0, 0], "behind", "behind", "stand", "stand", {"h": [16, 0, 0]})], [0.55, _p([-2, 0, 0], "behind", "behind", "stand", "stand", {"h": [18, 0, 0]})], [0.95, _p([-2, 0, 0], "behind", "palm", "stand", "stand", {"h": [4, 0, 0]})], [1.05, _p([2, 0, 0], "behind", "palm", "front", "back", {"rh": [0, 0, 10], "e": "i"})], [2.0, _p([2, 0, 0], "behind", "palm", "front", "back", {"h": [-6, 0, 0]})]], false, "open"),
		# Ein Schritt durch das Ziel – die Schnitte kommen erst danach
		"Ult": _c(0.0, [[0.0, _p([20, -60, 0], "hip", "fold", "deep", "drive", {"ra": [0, 60, 54], "rf": [0, 90, 0], "p": [0, 0, -0.5]})], [0.72, _p([28, -68, 0], "hip", "fold", "deep", "drive", {"ra": [0, 60, 54], "rf": [0, 90, 0], "p": [0, 0, -0.6]})], [0.82, _p([22, 50, 0], "back", "out", "lunge", "split", {"ra": [0, 10, -6], "p": [0.5, 0, 3.0], "e": "i"})],
			[1.25, _p([18, 54, 0], "back", "out", "lunge", "split", {"ra": [0, 0, 8], "p": [0.5, 0, 3.2], "e": "o"})], [1.7, _p([-2, 0, 0], "behind", "flex", "stand", "stand", {"ra": [0, 40, 30], "rf": [0, 90, 0], "p": [0.5, 0, 3.2], "h": [10, 0, 0]})], [2.15, _p([-2, 0, 0], "behind", "flex", "stand", "stand", {"ra": [0, 44, 34], "rf": [0, 100, 0], "p": [0.5, 0, 3.2], "h": [14, 0, 0]})],
			[2.24, _p([0, 0, 0], "behind", "behind", "stand", "stand", {"p": [0.5, 0, 3.2], "h": [14, 0, 0], "e": "i"})], [3.1, _p([-2, 0, 0], "behind", "behind", "stand", "stand", {"p": [0.5, 0, 3.2], "h": [4, 0, 0]})]], false, "open"),
		"Win": _c(0.0, [[0.0, g], [0.6, _p([-2, 0, 0], "fold", "fold", "stand", "stand", {"la": [0, -56, -40], "lf": [0, -92, 0], "ra": [0, 56, 40], "rf": [0, 92, 0]})], [1.2, _p([34, 0, 0], "fold", "fold", "stand", "stand", {"la": [0, -56, -40], "lf": [0, -92, 0], "ra": [0, 56, 40], "rf": [0, 92, 0], "h": [10, 0, 0]})], [1.9, _p([34, 0, 0], "fold", "fold", "stand", "stand", {"la": [0, -56, -40], "lf": [0, -92, 0], "ra": [0, 56, 40], "rf": [0, 92, 0], "h": [10, 0, 0]})], [2.6, _p([-2, 0, 0], "behind", "behind", "stand", "stand")], [3.6, _p([-2, 0, 0], "behind", "behind", "stand", "stand")]], false, "open"),
	}
