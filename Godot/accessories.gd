extends RefCounted

# NEON BREAKERS – Ausrüstung und Statur je Figur. Alle fünf Kämpfer stammen aus
# denselben zwei VRoid-Körpern; Umriss und Größe sollen sie auch von weitem trennen.
#   Kai  Stirnband mit langen Enden       Mora  Anker auf dem Rücken, Schulterpanzer
#   Yuna langer Schal, Mondsichel im Haar  Jinx  große Kopfhörer, Neon-Hörner
#   Ren  Katana auf dem Rücken, Schärpe
# Starre Teile hängen an Knochen, Stoffenden sind kleine Knochenketten, die nachschwingen.

const HERO = preload("res://hero.gdshader")
const OUTLINE = preload("res://hero_outline.gdshader")
const GOLD := Color("#d9a24a")
const STEEL := Color("#7f8899")
const DARK := Color("#22252f")

# Breite, Höhe, Tiefe gegenüber dem VRoid-Körper
const BUILD := {
	"Kai": Vector3(1.02, 1.02, 1.02), "Mora": Vector3(1.17, 1.10, 1.17), "Yuna": Vector3(0.97, 1.02, 0.97),
	"Jinx": Vector3(0.98, 0.97, 0.98), "Ren": Vector3(1.0, 1.065, 1.0)}

static var _meshes: Dictionary = {}

static func build_of(char_key: String) -> Vector3:
	return BUILD.get(char_key, Vector3.ONE * 1.02)

# Hängt die Ausrüstung an das Skelett; die Materialien kommen zu hero_mats (Trefferblitz, Teamkante)
static func attach(char_key: String, sk: Skeleton3D, color: Color, hero_mats: Array) -> void:
	match char_key:
		"Kai":
			_part(sk, "J_Bip_C_Head", "kai_band", color, hero_mats, func(p: Array) -> void:
				_band(p, Vector3(0, 1.722, -0.030), Vector2(0.129, 0.140), 0.030, color, Basis(Vector3.RIGHT, -0.16))
				_box(p, Vector3(0, 1.744, 0.108), Vector3(0.070, 0.038, 0.012), STEEL, Basis(Vector3.RIGHT, -0.16))
				_ball(p, Vector3(0, 1.700, -0.172), Vector3(0.026, 0.022, 0.020), color))
			for side in [-1.0, 1.0]:
				_tail(sk, "J_Bip_C_Head", Vector3(0.012 * side, 1.698, -0.176), Vector3(0.16 * side, -0.62, -0.55), 0.50 - 0.05 * side, 0.046, color, hero_mats)
		"Mora":
			_part(sk, "J_Bip_C_UpperChest", "mora_anchor", color, hero_mats, func(p: Array) -> void:
				var tilt := Basis(Vector3.BACK, 0.62)
				var at := Vector3(0.0, 1.16, -0.185)
				var put := func(v: Vector3) -> Vector3: return at + tilt * v
				_rod(p, put.call(Vector3(0, -0.36, 0)), put.call(Vector3(0, 0.36, 0)), 0.026, STEEL)
				_rod(p, put.call(Vector3(-0.17, 0.24, 0)), put.call(Vector3(0.17, 0.24, 0)), 0.021, STEEL)
				_ring(p, put.call(Vector3(0, 0.42, 0)), tilt, 0.062, 0.015, GOLD)
				var last := Vector3.ZERO
				for i in range(9):      # gebogene Arme
					var a := lerpf(-1.18, 1.18, i / 8.0)
					var now: Vector3 = put.call(Vector3(sin(a) * 0.29, 0.02 - cos(a) * 0.37, 0))
					if i > 0:
						_rod(p, last, now, 0.027, STEEL)
					last = now
				for side in [-1.0, 1.0]:
					_cone(p, put.call(Vector3(0.25 * side, -0.11, 0)), put.call(Vector3(0.31 * side, 0.05, 0)), 0.062, color)
				# Kettengurt quer über die Brust
				for i in range(15):
					var a := lerpf(-1.9, 1.9, i / 14.0)
					var c := Vector3(sin(a) * 0.155, 1.155 + sin(a) * 0.105, 0.010 + cos(a) * 0.145)
					_ball(p, c, Vector3(0.019, 0.019, 0.013) if i % 2 == 0 else Vector3(0.013, 0.013, 0.019), STEEL))
			_part(sk, "J_Bip_L_UpperArm", "mora_plate", color, hero_mats, func(p: Array) -> void:
				for i in range(3):      # drei überlappende Platten
					_ball(p, Vector3(0.118 + 0.050 * i, 1.318 - 0.006 * i, -0.022), Vector3(0.078 - 0.008 * i, 0.092 - 0.010 * i, 0.100 - 0.010 * i), DARK if i % 2 == 0 else color.darkened(0.25))
				_cone(p, Vector3(0.105, 1.385, -0.022), Vector3(0.085, 1.505, -0.022), 0.030, GOLD)
				_cone(p, Vector3(0.160, 1.375, -0.022), Vector3(0.190, 1.475, -0.022), 0.024, GOLD))
		"Yuna":
			_part(sk, "J_Bip_C_Neck", "yuna_scarf", color, hero_mats, func(p: Array) -> void:
				_ring(p, Vector3(0, 1.335, -0.022), Basis(Vector3.RIGHT, PI / 2.0 - 0.16).scaled(Vector3(1, 1, 1)), 0.078, 0.033, color)
				_ring(p, Vector3(0, 1.303, -0.016), Basis(Vector3.RIGHT, PI / 2.0 - 0.26), 0.090, 0.031, color.darkened(0.14))
				_ball(p, Vector3(0.050, 1.300, -0.100), Vector3(0.040, 0.034, 0.030), color))
			for side in [0.0, 1.0]:
				_tail(sk, "J_Bip_C_Neck", Vector3(0.060 - 0.035 * side, 1.298, -0.118), Vector3(0.24 - 0.42 * side, -0.55, -0.62), 0.78 - 0.16 * side, 0.088, color, hero_mats)
			_part(sk, "J_Bip_C_Head", "yuna_moon", color, hero_mats, func(p: Array) -> void:
				var last := Vector3.ZERO
				for i in range(11):
					var a := lerpf(-2.3, 2.3, i / 10.0) + 0.5
					var now := Vector3(-0.118, 1.545, 0.052) + Vector3(-0.004 - cos(a) * 0.012, cos(a) * 0.036, sin(a) * 0.036)
					if i > 0:
						_rod(p, last, now, 0.003 + 0.006 * sin(PI * i / 11.0), GOLD, 0.25)
					last = now)
		"Jinx":
			_part(sk, "J_Bip_C_Head", "jinx_phones", color, hero_mats, func(p: Array) -> void:
				var last := Vector3.ZERO
				for i in range(13):
					var a := lerpf(-PI / 2.0, PI / 2.0, i / 12.0)
					var now := Vector3(sin(a) * 0.137, 1.462 + cos(a) * 0.160, -0.020)
					if i > 0:
						_rod(p, last, now, 0.014, DARK)
					last = now
				for side in [-1.0, 1.0]:
					var tone: Color = Color("#ff2f8e") if side > 0.0 else Color("#2fe6ff")
					_disc(p, Vector3(0.140 * side, 1.450, -0.018), Vector3.RIGHT * side, 0.056, 0.050, DARK)
					_disc(p, Vector3(0.168 * side, 1.450, -0.018), Vector3.RIGHT * side, 0.040, 0.014, tone, 1.0)
					# Neon-Hörner, leicht nach außen
					_cone(p, Vector3(0.080 * side, 1.600, -0.020), Vector3(0.128 * side, 1.735, -0.045), 0.030, tone, 0.9))
			_part(sk, "J_Bip_C_Hips", "jinx_panels", color, hero_mats, func(p: Array) -> void:
				for i in range(3):      # Ersatztafeln am Gürtel
					var a := 1.95 + 0.42 * i
					_box(p, Vector3(sin(a) * 0.185, 0.905 - 0.012 * i, cos(a) * 0.145), Vector3(0.085, 0.120, 0.012), [Color("#ff2f8e"), color, Color("#2fe6ff")][i], Basis(Vector3.UP, a) * Basis(Vector3.BACK, 0.15 * (i - 1)), 0.25))
		"Ren":
			_part(sk, "J_Bip_C_UpperChest", "ren_katana", color, hero_mats, func(p: Array) -> void:
				var low := Vector3(0.26, 0.93, -0.200)
				var top := Vector3(-0.185, 1.545, -0.205)
				var dir := (top - low).normalized()
				_rod(p, low, top, 0.021, Color("#1b2138"))
				_rod(p, low - dir * 0.012, low + dir * 0.045, 0.025, GOLD)
				_disc(p, top + dir * 0.008, dir, 0.046, 0.014, GOLD)
				_rod(p, top, top + dir * 0.235, 0.0175, Color("#e9ecf5"))
				for i in range(5):
					_disc(p, top + dir * (0.045 + 0.040 * i), dir, 0.0205, 0.014, color.darkened(0.55))
				# Tragegurt von der rechten Schulter zur linken Hüfte
				var last := Vector3.ZERO
				for i in range(15):
					var a := lerpf(-1.9, 1.9, i / 14.0)
					var now := Vector3(-sin(a) * 0.215, 1.235 + sin(a) * 0.19, 0.000 + cos(a) * 0.178)
					if i > 0:
						_rod(p, last, now, 0.013, Color("#8e1f33"))
					last = now)
			_part(sk, "J_Bip_C_Hips", "ren_sash", color, hero_mats, func(p: Array) -> void:
				_band(p, Vector3(0, 1.055, 0.004), Vector2(0.196, 0.168), 0.072, Color("#8e1f33"))
				_ball(p, Vector3(0.150, 1.050, -0.105), Vector3(0.042, 0.040, 0.036), Color("#a82a40")))
			for side in [0.0, 1.0]:
				_tail(sk, "J_Bip_C_Hips", Vector3(0.155 - 0.03 * side, 1.030, -0.120), Vector3(0.10 - 0.16 * side, -0.9, -0.22), 0.55 - 0.10 * side, 0.072, Color("#a82a40"), hero_mats)

# ---------------------------------------------------------------- Bausteine

static func _material(hero_mats: Array, rim: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = HERO
	mat.set_shader_parameter("vertex_ink", 1.0)
	mat.set_shader_parameter("rim_color", rim.lightened(0.25))
	mat.set_shader_parameter("shade_color", Color(0.62, 0.64, 0.86))
	mat.set_shader_parameter("gloss", 0.30)
	var outl := ShaderMaterial.new()
	outl.shader = OUTLINE
	outl.set_shader_parameter("width", 0.0036)
	outl.set_shader_parameter("darkness", 0.02)
	mat.next_pass = outl
	hero_mats.append(mat)
	return mat

# Starres Teil aus Grundkörpern, alles in Modellkoordinaten der T-Pose beschrieben
static func _part(sk: Skeleton3D, bone: String, key: String, color: Color, hero_mats: Array, fill: Callable) -> void:
	var idx := sk.find_bone(bone)
	if idx < 0:
		return
	var id := key + color.to_html()
	if not _meshes.has(id):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		fill.call([st])
		_meshes[id] = st.commit()
	var holder := BoneAttachment3D.new()
	holder.name = "Gear_" + key
	sk.add_child(holder)
	holder.bone_name = bone
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[id]
	mi.material_override = _material(hero_mats, color)
	mi.transform = sk.get_bone_global_rest(idx).affine_inverse()
	holder.add_child(mi)

static func _add(p: Array, mesh: PrimitiveMesh, xf: Transform3D, color: Color, glow := 0.0) -> void:
	var st: SurfaceTool = p[0]
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var nb := xf.basis.inverse().transposed()
	var ink := color.srgb_to_linear()
	ink.a = 1.0 - clampf(glow, 0.0, 1.0)      # Alpha trägt das Eigenleuchten
	for i in arrays[Mesh.ARRAY_INDEX]:
		st.set_color(ink)
		st.set_normal((nb * normals[i]).normalized())
		st.add_vertex(xf * verts[i])

static func _toward(dir: Vector3) -> Basis:      # Y-Achse zeigt nach dir
	var y := dir.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y))

static func _rod(p: Array, a: Vector3, b: Vector3, radius: float, color: Color, glow := 0.0) -> void:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = a.distance_to(b) + radius * 2.0
	m.radial_segments = 8
	m.rings = 2
	_add(p, m, Transform3D(_toward(b - a), (a + b) * 0.5), color, glow)

static func _disc(p: Array, at: Vector3, axis: Vector3, radius: float, height: float, color: Color, glow := 0.0) -> void:
	var m := CylinderMesh.new()
	m.top_radius = radius * 0.94
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = 16
	m.rings = 1
	_add(p, m, Transform3D(_toward(axis), at), color, glow)

static func _cone(p: Array, base: Vector3, tip: Vector3, radius: float, color: Color, glow := 0.0) -> void:
	var m := CylinderMesh.new()
	m.top_radius = 0.0015
	m.bottom_radius = radius
	m.height = base.distance_to(tip)
	m.radial_segments = 10
	m.rings = 1
	_add(p, m, Transform3D(_toward(tip - base), (base + tip) * 0.5), color, glow)

static func _ball(p: Array, at: Vector3, size: Vector3, color: Color) -> void:
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 2.0
	m.radial_segments = 14
	m.rings = 8
	_add(p, m, Transform3D(Basis.from_scale(size), at), color)

static func _box(p: Array, at: Vector3, size: Vector3, color: Color, turn := Basis.IDENTITY, glow := 0.0) -> void:
	var m := BoxMesh.new()
	m.size = size
	_add(p, m, Transform3D(turn, at), color, glow)

static func _ring(p: Array, at: Vector3, turn: Basis, radius: float, tube: float, color: Color) -> void:
	var m := TorusMesh.new()
	m.inner_radius = radius - tube
	m.outer_radius = radius + tube
	m.rings = 20
	m.ring_segments = 8
	_add(p, m, Transform3D(turn * Basis(Vector3.RIGHT, PI / 2.0), at), color)

# Ovales Band um Kopf oder Hüfte
static func _band(p: Array, at: Vector3, radii: Vector2, height: float, color: Color, turn := Basis.IDENTITY) -> void:
	var m := CylinderMesh.new()
	m.top_radius = 1.0
	m.bottom_radius = 1.0
	m.height = height
	m.radial_segments = 28
	m.rings = 1
	m.cap_top = false
	m.cap_bottom = false
	_add(p, m, Transform3D(turn * Basis.from_scale(Vector3(radii.x, 1.0, radii.y)), at), color)

# Flatterndes Stoffende: eigene kleine Knochenkette mit Federung
static func _tail(sk: Skeleton3D, bone: String, at: Vector3, dir: Vector3, length: float, width: float, color: Color, hero_mats: Array) -> void:
	var idx := sk.find_bone(bone)
	if idx < 0:
		return
	const JOINTS := 6
	var step := length / float(JOINTS - 1)
	var holder := BoneAttachment3D.new()
	holder.name = "GearTail"
	sk.add_child(holder)
	holder.bone_name = bone
	var chain := Skeleton3D.new()
	chain.name = "Chain"
	# Kette zeigt entlang -Y ihres eigenen Raums
	chain.transform = sk.get_bone_global_rest(idx).affine_inverse() * Transform3D(_toward(-dir), at)
	holder.add_child(chain)
	var bind := Skin.new()
	for i in range(JOINTS):
		chain.add_bone("t%d" % i)
		if i > 0:
			chain.set_bone_parent(i, i - 1)
		chain.set_bone_rest(i, Transform3D(Basis.IDENTITY, Vector3.ZERO if i == 0 else Vector3(0, -step, 0)))
		bind.add_bind(i, Transform3D(Basis.IDENTITY, Vector3(0, step * i, 0)))
	chain.reset_bone_poses()
	var mi := MeshInstance3D.new()
	mi.mesh = _tail_mesh(JOINTS, step, width, color)
	mi.skin = bind
	mi.material_override = _material(hero_mats, color)
	chain.add_child(mi)
	mi.skeleton = NodePath("..")
	if DisplayServer.get_name() == "headless":
		return
	var spring := SpringBoneSimulator3D.new()
	chain.add_child(spring)
	spring.setting_count = 1
	spring.set_root_bone(0, 0)
	spring.set_end_bone(0, JOINTS - 1)
	spring.set_stiffness(0, 0.55)
	spring.set_drag(0, 0.30)
	spring.set_gravity(0, 0.35)
	spring.set_gravity_direction(0, Vector3(-0.25, -1.0, 0.1).normalized())
	spring.set_radius(0, 0.01)

static func _tail_mesh(joints: int, step: float, width: float, color: Color) -> ArrayMesh:
	var id := "tail%s%.3f%.3f" % [color.to_html(), step, width]
	if _meshes.has(id):
		return _meshes[id]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array = []
	var ink := color.srgb_to_linear()
	for i in range(joints):
		var u := float(i) / float(joints - 1)
		var w := width * (0.34 + 0.30 * u if i < joints - 1 else 0.10)      # wird breiter, endet spitz
		var t := 0.006
		rows.append([Vector3(-w, -step * i, 0), Vector3(0, -step * i, t), Vector3(w, -step * i, 0), Vector3(0, -step * i, -t)])
	for i in range(joints - 1):
		for s in range(4):
			var quad := [[i, s], [i + 1, (s + 1) % 4], [i + 1, s], [i, s], [i, (s + 1) % 4], [i + 1, (s + 1) % 4]]
			for q in quad:
				st.set_color(Color(ink * (1.0 - 0.35 * float(q[0]) / joints), 1.0))
				st.set_bones(PackedInt32Array([int(q[0]), 0, 0, 0]))
				st.set_weights(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
				st.set_normal([Vector3(-0.9, 0, 0.2), Vector3(0, 0, 1), Vector3(0.9, 0, -0.2), Vector3(0, 0, -1)][int(q[1])].normalized())
				st.add_vertex(rows[int(q[0])][int(q[1])])
	var mesh := st.commit()
	_meshes[id] = mesh
	return mesh
