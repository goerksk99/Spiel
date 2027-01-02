extends Control

# HUD für den Battle-Royale-Modus "Kurogane Grove" (royale.gd).
# Wenig auf dem Schirm: oben links die eigene Leiste mit Porträt, oben Mitte der
# Countdown, unten links die Techniken, unten rechts die Karte. Lebensleisten der
# Gegner schweben über ihren Köpfen. Alles andere erscheint nur, wenn es zählt.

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

# Schrift ohne Kasten, dafür mit dunkler Kontur
func tag(x: float, y: float, value: String, height: int, tint := Color.WHITE, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	height = maxi(height, SMALL)
	draw_string_outline(face, Vector2(x, y), value, align, width, height, 4, Color(0.0, 0.0, 0.0, 0.55 * tint.a))
	draw_string(face, Vector2(x, y), value, align, width, height, tint)

# Schräge Leiste mit Verlauf; trail zeigt kurz, wie viel gerade verloren ging
func bar(x: float, y: float, w: float, h: float, ratio: float, tint: Color, skew := 0.0, trail := 0.0) -> void:
	draw_colored_polygon(_quad(x - 1.0, y - 1.0, w + 2.0, h + 2.0, skew), Color(0.0, 0.0, 0.0, 0.58 * tint.a))
	var share := clampf(ratio, 0.0, 1.0)
	if trail > share + 0.003:
		draw_colored_polygon(_quad(x, y, w * clampf(trail, 0.0, 1.0), h, skew), Color(1.0, 1.0, 1.0, 0.85 * tint.a))
	if share > 0.003:
		var top := tint.lightened(0.28)
		var low := tint.darkened(0.12)
		draw_polygon(_quad(x, y, w * share, h, skew), PackedColorArray([top, top, low, low]))

const coach_delay := 3.0
var trails := {}
var trail_clock := 0
var show_peek := false     # F1 halten (im Test/Screenshot auch direkt setzbar)

func _trail(id, share: float) -> float:
	var value: float = maxf(share, float(trails.get(id, share)))
	trails[id] = value
	return value

func _tick_trails() -> void:
	var now := Time.get_ticks_msec()
	var step := minf((now - trail_clock) / 1000.0, 0.1) * 0.45
	trail_clock = now
	for id in trails:
		trails[id] = maxf(0.0, float(trails[id]) - step)

func portrait(key: String, x: float, y: float, s: float) -> void:
	var bust: Texture2D = PORTRAITS.get(key, null)
	var shape := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0.78, 1), Vector2(0, 1)])
	var poly := PackedVector2Array()
	var uvs := PackedVector2Array()
	for v in shape:
		poly.append(Vector2(x, y) + v * s)
		if bust != null:
			uvs.append((HEAD.position + HEAD.size * v) / Vector2(bust.get_size()))
	draw_colored_polygon(poly, Color(Roster.CHARACTERS[key].color).darkened(0.72))
	if bust != null:
		draw_colored_polygon(poly, Color.WHITE, uvs, bust)

# Eigene Werte oben links. Deckung und Blutrausch nur, wenn sie gerade eine Rolle spielen.
func draw_self(key: String, hp: float, flow: float, guard: float, blocking: bool, bloodrush: int) -> void:
	portrait(key, 22.0, 18.0, 76.0)
	bar(108.0, 26.0, 372.0, 20.0, hp, Color("#35cfe4") if hp >= 0.3 else PINK, -7.0, _trail("self", hp))
	bar(116.0, 52.0, 230.0, 6.0, flow, Color("#4b8dff"), -2.0)
	tag(108.0, 82.0, key.to_upper(), 16)
	var x := 108.0 + text_w(key.to_upper(), 16) + 16.0
	if blocking or guard < 0.99:
		var tint := GOLD if guard > 0.3 else PINK
		bar(x, 71.0, 90.0, 7.0, guard, tint, -2.0)
		tag(x + 98.0, 80.0, "DECKUNG", 11, tint)
		x += 172.0
	for i in range(bloodrush):
		var at := Vector2(x + 4.0 + i * 13.0, 75.0)
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -6), at + Vector2(5, 0), at + Vector2(0, 6), at + Vector2(-5, 0)]), GOLD)

# Lebensleiste über dem Kopf. Das erfasste Ziel bekommt eine größere mit Namen und Deckung.
func overhead(id, at: Vector2, label: String, hp: float, tint: Color, alpha := 1.0, target := false, guard := 1.0) -> void:
	var w := 104.0 if target else 58.0
	var h := 8.0 if target else 5.0
	if label != "":
		tag(at.x - 80.0, at.y - 6.0, label, 14 if target else 12, Color(1, 1, 1, alpha), 160.0, HORIZONTAL_ALIGNMENT_CENTER)
	bar(at.x - w * 0.5, at.y, w, h, hp, Color(tint, alpha), -2.0, _trail(id, hp))
	if target and guard < 0.99:
		bar(at.x - w * 0.5 + 3.0, at.y + h + 3.0, w, 3.0, guard, GOLD, -1.0)

static var _icons := {}

static func icon(key: String) -> Texture2D:
	if not _icons.has(key):
		var path := "res://art/icons/%s.svg" % key
		_icons[key] = load(path) if ResourceLoader.exists(path) else null
	return _icons[key]

# Eine Technik: hell = bereit, füllt sich von unten, die Zahl sind Sekunden
func draw_skill(slot: int, key: String, symbol: String, fill: float, ready: bool, number: String, tint: Color) -> void:
	var x := 40.0 + slot * 66.0
	var y := size.y - 82.0
	var box := _quad(x - 5.0, y, 64.0, 46.0, 10.0)
	draw_colored_polygon(box, Color(0.0, 0.0, 0.0, 0.62))
	var share := clampf(fill, 0.0, 1.0)
	if share > 0.01:
		var cut := 1.0 - share
		draw_colored_polygon(PackedVector2Array([box[0].lerp(box[3], cut), box[1].lerp(box[2], cut), box[2], box[3]]), Color(tint, 0.42 if ready else 0.34))
	draw_line(box[3] + Vector2(0, 1), box[2] + Vector2(0, 1), tint if ready else Color(1, 1, 1, 0.22), 3.0)
	var tex := icon(symbol)
	if tex != null:
		var glyph := tint if tint != TEAL else Color.WHITE
		draw_texture_rect(tex, Rect2(x + 12.0, y + 8.0, 30.0, 30.0), false, Color(glyph, 1.0 if ready else 0.28))
	if number != "":
		tag(x - 5.0, y + 31.0, number, 20, Color.WHITE, 64.0, HORIZONTAL_ALIGNMENT_CENTER)
	tag(x - 7.0, y + 64.0, key, 12, Color(1, 1, 1, 0.78), 64.0, HORIZONTAL_ALIGNMENT_CENTER)

# Die drei Techniken, der Overdrive und – nur wenn vorhanden – die Waffe
func draw_skills(key: String, cooldowns: Array, flow: float, od_charge: float, od_left: float, od_blocked: bool, weapon: String, uses: int) -> void:
	var info: Dictionary = Roster.CHARACTERS[key]
	var low := key.to_lower()
	for i in range(3):
		var spec: Dictionary = info.specials[i]
		var cd := float(cooldowns[i])
		var fill := 1.0 - cd / maxf(float(spec.cooldown), 0.01) if cd > 0.0 else minf(1.0, flow / float(spec.cost))
		draw_skill(i, str(i + 1), "%s_%d" % [low, i + 1], fill, cd <= 0.0 and flow >= float(spec.cost), str(ceili(cd)) if cd > 0.0 else "", TEAL)
	var active := od_left > 0.0
	draw_skill(3, "PARRY!" if active and od_blocked else "P", low + "_od", 1.0 if active else od_charge, (active and not od_blocked) or od_charge >= 1.0, str(ceili(od_left)) if active else "", GOLD)
	if weapon != "" and uses > 0:
		draw_skill(4, "G" if weapon == "sign" else "E", "weapon_" + weapon, float(uses) / float(Roster.WEAPONS[weapon].durability), true, "", Color("#e9eef6"))
		tag(40.0 + 4 * 66.0 + 23.0, size.y - 68.0, str(uses), 12, Color.WHITE, 24.0, HORIZONTAL_ALIGNMENT_RIGHT)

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
	_tick_trails()
	var p: Dictionary = royale.player
	var info: Dictionary = Roster.CHARACTERS[p.char]
	# --- Low-HP-Warnung (roter Rand pulsiert)
	if float(p.hp) > 0.0 and float(p.hp) < 300.0 and not bool(p.eliminated):
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
		draw_rect(Rect2(0.0, 0.0, size.x, size.y), Color(1.0, 0.12, 0.25, 0.16 + 0.20 * pulse), false, 24.0)
	# ================= OBEN LINKS: eigene Werte, darunter das Team
	draw_self(String(p.char), float(p.hp) / 1000.0, float(p.flow) / 100.0, float(p.guard_meter) / 100.0, bool(p.blocking), int(p.bloodrush))
	var row := 0
	for m in royale.player_team_members():
		if m == p:
			continue
		var my := 108.0 + row * 20.0
		row += 1
		var off: bool = bool(m.eliminated)
		tag(26.0, my, String(m.label).substr(0, 9), 12, Color(1, 1, 1, 0.4 if off else 0.95))
		if off:
			continue
		if bool(m.downed):
			bar(116.0, my - 8.0, 120.0, 6.0, float(m.revive_meter) / 100.0, GOLD, -2.0)
			tag(246.0, my, "AM BODEN %d" % ceili(float(m.bleed)), 11, FOE)
		else:
			bar(116.0, my - 8.0, 120.0, 6.0, float(m.hp) / 1000.0, TEAL, -2.0)
	# ================= OBEN MITTE: Countdown bis zum Sturm und wer noch lebt
	var cx := size.x * 0.5
	if royale.training:
		tag(cx - 200.0, 42.0, "KOMBO-TRAINER", 18, GOLD, 400.0, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var phase: Dictionary = royale.STORM_PHASES[mini(royale.storm_phase, royale.STORM_PHASES.size() - 1)]
		var closing: bool = royale.storm_clock >= float(phase.wait)
		var left: float = float(phase.wait) + (float(phase.shrink) if closing else 0.0) - royale.storm_clock
		tag(cx - 100.0, 50.0, str(ceili(maxf(0.0, left))) if left > 0.0 else "FINALE", 36 if left > 0.0 else 22, FOE if closing else Color.WHITE, 200.0, HORIZONTAL_ALIGNMENT_CENTER)
		var solo: bool = royale.player_team_members().size() < 2
		tag(cx - 100.0, 70.0, "NOCH %d" % royale.alive_fighter_count() if solo else "NOCH %d TEAMS" % royale._alive_team_count(), 12, Color(1, 1, 1, 0.85), 200.0, HORIZONTAL_ALIGNMENT_CENTER)
	if float(p.hp) > 0.0 and Vector2(float(p.pos.x), float(p.pos.z)).length() > royale.storm_radius:
		tag(cx - 150.0, 92.0, "IM STURM!", 16, FOE, 300.0, HORIZONTAL_ALIGNMENT_CENTER)
	# ================= OBEN RECHTS: die letzten drei Ereignisse
	for i in range(mini(3, royale.feed.size())):
		var entry: Array = royale.feed[i]
		tag(size.x - 342.0, 36.0 + i * 19.0, String(entry[0]), 12, Color(Color(entry[2]).lightened(0.25), clampf(float(entry[1]) / 0.9, 0.0, 1.0)), 320.0, HORIZONTAL_ALIGNMENT_RIGHT)
	# ================= MITTE RECHTS: Combo
	if royale.player_combo >= 2 and float(royale.player_combo_timer) > 0.0:
		_draw_combo(royale.player_combo, clampf((float(royale.player_combo_timer) - 2.75) / 0.25, 0.0, 1.0))
	# ================= UNTEN LINKS: Techniken, darüber laufende Buffs
	draw_skills(String(p.char), p.cds, float(p.flow), float(p.od_charge) / 100.0, float(p.od_ticks), String(p.char) == "Ren" and not bool(p.parry_ready), String(p.weapon), int(p.weapon_uses))
	var line := 0
	for buff_key in ["adrenalin", "ghost", "iron", "magnet"]:
		if float(p.buffs.get(buff_key, 0.0)) > 0.0:
			tag(40.0, size.y - 94.0 - line * 17.0, "%s %d" % [String(Roster.BUFFS[buff_key].name).to_upper(), ceili(float(p.buffs[buff_key]))], 12, royale.buff_color(buff_key))
			line += 1
	if bool(p.bounty):
		tag(40.0, size.y - 94.0 - line * 17.0, "KOPFGELD AUF DICH", 12, GOLD)
	_draw_map(p)
	# ================= Lebensleisten über den Köpfen
	var foe = royale.lock_target()
	var markers: Array = []
	for f in royale.fighters:
		if bool(f.eliminated) or bool(f.is_player):
			continue
		var head := Vector3(float(f.pos.x), float(f.height) + 2.15 if not bool(f.downed) else 1.0, float(f.pos.z))
		if royale.camera.is_position_behind(head):
			continue
		var dist: float = Vector2(float(f.pos.x) - float(p.pos.x), float(f.pos.z) - float(p.pos.z)).length()
		var seen: bool = f == foe
		var ally: bool = int(f.team) == int(p.team)
		var at: Vector2 = royale.camera.unproject_position(head)
		if seen:      # bleibt auch dann lesbar, wenn der Kopf aus dem Bild ragt
			at.y = maxf(at.y, 112.0)
		markers.append({"f": f, "pos": at, "target": seen, "named": seen or ally or dist < 9.0,
			"a": 1.0 if seen or ally else clampf(1.0 - (dist - 12.0) / 18.0, 0.4, 1.0)})
	# Das Ziel steht fest, die übrigen weichen nach oben aus
	markers.sort_custom(func(a, b): return a.target and not b.target if a.target != b.target else a.pos.y > b.pos.y)
	var placed: Array = []
	for m in markers:
		var f2: Dictionary = m.f
		var pos: Vector2 = m.pos
		for attempt in range(4):
			if not placed.any(func(other): return absf(pos.x - other.x) < 84.0 and absf(pos.y - other.y) < 24.0):
				break
			pos.y -= 24.0
		placed.append(pos)
		var downed: bool = bool(f2.downed)
		var label := String(f2.label).substr(0, 12) if m.named else ""
		if bool(f2.bounty) and m.named:
			label += "  ◆"
		overhead(int(f2.id), pos, label, float(f2.bleed) / 25.0 if downed else float(f2.hp) / 1000.0, GOLD if downed else teal_of(f2), float(m.a), bool(m.target), float(f2.guard_meter) / 100.0)
	_draw_duel_prompts(p, foe)
	_draw_coach()
	_draw_intro()
	# ================= F1 halten: Detail-Overlay zu Techniken, Overdrive und Waffe
	if (show_peek or Input.is_key_pressed(KEY_F1)) and not royale.match_over:
		_draw_skill_peek(p, info)
	elif royale.elapsed < 25.0 or royale.training:
		var hint := "F1 halten · Details"
		var hx := 40.0 + 5.0 * 66.0 + 8.0
		var hy := size.y - 19.0
		draw_rect(Rect2(hx - 8.0, hy - 13.0, text_w(hint, 11) + 16.0, 18.0), Color(INK.r, INK.g, INK.b, 0.55))
		tag(hx, hy, hint, 11, Color(1, 1, 1, 0.62))
	# ================= Hinweis-/Meldungstext
	if not royale.notice.is_empty() and float(royale.notice_timer) > 0.0:
		tag(size.x * 0.5 - 300.0, 118.0, royale.notice, 15, Color(1, 1, 1, clampf(float(royale.notice_timer) / 0.3, 0.0, 1.0)), 600.0, HORIZONTAL_ALIGNMENT_CENTER)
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

# Kleine runde Karte: Gegner rot, Team cyan, Beute als feine Punkte, Sturm gestrichelt
func _draw_map(p: Dictionary) -> void:
	var c := Vector2(size.x - 70.0, size.y - 70.0)
	var r := 46.0
	draw_circle(c, r, Color(0.03, 0.06, 0.09, 0.62), true, -1.0, true)
	draw_arc(c, r, 0.0, TAU, 48, Color(1, 1, 1, 0.35), 1.5, true)
	var spot := func(pos: Vector3) -> Vector2:
		return c + (Vector2(pos.x, pos.z) / 22.0).limit_length(1.0) * (r - 4.0)
	var storm: float = clampf(royale.storm_radius / 22.0, 0.0, 1.0) * (r - 4.0)
	for i in range(18):
		var a := TAU * i / 18.0
		draw_arc(c, storm, a, a + TAU / 32.0, 5, FOE, 1.5, true)
	for key in Roster.WEAPON_ORDER:
		if bool(royale.weapons[key].available):
			draw_circle(spot.call(royale.weapons[key].node.position), 1.5, Color(GOLD, 0.7))
	for key in royale.pods:
		if bool(royale.pods[key].available):
			draw_circle(spot.call(royale.pods[key].node.position), 1.5, Color(royale.buff_color(key), 0.8))
	for f in royale.fighters:
		if bool(f.eliminated) or bool(f.is_player):
			continue
		draw_circle(spot.call(f.pos), 2.9, GOLD if bool(f.bounty) else Color(teal_of(f), 0.5 if bool(f.downed) else 1.0), true, -1.0, true)
	if not bool(p.eliminated):
		var at: Vector2 = spot.call(p.pos)
		var turn := Vector2(float(p.facing.x), float(p.facing.z)).angle()
		var arrow := PackedVector2Array()
		for v in [Vector2(9, 0), Vector2(-6, -6), Vector2(-3, 0), Vector2(-6, 6)]:
			arrow.append(at + v.rotated(turn))
		draw_colored_polygon(arrow, TEAL)

# Tipp-Karte (Match) bzw. Lektion (Trainer): Tasten, Erklärung, Fortschritt
func _draw_coach() -> void:
	var c = royale.coach
	if c == null or not c.active or royale.match_over:
		return
	var x := 24.0
	var y := 108.0 if royale.player_team_members().size() < 2 else 156.0
	if not royale.training and royale.elapsed < coach_delay:      # erst der Kampfbeginn, dann der Tipp
		return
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
	solid_panel(x, y, 330.0, h, tint if royale.training or done else Color(0, 0, 0, 0), Color(INK, 0.86 if royale.training else 0.62))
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
	slant(size.x * 0.5 - 400.0, size.y * 0.27, "KAMPF!" if second else "BEREIT?", int((72.0 if second else 54.0) * grow), Color(GOLD if second else TEXT, fade), 800.0, HORIZONTAL_ALIGNMENT_CENTER)

func slant(x: float, y: float, value: String, height: int, tint: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string_outline(face_slant, Vector2(x, y), value, align, width, height, maxi(4, height / 6), Color(0.03, 0.03, 0.07, tint.a))
	draw_string(face_slant, Vector2(x, y), value, align, width, height, tint)

func _draw_combo(hits: int, pop: float) -> void:
	var x := size.x - 250.0
	var y := size.y * 0.47
	var tint := GOLD if hits < 6 else Color("#ff8a3c") if hits < 10 else Color("#ff4f6d")
	slant(x, y, "%d" % hits, 64 + int(pop * 26.0), tint, 120.0, HORIZONTAL_ALIGNMENT_RIGHT)
	slant(x + 128.0, y, "HITS", 24, TEXT)
	meter(x + 130.0, y + 8.0, 70.0, 4.0, float(royale.player_combo_timer) / 3.0, tint)

# Detail-Overlay nur solange F1 gehalten wird (wie ein "Peek"): Namen, Kosten,
# Cooldown/Status und Beschreibung aller Techniken, des Overdrives und der Waffe.
func _draw_skill_peek(p: Dictionary, info: Dictionary) -> void:
	var w := 640.0
	var x := 24.0
	var bottom := size.y - 96.0
	var low := String(p.char).to_lower()
	var rows: Array = []
	for i in range(3):
		var spec: Dictionary = info.specials[i]
		var cd := float(p.cds[i])
		var state := "BEREIT"
		var state_tint := TEAL
		if cd > 0.0:
			state = "COOLDOWN %.1f s" % cd
			state_tint = MUTED.lightened(0.25)
		elif float(p.flow) < float(spec.cost):
			state = "ZU WENIG FLOW"
			state_tint = FOE
		rows.append({"icon": "%s_%d" % [low, i + 1], "key": str(i + 1), "name": String(spec.name).to_upper(),
			"meta": "%d FLOW · %d s" % [int(spec.cost), int(spec.cooldown)], "state": state,
			"tint": state_tint, "desc": String(spec.desc), "itint": Color.WHITE})
	var od: Dictionary = info.overdrive
	var od_active := float(p.od_ticks) > 0.0
	var od_ready := od_active or int(p.od_charge) >= 100
	var od_state := "BEREIT" if od_ready else "%d%% GELADEN" % int(p.od_charge)
	if od_active:
		od_state = "AKTIV · %.1f s" % float(p.od_ticks)
	rows.append({"icon": low + "_od", "key": "P", "name": String(od.name).to_upper(), "meta": "OVERDRIVE",
		"state": od_state, "tint": GOLD if od_ready else MUTED.lightened(0.2), "desc": String(od.desc), "itint": GOLD})
	var wname := "FÄUSTE"
	var wmeta := "KEINE WAFFE"
	var wstate := "—"
	var wtint := MUTED.lightened(0.2)
	var wdesc := "Waffen liegen in der Arena — mit E aufheben, G wirft sie."
	var wicon := ""
	var witint := TEXT
	if String(p.weapon) != "" and int(p.weapon_uses) > 0:
		var bow: Dictionary = Roster.WEAPONS[p.weapon]
		wname = String(bow.name).to_upper()
		wmeta = "%d / %d HALTBAKEIT" % [int(p.weapon_uses), int(bow.durability)]
		wstate = "BEREIT"
		wtint = TEAL
		wdesc = String(bow.desc)
		wicon = "weapon_" + String(p.weapon)
		witint = Color("#e9eef6")
	rows.append({"icon": wicon, "key": "E", "name": wname, "meta": wmeta, "state": wstate,
		"tint": wtint, "desc": wdesc, "itint": witint})
	# Höhe anhand der umgebrochenen Beschreibungen bestimmen
	var total_h := 36.0
	for row in rows:
		var lines: Array = _wrap(String(row.desc), 11, w - 68.0).slice(0, 2)
		row["lines"] = lines
		total_h += 24.0 + float(lines.size()) * 13.0 + 5.0
	total_h += 10.0
	var top := bottom - total_h
	solid_panel(x, top, w, total_h, Color(0.122, 0.651, 0.722, 0.9), Color(INK.r, INK.g, INK.b, 0.96), 10.0)
	draw_rect(Rect2(x + 14.0, top + 2.0, 3.0, total_h - 4.0), TEAL)
	tag(x + 24.0, top + 24.0, "TECHNIKEN · %s" % String(info.name).to_upper(), 14, TEXT)
	tag(x, top + 24.0, "F1 halten — Details", 11, MUTED.lightened(0.2), w - 22.0, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(x + 22.0, top + 31.0), Vector2(x + w - 20.0, top + 31.0), Color(BORDER.r, BORDER.g, BORDER.b, 0.9), 1.0)
	var ry := top + 38.0
	for row in rows:
		var tex := icon(String(row.icon)) if String(row.icon) != "" else null
		if tex != null:
			draw_texture_rect(tex, Rect2(x + 20.0, ry + 2.0, 20.0, 20.0), false, Color(row.itint, 0.95))
		tag(x + 54.0, ry + 15.0, "%s  %s" % [String(row.key), String(row.name)], 12, TEXT)
		tag(x + 292.0, ry + 15.0, String(row.meta), 11, MUTED.lightened(0.2))
		tag(x, ry + 15.0, String(row.state), 11, row.tint, w - 22.0, HORIZONTAL_ALIGNMENT_RIGHT)
		var ly := ry + 30.0
		for line2 in row.lines:
			caption(x + 54.0, ly, String(line2), 11, MUTED.lightened(0.28))
			ly += 13.0
		ry += 24.0 + float(row.lines.size()) * 13.0 + 5.0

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
		slant(size.x * 0.5 - 120.0, size.y - 156.0, "AUFLADEN", 16, TEXT, 240.0, HORIZONTAL_ALIGNMENT_CENTER)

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
