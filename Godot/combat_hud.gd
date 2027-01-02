extends "res://royale_hud.gd"

# HUD des Combat Lab: dieselben Bausteine wie im Battle Royale (royale_hud.gd),
# nur mit den Werten aus lab.gd (Abklingzeiten in Ticks, Runden, Kombozähler).

const ProfileScript = preload("res://profile.gd")
var lab
var help := false
var notice := ""
var profile = ProfileScript.new()
var combo_seen := 0

func _profile():
	return profile

var combo_pop := 0.0
const HELP := [
	["WASD", "Bewegung"], ["SHIFT", "Dash"], ["J", "Light"], ["K", "Heavy"], ["I", "Launcher"],
	["1 2 3", "Specials"], ["L", "Block, im letzten Moment Parry"], ["E", "Waffe aufheben"], ["G", "Schild werfen"],
	["O", "Weapon Break"], ["P", "Overdrive, dann Finisher"], ["TAB / Q", "Fixieren / Ziel wechseln"],
	["R", "Neustart"], ["F2", "Zuschauen"], ["F3", "Leiste aus/an"], ["ESC", "Hauptmenü"]]

func marker(id: String, actor: Node3D, label: String, health: int, tint: Color, target: bool) -> void:
	if not actor.visible or health <= 0:
		return
	var anchor := actor.global_position + Vector3.UP * 2.3
	if not lab.camera.is_position_behind(anchor):
		var at: Vector2 = on_screen(lab.camera, anchor)
		overhead(id, Vector2(at.x, maxf(at.y, 112.0)), label, float(health) / _max_hp(), tint, 1.0, target)

func _max_hp() -> float:
	return float(lab.ROUND_HP[lab.round_index]) if lab.mode == lab.Mode.SURVIVAL else 1000.0

func _process(delta: float) -> void:
	combo_pop = maxf(0.0, combo_pop - delta * 4.0)

func _draw() -> void:
	if not lab or not lab.is_node_ready():
		return
	draw_fps(profile)
	_tick_trails()
	draw_self(String(lab.char_name), lab.player_hp / 1000.0, lab.flow / 100.0, lab.guard_meter / 100.0, lab.guard_meter < 100, lab.bloodrush)
	marker("foe", lab.dummy, String(lab.enemy_name()).to_upper(), lab.hp, FOE, true)
	if lab.mode == lab.Mode.MELEE:
		marker("rival", lab.rival, "", lab.reserve.hp, GOLD, false)
	# --- Kombozähler
	if lab.combo != combo_seen:
		combo_pop = 1.0 if lab.combo > combo_seen else 0.0
		combo_seen = lab.combo
	if lab.combo >= 2:
		var tint := GOLD if lab.combo < 6 else Color("#ff8a3c")
		slant(size.x - 250.0, size.y * 0.47, "%d" % lab.combo, 64 + int(combo_pop * 26.0), tint, 120.0, HORIZONTAL_ALIGNMENT_RIGHT)
		slant(size.x - 122.0, size.y * 0.47, "HITS", 24, TEXT)
	if not notice.is_empty():
		tag(size.x * 0.5 - 300.0, 46.0, notice, 15, Color.WHITE, 600.0, HORIZONTAL_ALIGNMENT_CENTER)
	# --- Unten links: Techniken
	var held: String = (String(lab.weapon_type) if lab.weapon_type != "" else "bat") if lab.weapon_uses > 0 else ""
	draw_skills(String(lab.char_name), lab.special_cds.map(func(t): return t / 60.0), lab.flow, lab.overdrive_charge / 100.0, lab.overdrive_ticks / 60.0, lab.char_name == "Ren" and not lab.parry_ready, held, lab.weapon_uses)
	# --- Buffs
	var buff_lines: Array = []
	if lab.shrine_ticks > 0:
		buff_lines.append(["ADRENALIN %.0f s" % ceili(lab.shrine_ticks / 60.0), TEAL])
	for buff_key in ["ghost", "iron", "magnet"]:
		if int(lab.buff_ticks.get(buff_key, 0)) > 0:
			buff_lines.append(["%s %.0f s" % [String(Roster.BUFFS[buff_key].name).to_upper(), ceili(int(lab.buff_ticks[buff_key]) / 60.0)], lab.buff_color(buff_key)])
	for i in range(buff_lines.size()):
		tag(40.0, size.y - 94.0 - i * 17.0, buff_lines[i][0], 12, buff_lines[i][1])
	if help:
		solid_panel(24.0, 108.0, 360.0, 44.0 + HELP.size() * 21.0, TEAL, Color(INK, 0.95))
		caption(46.0, 134.0, "STEUERUNG", 16, TEAL)
		for i in range(HELP.size()):
			caption(46.0, 160.0 + i * 21.0, HELP[i][0], 13, GOLD)
			caption(130.0, 160.0 + i * 21.0, HELP[i][1], 13, TEXT)
	else:
		tag(size.x - 222.0, 74.0, "F1 — Steuerung", 12, Color(1, 1, 1, 0.75), 200.0, HORIZONTAL_ALIGNMENT_RIGHT)
