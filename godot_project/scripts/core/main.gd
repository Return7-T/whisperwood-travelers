extends Node

# Some encounters share a PackedScene but use different meshes and shaders.
const FOREST := [&"field", &"boss", &"training", &"wild"]
const WINTER := [&"snow_trail", &"snow_town", &"snow_chapel", &"snow_boss", &"snow_wild"]


func _ready() -> void:
	if OS.has_feature("web"):
		_prepare_web.call_deferred()
	else:
		GameManager.travel_to.call_deferred(&"town")


func _prepare_web() -> void:
	# The HTML loading screen still covers the canvas. No input, music, travel
	# signals while rendering the initial frames of each setting.
	GameManager.transitioning = true
	GameManager.set_process_input(false)
	var stages := FOREST + WINTER
	for i in stages.size():
		var key: StringName = stages[i]
		var optional := i >= FOREST.size()
		JavaScriptBridge.eval("window.prepareStage?.('%s', %d, %d, %s)" % [
			key, i, stages.size() + 1, str(optional)])
		await get_tree().process_frame
		if optional and JavaScriptBridge.eval("window.skipWinter === true"):
			break
		var packed := load(GameManager.LOCATIONS[key]) as PackedScene
		if not packed:
			continue
		GameManager.current_location = key
		var stage := packed.instantiate()
		stage.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(stage)
		# Particle draw passes and shadow variants can appear on the second frame.
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		GameManager.retain_web_materials(stage)
		stage.free()
		await get_tree().process_frame

	JavaScriptBridge.eval("window.prepareStage?.('town', %d, %d, false)" % [
		stages.size(), stages.size() + 1])
	GameManager.current_location = &""
	GameManager.transitioning = false
	GameManager.set_process_input(true)
	GameManager.travel_to(&"town")
