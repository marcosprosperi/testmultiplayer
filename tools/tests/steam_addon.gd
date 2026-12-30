extends SceneTree
## Whether the installed GodotSteam has what SteamNet uses (no Steam client needed):
##   godot --headless --path . -s tools/tests/steam_addon.gd
func _initialize() -> void:
	await process_frame
	if not Engine.has_singleton("Steam"):
		print("GodotSteam isn't installed")
	else:
		var missing = root.get_node("SteamNet").what_is_missing(Engine.get_singleton("Steam"))
		print("FITS" if missing.is_empty() else "MISSING: " + ", ".join(missing))
	quit()
