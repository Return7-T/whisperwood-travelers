extends RefCounted
## The regular snow wolf also boots in a Mac project launched directly with
## --path, where a brand new PNG can exist before the Godot editor imports it.

const ART := "res://assets/monsters/snow_trail/mon_rime_wolf_nano_v2.png"


static func from_path(path: String) -> Texture2D:
	# Exported builds already package the imported resource, not a raw PNG.
	# Old wolves, boars, hares and bosses use the normal import path.
	if path != ART or ResourceLoader.has_cached(path) or not FileAccess.file_exists(ART):
		return load(path) as Texture2D

	var record := ConfigFile.new()
	var import_file := ART + ".import"
	if FileAccess.file_exists(import_file) and record.load(import_file) == OK:
		var remap: String = record.get_value("remap", "path", "")
		if not remap.is_empty() and FileAccess.file_exists(remap):
			return load(path) as Texture2D

	# Decode exactly the same artwork. Register it under the same path so the
	# turn-order portrait, HUD and rig share one decoded, alpha-aware texture.
	var original := Image.new()
	if original.load_png_from_buffer(FileAccess.get_file_as_bytes(ART)) == OK and not original.is_empty():
		var texture := ImageTexture.create_from_image(original)
		texture.take_over_path(ART)
		return texture
	# Do not silently swallow a corrupt or missing source on disk.
	return load(path) as Texture2D
