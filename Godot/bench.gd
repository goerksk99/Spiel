extends Node

# Leistungstest: misst ein Gefecht mit zwölf Bots in beiden Detailstufen und hochgerechnet auf
# 1440p und 4K (3D-Bild in dieser Größe, auch auf kleineren Bildschirmen). Zeigt Bilder pro
# Sekunde, Mittel und langsamstes Prozent. Start: Einstellungen oder --bench.

const SECONDS := 9.0
const WARMUP := 1.5
# [Name, Details, Bildhöhe (0 = eigene Einstellung)]
const STAGES := [["Hohe Details", 1, 0], ["Niedrige Details", 0, 0], ["1440p, niedrig", 0, 1440], ["1440p, hoch", 1, 1440], ["4K, hoch", 1, 2160]]

var r
var stage := 0
var clock := 0.0
var times: PackedFloat32Array = []
var results: Array = []
var label := Label.new()
var quit_after := false
var home_detail := 1
var home_share := 1.0

func _ready() -> void:
	r = get_parent()
	home_detail = int(r.profile.data.detail)
	home_share = get_tree().root.scaling_3d_scale
	quit_after = "--bench" in OS.get_cmdline_user_args()
	r.net_dedicated = true      # auch die eigene Figur steuert ein Bot
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	layer.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.offset_top = 150.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_color_override("font_outline_color", Color("#0b0d14"))
	_start()

# Faktor fürs 3D-Bild; Godot rechnet höchstens mit dem Doppelten der Fensterhöhe
func share_for(height: int) -> float:
	return home_share if height == 0 else clampf(float(height) / maxf(float(get_tree().root.size.y), 1.0), 0.25, 2.0)

func _start() -> void:
	var root := get_tree().root
	var height := int(STAGES[stage][2])
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if height == 0 and home_share < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	root.scaling_3d_scale = share_for(height)
	r.rebuild_arena(int(STAGES[stage][1]))
	r.start_match()
	clock = -WARMUP
	times.clear()

func _exit_tree() -> void:
	r.ArenaMap.detail = home_detail
	r.ProfileScript.apply_graphics(get_tree().root, r.profile.data)

func _process(delta: float) -> void:
	if stage >= STAGES.size():
		return
	clock += delta
	if clock < 0.0:
		return
	times.append(delta)
	label.text = "LEISTUNGSTEST %d/%d — %s\n%d Bilder/s" % [stage + 1, STAGES.size(), String(STAGES[stage][0]).to_upper(), Engine.get_frames_per_second()]
	if clock < SECONDS:
		return
	var result := summary(times)
	result["lines"] = int(round(get_tree().root.size.y * get_tree().root.scaling_3d_scale))
	results.append(result)
	stage += 1
	if stage < STAGES.size():
		_start()
		return
	var high: Dictionary = results[0]
	var low: Dictionary = results[1]
	var advice := "Hohe Details passen."
	if float(high.worst) < 50.0:
		advice = "Empfehlung: Details niedrig." if float(low.worst) >= 50.0 else "Empfehlung: Details niedrig und Auflösung 77 % oder 60 %."
	var rows := "ERGEBNIS\n"
	for i in range(results.size()):
		rows += "%s (%d Zeilen): %d Bilder/s, schlechtestes Prozent %d\n" % [STAGES[i][0], results[i].lines, results[i].mean, results[i].worst]
	label.text = rows + advice + "\nEsc — Hauptmenü"
	print(label.text)
	if quit_after:
		get_tree().quit()

static func summary(frames: PackedFloat32Array) -> Dictionary:
	var total := 0.0
	var sorted := Array(frames)
	for t in sorted:
		total += t
	sorted.sort()
	var slow := sorted.slice(maxi(0, sorted.size() - maxi(1, sorted.size() / 100)))
	var slow_sum := 0.0
	for t in slow:
		slow_sum += t
	return {"mean": int(round(sorted.size() / maxf(total, 0.0001))), "worst": int(round(slow.size() / maxf(slow_sum, 0.0001)))}
