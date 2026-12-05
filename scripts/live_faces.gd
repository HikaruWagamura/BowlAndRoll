class_name LiveFaces
extends RefCounted

## Club portraits for Live Game. You pick a face. AI rivals are named.

const FACE_COLORS: Array[Color] = [
	Color("#F5C84B"),
	Color("#E12A32"),
	Color("#1C6CFF"),
	Color("#7A3DFF"),
	Color("#5AD4EA"),
	Color("#2DBE6C"),
	Color("#E07A2A"),
	Color("#F4F7FF"),
]

const RIVALS := [
	{"name": "Marlow", "mark": "MA", "skill": 0, "color": 1},
	{"name": "Vesper", "mark": "VE", "skill": 1, "color": 2},
	{"name": "Nash", "mark": "NA", "skill": 1, "color": 0},
	{"name": "Sable", "mark": "SA", "skill": 2, "color": 3},
	{"name": "Quinn", "mark": "QU", "skill": 0, "color": 4},
	{"name": "Rook", "mark": "RO", "skill": 2, "color": 7},
	{"name": "Ivy", "mark": "IV", "skill": 1, "color": 5},
	{"name": "Holt", "mark": "HO", "skill": 2, "color": 6},
]


static func color_at(index: int) -> Color:
	return FACE_COLORS[clampi(index, 0, FACE_COLORS.size() - 1)]


static func ink_for(fill: Color) -> Color:
	var luma := fill.r * 0.3 + fill.g * 0.6 + fill.b * 0.1
	if luma > 0.55:
		return Color("#07101C")
	return Color("#F4F7FF")


static func rival_at(index: int) -> Dictionary:
	return RIVALS[clampi(index, 0, RIVALS.size() - 1)]


static func random_rival() -> Dictionary:
	return RIVALS[randi() % RIVALS.size()]


static func photo_path() -> String:
	return "user://live_face.png"


static func load_photo() -> Texture2D:
	if not FileAccess.file_exists(photo_path()):
		return null
	var img := Image.new()
	if img.load(photo_path()) != OK:
		return null
	return ImageTexture.create_from_image(img)


static func save_photo(image: Image) -> void:
	if image == null:
		return
	var copy := square_image(image)
	if copy.get_width() > 512:
		copy.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	copy.save_png(photo_path())


static func load_from_path(path: String) -> Image:
	var cleaned := path.strip_edges()
	if cleaned.begins_with("file://"):
		cleaned = cleaned.substr(7)
		while cleaned.begins_with("//"):
			cleaned = cleaned.substr(1)
	if cleaned == "":
		return null
	var image := Image.new()
	if not _is_content_uri(cleaned) and FileAccess.file_exists(cleaned) and image.load(cleaned) == OK:
		return _ready_image(image)
	var bytes := _bytes_from_path(cleaned)
	if bytes.is_empty():
		return null
	return load_from_bytes(bytes)


static func _is_content_uri(path: String) -> bool:
	return path.begins_with("content://") or path.begins_with("android.resource://")


static func _bytes_from_path(path: String) -> PackedByteArray:
	# Android's picker hands back content://, not a real file. Image.load()
	# fails on that URI and used to return without a toast. FileAccess and the
	# Android ContentResolver can still read the bytes.
	if _is_content_uri(path):
		var from_uri := FileAccess.get_file_as_bytes(path)
		if not from_uri.is_empty():
			return from_uri
		var android_bytes := _android_uri_bytes(path)
		if not android_bytes.is_empty():
			return android_bytes
	if FileAccess.file_exists(path):
		var from_file := FileAccess.get_file_as_bytes(path)
		if not from_file.is_empty():
			return from_file
	var file := FileAccess.open(path, FileAccess.READ)
	if file != null:
		var buf := file.get_buffer(file.get_length())
		file.close()
		if not buf.is_empty():
			return buf
	if _is_content_uri(path):
		return _android_uri_bytes(path)
	return PackedByteArray()


static func _android_uri_bytes(path: String) -> PackedByteArray:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return PackedByteArray()
	var runtime: Object = Engine.get_singleton("AndroidRuntime")
	if runtime == null:
		return PackedByteArray()
	if runtime.has_method("updatePersistableUriPermission"):
		runtime.updatePersistableUriPermission(path, true)
	var activity: Variant = runtime.getActivity()
	if activity == null:
		return PackedByteArray()
	var uri_class: Variant = JavaClassWrapper.wrap("android.net.Uri")
	if uri_class == null:
		return PackedByteArray()
	var uri: Variant = uri_class.parse(path)
	if uri == null:
		return PackedByteArray()
	var resolver: Variant = activity.getContentResolver()
	if resolver == null:
		return PackedByteArray()
	var stream: Variant = resolver.openInputStream(uri)
	if stream == null:
		return PackedByteArray()
	var raw: Variant = null
	if stream.has_method("readAllBytes"):
		raw = stream.readAllBytes()
	stream.close()
	if raw is PackedByteArray:
		return raw
	return PackedByteArray()


static func load_from_bytes(bytes: PackedByteArray) -> Image:
	if bytes.size() < 8:
		return null
	var image := Image.new()
	if bytes[0] == 0x89 and image.load_png_from_buffer(bytes) == OK:
		return _ready_image(image)
	if bytes[0] == 0xFF and image.load_jpg_from_buffer(bytes) == OK:
		return _ready_image(image)
	if bytes.size() > 11 and bytes[8] == 0x57 and image.load_webp_from_buffer(bytes) == OK:
		return _ready_image(image)
	if image.load_jpg_from_buffer(bytes) == OK:
		return _ready_image(image)
	if image.load_png_from_buffer(bytes) == OK:
		return _ready_image(image)
	return null


static func square_image(image: Image) -> Image:
	return crop_rect(image, Vector2.ZERO, 0.0)


static func crop_rect(image: Image, origin: Vector2, side: float) -> Image:
	if image == null:
		return null
	var copy := image.duplicate() as Image
	if copy.is_compressed():
		copy.decompress()
	copy.convert(Image.FORMAT_RGBA8)
	var wide := copy.get_width()
	var high := copy.get_height()
	if wide < 1 or high < 1:
		return copy
	var crop := int(round(side)) if side > 1.0 else mini(wide, high)
	crop = clampi(crop, 1, mini(wide, high))
	var x := int(round(origin.x))
	var y := int(round(origin.y))
	if side <= 1.0:
		x = (wide - crop) / 2
		y = (high - crop) / 2
	x = clampi(x, 0, wide - crop)
	y = clampi(y, 0, high - crop)
	return copy.get_region(Rect2i(x, y, crop, crop))


static func list_device_photos(limit: int = 24) -> PackedStringArray:
	var out := PackedStringArray()
	var folders := PackedStringArray()
	folders.append(OS.get_system_dir(OS.SYSTEM_DIR_PICTURES))
	folders.append(OS.get_system_dir(OS.SYSTEM_DIR_DCIM))
	if OS.get_name() == "Android":
		folders.append("/storage/emulated/0/DCIM/Camera")
		folders.append("/storage/emulated/0/Pictures")
	var args := OS.get_cmdline_user_args()
	if args.has("--photodump") or args.has("--menutest"):
		folders.append("/tmp/bowl-photos")
	for folder in folders:
		if folder == "" or out.size() >= limit:
			continue
		_collect_photos(folder, out, limit, 0)
	return out


static func _collect_photos(folder: String, out: PackedStringArray, limit: int, depth: int) -> void:
	if depth > 1 or folder == "" or out.size() >= limit:
		return
	var dir := DirAccess.open(folder)
	if dir == null:
		return
	dir.list_dir_begin()
	var name := dir.get_next()
	var seen := 0
	while name != "" and out.size() < limit and seen < 80:
		seen += 1
		if not name.begins_with("."):
			var full := folder.path_join(name)
			if dir.current_is_dir():
				_collect_photos(full, out, limit, depth + 1)
			else:
				var lower := name.to_lower()
				if lower.ends_with(".jpg") or lower.ends_with(".jpeg") or lower.ends_with(".png") or lower.ends_with(".webp"):
					out.append(full)
		name = dir.get_next()
	dir.list_dir_end()


static func _ready_image(image: Image) -> Image:
	if image == null:
		return null
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	return image
