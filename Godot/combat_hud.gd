extends Control

const Roster = preload("res://roster.gd")
const Ui = preload("res://ui_theme.gd")
# Cyber-Noir-Farbschema (zentral in ui_theme.gd)
const INK := Color(0.043, 0.051, 0.078, 0.92)
const TEAL := Ui.CYAN_HI
const PINK := Ui.CRIMSON
const GOLD := Ui.GOLD
const MUTED := Ui.MUTED
const TRACK := Ui.TRACK
const TEXT := Ui.TEXT
const BORDER := Ui.BORDER
var lab
var help := false
var notice := ""
var face := SystemFont.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.font_names = PackedStringArray(["DejaVu Sans"])
	face.font_weight = 700

func caption(x: float, y: float, value: String, height: int, tint := TEXT) -> void:
	draw_string(face, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, height, tint)

func plate(x: float, y: float, w: float, h: float, tint: Color) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(x,y), Vector2(x+w,y), Vector2(x+w-9,y+h), Vector2(x,y+h)]), tint)

func meter(x: float, y: float, w: float, h: float, ratio: float, tint: Color) -> void:
	draw_rect(Rect2(x,y,w,h), TRACK)
	draw_rect(Rect2(x,y,w*clampf(ratio,0,1),h), tint)

func marker(actor: Node3D, health: int, tint: Color, selected: bool) -> void:
	if not actor.visible or health <= 0:
		return
	var anchor := actor.global_position + Vector3.UP * 2.45
	if lab.camera.is_position_behind(anchor):
		return
	var pos: Vector2 = lab.camera.unproject_position(anchor)
	var maximum: int = lab.ROUND_HP[lab.round_index] if lab.mode == lab.Mode.SURVIVAL else 1000
	meter(pos.x-26,pos.y,52,4,float(health)/maximum,tint)
	if selected:
		draw_colored_polygon(PackedVector2Array([pos+Vector2(-5,-9),pos+Vector2(5,-9),pos+Vector2(0,-3)]),Color.WHITE)

func card(x: float, y: float, title: String, value: String, tint: Color, width := 118.0) -> void:
	plate(x, y, width, 55, INK)
	caption(x + 9, y + 20, title, 9, MUTED)
	caption(x + 9, y + 45, value, 16, tint)

func _draw() -> void:
	if not lab or not lab.is_node_ready():
		return
	var right := size.x - 24
	var floor_y := size.y - 24
	var enemy_color: Color = lab.enemy_color()
	var info: Dictionary = lab.char_data()
	plate(24,22,295,83,INK)
	plate(24,22,58,4,TEAL)
	caption(38,51,String(lab.char_name).to_upper(),25)
	caption(112,49,String(info.passive).to_upper(),10,MUTED)
	caption(208,49,"%d HP" % lab.player_hp,15,TEAL)
	meter(38,61,258,11,lab.player_hp/1000.0,TEAL)
	caption(38,92,"FLOW",11,MUTED)
	meter(81,83,73,6,lab.flow/100.0,TEAL)
	caption(166,92,"GUARD",11,MUTED)
	meter(218,83,78,6,lab.guard_meter/100.0,GOLD)
	var target_x := right - 240
	plate(target_x,22,240,64,INK)
	plate(target_x,22,58,4,enemy_color)
	caption(target_x+14,51,String(lab.enemy_name()).to_upper(),22)
	caption(target_x+151,50,"%d HP" % lab.hp,14,enemy_color)
	var max_hp: int = lab.ROUND_HP[lab.round_index] if lab.mode == lab.Mode.SURVIVAL else 1000
	meter(target_x+14,62,204,8,float(lab.hp)/max_hp,enemy_color)
	marker(lab.dummy,lab.hp,enemy_color,lab.locked)
	if lab.mode == lab.Mode.MELEE:
		marker(lab.rival,lab.reserve.hp,GOLD if lab.rival == lab.ren else PINK,false)
	if lab.combo >= 2:
		caption(32,163,"%02d" % lab.combo,44,GOLD)
		caption(98,158,"HITS",15)
	if not notice.is_empty():
		plate(24,179,340,36,INK)
		caption(37,203,notice,16)
	var specs: Array = info.specials
	var start_x := right - 614
	for i in range(3):
		var spec: Dictionary = specs[i]
		var title := "%d  %s" % [i + 1, String(spec.name).to_upper()]
		var value := "Bereit"
		var tint := Color.WHITE
		if lab.special_cds[i] > 0:
			value = "%.1f s" % (lab.special_cds[i] / 60.0)
			tint = MUTED
		elif lab.flow < int(spec.cost):
			value = "%d Flow" % int(spec.cost)
			tint = PINK
		card(start_x + i * 124, floor_y - 55, title, value, tint)
	var weapon_value := "Fäuste"
	var weapon_tint := Color.WHITE
	var weapon_title := "E  WAFFE"
	if lab.weapon_uses > 0:
		var bow: Dictionary = lab.active_weapon()
		weapon_title = "E  " + String(bow.short).to_upper()
		var durability := int(bow.durability)
		if lab.weapon_uses <= 2:
			weapon_value = "O  BRUCH"
			weapon_tint = PINK
		else:
			weapon_value = "%d/%d" % [lab.weapon_uses, durability]
	card(start_x + 372, floor_y - 55, weapon_title, weapon_value, weapon_tint)
	var od: Dictionary = info.overdrive
	var od_value := "Bereit"
	var od_tint := GOLD
	if lab.overdrive_ticks > 0:
		od_value = "%.1f s" % (lab.overdrive_ticks / 60.0)
		if lab.char_name == "Ren" and lab.parry_ready:
			od_value = "FINISHER!"
		elif lab.char_name == "Ren":
			od_value = "Parry nötig"
	else:
		od_value = "BEREIT" if lab.overdrive_charge == 100 else "%d%%" % lab.overdrive_charge
		if lab.overdrive_charge < 100:
			od_tint = MUTED
	card(start_x + 496, floor_y - 55, "P  OVERDRIVE", od_value, od_tint)
	caption(start_x, floor_y - 64, "F1   Steuerung", 12, MUTED)
	var buff_lines: Array = []
	if lab.shrine_ticks > 0:
		buff_lines.append(["ADRENALIN %.0f s" % ceili(lab.shrine_ticks / 60.0), TEAL])
	for buff_key in ["ghost", "iron", "magnet"]:
		if int(lab.buff_ticks.get(buff_key, 0)) > 0:
			buff_lines.append(["%s %.0f s" % [String(Roster.BUFFS[buff_key].name).to_upper(), ceili(int(lab.buff_ticks[buff_key]) / 60.0)], lab.buff_color(buff_key)])
	if lab.bloodrush > 0:
		buff_lines.append(["BLUTRAUSCH x%d  +%d%% DMG" % [lab.bloodrush, lab.bloodrush * 2], GOLD])
	for i in range(buff_lines.size()):
		caption(372, 86 + i * 18, buff_lines[i][0], 13, buff_lines[i][1])
	if help:
		plate(24,229,389,238,INK)
		var lines := ["STEUERUNG", "WASD Bewegung   Shift Dash", "J Light   K Heavy   I Launcher", "1/2/3 Specials (U = Special 2)", "L Block / Parry   E Aufheben", "G Schild werfen   O Weapon Break", "P Overdrive / Finisher", "Tab Fixieren   Q Ziel   R Neustart", "F1 Hilfe   F2 Zuschauen"]
		for i in range(lines.size()):
			caption(40,254+i*24,lines[i],15,TEAL if i==0 else TEXT)
