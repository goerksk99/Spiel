extends Control

# NEON BREAKERS – Startmenü (Launcher)
# Einstieg in Battle Royale (royale.tscn) und Combat Lab (lab.tscn).

const Roster = preload("res://roster.gd")
const INK := Color("#121624")
const TEAL := Color("#69f6db")
const PINK := Color("#ff668a")
const GOLD := Color("#ffca65")
const MUTED := Color("#becbda")
var face := SystemFont.new()
var hover := ""
var hover_rect := Rect2()
var menu_buttons: Array = []

func _ready() -> void:
	face.font_names = PackedStringArray(["DejaVu Sans"])
	face.font_weight = 700
	var royale_btn := Button.new()
	royale_btn.text = "BATTLE ROYALE  —  KUROGANE JUNCTION  (12 Kämpfer)"
	royale_btn.position = Vector2(80, 516)
	royale_btn.size = Vector2(470, 54)
	royale_btn.add_theme_font_size_override("font_size", 17)
	royale_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://royale.tscn"))
	add_child(royale_btn)
	menu_buttons.append(royale_btn)
	var lab_btn := Button.new()
	lab_btn.text = "COMBAT LAB  —  TRAINING & TESTS"
	lab_btn.position = Vector2(570, 516)
	lab_btn.size = Vector2(250, 54)
	lab_btn.add_theme_font_size_override("font_size", 15)
	lab_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://lab.tscn"))
	add_child(lab_btn)
	menu_buttons.append(lab_btn)
	var quit_btn := Button.new()
	quit_btn.text = "BEENDEN"
	quit_btn.position = Vector2(840, 516)
	quit_btn.size = Vector2(180, 54)
	quit_btn.add_theme_font_size_override("font_size", 15)
	quit_btn.pressed.connect(func() -> void: get_tree().quit())
	add_child(quit_btn)
	menu_buttons.append(quit_btn)
	royale_btn.grab_focus()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_ENTER, KEY_KP_ENTER:
			get_tree().change_scene_to_file("res://royale.tscn")
		KEY_L:
			get_tree().change_scene_to_file("res://lab.tscn")
		KEY_ESCAPE:
			get_tree().quit()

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
	caption(84, 154, "Wähle unten deinen Modus.  Enter = Battle Royale   L = Combat Lab   Esc = Beenden", 13, MUTED)
	# Kämpfer-Karten
	var card_w := (w - 160.0 - 4 * 14.0) / 5.0
	for i in range(Roster.CHARS.size()):
		var key: String = Roster.CHARS[i]
		var data: Dictionary = Roster.CHARACTERS[key]
		var tint := Color(data.color)
		var x := 80.0 + i * (card_w + 14.0)
		var y := 190.0
		var rect := Rect2(x, y, card_w, 296.0)
		draw_rect(rect, Color("#141a2e"))
		draw_rect(Rect2(x, y, card_w, 5), tint)
		draw_rect(Rect2(x, y, 14, 5), Color.WHITE)
		caption(x + 14, y + 36, String(data.name).to_upper(), 26, tint)
		caption(x + 14, y + 55, String(data.title), 12, Color.WHITE)
		caption(x + 14, y + 72, String(data.role), 11, MUTED)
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
	caption(80, 600, "Steuerung Royale: WASD bewegen · Shift Dash · J/K/I Light/Heavy/Launcher · 1/2/3 Specials · L Block/Parry · T Relay · E Aufheben · G Schildwurf · P Overdrive · R Neustart · Pfeiltasten Kamera", 12, MUTED)
	caption(80, 622, "Steuerung Lab: WASD · J/K/I · 1/2/3 Specials · L Block/Parry · E Aufheben · O Weapon Break · P Overdrive · F1 Hilfe · F2 Zuschauen · T Modus · R Reset", 12, MUTED)
	# Loot-Legende
	caption(80, 650, "Waffen: " + "  ·  ".join(Roster.WEAPON_ORDER.map(func(k: String) -> String: return String(Roster.WEAPONS[k].short))) + "     Buffs: Adrenalin · Ghost Steps · Iron Skin · Magnet-Aura", 12, GOLD)
