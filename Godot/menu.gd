extends Control

# NEON BREAKERS – Hauptmenü im "Hero Spotlight"-Layout (Cyber-Noir-Farbschema).
# Links: dunkles, angeschrägtes Panel mit Logo + vertikalen Menü-Buttons.
# Rechts: 3D-Arena "Kurogane Grove" (Showcase-Modus von royale.gd) mit dem
# aktuell gewählten VRoid-Kämpfer in großer Idle-Pose.
# Unten Mitte: Charakter-Auswahlleiste (5 Porträts) + Infozeile.
# Oben rechts: kompaktes Profil-Badge. Steuerungshilfe über F1.

const Roster = preload("res://roster.gd")
const ProfileScript = preload("res://profile.gd")
const Ui = preload("res://ui_theme.gd")
const RoyaleScript = preload("res://royale.gd")

const BG := Ui.BG
const PANEL := Ui.PANEL
const PANEL_HI := Ui.PANEL_HI
const BORDER := Ui.BORDER
const BORDER_HI := Ui.BORDER_HI
const TEXT := Ui.TEXT
const MUTED := Ui.MUTED
const CYAN := Ui.CYAN
const CYAN_HI := Ui.CYAN_HI
const CYAN_DARK := Ui.CYAN_DARK
const GOLD := Ui.GOLD
const CRIMSON := Ui.CRIMSON
const TRACK := Ui.TRACK

const ITEMS := [
	{"id": "royale", "label": "BATTLE ROYALE", "sub": "SOLO / DUO / TRIO"},
	{"id": "lab", "label": "COMBAT LAB", "sub": ""},
	{"id": "trainer", "label": "KOMBO-TRAINER", "sub": ""},
	{"id": "lobby", "label": "ONLINE LOBBY", "sub": ""},
	{"id": "fighters", "label": "KÄMPFER", "sub": ""},
	{"id": "settings", "label": "EINSTELLUNGEN", "sub": ""},
	{"id": "quit", "label": "BEENDEN", "sub": ""}
]
const SETTINGS := [
	{"id": "music", "label": "MUSIK"}, {"id": "sfx", "label": "SOUNDEFFEKTE"},
	{"id": "full", "label": "VOLLBILD"}, {"id": "msaa", "label": "KANTENGLÄTTUNG"},
	{"id": "detail", "label": "HOHE GRAFIKDETAILS"}, {"id": "scale", "label": "RENDERAUFLÖSUNG"},
	{"id": "fps", "label": "FPS-ANZEIGE"}, {"id": "bench", "label": "LEISTUNGSTEST (25 s)"},
	{"id": "help", "label": "STEUERUNG / HILFE"}
]
const PORTRAITS := {
	"Kai": preload("res://art/portraits/kai_bust.png"),
	"Mora": preload("res://art/portraits/mora_bust.png"),
	"Yuna": preload("res://art/portraits/yuna_bust.png"),
	"Jinx": preload("res://art/portraits/jinx_bust.png"),
	"Ren": preload("res://art/portraits/ren_bust.png")
}

const BTN_X := 56.0
const BTN_W := 238.0
const BTN_SKEW := 8.0
const BTN_Y0 := 212.0
const BTN_GAP := 9.0
const TILE_W := 88.0
const TILE_H := 92.0
const TILE_GAP := 6.0

var face := SystemFont.new()
var profile = ProfileScript.new()
var audio = null
var showcase = null
var host_status := ""
var lobby_open := false
var details_open := false
var settings_open := false
var help_open := false
var focus_item := 0
var hover_item := -1
var hover_tile := -1
var hover_arrow := 0
var hover_row := -1
var drag_row := -1                # Lautstärkeregler, der gerade gezogen wird
var unmute := [0.7, 0.8]          # Lautstärken vor dem Stummschalten mit M
var address := LineEdit.new()
var own_ip := ""

func _ready() -> void:
	face.font_names = PackedStringArray(["DejaVu Sans"])
	face.font_weight = 700
	mouse_filter = Control.MOUSE_FILTER_STOP
	# 3D-Bühne (Arena + Spotlight-Kämpfer) als Hintergrund
	showcase = RoyaleScript.new()
	showcase.showcase = true
	showcase.name = "Showcase"
	add_child(showcase)
	audio = get_node_or_null("/root/Audio")
	address.text = String(profile.data.last_ip)
	address.placeholder_text = "IP des Hosts"
	address.max_length = 64
	address.visible = false
	address.add_theme_font_size_override("font_size", 14)
	address.text_submitted.connect(func(_text: String) -> void: start_join())
	add_child(address)
	for ip in IP.get_local_addresses():
		if own_ip == "" and (ip.begins_with("192.168.") or ip.begins_with("10.")):
			own_ip = ip
	mouse_exited.connect(_on_mouse_exited)
	_refresh_showcase()

func _process(_delta: float) -> void:
	address.visible = lobby_open and not help_open
	if address.visible:
		var ar := lobby_row_rect(1)
		address.position = ar.position
		address.size = ar.size
	queue_redraw()

func _on_mouse_exited() -> void:
	hover_item = -1
	hover_tile = -1
	hover_arrow = 0
	hover_row = -1

func _refresh_showcase() -> void:
	if showcase != null and is_instance_valid(showcase):
		showcase.set_showcase_character(profile.last_char())

func cur_index() -> int:
	return maxi(0, Roster.CHARS.find(profile.last_char()))

# ------------------------------------------------------------------ Aktionen

func activate(i: int) -> void:
	if i < 0 or i >= ITEMS.size():
		return
	_ui_sound("ui_ok")
	match String(ITEMS[i].id):
		"royale":
			get_tree().change_scene_to_file("res://royale.tscn")
		"lab":
			get_tree().change_scene_to_file("res://lab.tscn")
		"trainer":
			RoyaleScript.training_request = true
			get_tree().change_scene_to_file("res://royale.tscn")
		"lobby":
			lobby_open = not lobby_open
			details_open = false
			settings_open = false
		"fighters":
			details_open = not details_open
			lobby_open = false
			settings_open = false
		"settings":
			settings_open = not settings_open
			lobby_open = false
			details_open = false
		"quit":
			get_tree().quit()

func _ui_sound(key: String) -> void:
	if audio != null:
		audio.play_sfx(key)

func item_index(id: String) -> int:
	for i in range(ITEMS.size()):
		if String(ITEMS[i].id) == id:
			return i
	return -1

func close_overlays() -> void:
	_ui_sound("ui_back")
	address.release_focus()
	lobby_open = false
	details_open = false
	settings_open = false
	help_open = false

func pick_char(index: int, allow_palette_toggle := true) -> void:
	if index < 0 or index >= Roster.CHARS.size():
		return
	var key: String = Roster.CHARS[index]
	if allow_palette_toggle and profile.last_char() == key:
		profile.cycle_palette(key)
	else:
		profile.select_char(key)
	_ui_sound("ui_move")
	_refresh_showcase()

func step_char(dir: int) -> void:
	var idx := (cur_index() + dir + Roster.CHARS.size()) % Roster.CHARS.size()
	pick_char(idx, false)

func cycle_palette() -> void:
	profile.cycle_palette(profile.last_char())
	_refresh_showcase()

func start_host() -> void:
	var net = get_node_or_null("/root/Net")
	if net == null or not net.host_game(7777):
		host_status = "HOST FEHLER — Port 7777 belegt?"
		return
	host_status = ""
	get_tree().change_scene_to_file("res://royale.tscn")

func start_join() -> void:
	var net = get_node_or_null("/root/Net")
	var parts := address.text.strip_edges().split(":")
	var ip := String(parts[0]) if parts[0] != "" else "127.0.0.1"
	var port := int(parts[1]) if parts.size() == 2 and parts[1].is_valid_int() else 7777
	profile.data.last_ip = ip if port == 7777 else "%s:%d" % [ip, port]
	profile.save()
	if net == null or not net.join_game(ip, port):
		host_status = "JOIN FEHLER — Host nicht erreichbar?"
		return
	host_status = ""
	get_tree().change_scene_to_file("res://royale.tscn")

func setting_text(row: int) -> String:
	match String(SETTINGS[row].id):
		"music": return "%d %%" % int(round(float(profile.data.music_vol) * 100.0))
		"sfx": return "%d %%" % int(round(float(profile.data.sfx_vol) * 100.0))
		"scale": return "%d %%  ›" % int(round(ProfileScript.SCALES[int(profile.data.scale)] * 100.0))
		"bench": return "START  ›"
		"help": return "F1  ›"
	return "AN" if setting_value(row) else "AUS"

func setting_value(row: int) -> bool:
	match String(SETTINGS[row].id):
		"music": return float(profile.data.music_vol) > 0.0
		"sfx": return float(profile.data.sfx_vol) > 0.0
		"full": return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		"msaa": return int(profile.data.msaa) > 0
		"detail": return int(profile.data.detail) > 0
		"fps": return int(profile.data.fps) > 0
	return false

func toggle_setting(row: int) -> void:
	_ui_sound("ui_ok")
	match String(SETTINGS[row].id):
		"full":
			if DisplayServer.get_name() != "headless":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if setting_value(row) else DisplayServer.WINDOW_MODE_FULLSCREEN)
		"msaa":
			profile.data.msaa = 1 - int(profile.data.msaa)
		"detail":
			profile.data.detail = 0 if int(profile.data.detail) > 0 else 1
			showcase.rebuild_arena(int(profile.data.detail))
		"scale":
			profile.data.scale = (int(profile.data.scale) + 1) % ProfileScript.SCALES.size()
		"fps":
			profile.data.fps = 1 - int(profile.data.fps)
		"bench":
			RoyaleScript.bench_request = true
			get_tree().change_scene_to_file("res://royale.tscn")
			return
		"help":
			settings_open = false
			help_open = true
			return
	ProfileScript.apply_graphics(get_tree().root, profile.data)
	profile.save()

# Lautstärke 0..1 setzen; gespeichert wird beim Loslassen
func set_volume(row: int, value: float) -> void:
	value = snappedf(clampf(value, 0.0, 1.0), 0.05)
	if String(SETTINGS[row].id) == "music":
		profile.data.music_vol = value
		if audio != null:
			audio.set_music_volume(value)
	else:
		profile.data.sfx_vol = value
		if audio != null:
			audio.set_sfx_volume(value)

func toggle_mute() -> void:
	var loud: bool = float(profile.data.music_vol) > 0.0 or float(profile.data.sfx_vol) > 0.0
	if loud:
		unmute = [float(profile.data.music_vol), float(profile.data.sfx_vol)]
	set_volume(0, 0.0 if loud else unmute[0])
	set_volume(1, 0.0 if loud else unmute[1])
	profile.save()

func slider_rect(row: int) -> Rect2:
	var rr := settings_row_rect(row)
	return Rect2(rr.position.x + 146.0, rr.position.y + 13.0, 116.0, 8.0)

func _drag_volume(at: Vector2) -> void:
	var sr := slider_rect(drag_row)
	set_volume(drag_row, (at.x - sr.position.x) / sr.size.x)

# ------------------------------------------------------------------ Geometrie

func panel_top_x() -> float:
	return size.x * 0.342

func panel_bottom_x() -> float:
	return size.x * 0.280

func button_height(i: int) -> float:
	if i == 0:
		return 58.0
	if i == 1:
		return 44.0
	return 42.0

func button_rect(i: int) -> Rect2:
	var y := BTN_Y0
	for k in range(i):
		y += button_height(k) + BTN_GAP
	return Rect2(BTN_X, y, BTN_W, button_height(i))

func item_at(pos: Vector2) -> int:
	for i in range(ITEMS.size()):
		var r := button_rect(i)
		if Geometry2D.is_point_in_polygon(pos, Ui.quad(r.position.x, r.position.y, r.size.x, r.size.y, BTN_SKEW)):
			return i
	return -1

func strip_x0() -> float:
	return panel_bottom_x() + 54.0

func tile_y() -> float:
	return size.y - 142.0

func tile_rect(i: int) -> Rect2:
	return Rect2(strip_x0() + float(i) * (TILE_W + TILE_GAP), tile_y(), TILE_W, TILE_H)

func arrow_left_rect() -> Rect2:
	return Rect2(strip_x0() - 38.0, tile_y() + 26.0, 28.0, 42.0)

func arrow_right_rect() -> Rect2:
	return Rect2(strip_x0() + 5.0 * TILE_W + 4.0 * TILE_GAP + 10.0, tile_y() + 26.0, 28.0, 42.0)

func tile_at(pos: Vector2) -> int:
	for i in range(Roster.CHARS.size()):
		if tile_rect(i).grow(2.0).has_point(pos):
			return i
	return -1

func badge_rect() -> Rect2:
	return Rect2(size.x - 306.0, 22.0, 280.0, 68.0)

func lobby_rect() -> Rect2:
	var b := button_rect(item_index("lobby"))
	return Rect2(BTN_X + BTN_W + 20.0, b.position.y - 6.0, 300.0, 176.0)

# 0 = Hosten, 1 = Adressfeld, 2 = Beitreten
func lobby_row_rect(row: int) -> Rect2:
	var r := lobby_rect()
	return Rect2(r.position.x + 10.0, r.position.y + 34.0 + float(row) * 38.0, r.size.x - 20.0, 34.0)

func details_rect() -> Rect2:
	return Rect2(size.x - 394.0, 100.0, 370.0, 432.0)

func details_palette_rect() -> Rect2:
	var r := details_rect()
	return Rect2(r.position.x + 14.0, r.position.y + 62.0, r.size.x - 28.0, 26.0)

func settings_rect() -> Rect2:
	return Rect2(size.x - 372.0, 104.0, 346.0, 46.0 + SETTINGS.size() * 39.0 + 8.0)

func settings_row_rect(row: int) -> Rect2:
	var r := settings_rect()
	return Rect2(r.position.x + 14.0, r.position.y + 46.0 + float(row) * 39.0, r.size.x - 28.0, 34.0)

func help_rect() -> Rect2:
	return Rect2(size.x * 0.5 - 450.0, size.y * 0.5 - 265.0, 900.0, 530.0)

# ------------------------------------------------------------------ Eingabe

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_F1:
			help_open = not help_open
			if help_open:
				lobby_open = false
				details_open = false
				settings_open = false
		KEY_ESCAPE:
			if help_open or details_open or settings_open or lobby_open:
				close_overlays()
			else:
				get_tree().quit()
		KEY_UP, KEY_W:
			if not help_open:
				focus_item = (focus_item - 1 + ITEMS.size()) % ITEMS.size()
		KEY_DOWN, KEY_S:
			if not help_open:
				focus_item = (focus_item + 1) % ITEMS.size()
		KEY_LEFT, KEY_A:
			if not help_open:
				step_char(-1)
		KEY_RIGHT, KEY_D:
			if not help_open:
				step_char(1)
		KEY_ENTER, KEY_KP_ENTER:
			if help_open:
				help_open = false
			else:
				activate(focus_item)
		KEY_L:
			if not help_open:
				activate(item_index("lab"))
		KEY_T:
			if not help_open:
				activate(item_index("trainer"))
		KEY_H:
			if not help_open:
				start_host()
		KEY_C:
			if not help_open:
				start_join()
		KEY_M:
			toggle_mute()
		KEY_P:
			if not help_open:
				cycle_palette()
		KEY_K:
			if not help_open:
				activate(item_index("fighters"))
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			if not help_open:
				pick_char(int(event.physical_keycode - KEY_1))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var pos: Vector2 = event.position
		if drag_row >= 0:
			_drag_volume(pos)
			return
		var before := hover_item
		hover_item = -1 if help_open else item_at(pos)
		if hover_item >= 0 and hover_item != before:
			_ui_sound("ui_move")
		hover_tile = -1 if help_open else tile_at(pos)
		hover_arrow = 0
		if not help_open:
			if arrow_left_rect().has_point(pos):
				hover_arrow = -1
			elif arrow_right_rect().has_point(pos):
				hover_arrow = 1
		hover_row = -1
		if lobby_open:
			for row in [0, 2]:
				if lobby_row_rect(row).has_point(pos):
					hover_row = row
		elif settings_open:
			for row in range(SETTINGS.size()):
				if settings_row_rect(row).has_point(pos):
					hover_row = row
		elif details_open and details_palette_rect().has_point(pos):
			hover_row = 0
	elif event is InputEventMouseButton and not event.pressed and drag_row >= 0:
		drag_row = -1
		profile.save()
		_ui_sound("ui_ok")      # Hörprobe der neuen Lautstärke
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var pos2: Vector2 = event.position
		if help_open:
			help_open = false
			return
		if lobby_open:
			for row in [0, 2]:
				if lobby_row_rect(row).has_point(pos2):
					if row == 0:
						start_host()
					else:
						start_join()
					return
			if not lobby_rect().has_point(pos2) and item_at(pos2) != item_index("lobby"):
				lobby_open = false
		if settings_open:
			for row in range(SETTINGS.size()):
				if settings_row_rect(row).has_point(pos2):
					if row < 2:
						drag_row = row
						_drag_volume(pos2)
					else:
						toggle_setting(row)
					return
			if not settings_rect().has_point(pos2):
				settings_open = false
		if details_open:
			if details_palette_rect().has_point(pos2):
				cycle_palette()
				return
			if not details_rect().has_point(pos2):
				details_open = false
		var it := item_at(pos2)
		if it >= 0:
			focus_item = it
			activate(it)
			return
		if details_open or settings_open or lobby_open:
			return
		if arrow_left_rect().has_point(pos2):
			step_char(-1)
			return
		if arrow_right_rect().has_point(pos2):
			step_char(1)
			return
		var t := tile_at(pos2)
		if t >= 0:
			pick_char(t)

# ------------------------------------------------------------------ Zeichen-Helfer

func caption(x: float, y: float, value: String, height: int, tint := TEXT, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(face, Vector2(x, y), value, align, width, maxi(height, 11), tint)

func text_w(value: String, height: int) -> float:
	return face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(height, 11)).x

func wrap_px(text: String, font_size: int, max_width: float) -> Array:
	var lines: Array = []
	var current := ""
	for word in text.split(" "):
		var candidate := word if current == "" else current + " " + word
		if current == "" or text_w(candidate, font_size) <= max_width:
			current = candidate
		else:
			lines.append(current)
			current = word
	if current != "":
		lines.append(current)
	return lines

func grad_quad(pts: PackedVector2Array, top: Color, bottom: Color) -> void:
	draw_polygon(pts, PackedColorArray([top, top, bottom, bottom]))

func outline_text(x: float, y: float, value: String, height: int, tint: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT, shadow := 1.5) -> void:
	caption(x + shadow, y + shadow, value, height, Color(0.0, 0.0, 0.0, 0.55 * tint.a), width, align)
	caption(x, y, value, height, tint, width, align)

func panel_box(r: Rect2, accent := BORDER, fill := PANEL, fill_alpha := 0.92, accent_alpha := 0.9) -> void:
	draw_rect(Rect2(r.position + Vector2(4.0, 5.0), r.size), Color(0.0, 0.0, 0.0, 0.32))
	draw_rect(r, Ui.a(fill, fill_alpha))
	if accent_alpha > 0.0:
		draw_rect(r, Ui.a(accent, accent_alpha), false, 1.0)

# ------------------------------------------------------------------ Zeichnen

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	# Dezente Verläufe über der 3D-Bühne für Lesbarkeit (unten Char-Leiste, oben Badge)
	draw_polygon(PackedVector2Array([Vector2(0, h - 190.0), Vector2(w, h - 190.0), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([Ui.a(BG, 0.0), Ui.a(BG, 0.0), Ui.a(BG, 0.66), Ui.a(BG, 0.66)]))
	draw_polygon(PackedVector2Array([Vector2(w * 0.5, 0), Vector2(w, 0), Vector2(w, 110.0), Vector2(w * 0.5, 110.0)]),
		PackedColorArray([Ui.a(BG, 0.0), Ui.a(BG, 0.42), Ui.a(BG, 0.0), Ui.a(BG, 0.0)]))
	# --- Links: dunkles, angeschrägtes Panel
	var pt := panel_top_x()
	var pb := panel_bottom_x()
	# weicher Schattenwurf an der Kante
	for k in range(5):
		var off := 8.0 + float(k) * 10.0
		draw_polygon(PackedVector2Array([Vector2(pt + off, 0), Vector2(pt + off + 12.0, 0), Vector2(pb + off + 12.0, h), Vector2(pb + off, h)]), PackedColorArray([Ui.a(BG, 0.16), Ui.a(BG, 0.16), Ui.a(BG, 0.16), Ui.a(BG, 0.16)]))
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(pt, 0), Vector2(pb, h), Vector2(0, h)]),
		PackedColorArray([Ui.a(BG, 0.90), Ui.a(BG, 0.88), Ui.a(BG, 0.88), Ui.a(BG, 0.90)]))
	# Panel-Kante: Cyan-Linie + feine Parallellinie
	draw_line(Vector2(pt, 0), Vector2(pb, h), Ui.a(CYAN, 0.45), 2.0, true)
	draw_line(Vector2(pt - 10.0, 0), Vector2(pb - 10.0, h), Ui.a(CYAN, 0.12), 1.0, true)
	draw_line(Vector2(pt + 9.0, 0), Vector2(pb + 9.0, h), Ui.a(TEXT, 0.07), 1.0, true)
	_draw_logo()
	_draw_menu_buttons()
	_draw_badge()
	_draw_strip()
	if lobby_open:
		_draw_lobby()
	if details_open:
		_draw_details()
	if settings_open:
		_draw_settings()
	if help_open:
		_draw_help()

func _draw_logo() -> void:
	var x := 70.0
	# Sanfter Cyan-Schimmer hinter dem Logo
	for i in range(4):
		var g := 26.0 - float(i) * 5.0
		draw_polygon(PackedVector2Array([Vector2(x - 14.0, 76.0 - g * 0.2), Vector2(x + 182.0, 76.0 - g * 0.2), Vector2(x + 174.0, 170.0 + g * 0.3), Vector2(x - 14.0, 170.0 + g * 0.3)]),
			PackedColorArray([Ui.a(CYAN, 0.03), Ui.a(CYAN, 0.03), Ui.a(CYAN, 0.0), Ui.a(CYAN, 0.0)]))
	# "NEON" – leicht schräg wirkend, cyan-getönt
	var neon_col := Color("#9FE3EC")
	caption(x + 2.0, 110.0, "NEON", 38, Color(0.0, 0.0, 0.0, 0.5))
	caption(x + 1.0, 109.0, "NEON", 38, Ui.a(CYAN, 0.55))
	caption(x, 108.0, "NEON", 38, neon_col)
	# "BREAKERS" – groß, off-white mit dezentem Schimmer
	var bw := text_w("BREAKERS", 50)
	caption(x + 2.0, 160.0, "BREAKERS", 50, Color(0.0, 0.0, 0.0, 0.55))
	for k in range(3):
		caption(x, 158.0 + float(k), "BREAKERS", 50, Ui.a(CYAN, 0.10))
	caption(x, 158.0, "BREAKERS", 50, TEXT)
	# Unterstrich mit sanftem Cyan-Glow (kein Überstrahlen)
	draw_rect(Rect2(x, 169.0, bw, 6.0), Ui.a(CYAN, 0.14))
	draw_rect(Rect2(x, 171.0, bw, 2.0), Ui.a(CYAN_HI, 0.85))
	draw_rect(Rect2(x + bw * 0.55, 171.0, bw * 0.45, 2.0), Ui.a(TEXT, 0.35))
	# Untertitel
	caption(x, 192.0, "12-SPIELER ANIME MELEE ROYALE", 11, MUTED)

func _draw_menu_buttons() -> void:
	var active_idx := hover_item if hover_item >= 0 else focus_item
	for i in range(ITEMS.size()):
		var r := button_rect(i)
		var pts := Ui.quad(r.position.x, r.position.y, r.size.x, r.size.y, BTN_SKEW)
		var active: bool = i == active_idx
		var id: String = String(ITEMS[i].id)
		# Schatten
		var shadow := PackedVector2Array(pts)
		for k in range(shadow.size()):
			shadow[k] += Vector2(3.0, 4.0)
		draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.34))
		if id == "royale":
			# Dominanter Cyan-CTA mit Verlauf
			if active:
				var glow := Ui.quad(r.position.x - 4.0, r.position.y - 4.0, r.size.x + 8.0, r.size.y + 8.0, BTN_SKEW)
				draw_colored_polygon(glow, Ui.a(CYAN, 0.20))
			grad_quad(pts, CYAN.lightened(0.16) if active else CYAN.lightened(0.05), CYAN_DARK.lightened(0.06) if active else CYAN_DARK)
			# diagonales Highlight
			draw_colored_polygon(PackedVector2Array([Vector2(r.position.x + 120.0, r.position.y), Vector2(r.position.x + 170.0, r.position.y), Vector2(r.position.x + 130.0, r.position.y + r.size.y), Vector2(r.position.x + 80.0, r.position.y + r.size.y)]), Color(1, 1, 1, 0.06))
			draw_polyline(Ui.closed(pts), Ui.a(CYAN_HI.lightened(0.25) if active else CYAN_HI, 0.95), 2.0 if active else 1.5, true)
			outline_text(r.position.x + 26.0, r.position.y + 27.0, String(ITEMS[i].label), 19, Color.WHITE)
			caption(r.position.x + 27.0, r.position.y + 46.0, String(ITEMS[i].sub), 9, Color(1, 1, 1, 0.82))
		elif id == "lab":
			# Gold-Akzentbutton
			if active:
				var glow2 := Ui.quad(r.position.x - 3.0, r.position.y - 3.0, r.size.x + 6.0, r.size.y + 6.0, BTN_SKEW)
				draw_colored_polygon(glow2, Ui.a(GOLD, 0.14))
			grad_quad(pts, Ui.a(PANEL_HI.lightened(0.06) if active else PANEL_HI, 0.94), Ui.a(Color("#241D12"), 0.94))
			draw_polyline(Ui.closed(pts), Ui.a(GOLD.lightened(0.2) if active else GOLD, 0.95), 2.0 if active else 1.5, true)
			# goldene linke Akzentkante
			draw_colored_polygon(PackedVector2Array([Vector2(r.position.x + BTN_SKEW, r.position.y), Vector2(r.position.x + BTN_SKEW + 5.0, r.position.y), Vector2(r.position.x + 5.0, r.position.y + r.size.y), Vector2(r.position.x, r.position.y + r.size.y)]), GOLD)
			outline_text(r.position.x + 28.0, r.position.y + r.size.y * 0.5 + 6.0, String(ITEMS[i].label), 16, TEXT)
		else:
			var top_col := PANEL_HI.lightened(0.05) if active else PANEL_HI
			var bot_col := Color("#10141D") if active else PANEL
			grad_quad(pts, Ui.a(top_col, 0.94), Ui.a(bot_col, 0.94))
			draw_colored_polygon(PackedVector2Array([Vector2(r.position.x + BTN_SKEW, r.position.y), Vector2(r.position.x + BTN_SKEW + 4.0, r.position.y), Vector2(r.position.x + 4.0, r.position.y + r.size.y), Vector2(r.position.x, r.position.y + r.size.y)]), CYAN_HI if active else Ui.a(BORDER_HI, 0.9))
			draw_polyline(Ui.closed(pts), CYAN_HI if active else Ui.a(BORDER, 1.0), 1.6 if active else 1.0, true)
			# dezente obere Lichtkante
			draw_line(Vector2(r.position.x + BTN_SKEW + 6.0, r.position.y + 1.5), Vector2(r.position.x + r.size.x - 6.0, r.position.y + 1.5), Color(1, 1, 1, 0.07), 1.0)
			outline_text(r.position.x + 28.0, r.position.y + r.size.y * 0.5 + 6.0, String(ITEMS[i].label), 16, TEXT if active else Color("#D5DCEA"))
		# Aufgeklapptes Overlay: kleiner Indikatorpunkt
		if (id == "lobby" and lobby_open) or (id == "fighters" and details_open) or (id == "settings" and settings_open):
			draw_circle(Vector2(r.position.x + r.size.x - 24.0, r.position.y + r.size.y * 0.5), 3.5, CYAN_HI)

func _draw_badge() -> void:
	var r := badge_rect()
	panel_box(r, BORDER, PANEL, 0.88)
	# Icon-Kästchen mit Personen-Silhouette
	var icon := Rect2(r.position.x + 10.0, r.position.y + 10.0, 44.0, 44.0)
	draw_rect(icon, Ui.a(PANEL_HI, 0.95))
	draw_rect(icon, Ui.a(BORDER, 1.0), false, 1.0)
	var icx := icon.position.x + 22.0
	var icy := icon.position.y + 22.0
	draw_circle(Vector2(icx, icy - 7.0), 6.0, MUTED)
	draw_polygon(PackedVector2Array([Vector2(icx - 12.0, icy + 13.0), Vector2(icx - 10.0, icy + 5.0), Vector2(icx, icy + 2.0), Vector2(icx + 10.0, icy + 5.0), Vector2(icx + 12.0, icy + 13.0)]), PackedColorArray([MUTED, MUTED, MUTED, MUTED, MUTED]))
	var tx := r.position.x + 66.0
	caption(tx, r.position.y + 20.0, "PROFIL", 11, MUTED)
	var sel: String = profile.last_char()
	var stats: Dictionary = profile.stats()
	var lv_text := "LV. %d" % profile.level_of(sel)
	var lv_w := text_w(lv_text, 14)
	caption(tx, r.position.y + 40.0, lv_text, 14, GOLD)
	caption(tx + lv_w + 2.0, r.position.y + 40.0, "  ·  %d SIEGE" % int(stats.wins), 14, TEXT)
	caption(tx, r.position.y + 58.0, "%d Matches · %d K.O.s · %.0f%% Siege" % [int(stats.matches), int(stats.kos), profile.win_rate()], 11, MUTED)
	# Host-Status / Fehlermeldung
	var status := host_status
	var status_col := CRIMSON
	if status == "":
		var net_node = get_node_or_null("/root/Net")
		if net_node != null and net_node.is_host:
			status = "HOST AKTIV — PORT 7777"
			status_col = GOLD
	if status != "":
		caption(size.x - 306.0, r.position.y + r.size.y + 18.0, status, 12, status_col, 280.0, HORIZONTAL_ALIGNMENT_RIGHT)

func _draw_strip() -> void:
	var sel_idx := cur_index()
	var sel_key: String = Roster.CHARS[sel_idx]
	var x0 := strip_x0()
	var ty := tile_y()
	# Pfeile
	_draw_arrow(arrow_left_rect(), -1, hover_arrow == -1)
	_draw_arrow(arrow_right_rect(), 1, hover_arrow == 1)
	for i in range(Roster.CHARS.size()):
		var key: String = Roster.CHARS[i]
		var active: bool = i == sel_idx
		var r := tile_rect(i)
		if active:
			r.position.y -= 4.0
		var tint: Color = profile.color(key)
		# Schatten + Panel
		draw_rect(Rect2(r.position + Vector2(3.0, 4.0), r.size), Color(0.0, 0.0, 0.0, 0.42))
		if active:
			draw_rect(r.grow(3.0), Ui.a(GOLD, 0.16))
		draw_rect(r, Ui.a(PANEL, 0.93))
		var p_rect := Rect2(r.position.x + 5.0, r.position.y + 5.0, r.size.x - 10.0, r.size.y - 31.0)
		# Porträt-Hintergrund in Charakterfarbe
		draw_rect(p_rect, Color(tint.r * 0.22 + 0.03, tint.g * 0.22 + 0.04, tint.b * 0.22 + 0.06, 1.0))
		var tex: Texture2D = PORTRAITS.get(key, null)
		if tex != null:
			var tw := float(tex.get_width())
			var th := float(tex.get_height())
			var src_h := minf(th, tw * p_rect.size.y / p_rect.size.x)
			draw_texture_rect_region(tex, p_rect, Rect2(0, 0, tw, src_h), Color(0.96, 0.96, 1.0, 1.0))
		# abgedunkelter Namensstreifen
		var name_band := Rect2(r.position.x + 1.0, r.position.y + r.size.y - 26.0, r.size.x - 2.0, 25.0)
		draw_rect(name_band, Ui.a(BG, 0.86))
		draw_rect(Rect2(r.position.x + 1.0, r.position.y + r.size.y - 26.0, r.size.x - 2.0, 1.0), Ui.a(tint, 0.55))
		var name_col := Color.WHITE if active else (TEXT if i == hover_tile else MUTED)
		caption(r.position.x, r.position.y + r.size.y - 8.0, key.to_upper(), 12, name_col, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		# Rahmen
		if active:
			draw_rect(r, GOLD, false, 2.0)
			draw_rect(Rect2(r.position.x, r.position.y - 0.0, r.size.x, 3.0), GOLD)
		else:
			draw_rect(r, CYAN_HI if i == hover_tile else BORDER, false, 1.0)
	# Infozeile unter der Leiste
	var data: Dictionary = Roster.CHARACTERS[sel_key]
	var name_part := "%s — " % sel_key.to_upper()
	var rest := "%s / %s | LEVEL %d" % [String(data.role).to_upper(), String(data.title), profile.level_of(sel_key)]
	var total := text_w(name_part + rest, 13)
	var cx := x0 + (5.0 * TILE_W + 4.0 * TILE_GAP) * 0.5
	var tx := cx - total * 0.5
	var ty2 := size.y - 24.0
	caption(tx + 1.0, ty2 + 1.0, name_part, 13, Color(0.0, 0.0, 0.0, 0.6))
	caption(tx, ty2, name_part, 13, profile.color(sel_key).lightened(0.35))
	caption(tx + text_w(name_part, 13) + 1.0, ty2 + 1.0, rest, 13, Color(0.0, 0.0, 0.0, 0.6))
	caption(tx + text_w(name_part, 13), ty2, rest, 13, MUTED)

func _draw_arrow(r: Rect2, dir: int, hot: bool) -> void:
	var pts := Ui.quad(r.position.x, r.position.y, r.size.x, r.size.y, 5.0)
	draw_colored_polygon(pts, Ui.a(PANEL_HI if hot else PANEL, 0.92))
	draw_polyline(Ui.closed(pts), CYAN_HI if hot else BORDER, 1.5 if hot else 1.0, true)
	var cx := r.position.x + r.size.x * 0.5
	var cy := r.position.y + r.size.y * 0.5
	var col := Color.WHITE if hot else TEXT
	if dir < 0:
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 4.0, cy), Vector2(cx + 3.0, cy - 6.0), Vector2(cx + 3.0, cy - 3.0), Vector2(cx - 1.0, cy), Vector2(cx + 3.0, cy + 3.0), Vector2(cx + 3.0, cy + 6.0)]), col)
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(cx + 4.0, cy), Vector2(cx - 3.0, cy - 6.0), Vector2(cx - 3.0, cy - 3.0), Vector2(cx + 1.0, cy), Vector2(cx - 3.0, cy + 3.0), Vector2(cx - 3.0, cy + 6.0)]), col)

func _draw_lobby() -> void:
	var r := lobby_rect()
	panel_box(r, BORDER_HI, PANEL, 0.95, 0.9)
	draw_rect(Rect2(r.position.x, r.position.y, 3.0, r.size.y), CYAN)
	caption(r.position.x + 14.0, r.position.y + 21.0, "ONLINE LOBBY", 13, CYAN_HI)
	var labels := ["HOSTEN  [H]", "", "BEITRETEN  [C]"]
	for row in [0, 2]:
		var rr := lobby_row_rect(row)
		var hot: bool = hover_row == row
		draw_rect(rr, Ui.a(PANEL_HI if hot else PANEL, 0.92))
		draw_rect(rr, CYAN_HI if hot else BORDER, false, 1.0)
		caption(rr.position.x + 12.0, rr.position.y + 22.0, String(labels[row]), 13, Color.WHITE if hot else TEXT)
	var status := host_status
	var col := CRIMSON
	if status == "":
		var net_node = get_node_or_null("/root/Net")
		if net_node != null and net_node.is_host:
			status = "HOST AKTIV — PORT 7777"
			col = GOLD
		else:
			status = "Deine Adresse: %s" % own_ip if own_ip != "" else "IP des Hosts eintragen, dann beitreten"
			col = MUTED
	caption(r.position.x + 12.0, r.position.y + r.size.y - 10.0, status, 11, col)

func _draw_details() -> void:
	var r := details_rect()
	var key: String = profile.last_char()
	var data: Dictionary = Roster.CHARACTERS[key]
	var tint: Color = profile.color(key)
	panel_box(r, tint.darkened(0.15), PANEL, 0.95, 0.9)
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 3.0), tint)
	var x := r.position.x + 16.0
	var y := r.position.y + 32.0
	caption(x, y, key.to_upper(), 24, tint.lightened(0.2))
	caption(r.position.x, y, "LV %d" % profile.level_of(key), 13, GOLD, r.size.x - 16.0, HORIZONTAL_ALIGNMENT_RIGHT)
	caption(x, y + 17.0, "%s / %s" % [String(data.role).to_upper(), String(data.title)], 12, MUTED)
	# Palette-Zeile (klickbar / P)
	var pr := details_palette_rect()
	draw_rect(pr, Ui.a(PANEL_HI if hover_row == 0 else PANEL, 0.95))
	draw_rect(pr, CYAN_HI if hover_row == 0 else BORDER, false, 1.0)
	draw_rect(Rect2(pr.position.x + 8.0, pr.position.y + 7.0, 12.0, 12.0), tint)
	draw_rect(Rect2(pr.position.x + 8.0, pr.position.y + 7.0, 12.0, 12.0), Ui.a(TEXT, 0.5), false, 1.0)
	caption(pr.position.x + 28.0, pr.position.y + 18.0, "PALETTE: %s" % profile.palette_name(key, profile.palette_index(key)), 12, TEXT)
	caption(pr.position.x, pr.position.y + 18.0, "[P] WECHSELN", 11, MUTED, pr.size.x - 10.0, HORIZONTAL_ALIGNMENT_RIGHT)
	# Passive
	y = r.position.y + 112.0
	caption(x, y, "PASSIV — %s" % String(data.passive).to_upper(), 13, GOLD)
	y += 19.0
	for line in wrap_px(String(data.passive_desc), 11, r.size.x - 32.0):
		caption(x, y, String(line), 11, MUTED)
		y += 13.0
	y += 6.0
	draw_line(Vector2(x, y - 2.0), Vector2(r.position.x + r.size.x - 16.0, y - 2.0), Ui.a(BORDER, 0.9), 1.0)
	# Specials
	y += 12.0
	caption(x, y, "SPECIALS", 13, tint.lightened(0.25))
	y += 22.0
	var idx := 1
	for spec in data.specials:
		caption(x, y, "%d  %s  ·  %d FLOW" % [idx, String(spec.name).to_upper(), int(spec.cost)], 12, TEXT)
		y += 16.0
		for line in wrap_px(String(spec.desc), 11, r.size.x - 44.0):
			caption(x + 14.0, y, String(line), 11, MUTED)
			y += 14.0
		y += 8.0
		idx += 1
	draw_line(Vector2(x, y - 2.0), Vector2(r.position.x + r.size.x - 16.0, y - 2.0), Ui.a(BORDER, 0.9), 1.0)
	# Overdrive
	y += 12.0
	var od: Dictionary = data.overdrive
	caption(x, y, "OVERDRIVE — %s" % String(od.name).to_upper(), 13, GOLD)
	y += 19.0
	for line in wrap_px(String(od.desc), 11, r.size.x - 32.0):
		caption(x, y, String(line), 11, MUTED)
		y += 12.0

func _draw_settings() -> void:
	var r := settings_rect()
	panel_box(r, BORDER_HI, PANEL, 0.95, 0.9)
	draw_rect(Rect2(r.position.x, r.position.y, 3.0, r.size.y), CYAN)
	caption(r.position.x + 18.0, r.position.y + 28.0, "EINSTELLUNGEN", 15, TEXT)
	caption(r.position.x, r.position.y + 28.0, "ESC", 11, MUTED, r.size.x - 16.0, HORIZONTAL_ALIGNMENT_RIGHT)
	for row in range(SETTINGS.size()):
		var rr := settings_row_rect(row)
		var hot: bool = hover_row == row or drag_row == row
		var on := setting_value(row)
		draw_rect(rr, Ui.a(PANEL_HI if hot else Color("#10141D"), 0.94))
		draw_rect(rr, CYAN_HI if hot else BORDER, false, 1.0)
		caption(rr.position.x + 12.0, rr.position.y + 22.0, String(SETTINGS[row].label), 12, TEXT)
		if row < 2:
			var sr := slider_rect(row)
			var share: float = float(profile.data.music_vol if row == 0 else profile.data.sfx_vol)
			draw_rect(sr, TRACK)
			draw_rect(Rect2(sr.position, Vector2(sr.size.x * share, sr.size.y)), CYAN)
			draw_rect(Rect2(sr.position.x + sr.size.x * share - 5.0, sr.position.y - 5.0, 10.0, 18.0), Color.WHITE)
		elif ["full", "msaa", "detail", "fps"].has(String(SETTINGS[row].id)):
			var sw := Rect2(rr.position.x + rr.size.x - 82.0, rr.position.y + 8.0, 34.0, 18.0)
			draw_rect(sw, Ui.a(CYAN if on else TRACK, 0.95))
			draw_rect(sw, CYAN_HI if on else BORDER_HI, false, 1.0)
			var knob_x := sw.position.x + (sw.size.x - 14.0 if on else 2.0)
			draw_rect(Rect2(knob_x, sw.position.y + 2.0, 12.0, 14.0), Color.WHITE if on else MUTED)
		caption(rr.position.x, rr.position.y + 22.0, setting_text(row), 12, CYAN_HI if on or row >= 2 else MUTED, rr.size.x - 10.0, HORIZONTAL_ALIGNMENT_RIGHT)

func _draw_help() -> void:
	draw_rect(Rect2(0, 0, size.x, size.y), Ui.a(BG, 0.74))
	var r := help_rect()
	panel_box(r, BORDER_HI, PANEL, 0.97, 0.95)
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 3.0), CYAN)
	var x := r.position.x + 28.0
	var y := r.position.y + 40.0
	caption(x, y, "STEUERUNG & HILFE", 20, TEXT)
	caption(r.position.x, y, "F1 / ESC / ENTER schließt", 12, MUTED, r.size.x - 28.0, HORIZONTAL_ALIGNMENT_RIGHT)
	y += 34.0
	draw_line(Vector2(x, y - 14.0), Vector2(r.position.x + r.size.x - 28.0, y - 14.0), Ui.a(BORDER, 0.9), 1.0)
	var sections := [
		["BATTLE ROYALE", [
			"WASD kamera-relativ · RMB+Ziehen Kamera · Rad Zoom · Shift Dash",
			"J J J J Schlagfolge · K Heavy · I Launcher, danach J Luftkombo · 1 / 2 / 3 Specials",
			"Shift nach Wegschleudern = Verfolgen · J/K auf Distanz = Sprintangriff · C halten = Aufladen",
			"Q Ziel wechseln · F Zielerfassung an/aus · L Block/Parry · T Relay",
			"E Aufheben · G Wurf · P Overdrive, dann nochmal P = Ultimate",
			"Tab Menü · R Neustart · N Tipp überspringen · H Tipps ausblenden · Esc Hauptmenü"
		]],
		["COMBAT LAB", [
			"WASD · J/K/I · 1/2/3 Specials · L Block/Parry · E Aufheben",
			"O Weapon Break · P Overdrive · F1 Hilfe · F2 Zuschauen · T Modus · R Reset"
		]],
		["HAUPTMENÜ", [
			"↑/↓ Auswahl · Enter Bestätigen · ←/→ oder 1-5 Kämpfer · P Palette",
			"M Ton an/aus · K Kämpfer · L Lab · T Kombo-Trainer · H Hosten · C Beitreten · Esc Beenden"
		]]
	]
	for sec in sections:
		caption(x, y, String(sec[0]), 14, CYAN_HI)
		y += 18.0
		for line in sec[1]:
			caption(x + 10.0, y, String(line), 12, TEXT)
			y += 19.0
		y += 10.0
	draw_line(Vector2(x, y - 8.0), Vector2(r.position.x + r.size.x - 28.0, y - 8.0), Ui.a(BORDER, 0.9), 1.0)
	y += 6.0
	caption(x, y, "WAFFEN", 13, GOLD)
	var weapon_names: Array = []
	for wk in Roster.WEAPON_ORDER:
		weapon_names.append(String(Roster.WEAPONS[wk].short))
	caption(x + 70.0, y, "  ·  ".join(weapon_names), 12, MUTED)
	y += 19.0
	caption(x, y, "BUFFS", 13, GOLD)
	var buff_names: Array = []
	for bk in Roster.BUFFS.keys():
		buff_names.append(String(Roster.BUFFS[bk].name))
	caption(x + 70.0, y, "  ·  ".join(buff_names), 12, MUTED)
