extends Node

# Leistungstest: misst ein Gefecht mit zwölf Bots in beiden Detailstufen und zeigt
# Bilder pro Sekunde (Mittel und langsamstes Prozent). Start: Einstellungen oder --bench.

const SECONDS := 10.0
const WARMUP := 1.5

var r
var stage := 0
var clock := 0.0
var times: PackedFloat32Array = []
var results: Array = []
var label := Label.new()
var vsync := DisplayServer.VSYNC_ENABLED
var quit_after := false
var home_detail := 1

func _ready() -> void:
	r = get_parent()
	home_detail = int(r.profile.data.detail)
	quit_after = "--bench" in OS.get_cmdline_user_args()
	r.net_dedicated = true      # auch die eigene Figur steuert ein Bot
	vsync = DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	layer.add_child(label)
	label.position = Vector2(300, 150)
	label.size = Vector2(500, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_color_override("font_outline_color", Color("#0b0d14"))
	_start(1)

func _start(detail: int) -> void:
	r.rebuild_arena(detail)
	r.start_match()
	clock = -WARMUP
	times.clear()

func _exit_tree() -> void:
	DisplayServer.window_set_vsync_mode(vsync)
	r.ArenaMap.detail = home_detail

func _process(delta: float) -> void:
	if stage > 1:
		return
	clock += delta
	if clock < 0.0:
		return
	times.append(delta)
	label.text = "LEISTUNGSTEST %d/2 — %s DETAILS\n%d Bilder/s" % [stage + 1, "HOHE" if stage == 0 else "NIEDRIGE", Engine.get_frames_per_second()]
	if clock < SECONDS:
		return
	results.append(summary(times))
	stage += 1
	if stage == 1:
		_start(0)
		return
	var high: Dictionary = results[0]
	var low: Dictionary = results[1]
	var advice := "Hohe Details passen."
	if float(high.worst) < 50.0:
		advice = "Empfehlung: Details niedrig." if float(low.worst) >= 50.0 else "Empfehlung: Details niedrig und Auflösung 77 % oder 60 %."
	label.text = "ERGEBNIS  (Auflösung %d %%)\nHohe Details: %d Bilder/s, schlechtestes Prozent %d\nNiedrige Details: %d Bilder/s, schlechtestes Prozent %d\n%s\nEsc — Hauptmenü" % [
		int(round(get_tree().root.scaling_3d_scale * 100.0)), high.mean, high.worst, low.mean, low.worst, advice]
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
