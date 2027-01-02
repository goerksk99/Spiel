extends "res://royale_hud.gd"

# HUD des Combat Lab: dieselben Bausteine wie im Battle Royale (royale_hud.gd),
# nur mit den Werten aus lab.gd (Abklingzeiten in Ticks, Runden, Kombozähler).

const ProfileScript = preload("res://profile.gd")
var lab
var help := false
var notice := ""
var profile = ProfileScript.new()
var combo_seen := 0
var combo_pop := 0.0
const HELP := [
	["WASD", "Bewegung"], ["SHIFT", "Dash"], ["J", "Light"], ["K", "Heavy"], ["I", "Launcher"],
	["1 2 3", "Specials"], ["L", "Block, im letzten Moment Parry"], ["E", "Waffe aufheben"], ["G", "Schild werfen"],
	["O", "Weapon Break"], ["P", "Overdrive, dann Finisher"], ["TAB / Q", "Fixieren / Ziel wechseln"],
	["R", "Neustart"], ["F2", "Zuschauen"], ["ESC", "Hauptmenü"]]

func _bust(key: String, center: Vector2, radius: float, tint: Color) -> void:
	diamond(center.x, center.y, radius + 7.0, Color("#0c1a2a"), Color(tint, 0.9), 2.4)
	var bust: Texture2D = PORTRAITS.get(key, null)
	if bust == null:
		return
	var poly := PackedVector2Array()
	var uvs := PackedVector2Array()
	for p in [Vector2(0, -radius), Vector2(radius, 0), Vector2(0, radius), Vector2(-radius, 0)]:
		poly.append(center + p)
		uvs.append((HEAD.position + HEAD.size * (p / (radius * 2.0) + Vector2(0.5, 0.5))) / Vector2(bust.get_size()))
	draw_colored_polygon(poly, tint.darkened(0.6))
	draw_colored_polygon(poly, Color.WHITE, uvs, bust)

func marker(actor: Node3D, health: int, tint: Color, selected: bool) -> void:
	if not actor.visible or health <= 0:
		return
	var anchor := actor.global_position + Vector3.UP * 2.45
	if lab.camera.is_position_behind(anchor):
		return
	var pos: Vector2 = lab.camera.unproject_position(anchor)
	meter(pos.x - 28.0, pos.y, 56.0, 5.0, float(health) / _max_hp(), tint)
	if selected:
		draw_colored_polygon(PackedVector2Array([pos + Vector2(-6, -11), pos + Vector2(6, -11), pos + Vector2(0, -3)]), Color.WHITE)

func _max_hp() -> float:
	return float(lab.ROUND_HP[lab.round_index]) if lab.mode == lab.Mode.SURVIVAL else 1000.0

func _process(delta: float) -> void:
	combo_pop = maxf(0.0, combo_pop - delta * 4.0)

func _draw() -> void:
	if not lab or not lab.is_node_ready():
		return
	draw_fps(profile)
	var info: Dictionary = lab.char_data()
	var accent := Color(0.122, 0.651, 0.722, 0.85)
	# --- Oben links: eigene Figur
	_bust(String(lab.char_name), Vector2(74.0, 72.0), 49.0, Color(info.color))
	solid_panel(128.0, 18.0, 256.0, 108.0, accent)
	caption(146.0, 43.0, String(lab.char_name).to_upper(), 22, TEXT)
	caption(146.0, 42.0, String(info.passive).to_upper(), 11, GOLD, 222.0, HORIZONTAL_ALIGNMENT_RIGHT)
	skew_meter(146.0, 52.0, 222.0, 16.0, lab.player_hp / 1000.0, Color("#2FB4C4") if lab.player_hp >= 300 else PINK)
	caption(146.0, 64.5, "%d HP" % lab.player_hp, 12, Color.WHITE, 216.0, HORIZONTAL_ALIGNMENT_RIGHT)
	caption(146.0, 87.0, "FLOW", 11, MUTED.lightened(0.2))
	skew_meter(196.0, 78.0, 172.0, 9.0, lab.flow / 100.0, Color("#3f8dff"))
	caption(146.0, 112.0, "GUARD", 11, MUTED.lightened(0.2))
	skew_meter(196.0, 103.0, 172.0, 9.0, lab.guard_meter / 100.0, GOLD if lab.guard_meter > 30 else PINK)
	# --- Oben rechts: Gegner
	var foe_color := FOE
	var x := size.x - 300.0
	solid_panel(x, 18.0, 280.0, 62.0, Color(foe_color, 0.85), INK, -9.0)
	caption(x + 14.0, 41.0, String(lab.enemy_name()).to_upper(), 18, TEXT)
	caption(x + 14.0, 41.0, "%d HP" % lab.hp, 14, foe_color, 252.0, HORIZONTAL_ALIGNMENT_RIGHT)
	skew_meter(x + 14.0, 52.0, 252.0, 14.0, float(lab.hp) / _max_hp(), foe_color)
	marker(lab.dummy, lab.hp, foe_color, lab.locked)
	if lab.mode == lab.Mode.MELEE:
		marker(lab.rival, lab.reserve.hp, GOLD, false)
	# --- Kombozähler
	if lab.combo != combo_seen:
		combo_pop = 1.0 if lab.combo > combo_seen else 0.0
		combo_seen = lab.combo
	if lab.combo >= 2:
		var tint := GOLD if lab.combo < 6 else Color("#ff8a3c")
		slant(size.x - 250.0, size.y * 0.47, "%d" % lab.combo, 64 + int(combo_pop * 26.0), tint, 120.0, HORIZONTAL_ALIGNMENT_RIGHT)
		slant(size.x - 122.0, size.y * 0.47, "HITS", 24, TEXT)
	if not notice.is_empty():
		var nw := maxf(300.0, text_w(notice, 14) + 48.0)
		plate(size.x * 0.5 - nw * 0.5, 92.0, nw, 30.0, INK_SOFT, PINK, 10.0)
		caption(size.x * 0.5 - nw * 0.5, 112.5, notice, 14, TEXT, nw, HORIZONTAL_ALIGNMENT_CENTER)
	# --- Unten: Karten wie im Royale
	var cw := 104.0
	var gap := 8.0
	var bx0 := size.x - 24.0 - cw * 5.0 - gap * 4.0
	var card_y := size.y - 130.0
	for i in range(3):
		var spec: Dictionary = info.specials[i]
		var cd := float(lab.special_cds[i]) / 60.0
		var ready: bool = cd <= 0.0 and lab.flow >= int(spec.cost)
		var value := "%d FLOW" % int(spec.cost) if cd <= 0.0 else "%.1fs" % cd
		_draw_skill_card(bx0 + i * (cw + gap), card_y, cw, 74.0, str(i + 1), String(spec.name).to_upper(), value, TEAL if ready else MUTED, 1.0 if cd <= 0.0 else clampf(1.0 - cd / maxf(float(spec.cooldown), 0.01), 0.0, 1.0), i)
	var weapon_title := "FÄUSTE"
	var weapon_value := "BEREIT"
	var weapon_tint := TEXT
	if lab.weapon_uses > 0:
		var bow: Dictionary = lab.active_weapon()
		weapon_title = String(bow.short).to_upper()
		weapon_value = "%d/%d" % [lab.weapon_uses, int(bow.durability)]
		if lab.weapon_uses <= 2:
			weapon_value = "O — BRUCH"
			weapon_tint = FOE
	_draw_skill_card(bx0 + 3 * (cw + gap), card_y, cw, 74.0, "E", weapon_title, weapon_value, weapon_tint, 1.0, 3)
	var od: Dictionary = info.overdrive
	var od_value := "%d%%" % lab.overdrive_charge
	if lab.overdrive_ticks > 0:
		od_value = "%.1fs" % (lab.overdrive_ticks / 60.0)
		if lab.char_name == "Ren":
			od_value = "FINISHER!" if lab.parry_ready else "PARRY NÖTIG"
	elif lab.overdrive_charge >= 100:
		od_value = "BEREIT"
	var od_ready: bool = lab.overdrive_charge >= 100 or lab.overdrive_ticks > 0
	_draw_skill_card(bx0 + 4 * (cw + gap), card_y, cw, 74.0, "P", String(od.name).to_upper(), od_value, GOLD if od_ready else MUTED, 1.0 if od_ready else lab.overdrive_charge / 100.0, 4)
	# --- Buffs
	var buff_lines: Array = []
	if lab.shrine_ticks > 0:
		buff_lines.append(["ADRENALIN %.0f s" % ceili(lab.shrine_ticks / 60.0), TEAL])
	for buff_key in ["ghost", "iron", "magnet"]:
		if int(lab.buff_ticks.get(buff_key, 0)) > 0:
			buff_lines.append(["%s %.0f s" % [String(Roster.BUFFS[buff_key].name).to_upper(), ceili(int(lab.buff_ticks[buff_key]) / 60.0)], lab.buff_color(buff_key)])
	if lab.bloodrush > 0:
		buff_lines.append(["BLUTRAUSCH x%d  +%d%% SCHADEN" % [lab.bloodrush, lab.bloodrush * 2], GOLD])
	for i in range(buff_lines.size()):
		caption(bx0, card_y - 20.0 - i * 17.0, buff_lines[i][0], 13, buff_lines[i][1])
	if help:
		solid_panel(24.0, 148.0, 360.0, 44.0 + HELP.size() * 21.0, TEAL, Color(INK, 0.95))
		caption(46.0, 174.0, "STEUERUNG", 16, TEAL)
		for i in range(HELP.size()):
			caption(46.0, 200.0 + i * 21.0, HELP[i][0], 13, GOLD)
			caption(130.0, 200.0 + i * 21.0, HELP[i][1], 13, TEXT)
	else:
		caption(28.0, size.y - 18.0, "F1 — Steuerung", 12, MUTED.lightened(0.3))
