extends SceneTree

# Konvertiert die Poly-Haven-4K-Quellen (Textures 2) in spielbare 2K-Texturen
# unter Godot/art/pbr/{wood,stone,hdri}/.
# Aufruf (aus Repo-Wurzel):
#   godot --headless --path Godot --script ../Tools/convert_pbr.gd

const SRC := "C:/Users/goerk/Desktop/Texture/Textures 2"
const DST := "res://art/pbr"
const SIZE := 2048
const HDRI_SIZE := Vector2i(2048, 1024)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DST + "/wood"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DST + "/stone"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DST + "/hdri"))
	_convert_set("wood", "wooden wall/textures", "japanese_wooden_wall", "japanese_wooden_wall")
	_convert_set("stone", "stone tiles/textures", "stone_tiles", "stone_tiles")
	_convert_hdri("sunset/belfast_sunset_4k.exr", "belfast_sunset_2k.exr")
	quit(0)

func _convert_set(folder: String, src_sub: String, base: String, out_base: String) -> void:
	# Albedo (JPG)
	_convert_image("%s/%s/%s_diff_4k.jpg" % [SRC, src_sub, base], "%s/%s/%s_diff_2k.jpg" % [DST, folder, out_base], _fit_square(), false, 0.92)
	# Normal Map (nor_gl EXR) -> PNG
	_convert_normal("%s/%s/%s_nor_gl_4k.exr" % [SRC, src_sub, base], "%s/%s/%s_nor_gl_2k.png" % [DST, folder, out_base])
	# Roughness (EXR) -> Graustufen-PNG
	_convert_rough("%s/%s/%s_rough_4k.exr" % [SRC, src_sub, base], "%s/%s/%s_rough_2k.png" % [DST, folder, out_base])

func _fit_square() -> Vector2i:
	return Vector2i(SIZE, SIZE)

func _load(path: String) -> Image:
	var img := Image.new()
	var err := img.load(path)
	if err != OK:
		print("LOAD FAILED ", path, " err=", err)
		return null
	return img

func _convert_image(src: String, dst: String, target: Vector2i, grayscale: bool, quality := 0.92) -> void:
	var img := _load(src)
	if img == null:
		return
	print("  ", src.get_file(), " ", img.get_width(), "x", img.get_height(), " fmt=", img.get_format())
	img.convert(Image.FORMAT_RGB8)
	if img.get_size() != target:
		img.resize(target.x, target.y, Image.INTERPOLATE_LANCZOS)
	var out_path := ProjectSettings.globalize_path(dst)
	var err := OK
	if dst.ends_with(".jpg"):
		err = img.save_jpg(out_path, quality)
	elif dst.ends_with(".png"):
		err = img.save_png(out_path)
	if err != OK:
		print("SAVE FAILED ", dst, " err=", err)
	else:
		print("  -> ", dst)

func _convert_normal(src: String, dst: String) -> void:
	var img := _load(src)
	if img == null:
		return
	print("  normal ", src.get_file(), " fmt=", img.get_format())
	# EXR-Normalen können vorzeichenbehaftet [-1,1] oder bereits [0,1] vorliegen.
	img.convert(Image.FORMAT_RGBAF)
	var lo := 1e9
	var hi := -1e9
	var w := img.get_width()
	var h := img.get_height()
	for y in range(0, h, 64):
		for x in range(0, w, 64):
			var c := img.get_pixel(x, y)
			lo = minf(lo, minf(c.r, minf(c.g, c.b)))
			hi = maxf(hi, maxf(c.r, maxf(c.g, c.b)))
	print("    normal range ", lo, " .. ", hi)
	var signed := lo < -0.05
	img.convert(Image.FORMAT_RGB8) if not signed else null
	if signed:
		# -1..1 -> 0..1
		var w2 := img.get_width()
		var h2 := img.get_height()
		for y in range(h2):
			for x in range(w2):
				var c2 := img.get_pixel(x, y)
				img.set_pixel(x, y, Color(clampf(c2.r * 0.5 + 0.5, 0.0, 1.0), clampf(c2.g * 0.5 + 0.5, 0.0, 1.0), clampf(c2.b * 0.5 + 0.5, 0.0, 1.0), 1.0))
	else:
		img.convert(Image.FORMAT_RGB8)
	if img.get_size() != _fit_square():
		img.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
	var err := img.save_png(ProjectSettings.globalize_path(dst))
	print("  -> ", dst, " err=", err)

func _convert_rough(src: String, dst: String) -> void:
	var img := _load(src)
	if img == null:
		return
	print("  rough ", src.get_file(), " fmt=", img.get_format())
	img.convert(Image.FORMAT_RGBF)
	var lo := 1e9
	var hi := -1e9
	var w := img.get_width()
	var h := img.get_height()
	for y in range(0, h, 64):
		for x in range(0, w, 64):
			var v := img.get_pixel(x, y).r
			lo = minf(lo, v)
			hi = maxf(hi, v)
	print("    rough range ", lo, " .. ", hi)
	img.convert(Image.FORMAT_RGB8)
	if img.get_size() != _fit_square():
		img.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
	var err := img.save_png(ProjectSettings.globalize_path(dst))
	print("  -> ", dst, " err=", err)

func _convert_hdri(src: String, dst_name: String) -> void:
	var img := _load("%s/%s" % [SRC, src])
	if img == null:
		return
	print("  hdri ", src, " ", img.get_width(), "x", img.get_height(), " fmt=", img.get_format())
	img.convert(Image.FORMAT_RGBF)
	if img.get_size() != HDRI_SIZE:
		img.resize(HDRI_SIZE.x, HDRI_SIZE.y, Image.INTERPOLATE_LANCZOS)
	var dst := "%s/hdri/%s" % [DST, dst_name]
	var err := img.save_exr(ProjectSettings.globalize_path(dst), false)
	print("  -> ", dst, " err=", err)
