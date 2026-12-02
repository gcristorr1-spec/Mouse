class_name Util
extends RefCounted

static func tex(path: String, w: int, h: int, color: Color) -> Texture2D:
	if ResourceLoader.exists(path):
		var t = load(path)
		if t is Texture2D:
			return t
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(color)
	return ImageTexture.create_from_image(img)

static func frames_from_strip(path: String, fw: int, fh: int, count: int, color: Color) -> Array:
	var out: Array = []
	var base: Texture2D = tex(path, fw * count, fh, color)
	for i in count:
		var at := AtlasTexture.new()
		at.atlas = base
		at.region = Rect2(i * fw, 0, fw, fh)
		out.append(at)
	return out

static func audio(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		var a = load(path)
		if a is AudioStream:
			return a
	return null

static func play(parent: Node, path: String, vol: float = -6.0) -> void:
	var s := audio(path)
	if s == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = vol
	parent.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
