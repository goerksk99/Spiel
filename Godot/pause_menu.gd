extends Control

# Pause im Match (Esc): Weiter, Einstellungen, Steuerung, Aufgeben. Offline steht das
# Spiel solange still, online läuft es weiter und nur die eigene Figur wartet.

const Ui = preload("res://ui_theme.gd")
const SettingsPanel = preload("res://settings_panel.gd")
const CONTROLS := [
	["WASD", "Laufen"], ["SHIFT", "Dash, nach dem Wegschleudern: Verfolgen"],
	["J", "Leichter Schlag, viermal = Schlagfolge"], ["K", "Schwerer Schlag"], ["I", "Launcher, danach J in der Luft"],
	["1 2 3", "Techniken"], ["P", "Overdrive, nochmal P = Ultimate"], ["C halten", "Flow aufladen"],
	["L", "Blocken, im letzten Moment = Parry"], ["E", "Aufheben"], ["G", "Verkehrsschild werfen"], ["T", "Relay (Team)"],
	["Q / F", "Ziel wechseln / Erfassung an, aus"], ["RMB, Rad", "Kamera drehen, Zoom"],
	["F1", "Technik-Details (halten oder antippen)"], ["N / H", "Tipp weiter / Tipps an, aus"], ["R", "Neustart"]]

var royale
var page := ""            # "", "main", "settings", "keys"
var holder := CenterContainer.new()
var pages := {}

func setup(owner_scene) -> void:
	royale = owner_scene
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.06, 0.62)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(holder)
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pages.main = _build_main()
	pages.settings = _build_settings()
	pages.keys = _build_keys()
	for key in pages:
		holder.add_child(pages[key])
	_show("")

func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	var back := Ui.stylebox(Color(0.043, 0.051, 0.078, 0.96), Ui.a(Ui.CYAN_HI, 0.5), 0, 0, 28.0, 22.0)
	back.border_width_top = 3
	p.add_theme_stylebox_override("panel", back)
	return p

func _text(value: String, size: int, tint: Color) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_override("font", Ui.GAME_FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", tint)
	return l

func _entry(box: Control, title: String, action: Callable, tint := Ui.CYAN_HI) -> Button:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size = Vector2(300.0, 44.0)
	Ui.pill(b, 17, tint)
	b.pressed.connect(func() -> void:
		royale._sfx("ui_ok")
		action.call())
	box.add_child(b)
	return b

func _build_main() -> Control:
	var p := _panel()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	p.add_child(box)
	box.add_child(_text("PAUSE" if royale.net_mode == "" else "MENÜ", 30, Ui.TEXT))
	if royale.net_mode != "":
		box.add_child(_text("Online läuft das Match weiter.", 13, Ui.GOLD))
	_entry(box, "WEITER", close)
	_entry(box, "EINSTELLUNGEN", _show.bind("settings"))
	_entry(box, "STEUERUNG", _show.bind("keys"))
	if royale.net_mode == "":
		_entry(box, "NEU STARTEN", func() -> void:
			close()
			royale.start_match())
	_entry(box, "ZUM HAUPTMENÜ" if royale.training else "MATCH AUFGEBEN", leave, Ui.CRIMSON)
	return p

func _build_settings() -> Control:
	var s := SettingsPanel.new()
	s.setup(royale.profile, royale.audio, true)
	s.closed.connect(_show.bind("main"))
	s.help.connect(_show.bind("keys"))
	s.changed.connect(royale.on_setting)
	return s

func _build_keys() -> Control:
	var p := _panel()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	p.add_child(box)
	box.add_child(_text("STEUERUNG", 22, Ui.TEXT))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 9)
	box.add_child(grid)
	for entry in CONTROLS:
		grid.add_child(_text(entry[0], 14, Ui.GOLD))
		grid.add_child(_text(entry[1], 14, Ui.TEXT))
	_entry(box, "ZURÜCK", _show.bind("main"))
	return p

func is_open() -> bool:
	return page != ""

func open() -> void:
	royale.hud.visible = false
	if royale.net_mode == "":
		get_tree().paused = true
	pages.settings.refresh()
	_show("main")

func close() -> void:
	get_tree().paused = false
	royale.hud.visible = true
	_show("")

func leave() -> void:
	close()
	royale.leave_match()

func _show(next: String) -> void:
	page = next
	visible = next != ""
	for key in pages:
		pages[key].visible = key == next
	if visible and is_inside_tree():
		var first: Array = pages[next].find_children("*", "Button", true, false)
		if not first.is_empty():
			first[0].grab_focus()

func _exit_tree() -> void:
	if get_tree() != null:
		get_tree().paused = false

# Vor dem Spiel: Solange das Menü offen ist, kommt keine Taste bei der Figur an
func _input(event: InputEvent) -> void:
	if not is_open() or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_ESCAPE:
		if page == "main":
			close()
		else:
			_show("main")
		get_viewport().set_input_as_handled()
