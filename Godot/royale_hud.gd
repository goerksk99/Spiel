extends Control

# HUD für den Battle-Royale-Modus "Kurogane Grove" (royale.gd).
# Kritika-Style: scharfe, angeschrägte Anime-Panels mit dünnen Akzentlinien.

const Roster = preload("res://roster.gd")
const INK := Color(0.035, 0.05, 0.10, 0.88)
const INK_SOFT := Color(0.035, 0.05, 0.10, 0.62)
const TEAL := Color("#69f6db")
const PINK := Color("#ff668a")
const GOLD := Color("#ffca65")
const MUTED := Color("#becbda")
const TRACK := Color("#1d2638")
const PORTRAITS := {
	"Kai": preload("res://art/portraits/kai_bust.png"),
	"Mora": preload("res://art/portraits/mora_bust.png"),
	"Yuna": preload("res://art/portraits/yuna_bust.png"),
	"Jinx": preload("res://art/portraits/jinx_bust.png"),
	"Ren": preload("res://art/portraits/ren_bust.png")
}
var royale
var face := SystemFont.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.font_names = PackedStringArray(["DejaVu Sans"])
	face.font_weight = 700

func caption(x: float, y: float, value: String, height: int, tint := Color.WHITE, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(face, Vector2(x, y), value, align, width, height, tint)

# Angeschrägtes Anime-Panel mit dünner Akzentlinie oben/unten
func plate(x: float, y: float, w: float, h: float, tint: Color, accent := Color(0, 0, 0, 0)) -> void:
	var cut := minf(9.0, h * 0.35)
	draw_colored_polygon(PackedVector2Array([
		Vector2(x + cut + 4, y + 4), Vector2(x + w + 4, y + 4),
		Vector2(x + w - cut + 4, y + h + 4), Vector2(x + 4, y + h + 4)]), Color(0, 0, 0, 0.28 * tint.a))
	draw_colored_polygon(PackedVector2Array([
		Vector2(x + cut, y), Vector2(x + w, y),
		Vector2(x + w - cut, y + h), Vector2(x, y + h)]), tint)
	if accent.a > 0.0:
		draw_line(Vector2(x + cut, y), Vector2(x + w, y), Color(accent.r, accent.g, accent.b, 0.9), 2.0)
		draw_line(Vector2(x + cut, y), Vector2(x + cut + 26.0, y), Color(1, 1, 1, 0.9), 2.0)
		draw_line(Vector2(x, y + h), Vector2(x + w - cut, y + h), Color(accent.r, accent.g, accent.b, 0.35), 1.0)

func meter(x: float, y: float, w: float, h: float, ratio: float, tint: Color) -> void:
	draw_rect(Rect2(x, y, w, h), TRACK)
	draw_rect(Rect2(x, y, w * clampf(ratio, 0.0, 1.0), h), tint)
	draw_rect(Rect2(x, y, w, h), Color(1, 1, 1, 0.10), false, 1.0)

func team_color(team: int) -> Color:
	var palette := [TEAL, Color("#ff7a59"), Color("#c78bff"), Color("#ffca65"), Color("#7ad3ff"), Color("#ff8dc7"), Color("#a6f06b"), Color("#e8eef7")]
	return palette[team % palette.size()]

func teal_of(f: Dictionary) -> Color:
	if f.is_player:
		return TEAL
	return team_color(int(f.team)).lightened(0.15)

func _draw() -> void:
	if not royale or not royale.is_node_ready() or royale.player.is_empty():
		return
	var right := size.x - 22.0
	var floor_y := size.y - 18.0
	var p: Dictionary = royale.player
	var info: Dictionary = Roster.CHARACTERS[p.char]
	var accent: Color = teal_of(p)
	# --- Low-HP-Warnung (roter Rand pulsiert)
	if float(p.hp) > 0.0 and float(p.hp) < 300.0 and not bool(p.eliminated):
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
		draw_rect(Rect2(0.0, 0.0, size.x, size.y), Color(1.0, 0.12, 0.25, 0.16 + 0.20 * pulse), false, 24.0)
	# ================= OBEN LINKS: Status mit Porträt
	var sx := 22.0
	var sy := 18.0
	plate(sx, sy, 348.0, 104.0, INK, accent)
	var bust: Texture2D = PORTRAITS.get(String(p.char), null)
	if bust != null:
		draw_rect(Rect2(sx + 14, sy + 16, 66, 72), Color(accent.r * 0.22, accent.g * 0.22, accent.b * 0.28, 1.0))
		var tw := float(bust.get_width())
		var th := float(bust.get_height())
		var src_h := minf(th, tw * 72.0 / 66.0)
		draw_texture_rect_region(bust, Rect2(sx + 14, sy + 16, 66, 72), Rect2(0, th * 0.03, tw, src_h), Color(1, 1, 1, 1))
		draw_rect(Rect2(sx + 14, sy + 16, 66, 72), Color(accent.r, accent.g, accent.b, 0.55), false, 1.0)
	var bx := sx + 92.0
	caption(bx, sy + 24, String(p.char).to_upper(), 19)
	caption(bx + 96, sy + 23, "TEAM %d · %s" % [int(p.team) + 1, royale.mode_title()], 9, MUTED)
	caption(sx + 280, sy + 24, "%d" % int(ceilf(float(p.hp))), 17, accent, 56.0, HORIZONTAL_ALIGNMENT_RIGHT)
	meter(bx, sy + 31, 188.0, 9.0, float(p.hp) / 1000.0, accent)
	meter(bx, sy + 42, 188.0, 3.0, float(p.guard_meter) / 100.0, GOLD if float(p.guard_meter) > 30.0 else PINK)
	caption(bx, sy + 62, "FLOW", 8, MUTED)
	meter(bx + 34, sy + 54, 104.0, 5.0, float(p.flow) / 100.0, TEAL)
	caption(bx + 150, sy + 62, "K.O. %d" % int(p.kills), 10, GOLD)
	caption(bx + 150, sy + 78, "BLUTRAUSCH x%d" % int(p.bloodrush), 8, GOLD if int(p.bloodrush) > 0 else MUTED)
	caption(sx + 14, sy + 98, String(info.passive).to_upper(), 8, MUTED)
	if bool(p.blocking):
		caption(sx + 250, sy + 98, "L BLOCK %d" % int(ceilf(float(p.guard_meter))), 9, GOLD)
	elif bool(p.bounty):
		caption(sx + 258, sy + 98, "BOUNTY-JACKPOT", 9, GOLD)
	# --- Team-Liste kompakt darunter
	var members: Array = royale.player_team_members()
	if members.size() > 1:
		plate(sx, sy + 110.0, 262.0, 16.0 + members.size() * 19.0, INK_SOFT, accent)
		for i in range(members.size()):
			var m: Dictionary = members[i]
			var y2 := sy + 118.0 + i * 19.0
			var tint2 := teal_of(m)
			caption(sx + 14, y2 + 9, String(m.label), 10, tint2 if not bool(m.eliminated) else MUTED)
			if bool(m.eliminated):
				caption(sx + 88, y2 + 9, "AUSGESCHIEDEN", 9, MUTED)
			elif bool(m.downed):
				caption(sx + 88, y2 + 9, "DOWN %.0fs" % float(m.bleed), 9, PINK)
				meter(sx + 160, y2 + 2, 88, 5, float(m.revive_meter) / 100.0, TEAL)
			else:
				meter(sx + 88, y2 + 2, 130, 5, float(m.hp) / 1000.0, tint2)
				caption(sx + 224, y2 + 9, "%d" % int(ceilf(float(m.hp))), 9, tint2)
	# ================= OBEN MITTE: Match-Infos (minimal)
	var cx := size.x * 0.5
	plate(cx - 150.0, 14.0, 300.0, 48.0, INK_SOFT, GOLD)
	caption(cx - 132.0, 33.0, "KUROGANE GROVE", 13, GOLD)
	caption(cx - 132.0, 48.0, "Teams %d · Kämpfer %d/12" % [royale._alive_team_count(), royale.alive_fighter_count()], 9, MUTED)
	caption(cx + 20.0, 48.0, royale.storm_status_text(), 9, PINK)
	if float(p.hp) > 0.0 and Vector2(float(p.pos.x), float(p.pos.z)).length() > royale.storm_radius:
		caption(cx + 180.0, 34.0, "IM STORM!", 12, PINK)
	# ================= OBEN RECHTS: Kompakter Kill-/Parry-Feed
	var feed_count: int = royale.feed.size()
	for i in range(feed_count):
		var entry: Array = royale.feed[i]
		var text := String(entry[0])
		var tint := Color(entry[2])
		var ttl := float(entry[1])
		var alpha := clampf(ttl / 0.9, 0.0, 1.0)
		tint.a = alpha
		var fy := 22.0 + i * 19.0
		draw_rect(Rect2(right - 236.0, fy, 236.0, 16.0), Color(0.03, 0.04, 0.08, 0.55 * alpha))
		draw_rect(Rect2(right - 2.0, fy, 2.0, 16.0), Color(tint.r, tint.g, tint.b, alpha))
		caption(right - 226.0, fy + 12.0, text, 9, tint)
	# ================= MITTE RECHTS: Combo
	if royale.player_combo >= 2 and float(royale.player_combo_timer) > 0.0:
		caption(size.x * 0.62, 210.0, "%02d" % royale.player_combo, 44, GOLD)
		caption(size.x * 0.62 + 66.0, 206.0, "HITS", 13, Color.WHITE)
	# ================= UNTEN MITTE: Skill-Buttons (1,2,3,E,P)
	var specs: Array = info.specials
	var bw := 108.0
	var gap := 6.0
	var total_w := bw * 5.0 + gap * 4.0
	var bx0 := size.x * 0.5 - total_w * 0.5
	var by0 := floor_y - 46.0
	for i in range(3):
		var spec: Dictionary = specs[i]
		var ready := float(p.cds[i]) <= 0.0 and float(p.flow) >= float(spec.cost)
		var value := "BEREIT" if ready else ("%.1fs" % float(p.cds[i]) if float(p.cds[i]) > 0.0 else "%d Flow" % int(spec.cost))
		var tint_b := GOLD if ready else MUTED
		_draw_skill_button(bx0 + i * (bw + gap), by0, bw, 44.0, str(i + 1), String(spec.name).to_upper(), value, tint_b, 1.0 if float(p.cds[i]) <= 0.0 else clampf(1.0 - float(p.cds[i]) / maxf(float(spec.cooldown), 0.01), 0.0, 1.0))
	var weapon_title := "E  FÄUSTE"
	var weapon_value := "BEREIT"
	var weapon_tint := Color.WHITE
	if String(p.weapon) != "" and int(p.weapon_uses) > 0:
		var bow: Dictionary = Roster.WEAPONS[p.weapon]
		weapon_title = "E  " + String(bow.short).to_upper()
		weapon_value = "%d/%d" % [int(p.weapon_uses), int(bow.durability)]
		if String(p.weapon) == "sign":
			weapon_value += "  G"
	_draw_skill_button(bx0 + 3 * (bw + gap), by0, bw, 44.0, "E", weapon_title.substr(3), weapon_value, weapon_tint, 1.0)
	var od: Dictionary = info.overdrive
	var od_value := "BEREIT" if int(p.od_charge) >= 100 or float(p.od_ticks) > 0.0 else "%d%%" % int(p.od_charge)
	if float(p.od_ticks) > 0.0:
		od_value = "%.1fs" % float(p.od_ticks)
		if String(od.finisher) == "Silent Frame":
			od_value = "FINISHER!" if bool(p.parry_ready) else "TREFFER NÖTIG"
	var od_tint := GOLD if (int(p.od_charge) >= 100 or float(p.od_ticks) > 0.0) else MUTED
	_draw_skill_button(bx0 + 4 * (bw + gap), by0, bw, 44.0, "P", String(od.name).to_upper(), od_value, od_tint, 1.0 if int(p.od_charge) >= 100 or float(p.od_ticks) > 0.0 else float(p.od_charge) / 100.0)
	# Buff-Zeilen links über der Skill-Leiste
	var buff_lines: Array = []
	for buff_key in ["adrenalin", "ghost", "iron", "magnet"]:
		if float(p.buffs.get(buff_key, 0.0)) > 0.0:
			buff_lines.append(["%s %.0fs" % [String(Roster.BUFFS[buff_key].name).to_upper(), ceilf(float(p.buffs[buff_key]))], royale.buff_color(buff_key)])
	for i in range(buff_lines.size()):
		caption(bx0, by0 - 10.0 - i * 15.0, buff_lines[i][0], 10, buff_lines[i][1])
	# ================= UNTEN RECHTS: Kompakte Minimap
	var map_size := 112.0
	var map_x := right - map_size
	var map_y := floor_y - map_size - 14.0
	plate(map_x - 8.0, map_y - 8.0, map_size + 16.0, map_size + 16.0, INK, accent)
	draw_rect(Rect2(map_x, map_y, map_size, map_size), Color("#142033"))
	var to_map := func(pos: Vector3) -> Vector2:
		return Vector2(map_x + (float(pos.x) + 22.0) / 44.0 * map_size, map_y + (float(pos.z) + 22.0) / 44.0 * map_size)
	draw_arc(to_map.call(Vector3.ZERO), royale.storm_radius / 44.0 * map_size, 0.0, TAU, 40, PINK, 1.5)
	for key in Roster.WEAPON_ORDER:
		var wentry: Dictionary = royale.weapons[key]
		if bool(wentry.available):
			draw_circle(to_map.call(wentry.node.position), 1.8, Color("#e8cb68"))
	for key in royale.pods.keys():
		var pod: Dictionary = royale.pods[key]
		if bool(pod.available):
			draw_circle(to_map.call(pod.node.position), 2.2, royale.buff_color(key))
	for f in royale.fighters:
		if bool(f.eliminated):
			continue
		var point: Vector2 = to_map.call(f.pos)
		var tint3 := teal_of(f) if int(f.team) == int(p.team) else team_color(int(f.team))
		if bool(f.downed):
			draw_arc(point, 3.6, 0.0, TAU, 10, tint3, 1.5)
		else:
			draw_circle(point, 3.6 if f.is_player else 2.6, tint3)
		if bool(f.bounty):
			draw_arc(point, 5.8, 0.0, TAU, 12, GOLD, 1.5)
	caption(map_x - 4.0, map_y + map_size + 28.0, "WASD · RMB Kamera · Tab Menü", 8, MUTED)
	# ================= Namens-/HP-Marker über den Kämpfern
	for f in royale.fighters:
		if bool(f.eliminated):
			continue
		var world_anchor := Vector3(float(f.pos.x), 2.55 if not bool(f.downed) else 1.0, float(f.pos.z))
		if royale.camera.is_position_behind(world_anchor):
			continue
		var screen: Vector2 = royale.camera.unproject_position(world_anchor)
		var tint4 := teal_of(f) if int(f.team) == int(p.team) else team_color(int(f.team))
		if bool(f.downed):
			meter(screen.x - 24.0, screen.y, 48.0, 3.0, float(f.bleed) / 25.0, PINK)
		else:
			meter(screen.x - 24.0, screen.y, 48.0, 3.0, float(f.hp) / 1000.0, tint4)
		caption(screen.x - 24.0, screen.y - 4.0, String(f.label), 9, tint4)
		if bool(f.bounty):
			caption(screen.x + 28.0, screen.y + 1.0, "BOUNTY", 9, GOLD)
	# ================= Hinweis-/Meldungstext
	if not royale.notice.is_empty() and float(royale.notice_timer) > 0.0:
		var nw := 300.0
		plate(size.x * 0.5 - nw * 0.5, 96.0, nw, 28.0, INK_SOFT, PINK)
		caption(size.x * 0.5 - nw * 0.5 + 16.0, 115.0, royale.notice, 12)
	# ================= Anime-Cut-in (Overdrive / Finisher)
	if royale.cutin_timer > 0.0:
		var total := 1.25
		var t := 1.0 - clampf(royale.cutin_timer / total, 0.0, 1.0)
		var alpha2 := clampf(royale.cutin_timer / 0.25, 0.0, 1.0)
		var slide := (1.0 - smoothstep(0.0, 0.14, t)) * -90.0 + smoothstep(0.86, 1.0, t) * 160.0
		var band_y := size.y * 0.48 + slide * 0.12
		var c: Color = royale.cutin_color
		var left := -40.0 + slide
		var rightp := size.x + 40.0 + slide
		draw_colored_polygon(PackedVector2Array([Vector2(left, band_y), Vector2(rightp, band_y - 26), Vector2(rightp, band_y + 74), Vector2(left, band_y + 100)]), Color(0.04, 0.06, 0.11, 0.82 * alpha2))
		draw_colored_polygon(PackedVector2Array([Vector2(left, band_y - 8), Vector2(rightp, band_y - 34), Vector2(rightp, band_y - 24), Vector2(left, band_y + 2)]), Color(c.r, c.g, c.b, 0.9 * alpha2))
		draw_colored_polygon(PackedVector2Array([Vector2(left, band_y + 88), Vector2(rightp, band_y + 62), Vector2(rightp, band_y + 68), Vector2(left, band_y + 94)]), Color(c.r, c.g, c.b, 0.8 * alpha2))
		for i in range(7):
			var sx2 := left + 40.0 + i * 120.0
			draw_colored_polygon(PackedVector2Array([Vector2(sx2, band_y + 2), Vector2(sx2 + 16, band_y + 2), Vector2(sx2 + 52, band_y + 74), Vector2(sx2 + 36, band_y + 74)]), Color(c.r, c.g, c.b, 0.10 * alpha2))
		var cbust: Texture2D = PORTRAITS.get(String(royale.player_char), null)
		if cbust != null:
			var p_rect := Rect2(rightp - 200.0, band_y - 26.0, 156.0, 156.0)
			draw_rect(Rect2(p_rect.position + Vector2(-7, 5), p_rect.size), Color(c.r, c.g, c.b, 0.30 * alpha2))
			draw_texture_rect(cbust, p_rect, false, Color(1, 1, 1, alpha2))
		caption(92.0 + slide, band_y + 42.0, royale.cutin_title, 46, Color(1, 1, 1, alpha2))
		caption(98.0 + slide, band_y + 74.0, royale.cutin_sub, 21, Color(c.r, c.g, c.b, alpha2))
		caption(rightp - 380.0, band_y + 40.0, "OVERDRIVE", 24, Color(c.r, c.g, c.b, alpha2 * 0.9))
	# ================= Endanzeige
	if royale.match_over:
		draw_rect(Rect2(0, 0, size.x, size.y), Color(0.04, 0.05, 0.10, 0.66))
		var won: bool = int(royale.winner_team) == int(p.team)
		var title := "SIEG — LETZTES TEAM!" if won else "MATCH BEENDET"
		var tint5 := GOLD if won else PINK
		var px := size.x * 0.5 - 310.0
		var py := size.y * 0.5 - 108.0
		plate(px, py, 620.0, 216.0, INK, tint5)
		draw_rect(Rect2(px + 12.0, py + 14.0, 6.0, 188.0), tint5)
		var ebust: Texture2D = PORTRAITS.get(String(royale.player_char), null)
		if ebust != null:
			draw_rect(Rect2(px + 30.0, py + 40.0, 132.0, 132.0), Color(tint5.r * 0.22, tint5.g * 0.22, tint5.b * 0.28, 1.0))
			draw_texture_rect(ebust, Rect2(px + 32.0, py + 42.0, 128.0, 128.0), false)
		var tx := px + 186.0
		caption(tx, py + 50.0, title, 28, tint5)
		caption(tx, py + 80.0, "Modus: %s   Platz: %d   K.O.s: %d" % [royale.mode_title(), royale.player_place if royale.player_place > 0 else 1, int(p.kills)], 12)
		caption(tx, py + 104.0, "Blutrausch x%d   Bounty: %s" % [int(p.bloodrush), "Ja" if bool(p.bounty) else "Nein"], 10, MUTED)
		if not royale.last_rewards.is_empty():
			var reward: Dictionary = royale.last_rewards
			var level_text := "MEISTERSCHAFT LV %d" % int(reward.level)
			if bool(reward.level_up):
				level_text += "  ·  LEVEL UP!"
			caption(tx, py + 128.0, "+%d XP  ·  %s" % [int(reward.xp), level_text], 10, GOLD)
			caption(tx, py + 148.0, "Profil: %d Siege / %d Matches / %d K.O.s" % [int(royale.profile.data.wins), int(royale.profile.data.matches), int(royale.profile.data.kos)], 9, MUTED)
		caption(tx, py + 186.0, "R = Neustart · Tab = Menü · Esc = Hauptmenü", 10, TEAL)

func _draw_skill_button(x: float, y: float, w: float, h: float, key: String, title: String, value: String, tint: Color, fill_ratio: float) -> void:
	plate(x, y, w, h, INK, tint)
	# Kooldown-/Ladefüllung als dunkler Schleier von links
	if fill_ratio < 0.999:
		var wfill := (w - 12.0) * (1.0 - clampf(fill_ratio, 0.0, 1.0))
		draw_rect(Rect2(x + 6.0, y + 3.0, wfill, h - 6.0), Color(0, 0, 0, 0.42))
	# Tasten-Badge
	draw_rect(Rect2(x + 12.0, y + 9.0, 22.0, 22.0), Color(tint.r, tint.g, tint.b, 0.20))
	draw_rect(Rect2(x + 12.0, y + 9.0, 22.0, 22.0), Color(tint.r, tint.g, tint.b, 0.8), false, 1.0)
	caption(x + 18.0 + (0.0 if key.length() == 1 else -1.0), y + 25.0, key, 13, tint)
	caption(x + 40.0, y + 18.0, title.substr(0, 12), 8, MUTED)
	caption(x + 40.0, y + 35.0, value, 12, tint)
