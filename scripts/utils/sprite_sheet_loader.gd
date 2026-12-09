class_name SpriteSheetLoader
extends RefCounted

## Construye un SpriteFrames real a partir de una hoja de sprites PNG en grilla.
static func build_sprite_frames(
	texture_path: String,
	frame_w: int,
	frame_h: int,
	animations: Array
) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")

	var tex: Texture2D = load(texture_path)
	if tex == null:
		push_error("SpriteSheetLoader: No se pudo cargar textura: " + texture_path)
		return frames

	for spec in animations:
		var anim_name: String = spec["name"]
		var row: int = spec["row"]
		var count: int = spec["count"]
		var fps: float = spec.get("fps", 8.0)
		var loop: bool = spec.get("loop", true)

		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, fps)
		frames.set_animation_loop(anim_name, loop)

		for col in range(count):
			var atlas := AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = Rect2(col * frame_w, row * frame_h, frame_w, frame_h)
			frames.add_frame(anim_name, atlas)

	return frames
