extends Node
## Photo album storage. Only real photos added by the player are shown, nothing is generated.
## Photos come from two places: bundled res://assets/album/* and imported user://album/*.

signal changed
signal message(text: String)

const DIR := "user://album"
const INDEX := "user://album/index.json"
const BUNDLED := "res://assets/album"
const MAX_SIDE := 1800
const TYPES := ["jpg", "jpeg", "png", "webp"]

var photos: Array[String] = []      # paths in the player's order
var _hidden: Array[String] = []     # bundled photos the player removed
var _cache := {}
var _js_callback: JavaScriptObject


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	if FileAccess.file_exists(INDEX):
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
		if j is Dictionary:
			for p: String in j.get("order", []):
				if FileAccess.file_exists(p) or ResourceLoader.exists(p):
					photos.append(p)
			_hidden.assign(j.get("hidden", []))
	for f in ResourceLoader.list_directory(BUNDLED):
		var p := BUNDLED + "/" + f
		if f.get_extension().to_lower() in TYPES and p not in photos and p not in _hidden:
			photos.append(p)
	get_window().files_dropped.connect(add_files)


func texture(path: String) -> Texture2D:
	if not _cache.has(path):
		if path.begins_with("res://"):
			_cache[path] = load(path)
		else:
			var im := Image.load_from_file(path)
			_cache[path] = ImageTexture.create_from_image(im) if im else null
	return _cache[path]


func add_files(files: PackedStringArray) -> void:
	var ok := 0
	for f in files:
		if _import(FileAccess.get_file_as_bytes(f)):      # told by the contents: Android gives content:// links without an extension
			ok += 1
	_done(ok, files.size())


func _done(ok: int, total: int) -> void:
	_save()
	if ok < total:
		message.emit("Не получилось добавить: %d. Подходят JPG, PNG и WebP." % (total - ok))
	elif ok > 0:
		message.emit("Фотографий добавлено: %d" % ok)
	if ok > 0:
		Audio.play("photo")


func _import(bytes: PackedByteArray) -> bool:
	if bytes.size() < 16:
		return false
	var im := Image.new()
	var err := ERR_FILE_UNRECOGNIZED
	if bytes[0] == 0xFF and bytes[1] == 0xD8:
		err = im.load_jpg_from_buffer(bytes)
	elif bytes[0] == 0x89 and bytes[1] == 0x50:
		err = im.load_png_from_buffer(bytes)
	elif bytes.slice(8, 12).get_string_from_ascii() == "WEBP":
		err = im.load_webp_from_buffer(bytes)
	if err != OK or im.is_empty():
		return false
	match exif_orientation(bytes):   # phones store portrait photos lying on their side
		3: im.rotate_180()
		6: im.rotate_90(CLOCKWISE)
		8: im.rotate_90(COUNTERCLOCKWISE)
	var side := maxi(im.get_width(), im.get_height())
	if side > MAX_SIDE:
		var k := float(MAX_SIDE) / side
		im.resize(int(im.get_width() * k), int(im.get_height() * k), Image.INTERPOLATE_LANCZOS)
	var path := "%s/%d_%04d.webp" % [DIR, int(Time.get_unix_time_from_system()), randi() % 10000]
	if im.save_webp(path, true, 0.9) != OK:
		return false
	photos.append(path)
	return true


static func exif_orientation(b: PackedByteArray) -> int:
	if b.size() < 4 or b[0] != 0xFF or b[1] != 0xD8:
		return 1
	var i := 2
	while i + 10 < b.size() and b[i] == 0xFF:
		var length := (b[i + 2] << 8) | b[i + 3]
		if b[i + 1] == 0xE1 and b.slice(i + 4, i + 8).get_string_from_ascii() == "Exif":
			var t := i + 10
			var little := b[t] == 0x49
			var u16 := func(o: int) -> int: return (b[o] | b[o + 1] << 8) if little else (b[o] << 8 | b[o + 1])
			var ifd: int = t + (u16.call(t + 4) if little else u16.call(t + 6))
			if ifd + 2 >= b.size():
				return 1
			for n: int in u16.call(ifd):
				var e := ifd + 2 + n * 12
				if e + 10 >= b.size():
					return 1
				if u16.call(e) == 0x0112:
					return u16.call(e + 8)
			return 1
		if b[i + 1] == 0xDA:
			break
		i += 2 + length
	return 1


func move(index: int, step: int) -> int:
	var to := clampi(index + step, 0, photos.size() - 1)
	if to != index:
		var p := photos[index]
		photos.remove_at(index)
		photos.insert(to, p)
		_save()
	return to


func remove(index: int) -> void:
	var p := photos[index]
	photos.remove_at(index)
	_cache.erase(p)
	if p.begins_with("res://"):
		_hidden.append(p)
	else:
		DirAccess.remove_absolute(p)
	_save()


func _save() -> void:
	var f := FileAccess.open(INDEX, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"order": photos, "hidden": _hidden}))
	changed.emit()


## Opens the system file picker (desktop) or the browser's one (web).
func pick(fallback_parent: Node) -> void:
	if OS.has_feature("web"):
		_pick_web()
		return
	var filters := PackedStringArray(["*.jpg,*.jpeg,*.png,*.webp;Фотографии;image/jpeg,image/png,image/webp"])
	if DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		DisplayServer.file_dialog_show("Добавить фотографии", OS.get_system_dir(OS.SYSTEM_DIR_PICTURES), "", false,
			DisplayServer.FILE_DIALOG_MODE_OPEN_FILES, filters,
			func(ok: bool, paths: PackedStringArray, _f: int) -> void: if ok: add_files(paths))
		return
	var d := FileDialog.new()
	d.access = FileDialog.ACCESS_FILESYSTEM
	d.file_mode = FileDialog.FILE_MODE_OPEN_FILES
	d.filters = filters
	d.files_selected.connect(add_files)
	d.visibility_changed.connect(func() -> void: if not d.visible: d.queue_free())
	fallback_parent.add_child(d)
	d.popup_centered(Vector2i(900, 600))


func _pick_web() -> void:
	_js_callback = JavaScriptBridge.create_callback(func(args: Array) -> void:
		var ok := _import(Marshalls.base64_to_raw(str(args[0])))
		_done(1 if ok else 0, 1))
	var window: Variant = JavaScriptBridge.get_interface("window")
	window.meAndYouPhoto = _js_callback
	JavaScriptBridge.eval("""(function(){
		var i=document.createElement('input');i.type='file';i.accept='image/jpeg,image/png,image/webp';i.multiple=true;i.style.display='none';document.body.appendChild(i);
		i.onchange=function(){i.remove();Array.from(i.files).forEach(function(f){var r=new FileReader();
			r.onload=function(){window.meAndYouPhoto(r.result.split(',')[1]||'');};r.readAsDataURL(f);});};
		i.click();})();""", true)
