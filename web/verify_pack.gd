extends SceneTree
## Exercise the exported remaps and UID cache without using the source project.

func _initialize() -> void:
	call_deferred("check")

func check() -> void:
	var manager = root.get_node("GameManager")
	manager.travel_to(&"snow_town", 0, &"from_chapel")
	await manager.travel_finished
	manager.travel_to(&"snow_chapel", 0, &"from_town")
	await manager.travel_finished
	var seats = current_scene.get_node("WhitecandleNavePews").multimesh.instance_count
	var sides = current_scene.get_node("WhitecandleSideBenches").multimesh.instance_count
	# Give the headless audio driver time to release the active tracks.
	for player: AudioStreamPlayer in root.get_node("AudioManager").get_children():
		player.stop()
	for i in 20:
		await process_frame
	if seats != 30 or sides < 9:
		push_error("Missing chapel furniture in exported pack")
		quit(1)
		return
	print("PCK verified: chapel pews=", seats, ", side benches=", sides)
	quit()
