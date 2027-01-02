extends Control

# HUD für den Battle-Royale-Modus "Kurogane Grove" (royale.gd).
# Anime-Action-Brawler-Stil: dunkle, angeschrägte Panels mit Cyan-Kanten,
# Diamant-Porträt, Ribbon-Header, Skill-Karten mit Icons und runde Minimap.

const Roster = preload("res://roster.gd")
const Ui = preload("res://ui_theme.gd")
# Cyber-Noir-Farbschema (zentral in ui_theme.gd)
const INK := Color(0.043, 0.051, 0.078, 0.92)
const INK_SOFT := Color(0.075, 0.090, 0.133, 0.91)
const TEAL := Ui.CYAN_HI
const CYAN := Ui.CYAN
const PINK := Ui.CRIMSON
const GOLD := Ui.GOLD
const MUTED := Ui.MUTED
const TEXT := Ui.TEXT
const TRACK := Ui.TRACK
const BORDER := Ui.BORDER
const PORTRAITS := {
	"Kai": preload("res://art/portraits/kai_bust.png"),
	"Mora": preload("res://art/portraits/mora_bust.png"),
	"Yuna": preload("res://art/portraits/yuna_bust.png"),
	"Jinx": preload("res://art/portraits/jinx_bust.png"),
	"Ren": preload("res://art/portraits/ren_bust.png")
}
var royale
var face: Font = preload("res://art/fonts/RussoOne-Regular.ttf")
var face_slant: Font = preload("res://ui_font.tres")
# Kopfausschnitt innerhalb der 512er-Bustporträts
const HEAD := Rect2(161, 27, 190, 190)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

const SMALL := 11      # kleinste Schrift im HUD; darunter wird es bei 1100×680 unleserlich
const FOE := Color("#ff5468")

# Textbreite und Kürzen auf vorhandenen Platz
func text_w(value: String, height: int) -> float:
	return face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x

func caption(x: float, y: float, value: String, height: int, tint := TEXT, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(face, Vector2(x, y), value, align, width, maxi(height, SMALL), tint)

func _quad(x: float, y: float, w: float, h: float, skew := 9.0) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x + skew, y), Vector2(x + w, y), Vector2(x + w - skew, y + h), Vector2(x, y + h)])

func plate(x: float, y: float, w: float, h: float, tint: Color, accent := Color(0, 0, 0, 0), skew := 9.0) -> void:
	var q := _quad(x, y, w, h, skew)
	draw_colored_polygon(PackedVector2Array([Vector2(q[0].x + 4, q[0].y + 4), Vector2(q[1].x + 4, q[1].y + 4), Vector2(q[2].x + 4, q[2].y + 4), Vector2(q[3].x + 4, q[3].y + 4)]), Color(0, 0, 0, 0.30 * tint.a))
	draw_colored_polygon(q, tint)
	if accent.a > 0.0:
		var closed := PackedVector2Array([q[0], q[1], q[2], q[3], q[0]])
		draw_polyline(closed, Color(accent.r, accent.g, accent.b, 0.85), 1.6, true)
		draw_line(q[0] + Vector2(4, 2.5), q[1] - Vector2(4, 2.5), Color(1, 1, 1, 0.22), 1.0)

func solid_panel(x: float, y: float, w: float, h: float, accent: Color, fill := INK, skew := 9.0) -> void:
	plate(x, y, w, h, fill, accent, skew)

func meter(x: float, y: float, w: float, h: float, ratio: float, tint: Color) -> void:
	draw_rect(Rect2(x, y, w, h), TRACK)
	draw_rect(Rect2(x, y, w * clampf(ratio, 0.0, 1.0), h), tint)
	draw_rect(Rect2(x, y, w, h), Color(1, 1, 1, 0.12), false, 1.0)

func skew_meter(x: float, y: float, w: float, h: float, ratio: float, tint: Color) -> void:
	var track := _quad(x, y, w, h, 3.0)
	draw_colored_polygon(track, TRACK)
	var r := clampf(ratio, 0.0, 1.0)
	if r > 0.002:
		var fw := w * r
		var fill := _quad(x, y, fw, h, 3.0)
		draw_colored_polygon(fill, tint)
		draw_polyline(PackedVector2Array([fill[0] + Vector2(2, 1.5), fill[1] - Vector2(2, 1.5)]), Color(1, 1, 1, 0.35), 1.0)
	var closed := PackedVector2Array([track[0], track[1], track[2], track[3], track[0]])
	draw_polyline(closed, Color(1, 1, 1, 0.16), 1.0)

func diamond(cx: float, cy: float, rad: float, fill: Color, accent: Color, line_w := 2.0) -> void:
	var pts := PackedVector2Array([Vector2(cx, cy - rad), Vector2(cx + rad, cy), Vector2(cx, cy + rad), Vector2(cx - rad, cy)])
	draw_colored_polygon(pts, fill)
	if accent.a > 0.0:
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), accent, line_w, true)

# Eigenes Team Cyan, alle anderen Rot – dieselbe Sprache wie die Kante an den Figuren
func team_color(team: int) -> Color:
	return TEAL if int(royale.player.team) == team else FOE

func teal_of(f: Dictionary) -> Color:
	return team_color(int(f.team))

func draw_fps(profile) -> void:
	if profile != null and int(profile.data.fps) > 0:
		caption(8.0, 14.0, "%d FPS" % Engine.get_frames_per_second(), 12, Color(1, 1, 1, 0.75))

func _draw() -> void:
	if not royale or not royale.is_node_ready() or royale.player.is_empty():
		return
	draw_fps(royale.profile)
	if royale.cinematic_timer > 0.0:      # Nahaufnahme: nur Kinobalken und Schriftzug
		_draw_cutin()
		return
	if royale.match_over and int(royale.winner_team) == int(royale.player.team) and royale.win_time < 2.2:
		# Erst gehört das Bild der Siegerpose, dann kommt die Auswertung
		var grow := 1.0 + maxf(0.0, 0.25 - royale.win_time) * 3.0
		slant(size.x * 0.5 - 400.0, size.y * 0.17, "SIEG!", int(104.0 * grow), GOLD, 800.0, HORIZONTAL_ALIGNMENT_CENTER)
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
	# ================= OBEN LINKS: Diamant-Porträt + Status
	var dc := Vector2(74.0, 72.0)
	diamond(dc.x, dc.y, 56.0, Color("#0c1a2a"), Color(0.122, 0.651, 0.722, 0.9), 2.6)
	diamond(dc.x, dc.y, 49.0, Color("#10283c"), Color(1, 1, 1, 0.18), 1.0)
	var bust: Texture2D = PORTRAITS.get(String(p.char), null)
	if bust != null:
		# Gesicht füllt die Raute
		var rad := 49.0
		var pts := PackedVector2Array([Vector2(0, -rad), Vector2(rad, 0), Vector2(0, rad), Vector2(-rad, 0)])
		var uvs := PackedVector2Array()
		var poly := PackedVector2Array()
		for pt0 in pts:
			poly.append(dc + pt0)
			uvs.append((HEAD.position + HEAD.size * (pt0 / (rad * 2.0) + Vector2(0.5, 0.5))) / Vector2(bust.get_size()))
		draw_colored_polygon(poly, Color(Color(info.color).darkened(0.55), 1.0))
		draw_colored_polygon(poly, Color.WHITE, uvs, bust)
	draw_polyline(PackedVector2Array([Vector2(dc.x, dc.y - 56.0), Vector2(dc.x + 56.0, dc.y), Vector2(dc.x, dc.y + 56.0), Vector2(dc.x - 56.0, dc.y), Vector2(dc.x, dc.y - 56.0)]), Color(0.122, 0.651, 0.722, 0.9), 2.4, true)
	# Namensplatte
	solid_panel(128.0, 18.0, 256.0, 108.0, Color(0.122, 0.651, 0.722, 0.85))
	caption(146.0, 43.0, String(p.char).to_upper(), 22, TEXT)
	caption(146.0, 42.0, String(info.passive).to_upper(), 11, GOLD, 222.0, HORIZONTAL_ALIGNMENT_RIGHT)
	skew_meter(146.0, 52.0, 222.0, 16.0, float(p.hp) / 1000.0, Color("#2FB4C4") if float(p.hp) >= 300.0 else PINK)
	caption(146.0, 64.5, "%d HP" % int(ceilf(float(p.hp))), 12, Color(1, 1, 1, 0.97), 216.0, HORIZONTAL_ALIGNMENT_RIGHT)
	caption(146.0, 87.0, "FLOW", 11, MUTED.lightened(0.2))
	skew_meter(190.0, 78.0, 178.0, 9.0, float(p.flow) / 100.0, Color("#3f8dff"))
	caption(146.0, 112.0, "BLUTRAUSCH", 11, GOLD if int(p.bloodrush) > 0 else MUTED.lightened(0.2))
	for i in range(5):
		var on: bool = i < int(p.bloodrush)
		diamond(244.0 + i * 16.0, 107.5, 5.6, GOLD if on else Color("#223346"), GOLD if on else Color(1, 1, 1, 0.15), 1.0)
	# Deckung unter der Platte; Beschriftung nur, wenn sie gerade zählt
	skew_meter(128.0, 132.0, 160.0, 6.0, float(p.guard_meter) / 100.0, GOLD if float(p.guard_meter) > 30.0 else PINK)
	if bool(p.blocking):
		caption(296.0, 140.0, "BLOCK %d" % int(ceilf(float(p.guard_meter))), 12, GOLD)
	elif bool(p.bounty):
		caption(296.0, 140.0, "BOUNTY", 12, GOLD)
	# --- Team-Liste kompakt darunter
	var members: Array = royale.player_team_members()
	if members.size() > 1:
		var ty := 148.0
		solid_panel(24.0, ty, 268.0, 10.0 + members.size() * 23.0, Color(0.122, 0.651, 0.722, 0.45), INK_SOFT, 7.0)
		for i in range(members.size()):
			var m: Dictionary = members[i]
			var y2 := ty + 6.0 + i * 23.0
			var tint2 := teal_of(m)
			caption(40.0, y2 + 15.0, String(m.label), 12, tint2 if not bool(m.eliminated) else MUTED, 86.0)
			if bool(m.eliminated):
				caption(130.0, y2 + 15.0, "AUSGESCHIEDEN", 11, MUTED)
			elif bool(m.downed):
				caption(130.0, y2 + 15.0, "DOWN %.0fs" % float(m.bleed), 11, PINK)
				meter(200.0, y2 + 7.0, 78.0, 7.0, float(m.revive_meter) / 100.0, TEAL)
			else:
				meter(130.0, y2 + 7.0, 112.0, 7.0, float(m.hp) / 1000.0, tint2)
				caption(246.0, y2 + 15.0, "%d" % int(ceilf(float(m.hp))), 11, tint2)
	# ================= OBEN MITTE: Ribbon-Header + Storm-Panel
	var cx := size.x * 0.5
	if royale.training:
		solid_panel(cx - 130.0, 12.0, 260.0, 30.0, GOLD, INK, 12.0)
		caption(cx - 130.0, 32.0, "KOMBO-TRAINER", 15, GOLD, 260.0, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		solid_panel(cx - 160.0, 12.0, 320.0, 44.0, Color(0.122, 0.651, 0.722, 0.8), INK, 14.0)
		caption(cx - 150.0, 30.0, royale.storm_status_text().to_upper(), 13, TEXT, 300.0, HORIZONTAL_ALIGNMENT_CENTER)
		caption(cx - 150.0, 48.0, "%s  ·  TEAMS %d  ·  KÄMPFER %d/12" % [royale.mode_title(), royale._alive_team_count(), royale.alive_fighter_count()], 11, MUTED.lightened(0.3), 300.0, HORIZONTAL_ALIGNMENT_CENTER)
	if float(p.hp) > 0.0 and Vector2(float(p.pos.x), float(p.pos.z)).length() > royale.storm_radius:
		solid_panel(cx - 62.0, 62.0, 124.0, 24.0, PINK, INK_SOFT, 8.0)
		caption(cx - 62.0, 79.0, "IM STORM!", 14, FOE, 124.0, HORIZONTAL_ALIGNMENT_CENTER)
	# ================= OBEN RECHTS: Erfasster Gegner (gespiegelte Statusplatte)
	var feed_y := 20.0
	var foe = royale.lock_target()
	if foe != null:
		feed_y = 92.0
		_draw_target_panel(foe)
	# ================= Darunter: Kompakter Kill-/Parry-Feed als Chips
	var feed_count: int = royale.feed.size()
	for i in range(feed_count):
		var entry: Array = royale.feed[i]
		var text := String(entry[0])
		var tint := Color(entry[2])
		var ttl := float(entry[1])
		var alpha := clampf(ttl / 0.9, 0.0, 1.0)
		var fy := feed_y + i * 25.0
		solid_panel(right - 262.0, fy, 262.0, 22.0, Color(tint.r, tint.g, tint.b, 0.8 * alpha), Color(INK.r, INK.g, INK.b, 0.62 * alpha), 7.0)
		draw_rect(Rect2(right - 250.0, fy + 6.0, 10.0, 10.0), Color(tint.r, tint.g, tint.b, 0.9 * alpha))
		caption(right - 232.0, fy + 15.5, text, 11, Color(tint.r, tint.g, tint.b, alpha), 224.0)
	# ================= MITTE RECHTS: Combo
	if royale.player_combo >= 2 and float(royale.player_combo_timer) > 0.0:
		_draw_combo(royale.player_combo, clampf((float(royale.player_combo_timer) - 2.75) / 0.25, 0.0, 1.0))
	# ================= UNTEN MITTE: Skill-Karten
	var specs: Array = info.specials
	var cw := 104.0
	var gap := 8.0
	var total_w := cw * 5.0 + gap * 4.0
	var bx0 := size.x * 0.5 - total_w * 0.5
	var card_y := size.y - 130.0
	for i in range(3):
		var spec: Dictionary = specs[i]
		var cd := float(p.cds[i])
		var ready := cd <= 0.0 and float(p.flow) >= float(spec.cost)
		var value := "BEREIT" if ready else ("%.1fs" % cd if cd > 0.0 else "%d FLOW" % int(spec.cost))
		if ready and i == 1:
			value = "%d FLOW" % int(spec.cost)
		var tint_b := accent if ready else MUTED.darkened(0.15)
		if cd > 0.0:
			tint_b = MUTED.darkened(0.25)
		var fill_ratio := 1.0 if cd <= 0.0 else clampf(1.0 - cd / maxf(float(spec.cooldown), 0.01), 0.0, 1.0)
		_draw_skill_card(bx0 + i * (cw + gap), card_y, cw, 74.0, str(i + 1), String(spec.name).to_upper(), value, tint_b, fill_ratio, i)
	# Weapon
	var weapon_title := "FÄUSTE"
	var weapon_value := "BEREIT"
	if String(p.weapon) != "" and int(p.weapon_uses) > 0:
		var bow: Dictionary = Roster.WEAPONS[p.weapon]
		weapon_title = String(bow.short).to_upper()
		weapon_value = "%d/%d" % [int(p.weapon_uses), int(bow.durability)]
		if String(p.weapon) == "sign":
			weapon_value += " · G"
	_draw_skill_card(bx0 + 3 * (cw + gap), card_y, cw, 74.0, "E", weapon_title, weapon_value, TEXT, 1.0, 3)
	# Overdrive
	var od: Dictionary = info.overdrive
	var od_value := "BEREIT"
	var od_tint := MUTED.darkened(0.15)
	var od_ready := int(p.od_charge) >= 100 or float(p.od_ticks) > 0.0
	if float(p.od_ticks) > 0.0:
		od_value = "%.1fs" % float(p.od_ticks)
		if String(od.finisher) == "Silent Frame":
			od_value = "FINISHER!" if bool(p.parry_ready) else "TREFFER NÖTIG"
	elif int(p.od_charge) >= 100:
		od_value = "BEREIT"
	else:
		od_value = "%d%% CHARGE" % int(p.od_charge)
	if od_ready:
		od_tint = GOLD
	_draw_skill_card(bx0 + 4 * (cw + gap), card_y, cw, 74.0, "P", String(od.name).to_upper(), od_value, od_tint, 1.0 if od_ready else float(p.od_charge) / 100.0, 4)
	# Buff-Zeilen links über der Skill-Leiste
	var buff_lines: Array = []
	for buff_key in ["adrenalin", "ghost", "iron", "magnet"]:
		if float(p.buffs.get(buff_key, 0.0)) > 0.0:
			buff_lines.append(["%s %.0fs" % [String(Roster.BUFFS[buff_key].name).to_upper(), ceilf(float(p.buffs[buff_key]))], royale.buff_color(buff_key)])
	for i in range(buff_lines.size()):
		caption(bx0, card_y - 18.0 - i * 17.0, String(buff_lines[i][0]), 12, buff_lines[i][1])
	# ================= UNTEN RECHTS: Runde Minimap
	var map_c := Vector2(size.x - 86.0, size.y - 90.0)
	var map_r := 58.0
	if royale.elapsed < 25.0 or royale.training:      # danach kennt man die drei Tasten
		caption(size.x - 272.0, map_c.y - map_r - 14.0, "C Aufladen · Q Ziel · Tab Menü", 12, Color(1, 1, 1, 0.72), 250.0, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_circle(map_c, map_r + 6.0, Color(0.03, 0.07, 0.11, 0.80))
	draw_arc(map_c, map_r + 6.0, 0.0, TAU, 48, Color(0.122, 0.651, 0.722, 0.65), 1.5, true)
	draw_circle(map_c, map_r, Color("#102334"))
	# Kompass-Marken
	for i in range(8):
		var ca := TAU * float(i) / 8.0
		var p0 := map_c + Vector2(cos(ca), sin(ca)) * (map_r - (8.0 if i % 2 == 0 else 4.0))
		var p1 := map_c + Vector2(cos(ca), sin(ca)) * map_r
		draw_line(p0, p1, Color(0.122, 0.651, 0.722, 0.45), 1.0)
	draw_arc(map_c, map_r, 0.0, TAU, 48, Color(0.122, 0.651, 0.722, 0.85), 1.8, true)
	var to_map := func(pos: Vector3) -> Vector2:
		var v := Vector2(float(pos.x), float(pos.z)) / 22.0 * map_r
		if v.length() > map_r:
			v = v.normalized() * map_r
		return map_c + v
	var storm_r: float = clampf(royale.storm_radius / 22.0, 0.0, 1.0) * map_r
	draw_arc(map_c, storm_r, 0.0, TAU, 44, PINK, 1.5, true)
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
		var pt: Vector2 = to_map.call(f.pos)
		var tint3 := teal_of(f) if int(f.team) == int(p.team) else team_color(int(f.team))
		if bool(f.downed):
			draw_arc(pt, 3.8, 0.0, TAU, 10, tint3, 1.5)
		elif bool(f.is_player):
			draw_circle(pt, 4.2, Color("#eafcff"))
			draw_arc(pt, 5.6, 0.0, TAU, 12, TEAL, 1.2)
		else:
			draw_circle(pt, 2.8, tint3)
		if bool(f.bounty):
			draw_arc(pt, 6.4, 0.0, TAU, 12, GOLD, 1.5)
	# ================= Namens-/HP-Marker über den Kämpfern (mit Kollisions-Offset & Distanz-Fade)
	var markers: Array = []
	for f in royale.fighters:
		if bool(f.eliminated) or bool(f.is_player) or f == foe or royale.cinematic_timer > 0.0:
			continue      # eigene Werte und erfasstes Ziel stehen oben groß
		var world_anchor := Vector3(float(f.pos.x), 2.2 + float(f.height) if not bool(f.downed) else 1.0, float(f.pos.z))
		if royale.camera.is_position_behind(world_anchor):
			continue
		var screen: Vector2 = royale.camera.unproject_position(world_anchor)
		var dist_to_player: float = Vector2(float(f.pos.x) - float(p.pos.x), float(f.pos.z) - float(p.pos.z)).length()
		var fade := 1.0
		if int(f.team) != int(p.team) and dist_to_player > 18.0:
			fade = clampf(1.0 - (dist_to_player - 18.0) / 14.0, 0.45, 1.0)
		markers.append({"f": f, "pos": screen, "a": fade, "near": dist_to_player < 11.0 or int(f.team) == int(p.team)})
	markers.sort_custom(func(a, b): return a["pos"].y < b["pos"].y)
	var placed_labels: Array = []
	for m in markers:
		var f2: Dictionary = m["f"]
		var pos: Vector2 = m["pos"]
		var named: bool = m["near"]      # Namen nur in der Nähe, in der Ferne reicht der Balken
		# Bei Überlappung mit bereits platzierten Labels nach oben ausweichen
		for attempt in range(4):
			var clash := false
			for other in placed_labels:
				if absf(pos.x - float(other.x)) < 64.0 and absf(pos.y - float(other.y)) < 20.0:
					clash = true
					break
			if not clash:
				break
			pos.y -= 20.0
		placed_labels.append(pos)
		var alpha_m: float = float(m["a"])
		var tint4 := teal_of(f2)
		if named:
			var label := String(f2.label).substr(0, 12)
			var wlab := text_w(label, 12) + 16.0
			draw_colored_polygon(_quad(pos.x - wlab * 0.5, pos.y - 18.0, wlab, 16.0, 4.0), Color(0.02, 0.04, 0.08, 0.68 * alpha_m))
			caption(pos.x - wlab * 0.5, pos.y - 5.5, label, 12, Color(1, 1, 1, alpha_m), wlab, HORIZONTAL_ALIGNMENT_CENTER)
		var share := float(f2.bleed) / 25.0 if bool(f2.downed) else float(f2.hp) / 1000.0
		meter(pos.x - 28.0, pos.y, 56.0, 5.0, share, Color(GOLD if bool(f2.downed) else tint4, alpha_m))
		if bool(f2.bounty):
			caption(pos.x + 33.0, pos.y + 6.0, "BOUNTY", 11, Color(GOLD.r, GOLD.g, GOLD.b, alpha_m))
	_draw_duel_prompts(p, foe)
	_draw_coach()
	_draw_intro()
	# ================= Hinweis-/Meldungstext
	if not royale.notice.is_empty() and float(royale.notice_timer) > 0.0:
		var nw := maxf(300.0, text_w(royale.notice, 14) + 48.0)
		plate(size.x * 0.5 - nw * 0.5, 92.0, nw, 30.0, INK_SOFT, PINK, 10.0)
		caption(size.x * 0.5 - nw * 0.5, 112.5, royale.notice, 14, TEXT, nw, HORIZONTAL_ALIGNMENT_CENTER)
	# ================= Anime-Cut-in (Overdrive / Finisher)
	if royale.cutin_timer > 0.0:
		_draw_cutin()
	# ================= Endanzeige
	if royale.match_over:
		var won: bool = int(royale.winner_team) == int(p.team)
		draw_rect(Rect2(0, 0, size.x, size.y), Color(0.04, 0.05, 0.10, 0.12 if won else 0.66))
		var title := "SIEG — LETZTES TEAM!" if won else "MATCH BEENDET"
		var tint5 := GOLD if won else PINK
		var px := size.x * 0.5 - 310.0
		var py := size.y - 250.0 if won else size.y * 0.5 - 108.0
		plate(px, py, 620.0, 216.0, INK, tint5, 14.0)
		draw_rect(Rect2(px + 12.0, py + 14.0, 6.0, 188.0), tint5)
		var ebust: Texture2D = PORTRAITS.get(String(royale.player_char), null)
		if ebust != null:
			draw_rect(Rect2(px + 30.0, py + 40.0, 132.0, 132.0), Color(tint5.r * 0.22, tint5.g * 0.22, tint5.b * 0.28, 1.0))
			draw_texture_rect_region(ebust, Rect2(px + 32.0, py + 42.0, 128.0, 128.0), Rect2(120, 0, 272, 272))
		var tx := px + 186.0
		caption(tx, py + 50.0, title, 28, tint5)
		caption(tx, py + 80.0, "Modus: %s   Platz: %d   K.O.s: %d" % [royale.mode_title(), royale.player_place if royale.player_place > 0 else 1, int(p.kills)], 14)
		caption(tx, py + 104.0, "Blutrausch x%d   Bounty: %s" % [int(p.bloodrush), "Ja" if bool(p.bounty) else "Nein"], 12, MUTED.lightened(0.2))
		if not royale.last_rewards.is_empty():
			var reward: Dictionary = royale.last_rewards
			var level_text := "MEISTERSCHAFT LV %d" % int(reward.level)
			if bool(reward.level_up):
				level_text += "  ·  LEVEL UP!"
			caption(tx, py + 128.0, "+%d XP  ·  %s" % [int(reward.xp), level_text], 13, GOLD)
			caption(tx, py + 148.0, "Profil: %d Siege / %d Matches / %d K.O.s" % [int(royale.profile.data.wins), int(royale.profile.data.matches), int(royale.profile.data.kos)], 12, MUTED.lightened(0.2))
		caption(tx, py + 186.0, "R = Neustart · Tab = Menü · Esc = Hauptmenü" if royale.net_mode != "client" else "Der Host startet gleich neu · Esc = Hauptmenü", 13, TEAL)

func _draw_skill_card(x: float, y: float, w: float, h: float, key: String, title: String, value: String, tint: Color, fill_ratio: float, icon_kind: int) -> void:
	plate(x, y, w, h, INK, Color(tint.r, tint.g, tint.b, 0.85), 9.0)
	# Icon-Fläche
	draw_rect(Rect2(x + 10.0, y + 8.0, w - 20.0, h - 30.0), Color(tint.r * 0.18 + 0.02, tint.g * 0.18 + 0.03, tint.b * 0.18 + 0.05, 0.9))
	_draw_skill_icon(x + w * 0.5, y + 8.0 + (h - 30.0) * 0.5, icon_kind, tint)
	if fill_ratio < 0.999:
		var overlay_h := (h - 30.0) * (1.0 - clampf(fill_ratio, 0.0, 1.0))
		draw_rect(Rect2(x + 10.0, y + 8.0 + (h - 30.0 - overlay_h), w - 20.0, overlay_h), Color(0.0, 0.0, 0.0, 0.45))
	# Status unten im Card
	caption(x, y + h - 7.0, value, 12, tint, w, HORIZONTAL_ALIGNMENT_CENTER)
	# Tasten-Badge oben auf der Karte
	var kb := 22.0
	var kx := x + w * 0.5 - kb * 0.5
	var ky := y - 10.0
	draw_colored_polygon(_quad(kx, ky, kb, kb, 4.0), Color(0.03, 0.06, 0.10, 0.96))
	draw_polyline(PackedVector2Array([Vector2(kx + 4.0, ky), Vector2(kx + kb, ky), Vector2(kx + kb - 4.0, ky + kb), Vector2(kx, ky + kb), Vector2(kx + 4.0, ky)]), Color(tint.r, tint.g, tint.b, 0.9), 1.4, true)
	caption(kx, ky + 16.0, key, 12, TEXT, kb, HORIZONTAL_ALIGNMENT_CENTER)
	# Name sauber zentriert unter der Karte, mit dunklem Schatten für Kontrast
	# Lange Namen brechen zwischen den Wörtern in zwei Zeilen um
	var lines: Array = [title]
	if text_w(title, 12) > w + 2.0 and title.contains(" "):
		var at := title.rfind(" ") if title.find(" ") < title.length() / 3 else title.find(" ")
		lines = [title.substr(0, at), title.substr(at + 1)]
	for i in range(lines.size()):
		var fit := 12 if text_w(lines[i], 12) <= w + 8.0 else 11
		caption(x - 11.0, y + h + 17.0 + i * 13.0, lines[i], fit, Color(0.02, 0.04, 0.07, 0.90), w + 24.0, HORIZONTAL_ALIGNMENT_CENTER)
		caption(x - 12.0, y + h + 16.0 + i * 13.0, lines[i], fit, Color(1, 1, 1, 0.97), w + 24.0, HORIZONTAL_ALIGNMENT_CENTER)

# Tipp-Karte (Match) bzw. Lektion (Trainer): Tasten, Erklärung, Fortschritt
func _draw_coach() -> void:
	var c = royale.coach
	if c == null or not c.active or royale.match_over:
		return
	var x := 24.0
	var y := 156.0 if royale.player_team_members().size() < 2 else 236.0
	if c.finished:
		if royale.training:
			solid_panel(x, y, 330.0, 74.0, GOLD)
			caption(x + 20.0, y + 30.0, "ALLES DRAUF!", 20, GOLD)
			caption(x + 20.0, y + 55.0, "Freies Üben · R = von vorn · Esc = Menü", 13, TEXT)
		return
	var l: Dictionary = c.lesson()
	var done: bool = c.praise > 0.0
	var lines := _wrap(String(l.text), 13, 290.0)
	var h := 92.0 + lines.size() * 17.0 + 22.0
	var tint := Color("#7df0a0") if done else (GOLD if royale.training else TEAL)
	solid_panel(x, y, 330.0, h, tint, Color(INK, 0.86))
	caption(x + 20.0, y + 24.0, "GESCHAFFT!" if done else String(l.title), 15, tint)
	if royale.training:
		caption(x, y + 24.0, "%d / %d" % [c.index + 1, c.lessons().size()], 13, MUTED.lightened(0.3), 312.0, HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		caption(x, y + 24.0, "TIPP", 12, MUTED.lightened(0.3), 312.0, HORIZONTAL_ALIGNMENT_RIGHT)
	var kx := x + 20.0
	var keys: Array = l.keys
	for i in range(keys.size()):
		var kw := maxf(36.0, text_w(String(keys[i]), 18) + 20.0)
		var hit: bool = i < c.got
		var next: bool = i == c.got and not done
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.007)
		plate(kx, y + 36.0, kw, 34.0, Color("#1d5a3a") if hit else Color("#1b2436"), Color("#7df0a0") if hit else (Color(1, 1, 1, 0.45 + 0.5 * pulse) if next else MUTED), 5.0)
		caption(kx, y + 59.5, String(keys[i]), 18, Color.WHITE, kw, HORIZONTAL_ALIGNMENT_CENTER)
		kx += kw + 8.0
	for i in range(lines.size()):
		caption(x + 20.0, y + 91.0 + i * 17.0, lines[i], 13, TEXT)
	caption(x + 20.0, y + h - 10.0, "N — Überspringen" if royale.training else "N — Weiter · H — Tipps ausblenden", 11, MUTED.lightened(0.2))

func _wrap(text: String, height: int, width: float) -> Array:
	var lines: Array = [""]
	for word in text.split(" "):
		var longer: String = word if lines[-1] == "" else lines[-1] + " " + word
		if text_w(longer, height) <= width:
			lines[-1] = longer
		else:
			lines.append(word)
	return lines

func _draw_intro() -> void:
	var t: float = royale.elapsed
	if royale.training or t > 1.9:
		return
	var second: bool = t > 1.0
	var u := (t - 1.0) if second else t
	var grow := 1.0 + maxf(0.0, 0.16 - u) * 4.0
	var fade := clampf(((1.9 if second else 1.0) - t) / 0.2, 0.0, 1.0)
	slant(size.x * 0.5 - 400.0, size.y * 0.40, "KAMPF!" if second else "BEREIT?", int((92.0 if second else 62.0) * grow), Color(GOLD if second else TEXT, fade), 800.0, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_skill_icon(cx: float, cy: float, kind: int, tint: Color) -> void:
	var c := Color(tint.r, tint.g, tint.b, 0.95)
	var hi := Color(1, 1, 1, 0.9)
	match kind:
		0:
			# Slipstream: zwei Schwungbögen
			draw_arc(Vector2(cx - 4.0, cy), 15.0, -1.1, 1.0, 14, c, 3.0, true)
			draw_arc(Vector2(cx + 7.0, cy), 12.0, -1.0, 1.1, 12, hi, 2.0, true)
		1:
			# Volt Upper: Aufwärts-Chevrons + Funke
			for k in range(2):
				var oy := 6.0 - float(k) * 9.0
				draw_polyline(PackedVector2Array([Vector2(cx - 12.0, cy + oy), Vector2(cx, cy + oy - 9.0), Vector2(cx + 12.0, cy + oy)]), c if k == 0 else hi, 3.0, true)
			draw_circle(Vector2(cx, cy - 12.0), 2.6, hi)
		2:
			# Corner Rush: drei Pfeilspitzen
			for k in range(3):
				var ox := -11.0 + float(k) * 9.0
				draw_polyline(PackedVector2Array([Vector2(cx + ox - 3.0, cy - 10.0), Vector2(cx + ox + 6.0, cy), Vector2(cx + ox - 3.0, cy + 10.0)]), c if k % 2 == 0 else hi, 2.6, true)
		3:
			# Waffe: Faust / Kreis
			draw_arc(Vector2(cx, cy), 13.0, 0.0, TAU, 20, c, 3.0, true)
			draw_line(Vector2(cx - 7.0, cy - 2.0), Vector2(cx + 7.0, cy - 2.0), hi, 2.2)
			draw_line(Vector2(cx - 5.0, cy + 4.0), Vector2(cx + 5.0, cy + 4.0), c, 2.2)
		_:
			# Overdrive: Tacho-Bogen
			draw_arc(Vector2(cx, cy + 4.0), 14.0, PI, TAU, 20, c, 3.2, true)
			draw_line(Vector2(cx, cy + 4.0), Vector2(cx + 9.0, cy - 7.0), hi, 2.4)
			draw_circle(Vector2(cx, cy + 4.0), 2.6, hi)

func slant(x: float, y: float, value: String, height: int, tint: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string_outline(face_slant, Vector2(x, y), value, align, width, height, maxi(4, height / 6), Color(0.03, 0.03, 0.07, tint.a))
	draw_string(face_slant, Vector2(x, y), value, align, width, height, tint)

func _draw_target_panel(foe: Dictionary) -> void:
	var tint := team_color(int(foe.team))
	var x := size.x - 300.0
	solid_panel(x, 18.0, 280.0, 60.0, Color(tint, 0.85), INK, -9.0)
	caption(x + 14.0, 40.0, String(foe.label), 18, TEXT)
	caption(x + 14.0, 40.0, String(Roster.CHARACTERS[String(foe.char)].title), 12, tint, 252.0, HORIZONTAL_ALIGNMENT_RIGHT)
	var hp := float(foe.hp) / 1000.0
	skew_meter(x + 14.0, 48.0, 252.0, 13.0, hp, PINK if hp < 0.3 else tint)
	skew_meter(x + 14.0, 66.0, 252.0, 5.0, float(foe.guard_meter) / 100.0, GOLD)

func _draw_combo(hits: int, pop: float) -> void:
	var x := size.x - 250.0
	var y := size.y * 0.47
	var tint := GOLD if hits < 6 else Color("#ff8a3c") if hits < 10 else Color("#ff4f6d")
	slant(x, y, "%d" % hits, 64 + int(pop * 26.0), tint, 120.0, HORIZONTAL_ALIGNMENT_RIGHT)
	slant(x + 128.0, y, "HITS", 24, TEXT)
	meter(x + 130.0, y + 8.0, 70.0, 4.0, float(royale.player_combo_timer) / 3.0, tint)

# Zielmarke am erfassten Gegner und Aufforderung zum Verfolgen
func _draw_duel_prompts(p: Dictionary, foe) -> void:
	if royale.cinematic_timer > 0.0 or royale.match_over:
		return
	if foe != null:
		var anchor := Vector3(float(foe.node.position.x), float(foe.node.position.y) + 1.15, float(foe.node.position.z))
		if not royale.camera.is_position_behind(anchor):
			var at: Vector2 = royale.camera.unproject_position(anchor)
			var spin := Time.get_ticks_msec() * 0.0012
			for i in range(4):
				var a0 := spin + TAU * float(i) / 4.0
				draw_arc(at, 30.0, a0, a0 + 0.7, 8, Color(1, 1, 1, 0.55), 2.0, true)
	if float(p.chase_time) > 0.0 and float(p.flow) >= royale.CHASE_COST:
		var prey = royale._fighter_by_id(int(p.chase_id))
		if prey is Dictionary and bool(prey.flung) and not bool(prey.eliminated):
			var pos3: Vector3 = prey.node.position + Vector3.DOWN * 0.35      # unter den Füßen: Schadenszahl bleibt frei
			if not royale.camera.is_position_behind(pos3):
				var at2: Vector2 = royale.camera.unproject_position(pos3)
				at2 = at2.clamp(Vector2(110, 130), size - Vector2(110, 190))
				plate(at2.x - 88.0, at2.y - 16.0, 176.0, 26.0, INK, GOLD, 8.0)
				caption(at2.x - 88.0, at2.y + 2.0, "SHIFT — VERFOLGEN!", 13, GOLD, 176.0, HORIZONTAL_ALIGNMENT_CENTER)
	if bool(p.charging):
		slant(size.x * 0.5 - 120.0, size.y - 156.0, "ENERGIE SAMMELN", 16, TEXT, 240.0, HORIZONTAL_ALIGNMENT_CENTER)

# Overdrive/Finisher: Kinobalken und großer Schriftzug, die Figur bleibt frei sichtbar
func _draw_cutin() -> void:
	if royale.cinematic_timer > 0.0:      # Balken bleiben, solange die Szene läuft
		var tone: Color = Color(royale.cutin_color)
		var edge := 62.0 * clampf(royale.cinematic_timer / 0.18, 0.0, 1.0)
		for top in [0.0, size.y - edge]:
			draw_rect(Rect2(0, top, size.x, edge), Color(0.01, 0.01, 0.03, 1.0))
		draw_rect(Rect2(0, edge, size.x, 3.0), tone)
		draw_rect(Rect2(0, size.y - edge - 3.0, size.x, 3.0), tone)
		if not royale.cine.is_empty() and edge > 50.0:
			caption(size.x - 262.0, size.y - 24.0, "LEERTASTE — ÜBERSPRINGEN", 13, Color(1, 1, 1, 0.65), 240.0, HORIZONTAL_ALIGNMENT_RIGHT)
	if royale.cutin_timer <= 0.0:
		return
	var total := 1.25
	var t := 1.0 - clampf(royale.cutin_timer / total, 0.0, 1.0)
	var alpha := clampf(royale.cutin_timer / 0.2, 0.0, 1.0)
	var enter := smoothstep(0.0, 0.12, t)
	var c: Color = Color(royale.cutin_color).lerp(Color.WHITE, 0.1)
	var bar := 62.0 * enter * alpha
	draw_rect(Rect2(0, 0, size.x, bar), Color(0.01, 0.01, 0.03, 1.0))
	draw_rect(Rect2(0, size.y - bar, size.x, bar), Color(0.01, 0.01, 0.03, 1.0))
	draw_rect(Rect2(0, bar, size.x, 3.0), Color(c, alpha))
	draw_rect(Rect2(0, size.y - bar - 3.0, size.x, 3.0), Color(c, alpha))
	var y := size.y - 118.0
	var x := 46.0 - (1.0 - enter) * 420.0 + t * 22.0
	var w := minf(size.x * 0.62, 640.0)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 120.0, y - 46.0), Vector2(x + w, y - 46.0), Vector2(x + w - 46.0, y + 22.0), Vector2(x - 120.0, y + 22.0)]), Color(c.darkened(0.35), 0.82 * alpha))
	slant(x, y - 54.0, royale.cutin_title, 26, Color(1, 1, 1, alpha))
	slant(x, y + 8.0, royale.cutin_sub, 48 if royale.cutin_sub.length() < 17 else 38, Color(1, 1, 1, alpha))
