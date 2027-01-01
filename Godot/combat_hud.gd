extends Control

const INK := Color("#121624ed")
const TEAL := Color("#69f6db")
const PINK := Color("#ff668a")
const GOLD := Color("#ffca65")
const MUTED := Color("#becbda")
const TRACK := Color("#354253")
var lab
var help := false
var notice := ""
var face := SystemFont.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.font_names = PackedStringArray(["DejaVu Sans"])
	face.font_weight = 700

func caption(x: float, y: float, value: String, height: int, tint := Color.WHITE) -> void:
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

func _draw() -> void:
	if not lab or not lab.is_node_ready():
		return
	var right := size.x - 24
	var floor_y := size.y - 24
	var enemy_color := PINK if lab.dummy == lab.mora else GOLD
	plate(24,22,295,83,INK)
	plate(24,22,58,4,TEAL)
	caption(38,51,"KAI",25)
	caption(208,49,"%d HP" % lab.player_hp,15,TEAL)
	meter(38,61,258,11,lab.player_hp/1000.0,TEAL)
	caption(38,92,"FLOW",11,MUTED)
	meter(81,83,73,6,lab.flow/100.0,TEAL)
	caption(166,92,"GUARD",11,MUTED)
	meter(218,83,78,6,lab.guard_meter/100.0,GOLD)
	var target_x := right - 240
	plate(target_x,22,240,64,INK)
	plate(target_x,22,58,4,enemy_color)
	caption(target_x+14,51,"MORA" if lab.dummy == lab.mora else "REN",22)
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
	var cards := [
		["U   VOLT UPPER","%.1f s" % (lab.volt_cooldown/60.0) if lab.volt_cooldown else ("25 Flow" if lab.flow < 25 else "Bereit"),TEAL],
		["E   WAFFE","%d/10" % lab.weapon_uses if lab.weapon_uses > 2 else ("O  Bruch" if lab.weapon_uses else "Fäuste"),Color.WHITE],
		["P   OVERDRIVE","%.1f s" % (lab.overdrive_ticks/60.0) if lab.overdrive_ticks else "%d%%" % lab.overdrive_charge,GOLD]
	]
	for i in range(3):
		var x := right-372+124*i
		plate(x,floor_y-55,121,55,INK)
		caption(x+9,floor_y-35,cards[i][0],11,MUTED)
		caption(x+9,floor_y-10,cards[i][1],18,cards[i][2])
	caption(right-155,floor_y-64,"F1   Steuerung",13)
	if lab.shrine_ticks > 0:
		caption(28,125,"Adrenalin  %d s" % ceili(lab.shrine_ticks/60.0),14,TEAL)
	if help:
		plate(24,229,389,162,INK)
		var lines := ["STEUERUNG", "WASD   Bewegung     Shift   Dash", "J   Light     K   Heavy     I   Launcher", "L   Block / Parry     U   Volt Upper", "Tab   Fixieren     Q   Ziel wechseln", "R   Neustart     F2   Zuschauen"]
		for i in range(lines.size()):
			caption(40,254+i*24,lines[i],15,TEAL if i==0 else Color.WHITE)
