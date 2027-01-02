extends PanelContainer

# Einstellungen als eigene Tafel. Hauptmenü und Pause-Menü zeigen dieselbe.

signal changed(id: String)
signal bench
signal help
signal closed

const Ui = preload("res://ui_theme.gd")
const ProfileScript = preload("res://profile.gd")
const GROUPS := [
	["TON", ["music", "sfx"]],
	["SPIEL", ["bots", "hud", "dmg", "cb", "fps", "tips"]],
	["BILD", ["full", "detail", "msaa", "scale", "vsync", "fps_cap"]],
]
const LABELS := {
	"music": "Musik", "sfx": "Soundeffekte", "bots": "Bots", "hud": "HUD-Größe", "dmg": "Schadenszahlen",
	"cb": "Farbenblind-Modus", "fps": "FPS-Anzeige", "tips": "Tipps im Match", "full": "Vollbild", "detail": "Grafikdetails",
	"msaa": "Kantenglättung", "scale": "Renderauflösung", "vsync": "VSync", "fps_cap": "FPS-Limit"}
const BOT_NAMES := ["LEICHT", "NORMAL", "SCHWER"]

var profile
var audio = null
var in_match := false
var buttons := {}
var sliders := {}

func setup(values, sound, inside_match := false) -> void:
	profile = values
	audio = sound
	in_match = inside_match
	process_mode = Node.PROCESS_MODE_ALWAYS
	var back := Ui.stylebox(Color(0.043, 0.051, 0.078, 0.96), Ui.a(Ui.CYAN_HI, 0.5), 0, 0, 24.0, 16.0)
	back.border_width_top = 3
	add_theme_stylebox_override("panel", back)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	add_child(page)
	var head := HBoxContainer.new()
	page.add_child(head)
	var title := _label("EINSTELLUNGEN", 20, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var back_btn := _button("ESC  ZURÜCK")
	back_btn.pressed.connect(func() -> void: closed.emit())
	head.add_child(back_btn)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 28)
	page.add_child(columns)
	var left := _column(columns)
	var right := _column(columns)
	for group in GROUPS:
		var box: VBoxContainer = right if group[0] == "BILD" else left
		box.add_child(_label(group[0], 13, Ui.CYAN_HI))
		for id in group[1]:
			box.add_child(_slider_row(id) if id in ["music", "sfx"] else _value_row(id))
	if not in_match:
		var test := _button("LEISTUNGSTEST (1 min)")
		test.pressed.connect(func() -> void: bench.emit())
		right.add_child(test)
	var keys := _button("STEUERUNG ANZEIGEN")
	keys.pressed.connect(func() -> void: help.emit())
	right.add_child(keys)
	refresh()

func _column(parent: Control) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 340.0
	box.add_theme_constant_override("separation", 5)
	parent.add_child(box)
	return box

func _label(text: String, size: int, tint: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Ui.GAME_FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", tint)
	return l

func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	return Ui.pill(b, 13)

func _slider_row(id: String) -> Control:
	var row := HBoxContainer.new()
	var name_label := _label(LABELS[id], 14, Ui.TEXT)
	name_label.custom_minimum_size = Vector2(130.0, 30.0)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_label)
	var s := HSlider.new()
	s.max_value = 1.0
	s.step = 0.05
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(func(value: float) -> void: set_volume(id, value))
	s.drag_ended.connect(func(_moved: bool) -> void:
		profile.save()
		_click())
	row.add_child(s)
	var number := _label("", 14, Ui.CYAN_HI)
	number.custom_minimum_size.x = 52.0
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(number)
	sliders[id] = [s, number]
	return row

func _value_row(id: String) -> Control:
	var b := _button(LABELS[id])
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var value := _label("", 14, Ui.CYAN_HI)
	value.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	value.offset_right = -14.0
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(value)
	b.pressed.connect(func() -> void:
		_click()
		toggle(id))
	buttons[id] = [b, value]
	return b

func _click() -> void:
	if audio != null:
		audio.play_sfx("ui_ok")

func text_of(id: String) -> String:
	var d: Dictionary = profile.data
	match id:
		"bots": return BOT_NAMES[int(d.bots)]
		"hud": return "%d %%" % int(round(profile.hud_scale() * 100.0))
		"scale": return "%d %%" % int(round(ProfileScript.SCALES[int(d.scale)] * 100.0))
		"fps_cap": return "AUS" if int(d.fps_cap) == 0 else str(ProfileScript.FPS_CAPS[int(d.fps_cap)])
		"detail": return "HOCH" if int(d.detail) > 0 else "NIEDRIG"
		"full": return "AN" if _fullscreen() else "AUS"
		"tips": return "AN" if int(d.tips_left) > 0 else "GESEHEN"
	return "AN" if int(d[id]) > 0 else "AUS"

func _fullscreen() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN

func toggle(id: String) -> void:
	var d: Dictionary = profile.data
	match id:
		"full":
			if DisplayServer.get_name() != "headless":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if _fullscreen() else DisplayServer.WINDOW_MODE_FULLSCREEN)
		"bots", "hud": d[id] = (int(d[id]) + 1) % 3
		"scale": d.scale = (int(d.scale) + 1) % ProfileScript.SCALES.size()
		"fps_cap": d.fps_cap = (int(d.fps_cap) + 1) % ProfileScript.FPS_CAPS.size()
		"tips": d.tips_left = 0 if int(d.tips_left) > 0 else 3
		_: d[id] = 1 - mini(1, int(d[id]))
	Ui.set_color_blind(int(d.cb) > 0)
	if DisplayServer.get_name() != "headless":
		ProfileScript.apply_graphics(get_tree().root, d)
	profile.save()
	refresh()
	changed.emit(id)

func set_volume(id: String, value: float) -> void:
	value = snappedf(clampf(value, 0.0, 1.0), 0.05)
	profile.data[id + "_vol"] = value
	if audio != null:
		if id == "music":
			audio.set_music_volume(value)
		else:
			audio.set_sfx_volume(value)
	refresh()

func refresh() -> void:
	for id in sliders:
		var value := float(profile.data[id + "_vol"])
		sliders[id][0].set_value_no_signal(value)
		sliders[id][1].text = "%d %%" % int(round(value * 100.0))
	for id in buttons:
		buttons[id][1].text = text_of(id)
