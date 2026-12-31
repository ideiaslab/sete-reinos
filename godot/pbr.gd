extends RefCounted

# Texturas PBR geradas no aparelho (albedo + normal + rugosidade).
# São brancas/acinzentadas para serem tingidas pela cor do material ou da instância.

static func _hash(x: int, y: int) -> float:
	var h: int = (x * 374761393 + y * 668265263) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	h = (h ^ (h >> 16)) & 0xFFFFFFFF
	return float(h) / 4294967296.0


static func _vnoise(x: float, y: float) -> float:
	var ix := int(floor(x))
	var iy := int(floor(y))
	var fx := x - float(ix)
	var fy := y - float(iy)
	var ux := fx * fx * (3.0 - 2.0 * fx)
	var uy := fy * fy * (3.0 - 2.0 * fy)
	var a := _hash(ix, iy)
	var b := _hash(ix + 1, iy)
	var c := _hash(ix, iy + 1)
	var d := _hash(ix + 1, iy + 1)
	return lerpf(lerpf(a, b, ux), lerpf(c, d, ux), uy)


static func _fbm(x: float, y: float) -> float:
	return _vnoise(x, y) * 0.55 + _vnoise(x * 2.03 + 5.1, y * 2.03 + 1.7) * 0.28 + _vnoise(x * 4.1 + 9.0, y * 4.1 + 3.0) * 0.17


static func _normal_tex(size: int, heights: PackedFloat32Array, strength: float) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in range(size):
		for x in range(size):
			var hl := heights[y * size + ((x - 1 + size) % size)]
			var hr := heights[y * size + ((x + 1) % size)]
			var hu := heights[((y - 1 + size) % size) * size + x]
			var hd := heights[((y + 1) % size) * size + x]
			var n := Vector3((hl - hr) * strength, (hd - hu) * strength, 1.0).normalized()
			img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
	return ImageTexture.create_from_image(img)


static func _apply_filter(mat: StandardMaterial3D) -> void:
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


# Chão: manchas de terra/relva. A cor de cada reino vem dos vértices.
static func ground_material() -> StandardMaterial3D:
	var size := 96
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var rough_img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in range(size):
		for x in range(size):
			var n1 := _fbm(float(x) * 0.09, float(y) * 0.09)
			var n2 := _vnoise(float(x) * 0.47, float(y) * 0.47)
			var v := clampf(0.88 + n1 * 0.14 + (n2 - 0.5) * 0.08, 0.78, 1.0)
			img.set_pixel(x, y, Color(v * 0.98, v, v * 0.94))
			var r := clampf(0.72 + (1.0 - n1) * 0.26, 0.0, 1.0)
			rough_img.set_pixel(x, y, Color(r, r, r))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness_texture = ImageTexture.create_from_image(rough_img)
	mat.roughness = 1.0
	mat.metallic = 0.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.uv1_scale = Vector3(420.0, 210.0, 1.0)
	_apply_filter(mat)
	return mat


# Parede de reboco.
static func plaster_material() -> StandardMaterial3D:
	var size := 96
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var heights := PackedFloat32Array()
	heights.resize(size * size)
	for y in range(size):
		for x in range(size):
			var n := _fbm(float(x) * 0.11, float(y) * 0.11)
			var fine := _vnoise(float(x) * 0.55, float(y) * 0.55)
			var v := clampf(0.90 + n * 0.10 + (fine - 0.5) * 0.04, 0.82, 1.0)
			img.set_pixel(x, y, Color(v, v * 0.985, v * 0.95))
			heights[y * size + x] = n * 0.85 + fine * 0.15
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.normal_enabled = true
	mat.normal_texture = _normal_tex(size, heights, 0.8)
	mat.roughness = 0.92
	mat.uv1_scale = Vector3(3.0, 2.0, 1.0)
	_apply_filter(mat)
	return mat


# Telhado de telhas sobrepostas.
static func roof_material() -> StandardMaterial3D:
	var size := 96
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var heights := PackedFloat32Array()
	heights.resize(size * size)
	for y in range(size):
		for x in range(size):
			var row := int(floor(float(y) / 8.0))
			var off := (row % 2) * 6
			var col_i := int(floor(float(x + off) / 12.0))
			var ex := fmod(float(x + off), 12.0)
			var ey := fmod(float(y), 8.0)
			var shade := 0.76 + 0.14 * _vnoise(float(col_i) * 3.7, float(row) * 5.3)
			if ey < 1.3 or ex < 1.0:
				shade *= 0.68
			shade = clampf(shade, 0.45, 1.0)
			img.set_pixel(x, y, Color(shade, shade, shade))
			heights[y * size + x] = (ey / 8.0) * 0.7 + (1.0 - ex / 12.0) * 0.3
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.normal_enabled = true
	mat.normal_texture = _normal_tex(size, heights, 3.0)
	mat.roughness = 0.86
	mat.uv1_scale = Vector3(2.5, 2.0, 1.0)
	_apply_filter(mat)
	return mat


# Telhado de palha: fios na vertical e pontas claras, cor tingida pela instância.
static func thatch_material() -> StandardMaterial3D:
	var size := 96
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var heights := PackedFloat32Array()
	heights.resize(size * size)
	for y in range(size):
		for x in range(size):
			var row := int(floor(float(y) / 12.0))
			var strand := _fbm(float(x + row * 7) * 0.55, float(y) * 0.07)
			var tip := fmod(float(y), 12.0) / 12.0
			var v := clampf(0.64 + strand * 0.42 - tip * 0.12, 0.42, 1.0)
			img.set_pixel(x, y, Color(v, v * 0.96, v * 0.88))
			heights[y * size + x] = strand * 0.8 + tip * 0.2
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.normal_enabled = true
	mat.normal_texture = _normal_tex(size, heights, 3.4)
	mat.roughness = 1.0
	mat.uv1_scale = Vector3(2.5, 2.0, 1.0)
	_apply_filter(mat)
	return mat


# Terra batida das estradas: cor de barro claro, textura fina.
static func dirt_material() -> StandardMaterial3D:
	var size := 96
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in range(size):
		for x in range(size):
			var n := _fbm(float(x) * 0.10, float(y) * 0.10)
			var fine := _vnoise(float(x) * 0.60, float(y) * 0.60)
			var v := clampf(0.80 + n * 0.22 + (fine - 0.5) * 0.12, 0.58, 1.0)
			img.set_pixel(x, y, Color(v, v * 0.96, v * 0.88))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 0.96
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.uv1_scale = Vector3(1.2, 5.0, 1.0)
	_apply_filter(mat)
	return mat


# Pedra de castelo: blocos claros com junta escura. Usa cor da instância.
static func stone_material() -> StandardMaterial3D:
	var size := 96
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var heights := PackedFloat32Array()
	heights.resize(size * size)
	for y in range(size):
		for x in range(size):
			var row := int(floor(float(y) / 16.0))
			var off := (row % 2) * 16
			var ex := fmod(float(x + off), 32.0)
			var ey := fmod(float(y), 16.0)
			var shade := 0.86 + 0.12 * _vnoise(float(int((x + off) / 32.0)) * 4.1, float(row) * 3.7)
			if ey < 1.6 or ex < 1.6:
				shade *= 0.70
			shade = clampf(shade, 0.5, 1.0)
			img.set_pixel(x, y, Color(shade, shade, shade))
			heights[y * size + x] = (1.0 - ey / 16.0) * 0.6 + (1.0 - ex / 32.0) * 0.4
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.normal_enabled = true
	mat.normal_texture = _normal_tex(size, heights, 2.2)
	mat.roughness = 0.92
	mat.uv1_scale = Vector3(1.0, 1.0, 1.0)
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(0.28, 0.28, 0.28)
	_apply_filter(mat)
	return mat


# Madeira de tábua: veios e juntas. Tingida pela cor da instância.
static func planks_material() -> StandardMaterial3D:
	var size := 96
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var heights := PackedFloat32Array()
	heights.resize(size * size)
	for y in range(size):
		for x in range(size):
			var ex := fmod(float(x), 24.0)
			var grain := _fbm(float(x) * 0.25, float(y) * 0.05)
			var v := clampf(0.72 + grain * 0.26, 0.45, 1.0)
			if ex < 1.4:
				v *= 0.58
			img.set_pixel(x, y, Color(v, v * 0.97, v * 0.92))
			heights[y * size + x] = grain * 0.6 + (1.0 - ex / 24.0) * 0.4
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.normal_enabled = true
	mat.normal_texture = _normal_tex(size, heights, 1.8)
	mat.roughness = 0.88
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(0.32, 0.32, 0.32)
	_apply_filter(mat)
	return mat


# Casca de árvore: fibras na vertical.
static func bark_material() -> StandardMaterial3D:
	var size := 96
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var heights := PackedFloat32Array()
	heights.resize(size * size)
	for y in range(size):
		for x in range(size):
			var fibre := _fbm(float(x) * 0.42, float(y) * 0.06)
			var knot := _vnoise(float(x) * 0.13, float(y) * 0.13)
			var v := clampf(0.62 + fibre * 0.32 + (knot - 0.5) * 0.16, 0.35, 1.0)
			img.set_pixel(x, y, Color(v * 0.62, v * 0.52, v * 0.42))
			heights[y * size + x] = fibre * 0.7 + knot * 0.3
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.normal_enabled = true
	mat.normal_texture = _normal_tex(size, heights, 3.2)
	mat.roughness = 0.95
	mat.uv1_scale = Vector3(2.0, 3.0, 1.0)
	_apply_filter(mat)
	return mat
