extends RefCounted

# NEON BREAKERS – zentrales Cyber-Noir-Farbschema (UI-Theme-Konstanten).
# Wird von Hauptmenü, Royale-HUD und Combat-HUD verwendet; die globale
# Button-/Popup-Definition liegt zusätzlich in res://ui_theme.tres.

const BG := Color("#0B0D14")
const PANEL := Color("#131722")
const PANEL_HI := Color("#1B2231")
const BORDER := Color("#262D40")
const BORDER_HI := Color("#3A455E")
const TEXT := Color("#E8ECF4")
const MUTED := Color("#7D87A3")
const CYAN := Color("#1FA6B8")
const CYAN_HI := Color("#49C6D6")
const CYAN_DARK := Color("#13616D")
const GOLD := Color("#E5A93C")
const GOLD_DARK := Color("#4A3718")
const CRIMSON := Color("#D93B54")
const TRACK := Color("#1A2030")
const BLACK := Color("#07080D")

# Farbe mit abweichendem Alpha
static func a(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, alpha)

# Abgeschrägte Viereck-Form (oben rechts breiter, wie im HUD)
static func quad(x: float, y: float, w: float, h: float, skew := 8.0) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x + skew, y), Vector2(x + w, y), Vector2(x + w - skew, y + h), Vector2(x, y + h)])

static func closed(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array(points)
	if points.size() > 0:
		out.append(points[0])
	return out

static func stylebox(bg: Color, border: Color, width := 1, radius := 3, pad_h := 16.0, pad_v := 9.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.border_width_left = width
	box.border_width_top = width
	box.border_width_right = width
	box.border_width_bottom = width
	box.corner_radius_top_left = radius
	box.corner_radius_top_right = radius
	box.corner_radius_bottom_left = radius
	box.corner_radius_bottom_right = radius
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	return box

# Komplettes Godot-Theme für Standard-Controls (Fallback, falls ui_theme.tres
# nicht geladen ist – z. B. in Tests).
static func build_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 14
	theme.set_stylebox("normal", "Button", stylebox(a(PANEL, 0.9), BORDER))
	theme.set_stylebox("hover", "Button", stylebox(a(PANEL_HI, 0.95), CYAN))
	theme.set_stylebox("pressed", "Button", stylebox(a(Color("#0F1720"), 0.95), GOLD))
	theme.set_stylebox("focus", "Button", stylebox(a(Color(0, 0, 0), 0.0), GOLD, 2))
	theme.set_stylebox("disabled", "Button", stylebox(a(Color("#10131B"), 0.7), BORDER))
	theme.set_color("font_color", "Button", TEXT)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_pressed_color", "Button", TEXT)
	theme.set_color("font_focus_color", "Button", TEXT)
	theme.set_color("font_disabled_color", "Button", Color("#5A6480"))
	theme.set_stylebox("panel", "PanelContainer", stylebox(a(PANEL, 0.9), BORDER, 1, 4, 14.0, 12.0))
	theme.set_stylebox("panel", "PopupMenu", stylebox(a(PANEL, 0.97), BORDER, 1, 3, 6.0, 6.0))
	theme.set_stylebox("hover", "PopupMenu", stylebox(CYAN, CYAN))
	theme.set_stylebox("separator", "PopupMenu", StyleBoxLine.new())
	theme.set_color("font_color", "PopupMenu", TEXT)
	theme.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	theme.set_color("font_disabled_color", "PopupMenu", Color("#5A6480"))
	theme.set_color("font_color", "Label", TEXT)
	return theme

# Flache, kantige Knöpfe in der HUD-Schrift (Pause, Einstellungen, Combat Lab)
const GAME_FONT = preload("res://art/fonts/RussoOne-Regular.ttf")

static func pill(button: Button, size := 14, accent := CYAN_HI) -> Button:
	button.add_theme_font_override("font", GAME_FONT)
	button.add_theme_font_size_override("font_size", size)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_focus_color", TEXT)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var hot: bool = state in ["hover", "pressed", "focus"]
		var box := stylebox(Color(0.10, 0.13, 0.19, 0.95) if hot else Color(0.0, 0.0, 0.0, 0.62), accent, 0, 0, 14.0, 7.0)
		box.border_width_bottom = 3 if hot else 2
		box.border_color = accent if hot else a(accent, 0.35)
		box.skew = Vector2(0.14, 0.0)
		box.draw_center = state != "focus"
		button.add_theme_stylebox_override(state, box)
	return button

# Farbenblind-Modus: Blau/Orange statt Cyan/Rot, Status zusätzlich als Zeichen
static var color_blind := false
static var own := CYAN_HI
static var foe := Color("#ff5468")

static func set_color_blind(on: bool) -> void:
	color_blind = on
	own = Color("#5cb3ff") if on else CYAN_HI
	foe = Color("#ff9d1e") if on else Color("#ff5468")
