extends Control

# HUD für den Battle-Royale-Modus „Kurogane Junction“ (royale.gd).

const Roster = preload("res://roster.gd")
const INK := Color("#121624ed")
const TEAL := Color("#69f6db")
const PINK := Color("#ff668a")
const GOLD := Color("#ffca65")
const MUTED := Color("#becbda")
const TRACK := Color("#354253")
const PORTRAITS := {
	"Kai": preload("res://art/portraits/kai_bust.png"),
	"Mora": preload("res://art/portraits/mora_bust.png"),
	"Yuna": preload("res://art/portraits/yuna_bust.png"),
	"Jinx": preload("res://art/portraits/jinx_bust.png"),
	"Ren": preload("res://art/portraits/ren_bust.png")
}
var royale
var face := SystemFont.new()
var panel_cache: Dictionary = {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.font_names = PackedStringArray(["DejaVu Sans"])
	face.font_weight = 700

func caption(x: float, y: float, value: String, height: int, tint := Color.WHITE) -> void:
	draw_string(face, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, height, tint)

func plate(x: float, y: float, w: float, h: float, tint: Color) -> void:
	var key := tint.to_html()
	if not panel_cache.has(key):
		var sb := StyleBoxFlat.new()
		sb.bg_color = tint
		sb.set_corner_radius_all(9)
		sb.border_width_left = 1
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.border_color = Color(0.65, 0.85, 1.0, 0.10)
		sb.shadow_size = 5
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
		panel_cache[key] = sb
	draw_style_box(panel_cache[key], Rect2(x, y, w, h))

func meter(x: float, y: float, w: float, h: float, ratio: float, tint: Color) -> void:
	draw_rect(Rect2(x, y, w, h), TRACK)
	draw_rect(Rect2(x, y, w * clampf(ratio, 0.0, 1.0), h), tint)

func card(x: float, y: float, title: String, value: String, tint: Color, width := 118.0) -> void:
	plate(x, y, width, 55, INK)
	caption(x + 9, y + 20, title, 9, MUTED)
	caption(x + 9, y + 45, value, 16, tint)

func team_color(team: int) -> Color:
	var palette := [TEAL, Color("#ff7a59"), Color("#c78bff"), Color("#ffca65"), Color("#7ad3ff"), Color("#ff8dc7"), Color("#a6f06b"), Color("#e8eef7")]
	return palette[team % palette.size()]

func _draw() -> void:
	if not royale or not royale.is_node_ready() or royale.player.is_empty():
		return
	var right := size.x - 24
	var floor_y := size.y - 24
	var p: Dictionary = royale.player
	var info: Dictionary = Roster.CHARACTERS[p.char]
	# --- Low-HP-Warnung (roter Rand pulsiert)
	if float(p.hp) > 0.0 and float(p.hp) < 300.0 and not bool(p.eliminated):
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
		draw_rect(Rect2(0.0, 0.0, size.x, size.y), Color(1.0, 0.12, 0.25, 0.16 + 0.20 * pulse), false, 26.0)
	# --- Eigener Status
	plate(24, 22, 320, 104, INK)
	plate(24, 22, 58, 4, teal_of(p))
	caption(38, 51, String(p.char).to_upper(), 25)
	caption(126, 49, "TEAM %d  ·  %s" % [int(p.team) + 1, royale.mode_title()], 11, MUTED)
	caption(246, 49, "%d HP" % int(ceilf(float(p.hp))), 15, teal_of(p))
	meter(38, 61, 288, 11, float(p.hp) / 1000.0, teal_of(p))
	meter(38, 76, 288, 3, float(p.guard_meter) / 100.0, GOLD if float(p.guard_meter) > 30.0 else PINK)
	caption(38, 92, "FLOW", 11, MUTED)
	meter(81, 83, 88, 6, float(p.flow) / 100.0, TEAL)
	caption(184, 92, "K.O. %d" % int(p.kills), 11, GOLD)
	caption(246, 92, "BLUTRAUSCH x%d" % int(p.bloodrush), 11, GOLD if int(p.bloodrush) > 0 else MUTED)
	caption(38, 116, String(info.passive).to_upper(), 10, MUTED)
	if bool(p.blocking):
		caption(240, 116, "L BLOCK %d" % int(ceilf(float(p.guard_meter))), 11, GOLD)
	elif bool(p.bounty):
		caption(220, 116, "BOUNTY-JACKPOT", 11, GOLD)
	if bool(p.bounty) and bool(p.blocking):
		caption(300, 49, "BOUNTY", 10, GOLD)
	# --- Team-Liste
	var members: Array = royale.player_team_members()
	plate(24, 134, 320, 22 + members.size() * 24, INK)
	for i in range(members.size()):
		var m: Dictionary = members[i]
		var y := 134 + 8 + i * 24
		var tint := teal_of(m)
		caption(38, y + 14, String(m.label), 12, tint if not bool(m.eliminated) else MUTED)
		if bool(m.eliminated):
			caption(110, y + 14, "AUSGESCHIEDEN", 11, MUTED)
		elif bool(m.downed):
			caption(110, y + 14, "DOWN — %.0f s" % float(m.bleed), 11, PINK)
			meter(210, y + 5, 118, 7, float(m.revive_meter) / 100.0, TEAL)
		else:
			meter(110, y + 5, 140, 7, float(m.hp) / 1000.0, tint)
			caption(258, y + 14, "%d" % int(ceilf(float(m.hp))), 11, tint)
	# --- Match-Infos oben Mitte
	plate(360, 16, 330, 66, INK)
	caption(376, 40, "KUROGANE COLOSSEUM", 16, GOLD)
	caption(376, 58, "Teams: %d   Kämpfer: %d/12" % [royale._alive_team_count(), royale.alive_fighter_count()], 11, MUTED)
	caption(376, 74, royale.storm_status_text(), 11, PINK)
	if float(p.hp) > 0.0 and Vector2(float(p.pos.x), float(p.pos.z)).length() > royale.storm_radius:
		caption(520, 40, "IM STORM!", 13, PINK)
	# --- Kill-Feed rechts oben
	for i in range(royale.feed.size()):
		var entry: Array = royale.feed[i]
		var text := String(entry[0])
		var tint := Color(entry[2])
		var alpha := clampf(float(entry[1]) / 1.2, 0.0, 1.0)
		tint.a = alpha
		plate(right - 300, 22 + i * 24, 300, 20, Color(INK.r, INK.g, INK.b, 0.72 * alpha))
		caption(right - 290, 37 + i * 24, text, 12, tint)
	# --- Karten unten
	var specs: Array = info.specials
	var start_x := right - 614
	for i in range(3):
		var spec: Dictionary = specs[i]
		var title := "%d  %s" % [i + 1, String(spec.name).to_upper()]
		var value := "Bereit"
		var tint := Color.WHITE
		if float(p.cds[i]) > 0.0:
			value = "%.1f s" % float(p.cds[i])
			tint = MUTED
		elif float(p.flow) < float(spec.cost):
			value = "%d Flow" % int(spec.cost)
			tint = PINK
		card(start_x + i * 124, floor_y - 55, title, value, tint)
	var weapon_value := "Fäuste"
	var weapon_tint := Color.WHITE
	var weapon_title := "E  WAFFE"
	if String(p.weapon) != "" and int(p.weapon_uses) > 0:
		var bow: Dictionary = Roster.WEAPONS[p.weapon]
		weapon_title = "E  " + String(bow.short).to_upper()
		weapon_value = "%d/%d" % [int(p.weapon_uses), int(bow.durability)]
		if String(p.weapon) == "sign":
			weapon_value += "  G=Wurf"
	card(start_x + 372, floor_y - 55, weapon_title, weapon_value, weapon_tint)
	var od: Dictionary = info.overdrive
	var od_value := "Bereit"
	var od_tint := GOLD
	if float(p.od_ticks) > 0.0:
		od_value = "%.1f s" % float(p.od_ticks)
		if String(od.finisher) == "Silent Frame":
			od_value = "FINISHER!" if bool(p.parry_ready) else "Treffer nötig"
	else:
		od_value = "BEREIT" if int(p.od_charge) >= 100 else "%d%%" % int(p.od_charge)
		if int(p.od_charge) < 100:
			od_tint = MUTED
	card(start_x + 496, floor_y - 55, "P  OVERDRIVE", od_value, od_tint)
	# --- Buff-Zeilen
	var buff_lines: Array = []
	for buff_key in ["adrenalin", "ghost", "iron", "magnet"]:
		if float(p.buffs.get(buff_key, 0.0)) > 0.0:
			buff_lines.append(["%s %.0f s" % [String(Roster.BUFFS[buff_key].name).to_upper(), ceilf(float(p.buffs[buff_key]))], royale.buff_color(buff_key)])
	for i in range(buff_lines.size()):
		caption(40, 176 + i * 18, buff_lines[i][0], 13, buff_lines[i][1])
	if royale.player_combo >= 2 and float(royale.player_combo_timer) > 0.0:
		caption(772, 150, "%02d" % royale.player_combo, 42, GOLD)
		caption(838, 146, "HITS", 15)
	if not royale.notice.is_empty() and float(royale.notice_timer) > 0.0:
		plate(size.x * 0.5 - 190, 96, 380, 34, INK)
		caption(size.x * 0.5 - 176, 120, royale.notice, 16)
	# Relay-Bereitschaft für den Spieler (Launcher-/Wall-Splat-Fenster eines Verbündeten)
	if not bool(p.eliminated) and not bool(p.downed) and float(p.flow) >= 20.0:
		for f in royale.fighters:
			if int(f.team) == int(p.team) or bool(f.eliminated) or bool(f.relay_used) or float(f.relay_window) <= 0.0:
				continue
			var opener = royale._fighter_by_id(int(f.relay_open_by))
			if opener is Dictionary and int(opener.team) == int(p.team) and int(opener.id) != int(p.id):
				if Vector2(float(f.pos.x) - float(p.pos.x), float(f.pos.z) - float(p.pos.z)).length() <= 3.2:
					plate(size.x * 0.5 - 110, 136, 220, 30, Color("#2c2412"))
					caption(size.x * 0.5 - 96, 157, "T  RELAY STRIKE — 20 FLOW", 14, GOLD)
					break
	# --- Minimap
	var map_size := 132.0
	var map_x := right - map_size
	var map_y := floor_y - 140.0
	plate(map_x - 6, map_y - 6, map_size + 12, map_size + 12, INK)
	draw_rect(Rect2(map_x, map_y, map_size, map_size), Color("#1b2336"))
	var to_map := func(pos: Vector3) -> Vector2:
		return Vector2(map_x + (float(pos.x) + 22.0) / 44.0 * map_size, map_y + (float(pos.z) + 22.0) / 44.0 * map_size)
	draw_arc(to_map.call(Vector3.ZERO), royale.storm_radius / 44.0 * map_size, 0.0, TAU, 40, PINK, 2.0)
	for key in Roster.WEAPON_ORDER:
		var entry: Dictionary = royale.weapons[key]
		if bool(entry.available):
			draw_circle(to_map.call(entry.node.position), 2.0, Color("#e8cb68"))
	for key in royale.pods.keys():
		var pod: Dictionary = royale.pods[key]
		if bool(pod.available):
			draw_circle(to_map.call(pod.node.position), 2.5, royale.buff_color(key))
	for f in royale.fighters:
		if bool(f.eliminated):
			continue
		var point: Vector2 = to_map.call(f.pos)
		var tint := teal_of(f) if int(f.team) == int(p.team) else team_color(int(f.team))
		if bool(f.downed):
			draw_arc(point, 4.0, 0.0, TAU, 10, tint, 1.5)
		else:
			draw_circle(point, 4.0 if f.is_player else 3.0, tint)
		if bool(f.bounty):
			draw_arc(point, 6.5, 0.0, TAU, 12, GOLD, 1.5)
	caption(map_x + 2, map_y + map_size + 21, "WASD · RMB Kamera · Rad Zoom · L Block · T Relay", 10, MUTED)
	# --- Markierungen über den Kämpfern
	for f in royale.fighters:
		if bool(f.eliminated):
			continue
		var world_anchor := Vector3(float(f.pos.x), 2.55 if not bool(f.downed) else 1.0, float(f.pos.z))
		if royale.camera.is_position_behind(world_anchor):
			continue
		var screen: Vector2 = royale.camera.unproject_position(world_anchor)
		var tint := teal_of(f) if int(f.team) == int(p.team) else team_color(int(f.team))
		if bool(f.downed):
			meter(screen.x - 26, screen.y, 52, 4, float(f.bleed) / 25.0, PINK)
		else:
			meter(screen.x - 26, screen.y, 52, 4, float(f.hp) / 1000.0, tint)
		caption(screen.x - 26, screen.y - 6, String(f.label), 10, tint)
		if bool(f.bounty):
			caption(screen.x + 30, screen.y, "BOUNTY", 10, GOLD)
	# --- Anime-Cut-in (Overdrive / Finisher)
	if royale.cutin_timer > 0.0:
		var total := 1.25
		var t := 1.0 - clampf(royale.cutin_timer / total, 0.0, 1.0)
		var alpha := clampf(royale.cutin_timer / 0.25, 0.0, 1.0)
		var slide := (1.0 - smoothstep(0.0, 0.14, t)) * -90.0 + smoothstep(0.86, 1.0, t) * 160.0
		var band_y := size.y * 0.48 + slide * 0.12
		var c: Color = royale.cutin_color
		var left := -40.0 + slide
		var rightp := size.x + 40.0 + slide
		draw_colored_polygon(PackedVector2Array([Vector2(left, band_y), Vector2(rightp, band_y - 26), Vector2(rightp, band_y + 74), Vector2(left, band_y + 100)]), Color(0.04, 0.06, 0.11, 0.82 * alpha))
		draw_colored_polygon(PackedVector2Array([Vector2(left, band_y - 8), Vector2(rightp, band_y - 34), Vector2(rightp, band_y - 24), Vector2(left, band_y + 2)]), Color(c.r, c.g, c.b, 0.9 * alpha))
		draw_colored_polygon(PackedVector2Array([Vector2(left, band_y + 88), Vector2(rightp, band_y + 62), Vector2(rightp, band_y + 68), Vector2(left, band_y + 94)]), Color(c.r, c.g, c.b, 0.8 * alpha))
		for i in range(7):
			var sx := left + 40.0 + i * 120.0
			draw_colored_polygon(PackedVector2Array([Vector2(sx, band_y + 2), Vector2(sx + 16, band_y + 2), Vector2(sx + 52, band_y + 74), Vector2(sx + 36, band_y + 74)]), Color(c.r, c.g, c.b, 0.10 * alpha))
		var bust: Texture2D = PORTRAITS.get(String(royale.player_char), null)
		if bust != null:
			var p_rect := Rect2(right - 200 + slide, band_y - 26, 156, 156)
			draw_rect(Rect2(p_rect.position + Vector2(-7, 5), p_rect.size), Color(c.r, c.g, c.b, 0.30 * alpha))
			draw_texture_rect(bust, p_rect, false, Color(1, 1, 1, alpha))
		caption(92 + slide, band_y + 42, royale.cutin_title, 46, Color(1, 1, 1, alpha))
		caption(98 + slide, band_y + 74, royale.cutin_sub, 21, Color(c.r, c.g, c.b, alpha))
		caption(right - 380 + slide, band_y + 40, "OVERDRIVE", 24, Color(c.r, c.g, c.b, alpha * 0.9))
	# --- Endanzeige
	if royale.match_over:
		draw_rect(Rect2(0, 0, size.x, size.y), Color(0.05, 0.07, 0.12, 0.62))
		var won: bool = int(royale.winner_team) == int(p.team)
		var title := "SIEG — LETZTES TEAM!" if won else "MATCH BEENDET"
		var tint := GOLD if won else PINK
		var px := size.x * 0.5 - 310
		var py := size.y * 0.5 - 108
		plate(px, py, 620, 216, INK)
		draw_rect(Rect2(px, py, 8, 216), tint)
		var bust: Texture2D = PORTRAITS.get(String(royale.player_char), null)
		if bust != null:
			draw_rect(Rect2(px + 22, py + 32, 142, 142), Color(tint.r * 0.25 + 0.03, tint.g * 0.25 + 0.04, tint.b * 0.25 + 0.07, 1.0))
			draw_texture_rect(bust, Rect2(px + 24, py + 34, 138, 138), false)
		var tx := px + 184
		caption(tx, py + 46, title, 28, tint)
		caption(tx, py + 76, "Modus: %s   Platz: %d   K.O.s: %d" % [royale.mode_title(), royale.player_place if royale.player_place > 0 else 1, int(p.kills)], 13)
		caption(tx, py + 101, "Blutrausch x%d   Bounty: %s" % [int(p.bloodrush), "Ja" if bool(p.bounty) else "Nein"], 11, MUTED)
		if not royale.last_rewards.is_empty():
			var reward: Dictionary = royale.last_rewards
			var level_text := "MEISTERSCHAFT LV %d" % int(reward.level)
			if bool(reward.level_up):
				level_text += "  ·  LEVEL UP!"
			caption(tx, py + 126, "+%d XP  ·  %s" % [int(reward.xp), level_text], 11, GOLD)
			caption(tx, py + 145, "Profil: %d Siege / %d Matches / %d K.O.s" % [int(royale.profile.data.wins), int(royale.profile.data.matches), int(royale.profile.data.kos)], 10, MUTED)
		caption(tx, py + 182, "R = Neustart · Modus/Charakter oben · Esc = Menü", 11, TEAL)

func teal_of(f: Dictionary) -> Color:
	if f.is_player:
		return TEAL
	return team_color(int(f.team)).lightened(0.15)
