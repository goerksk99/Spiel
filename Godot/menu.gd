extends Control

# NEON BREAKERS – Startmenü (Launcher)
# Einstieg in Battle Royale (royale.tscn) und Combat Lab (lab.tscn).

const Roster = preload("res://roster.gd")
const ProfileScript = preload("res://profile.gd")
const INK := Color("#121624")
const TEAL := Color("#69f6db")
const PINK := Color("#ff668a")
const GOLD := Color("#ffca65")
const MUTED := Color("#becbda")
var face := SystemFont.new()
var hover := ""
var hover_rect := Rect2()
var menu_buttons: Array = []
var profile = ProfileScript.new()
var hover_card := -1
var audio = null
var host_status := ""

func _ready() -> void:
	face.font_names = PackedStringArray(["DejaVu Sans"])
	face.font_weight = 700
	audio = get_node_or_null("/root/Audio")
	if audio != null:
		audio.start_music()
	var royale_btn := Button.new()
	royale_btn.text = "BATTLE ROYALE"
	royale_btn.position = Vector2(80, 516)
	royale_btn.size = Vector2(280, 54)
	royale_btn.add_theme_font_size_override("font_size", 16)
	royale_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://royale.tscn"))
	add_child(royale_btn)
	menu_buttons.append(royale_btn)
	var lab_btn := Button.new()
	lab_btn.text = "COMBAT LAB"
	lab_btn.position = Vector2(372, 516)
	lab_btn.size = Vector2(200, 54)
	lab_btn.add_theme_font_size_override("font_size", 15)
	lab_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://lab.tscn"))
	add_child(lab_btn)
	menu_buttons.append(lab_btn)
	var host_btn := Button.new()
	host_btn.text = "ONLINE HOSTEN"
	host_btn.position = Vector2(584, 516)
	host_btn.size = Vector2(180, 54)
	host_btn.add_theme_font_size_override("font_size", 14)
	host_btn.pressed.connect(start_host)
	add_child(host_btn)
	menu_buttons.append(host_btn)
	var join_btn := Button.new()
	join_btn.text = "JOIN"
	join_btn.position = Vector2(776, 516)
	join_btn.size = Vector2(110, 54)
	join_btn.add_theme_font_size_override("font_size", 15)
	join_btn.pressed.connect(start_join)
	add_child(join_btn)
	menu_buttons.append(join_btn)
	var quit_btn := Button.new()
	quit_btn.text = "BEENDEN"
	quit_btn.position = Vector2(898, 516)
	quit_btn.size = Vector2(122, 54)
	quit_btn.add_theme_font_size_override("font_size", 14)
	quit_btn.pressed.connect(func() -> void: get_tree().quit())
	add_child(quit_btn)
	menu_buttons.append(quit_btn)
	royale_btn.grab_focus()

func start_host() -> void:
	var net = get_node_or_null("/root/Net")
	if net == null or not net.host_game(7777):
		host_status = "HOST FEHLER — Port 7777 belegt?"
		queue_redraw()
		return
	get_tree().change_scene_to_file("res://royale.tscn")

func start_join() -> void:
	var net = get_node_or_null("/root/Net")
	if net == null or not net.join_game("127.0.0.1", 7777):
		host_status = "JOIN FEHLER — Host nicht erreichbar?"
		queue_redraw()
		return
	get_tree().change_scene_to_file("res://royale.tscn")

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_ENTER, KEY_KP_ENTER:
			get_tree().change_scene_to_file("res://royale.tscn")
		KEY_L:
			get_tree().change_scene_to_file("res://lab.tscn")
		KEY_M:
			if audio != null:
				audio.toggle_music()
		KEY_H:
			start_host()
		KEY_C:
			start_join()
		KEY_ESCAPE:
			get_tree().quit()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			pick_char(event.physical_keycode - KEY_1)

func card_at(index: int) -> Rect2:
	var w: float = size.x
	var card_w := (w - 160.0 - 4 * 14.0) / 5.0
	return Rect2(80.0 + index * (card_w + 14.0), 190.0, card_w, 296.0)

func pick_char(index: int) -> void:
	if index < 0 or index >= Roster.CHARS.size():
		return
	var key: String = Roster.CHARS[index]
	if profile.last_char() == key:
		profile.cycle_palette(key)
	else:
		profile.select_char(key)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var hit := -1
		for i in range(Roster.CHARS.size()):
			if card_at(i).has_point(event.position):
				hit = i
		if hit != hover_card:
			hover_card = hit
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in range(Roster.CHARS.size()):
			if card_at(i).has_point(event.position):
				pick_char(i)
				return

func caption(x: float, y: float, value: String, height: int, tint := Color.WHITE) -> void:
	draw_string(face, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, height, tint)

func plate(x: float, y: float, w: float, h: float, tint: Color) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w - 10, y + h), Vector2(x, y + h)]), tint)

func wrap_text(text: String, max_chars: int) -> Array:
	var lines: Array = []
	var current := ""
	for word in text.split(" "):
		if current.is_empty():
			current = word
		elif current.length() + word.length() + 1 <= max_chars:
			current += " " + word
		else:
			lines.append(current)
			current = word
	if not current.is_empty():
		lines.append(current)
	return lines

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	# Hintergrund mit Neon-Akzenten
	draw_rect(Rect2(0, 0, w, h), Color("#0a0e1a"))
	draw_rect(Rect2(0, 0, w, 6), TEAL)
	draw_rect(Rect2(0, h - 6, w, 6), PINK)
	for i in range(14):
		var x: float = fmod(float(i) * 173.0 + 40.0, w)
		draw_line(Vector2(x, 0), Vector2(x - 180, h), Color(0.4, 0.96, 0.86, 0.035), 2.0)
	var pink_tone := Color(1.0, 0.4, 0.54, 0.16)
	var teal_tone := Color(0.41, 0.96, 0.86, 0.12)
	draw_polygon(PackedVector2Array([Vector2(w - 420, 0), Vector2(w, 0), Vector2(w, 210), Vector2(w - 240, 210)]), PackedColorArray([pink_tone, pink_tone, pink_tone, pink_tone]))
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(330, 0), Vector2(120, 170), Vector2(0, 170)]), PackedColorArray([teal_tone, teal_tone, teal_tone, teal_tone]))
	caption(80, 92, "NEON BREAKERS", 64, Color.WHITE)
	caption(84, 128, "12-KÄMPFER-ANIME-MELEE-BATTLE-ROYALE  ·  GODOT-PROTOTYP", 16, TEAL)
	caption(84, 154, "Enter = Royale · L = Lab · H = Hosten · C = Join · M = Musik · Esc = Beenden", 13, MUTED)
	# Profil (Meta-Progression & Kosmetik)
	var stats: Dictionary = profile.stats()
	plate(w - 438, 84, 364, 104, Color("#121a2eee"))
	caption(w - 424, 108, "PROFIL", 14, GOLD)
	caption(w - 424, 128, "Matches %d · Siege %d (%.0f%%) · Top 3 %d" % [int(stats.matches), int(stats.wins), profile.win_rate(), int(stats.top3)], 11, Color.WHITE)
	caption(w - 424, 146, "K.O.s %d · Schaden %d · Beste Platzierung %d" % [int(stats.kos), int(stats.damage), int(stats.best_place)], 11, MUTED)
	var sel: String = profile.last_char()
	caption(w - 424, 166, "GEWÄHLT: %s · %s · LV %d" % [sel.to_upper(), profile.palette_name(sel, profile.palette_index(sel)), profile.level_of(sel)], 11, TEAL)
	if host_status != "":
		caption(w - 424, 183, host_status, 10, PINK)
	elif get_node_or_null("/root/Net") != null and get_node("/root/Net").is_host:
		caption(w - 424, 183, "HOST AKTIV — PORT 7777", 10, GOLD)
	# Kämpfer-Karten
	var card_w := (w - 160.0 - 4 * 14.0) / 5.0
	for i in range(Roster.CHARS.size()):
		var key: String = Roster.CHARS[i]
		var data: Dictionary = Roster.CHARACTERS[key]
		var tint: Color = profile.color(key)
		var x := 80.0 + i * (card_w + 14.0)
		var y := 190.0
		var rect := Rect2(x, y, card_w, 296.0)
		draw_rect(rect, Color("#141a2e"))
		draw_rect(Rect2(x, y, card_w, 5), tint)
		draw_rect(Rect2(x, y, 14, 5), Color.WHITE)
		if i == hover_card and key != sel:
			draw_rect(rect, Color(tint.r, tint.g, tint.b, 0.10))
			draw_rect(rect, tint, false, 2.0)
		if key == sel:
			draw_rect(rect, GOLD, false, 2.0)
			caption(x + 14, y + 293, "GEWÄHLT — KLICK = PALETTE", 9, GOLD)
		caption(x + 14, y + 36, String(data.name).to_upper(), 26, tint)
		caption(x + card_w - 62, y + 36, "LV %d" % profile.level_of(key), 11, GOLD)
		caption(x + 14, y + 55, String(data.title), 12, Color.WHITE)
		caption(x + 14, y + 72, String(data.role), 11, MUTED)
		caption(x + 14, y + 88, "PALETTE: " + profile.palette_name(key, profile.palette_index(key)), 9, tint)
		caption(x + 14, y + 100, "PASSIV: " + String(data.passive).to_upper(), 11, GOLD)
		var py := y + 116.0
		for line in wrap_text(String(data.passive_desc), 30):
			caption(x + 14, py, String(line), 10, MUTED)
			py += 13.0
		py = y + 160.0
		caption(x + 14, py, "SPECIALS", 11, tint)
		py += 16.0
		for spec in data.specials:
			caption(x + 14, py, "• %s  (%d Flow)" % [String(spec.name), int(spec.cost)], 11, Color.WHITE)
			py += 14.0
			for line in wrap_text(String(spec.desc), 34):
				caption(x + 24, py, String(line), 9, MUTED)
				py += 11.5
			py += 3.0
		caption(x + 14, y + 280, "OVERDRIVE: " + String(data.overdrive.name).to_upper(), 10, GOLD)
	# Modus-Infos
	plate(80, 498, w - 160, 0.1, Color(0, 0, 0, 0))
	caption(80, 498, "BATTLE ROYALE: Solo (12) · Duos (6x2) · Trios (4x3) — Glitch-Storm, Loot-Waffen, Map-Buffs, Wiederbelebung, Blutrausch & Bounty-Jackpot", 12, MUTED)
	caption(80, 600, "Royale: WASD · Shift Dash · J/K/I Light/Heavy/Launcher · 1/2/3 Specials · L Block/Parry · T Relay · E/G/P · R · Esc Menü", 12, MUTED)
	caption(80, 622, "Lab: WASD · J/K/I · 1/2/3 Specials · L Block/Parry · E Aufheben · O Weapon Break · P Overdrive · F1 Hilfe · F2 Zuschauen · T Modus · R Reset", 12, MUTED)
	# Loot-Legende
	caption(80, 646, "Waffen: " + "  ·  ".join(Roster.WEAPON_ORDER.map(func(k: String) -> String: return String(Roster.WEAPONS[k].short))) + "     Buffs: Adrenalin · Ghost Steps · Iron Skin · Magnet-Aura", 12, GOLD)
	caption(80, 670, "Klick auf eine Karte: Kämpfer wählen · erneut klicken: Neon-Palette · Tasten 1-5 Schnellwahl", 11, MUTED)
