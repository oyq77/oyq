extends RefCounted


static func build_idle_frames(sheet_path: String, frame_size: Vector2i, frame_count: int = 8, fps: float = 8.0) -> SpriteFrames:
	var frames: SpriteFrames = SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	_add_sheet_animation(frames, "idle", sheet_path, frame_size, frame_count, fps, true)
	return frames


static func build_action_frames(animation_specs: Dictionary, frame_size: Vector2i) -> SpriteFrames:
	var frames: SpriteFrames = SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")

	for action_name: String in animation_specs:
		var spec: Dictionary = animation_specs[action_name] as Dictionary
		var sheet_path: String = String(spec.get("path", ""))
		var frame_count: int = int(spec.get("frame_count", 1))
		var fps: float = float(spec.get("fps", 8.0))
		var loop: bool = bool(spec.get("loop", false))
		_add_sheet_animation(frames, action_name, sheet_path, frame_size, frame_count, fps, loop)

	return frames


static func _add_sheet_animation(frames: SpriteFrames, action_name: String, sheet_path: String, frame_size: Vector2i, frame_count: int, fps: float, loop: bool) -> void:
	var image: Image = Image.new()
	var load_error: Error = image.load(ProjectSettings.globalize_path(sheet_path))
	if load_error != OK:
		return

	var texture: ImageTexture = ImageTexture.create_from_image(image)

	frames.add_animation(action_name)
	frames.set_animation_loop(action_name, loop)
	frames.set_animation_speed(action_name, fps)

	for frame_index: int in range(frame_count):
		var frame_texture: AtlasTexture = AtlasTexture.new()
		frame_texture.atlas = texture
		frame_texture.region = Rect2(
			Vector2(frame_size.x * frame_index, 0),
			Vector2(frame_size.x, frame_size.y)
		)
		frames.add_frame(action_name, frame_texture)
