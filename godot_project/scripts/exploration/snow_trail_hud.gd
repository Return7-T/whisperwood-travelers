extends "res://scripts/exploration/town_hud.gd"

func _draw_field() -> void:
	_area(Rect2(-14.0,-29.8,29.0,45.0),Color("55717d"))
	_area(Rect2(-14.0,-28.7,29.0,12.2),Color("90aab4"))
	_area(Rect2(-14.0,-8.5,29.0,2.6),Color("44778c"))
	_road([_ground.SOUTH,_ground.TURN_A,_ground.TURN_B,_ground.CROSS,_ground.UPPER,_ground.FORK,_ground.TOWN])
	_road([_ground.FORK,_ground.ALTAR],true)


func _title() -> void:
	var label := Label.new()
	label.name = "SnowTrailTitle"
	label.text = "初雪林道  ·  Rimewood Pass"
	add_child(label)
	label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	label.position = Vector2(54,get_viewport().get_visible_rect().size.y - 150)
	label.add_theme_font_size_override("font_size",34)
	label.add_theme_color_override("font_color",Color("dfedf3"))
	label.add_theme_color_override("font_outline_color",Color("18252d"))
	label.add_theme_constant_override("outline_size",5)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fade := create_tween()
	fade.tween_interval(2.8)
	fade.tween_property(label,"modulate:a",0.0,0.6)
	fade.tween_callback(label.queue_free)
