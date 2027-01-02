extends RefCounted

# NEON BREAKERS – lokales Spielerprofil (Meta-Progression & Kosmetik)
# Speichert Matches, Siege, K.O.s, Meisterschaft pro Kämpfer und Neon-Paletten.
# Ablage: user://neon_profile.json (wird beim ersten Start angelegt).

const PATH_DEFAULT := "user://neon_profile.json"
const XP_PER_LEVEL := 100

const PALETTES := {
	"Kai": ["#49f0e2", "#ff5f8f", "#ffd166"],
	"Mora": ["#ff547e", "#c78bff", "#69f6db"],
	"Yuna": ["#c78bff", "#69f6db", "#ffca65"],
	"Jinx": ["#ffbc53", "#ff668a", "#7ad3ff"],
	"Ren": ["#e8eef7", "#69f6db", "#ffca65"]
}
const PALETTE_NAMES := ["STANDARD", "KUROGANE", "VOLT"]
# Freischaltung der Paletten über Meisterschafts-XP des jeweiligen Kämpfers.
const PALETTE_UNLOCK_XP := [0, 0, 250]

var path := PATH_DEFAULT
var save_enabled := true
var data: Dictionary = {}

func _init(profile_path := PATH_DEFAULT, enable_save := true) -> void:
	path = profile_path
	save_enabled = enable_save
	_load()

func _defaults() -> Dictionary:
	var mastery := {}
	for key in ["Kai", "Mora", "Yuna", "Jinx", "Ren"]:
		mastery[key] = {"xp": 0, "matches": 0, "wins": 0, "kos": 0, "palette": 0}
	return {
		"version": 1,
		"matches": 0,
		"wins": 0,
		"top3": 0,
		"kos": 0,
		"damage": 0,
		"best_place": 0,
		"last_char": "Kai",
		"detail": 1,
		"scale": 0,
		"msaa": 1,
		"fps": 0,             # Bildrate anzeigen
		"music_vol": 0.7,
		"sfx_vol": 0.8,
		"vsync": 1,
		"fps_cap": 0,         # Stufe aus FPS_CAPS
		"hud": 1,             # Stufe aus HUD_SCALES
		"dmg": 1,             # Schadenszahlen
		"cb": 0,              # Farbenblind-Modus
		"bots": 1,            # 0 leicht, 1 normal, 2 schwer
		"tips_left": 3,       # so viele Matches lang gibt es noch Tipps
		"last_ip": "127.0.0.1",
		"mastery": mastery,
	}

func _load() -> void:
	data = _defaults()
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		for key in data.keys():
			if parsed.has(key):
				data[key] = parsed[key]
		if not (data.mastery is Dictionary):
			data.mastery = _defaults().mastery
		for key in _defaults().mastery.keys():
			if not data.mastery.has(key):
				data.mastery[key] = _defaults().mastery[key]

const FPS_CAPS := [0, 60, 120, 144]
const HUD_SCALES := [0.9, 1.0, 1.15]
const SCALES := [1.0, 0.77, 0.6]      # Renderauflösung, hochgerechnet mit FSR

static func apply_graphics(root: Window, values: Dictionary) -> void:
	var share: float = SCALES[clampi(int(values.scale), 0, SCALES.size() - 1)]
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if share < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	root.scaling_3d_scale = share
	root.msaa_3d = Viewport.MSAA_4X if int(values.msaa) > 0 else Viewport.MSAA_DISABLED
	Engine.max_fps = int(FPS_CAPS[clampi(int(values.fps_cap), 0, FPS_CAPS.size() - 1)])
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if int(values.vsync) > 0 else DisplayServer.VSYNC_DISABLED)

func hud_scale() -> float:
	return float(HUD_SCALES[clampi(int(data.hud), 0, HUD_SCALES.size() - 1)])

func save() -> void:
	if not save_enabled:
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(data, "\t"))

func stats() -> Dictionary:
	return {
		"matches": int(data.matches),
		"wins": int(data.wins),
		"top3": int(data.top3),
		"kos": int(data.kos),
		"damage": int(data.damage),
		"best_place": int(data.best_place),
	}

func win_rate() -> float:
	var matches := int(data.matches)
	if matches <= 0:
		return 0.0
	return 100.0 * float(data.wins) / float(matches)

func mastery_of(char_key: String) -> Dictionary:
	if not data.has("mastery"):
		data.mastery = _defaults().mastery
	if not data.mastery.has(char_key):
		data.mastery[char_key] = {"xp": 0, "matches": 0, "wins": 0, "kos": 0, "palette": 0}
	return data.mastery[char_key]

func xp_of(char_key: String) -> int:
	return int(mastery_of(char_key).xp)

func level_of(char_key: String) -> int:
	return 1 + xp_of(char_key) / XP_PER_LEVEL

func level_progress(char_key: String) -> float:
	return float(xp_of(char_key) % XP_PER_LEVEL) / float(XP_PER_LEVEL)

func palette_index(char_key: String) -> int:
	var entry := mastery_of(char_key)
	var idx := int(entry.get("palette", 0))
	var unlocked := 0
	while unlocked < PALETTE_UNLOCK_XP.size() and xp_of(char_key) >= int(PALETTE_UNLOCK_XP[unlocked]):
		unlocked += 1
	if idx >= unlocked:
		idx = unlocked - 1
	return clampi(idx, 0, PALETTES[char_key].size() - 1)

func palette_unlocked(char_key: String, idx: int) -> bool:
	if idx < 0 or idx >= PALETTES[char_key].size():
		return false
	return xp_of(char_key) >= int(PALETTE_UNLOCK_XP[idx])

func palette_color(char_key: String, idx: int) -> Color:
	if not PALETTES.has(char_key):
		return Color.WHITE
	var colors: Array = PALETTES[char_key]
	return Color(String(colors[clampi(idx, 0, colors.size() - 1)]))

func color(char_key: String) -> Color:
	return palette_color(char_key, palette_index(char_key))

func palette_name(char_key: String, idx: int) -> String:
	if not palette_unlocked(char_key, idx):
		return "%s (Lv %d)" % [PALETTE_NAMES[idx], 1 + int(PALETTE_UNLOCK_XP[idx]) / XP_PER_LEVEL]
	return PALETTE_NAMES[idx]

func select_char(char_key: String) -> void:
	if not PALETTES.has(char_key):
		return
	data.last_char = char_key
	save()

func last_char() -> String:
	var key := String(data.get("last_char", "Kai"))
	return key if PALETTES.has(key) else "Kai"

func cycle_palette(char_key: String) -> int:
	var entry := mastery_of(char_key)
	var current := palette_index(char_key)
	var next := current
	for step in range(1, PALETTES[char_key].size() + 1):
		var candidate: int = (current + step) % PALETTES[char_key].size()
		if palette_unlocked(char_key, candidate):
			next = candidate
			break
	entry.palette = next
	save()
	return next

# Erfasst ein abgeschlossenes Royale-Match und liefert die Belohnungen zurück.
func record_match(won: bool, place: int, kos: int, damage: int, char_key: String, mode_title: String) -> Dictionary:
	var entry := mastery_of(char_key)
	data.matches = int(data.matches) + 1
	data.kos = int(data.kos) + kos
	data.damage = int(data.damage) + damage
	if won:
		data.wins = int(data.wins) + 1
	if place > 0 and place <= 3:
		data.top3 = int(data.top3) + 1
	if place > 0 and (int(data.best_place) == 0 or place < int(data.best_place)):
		data.best_place = place
	entry.matches = int(entry.matches) + 1
	entry.kos = int(entry.kos) + kos
	if won:
		entry.wins = int(entry.wins) + 1
	var xp_gain := 20 + kos * 12 + mini(int(damage / 40), 80)
	if won:
		xp_gain += 60
	elif place > 0:
		xp_gain += maxi(0, 30 - place * 5)
	entry.xp = int(entry.xp) + xp_gain
	var level_before := 1 + (int(entry.xp) - xp_gain) / XP_PER_LEVEL
	var level_after := 1 + int(entry.xp) / XP_PER_LEVEL
	var xp_start := float((int(entry.xp) - xp_gain) % XP_PER_LEVEL) / XP_PER_LEVEL
	save()
	return {
		"xp": xp_gain, "level": level_after, "level_up": level_after > level_before,
		"bar_from": 0.0 if level_after > level_before else xp_start, "bar_to": level_progress(char_key),
		"palette": palette_name(char_key, palette_index(char_key)),
		"won": won, "place": place, "kos": kos, "mode": mode_title,
	}

func reset() -> void:
	data = _defaults()
	save()
