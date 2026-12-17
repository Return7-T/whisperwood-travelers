extends CanvasLayer
## Short-lived, non-interactive overlays. Durations are in presentation time,
## independent of a paused battle or a hit stop.

const FILIGREE := preload("res://assets/ui/ui_title_ornament.png")
const BURST := preload("res://assets/ui/icon_burst.png")
const BANNER := preload("res://shaders/cine_banner.gdshader")
const CREAM := Color("fff4d2")
const GOLD := Color("ffda85")
const INK := Color("140e18f0")
const HIT_LANES := [0.0, -121.0, 112.0]

var _serif := SystemFont.new()
var _figures := SystemFont.new()


func _ready() -> void:
	layer = 12
	if OS.has_feature("web"):
		_serif.fallbacks = [preload("res://assets/fonts/WhisperwoodSC.ttf")]
	_serif.font_names = PackedStringArray(["Songti SC", "STSong", "Noto Serif CJK SC", "Georgia"])
	_serif.font_weight = 800
	_figures.font_names = PackedStringArray(["Avenir Next Condensed", "Arial", "Noto Sans"])
	_figures.font_weight = 900
	_figures.font_italic = true


func intro(boss: Dictionary) -> void:
	var screen := get_viewport().get_visible_rect().size
	var card := _group(self, "BossTitle", screen * Vector2(0.5, 0.878))
	_glow(card, Vector2(1180, 405), Color("050917f4"))
	var subtitle := _label(card, boss.subtitle, Vector2(0, -60), 36, GOLD)
	var ornament := _image(card, FILIGREE, Vector2(0, -14), Vector2(576, 86))
	var title := _label(card, boss.name, Vector2(0, 48), 83, CREAM)
	title.modulate.a = 0.0
	var arrival := _timeline(card, 2.2)
	arrival.tween_property(card, "modulate:a", 1.0, 0.15).from(0.0)
	arrival.tween_property(subtitle, "modulate:a", 1.0, 0.29).from(0.0)
	arrival.tween_property(ornament, "scale:x", 1.0, 0.49).from(0.0).set_trans(Tween.TRANS_CUBIC)
	var rise := arrival.tween_property(title, "position:y", title.position.y, 0.32)
	rise.from(title.position.y + 32).set_delay(0.14).set_trans(Tween.TRANS_SINE)
	arrival.tween_property(title, "modulate:a", 1.0, 0.3).set_delay(0.14)
	arrival.tween_property(card, "modulate:a", 0.0, 0.4).from(1.0).set_delay(1.8)


func cutin(hero: Dictionary) -> void:
	var screen := get_viewport().get_visible_rect().size
	var cut := _group(self, "Cutin", screen * 0.5)
	var shade := ColorRect.new()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.size = screen
	shade.position = -screen * 0.5
	shade.color = Color("050713c4")
	cut.add_child(shade)
	var strip := _group(cut, "Strip", Vector2.ZERO)
	strip.rotation_degrees = -4.0
	var width := screen.x * 1.07
	var banner := _image(strip, load(hero.cutin_texture), Vector2.ZERO, Vector2(width, width * 0.25))
	var material := ShaderMaterial.new()
	material.shader = BANNER
	material.set_shader_parameter(&"elapsed", 0.0)
	material.set_shader_parameter(&"accent", Color(hero.accent_color))
	banner.material = material

	var legend := _group(strip, "Skill", Vector2(-width * 0.246, 0))
	legend.modulate.a = 0.0
	_image(legend, BURST, Vector2(0, -104), Vector2(64, 64))
	_label(legend, hero.title + "   ·   " + hero.name, Vector2(0, -42), 36, GOLD)
	_label(legend, hero.ultimate.name, Vector2(0, 36), 76, CREAM)
	_image(legend, FILIGREE, Vector2(0, 111), Vector2(640, 96))

	var flash := _timeline(cut, 1.3)
	flash.tween_property(shade, "modulate:a", 1.0, 0.12).from(0.0)
	flash.tween_property(shade, "modulate:a", 0.0, 0.19).from(1.0).set_delay(1.11)
	flash.tween_property(material, "shader_parameter/elapsed", 1.3, 1.3)
	flash.tween_property(legend, "modulate:a", 1.0, 0.1).set_delay(0.1)
	var sweep := flash.tween_property(legend, "position:x", legend.position.x, 0.31)
	sweep.from(legend.position.x - 320).set_delay(0.08).set_trans(Tween.TRANS_EXPO)
	flash.tween_property(legend, "modulate:a", 0.0, 0.12).from(1.0).set_delay(1.0)


func phase_two(title: String) -> void:
	var screen := get_viewport().get_visible_rect().size
	# Reserve the lower third for shield and weakness updates on this hit.
	var phase := _group(self, "SecondPhase", screen * Vector2(0.54, 0.26))
	_glow(phase, Vector2(920, 340), Color("070c24f5"))
	_label(phase, "幻森圣主  ·  二阶段觉醒", Vector2(0, -56), 30, GOLD)
	_label(phase, title, Vector2(0, 8), 76, Color("d8fff5"))
	_image(phase, FILIGREE, Vector2(0, 74), Vector2(460, 68))
	var reveal := _timeline(phase, 1.35)
	reveal.tween_property(phase, "scale", Vector2.ONE, 0.27).from(Vector2.ONE * 1.48).set_trans(Tween.TRANS_CUBIC)
	reveal.tween_property(phase, "modulate:a", 1.0, 0.14).from(0.0)
	reveal.tween_property(phase, "modulate:a", 0.0, 0.28).from(1.0).set_delay(1.07)


## Full-screen darken + grand banner preceding the Boss's 3D Astrolabe Ultimate.
## The full-screen darken clears quickly once the 3D Astrolabe erupts so VFX stay vivid.
func boss_ultimate_banner(boss_name: String, skill_name: String, hold := 1.75) -> void:
	var screen := get_viewport().get_visible_rect().size
	var root_grp := _group(self, "BossUltimateBanner", Vector2.ZERO)
	var shade := ColorRect.new()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.size = screen
	shade.color = Color("04081896")
	root_grp.add_child(shade)
	var band := _group(root_grp, "Banner", screen * Vector2(0.5, 0.135))
	_glow(band, Vector2(1180, 260), Color("051524e8"))
	_label(band, "幻森圣主   ·   " + boss_name, Vector2(0, -52), 29, GOLD)
	_label(band, skill_name, Vector2(0, 8), 64, Color("e6fff8"))
	_image(band, FILIGREE, Vector2(0, 62), Vector2(520, 74))
	var total := hold + 0.42
	var motion := _timeline(root_grp, total)
	motion.tween_property(shade, "modulate:a", 1.0, 0.18).from(0.0)
	motion.tween_property(shade, "modulate:a", 0.0, 0.34).from(1.0).set_delay(0.46)
	motion.tween_property(band, "scale", Vector2.ONE, 0.28).from(Vector2.ONE * 1.32).set_trans(Tween.TRANS_CUBIC)
	motion.tween_property(band, "modulate:a", 1.0, 0.16).from(0.0)
	motion.tween_property(band, "modulate:a", 0.0, 0.34).from(1.0).set_delay(hold - 0.08)


## Dramatic dark flash-press for Phase Gate pressure & Break Recovery recoil.
func dark_pulse(title: String, tint := Color("7affdc"), subtitle := "") -> void:
	var screen := get_viewport().get_visible_rect().size
	var pulse := _group(self, "DarkPulse", Vector2.ZERO)
	var shade := ColorRect.new()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.size = screen
	shade.color = Color("050b18a6")
	pulse.add_child(shade)
	var banner := _group(pulse, "Title", screen * Vector2(0.5, 0.24))
	_glow(banner, Vector2(960, 260), Color("071522ee"))
	if not subtitle.is_empty():
		_label(banner, subtitle, Vector2(0, -48), 27, GOLD)
	_label(banner, title, Vector2(0, 4), 56, tint)
	_image(banner, FILIGREE, Vector2(0, 56), Vector2(430, 64))
	var motion := _timeline(pulse, 0.96)
	motion.tween_property(shade, "modulate:a", 1.0, 0.12).from(0.0)
	motion.tween_property(shade, "modulate:a", 0.0, 0.36).from(1.0).set_delay(0.58)
	motion.tween_property(banner, "scale", Vector2.ONE, 0.22).from(Vector2.ONE * 1.28).set_trans(Tween.TRANS_BACK)
	motion.tween_property(banner, "modulate:a", 0.0, 0.28).from(1.0).set_delay(0.68)


## Blinding white/aurora full-screen impact flash.
func screen_flash(peak_alpha := 0.42, tint := Color("e4fff8"), duration := 0.28) -> void:
	var screen := get_viewport().get_visible_rect().size
	var wrap := _group(self, "ScreenFlash", Vector2.ZERO)
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.size = screen
	rect.color = Color(tint.r, tint.g, tint.b, peak_alpha)
	wrap.add_child(rect)
	var motion := _timeline(wrap, duration)
	motion.tween_property(rect, "modulate:a", 0.0, duration).from(1.0).set_trans(Tween.TRANS_QUAD)


## Snappy golden callout when the Boss triggers a Thorn Counter slash.
func counter_callout(at: Vector2) -> void:
	var screen := get_viewport().get_visible_rect().size
	var anchor := Vector2(clampf(at.x, 260.0, screen.x - 260.0), clampf(at.y - 40.0, 180.0, screen.y * 0.56))
	var badge := _group(self, "CounterCallout", anchor)
	badge.rotation_degrees = -6.0
	_glow(badge, Vector2(410, 195), Color("3c2606e8"))
	_label(badge, "荆棘反击", Vector2(0, -14), 66, GOLD)
	_label(badge, "C O U N T E R", Vector2(0, 38), 28, Color("d8fff4"), _figures)
	var impact := _timeline(badge, 0.82)
	impact.tween_property(badge, "scale", Vector2.ONE, 0.22).from(Vector2.ONE * 1.75).set_trans(Tween.TRANS_BACK)
	impact.tween_property(badge, "modulate:a", 0.0, 0.22).set_delay(0.60)


## Floating status alert tag (e.g. "-1 BP" or "易伤").
func status_tag(at: Vector2, text: String, tint := Color("ff9e58")) -> void:
	var point := at + Vector2(0.0, 44.0)
	var popup := _group(self, "StatusTag", point)
	_label(popup, text, Vector2.ZERO, 34, tint, _figures)
	var rise := _timeline(popup, 0.85)
	rise.tween_property(popup, "scale", Vector2.ONE, 0.20).from(Vector2.ONE * 1.35).set_trans(Tween.TRANS_BACK)
	rise.tween_property(popup, "position:y", point.y - 82.0, 0.85).set_trans(Tween.TRANS_QUAD)
	rise.tween_property(popup, "modulate:a", 0.0, 0.24).set_delay(0.60)


func show_break(at: Vector2) -> void:
	var screen := get_viewport().get_visible_rect().size
	var anchor := Vector2(at.x, minf(at.y + 107, screen.y * 0.6))
	var badge := _group(self, "Break", anchor)
	badge.rotation_degrees = -9
	_glow(badge, Vector2(428, 245), Color("611322df"))
	_label(badge, "破防", Vector2(0, -16), 96, Color("ffdf7b"))
	_label(badge, "B R E A K", Vector2(0, 48), 34, Color("fffbd6"), _figures)
	var impact := _timeline(badge, 0.98)
	impact.tween_property(badge, "scale", Vector2.ONE, 0.29).from(Vector2.ONE * 1.9).set_trans(Tween.TRANS_BACK)
	impact.tween_property(badge, "modulate:a", 0.0, 0.23).set_delay(0.75)


func number(at: Vector2, value: int, weak: bool, healing: bool, hit: int) -> void:
	# Stagger repeated strikes horizontally while the preceding numbers rise.
	# Equal hit indices keep simultaneous, adjacent targets in parallel lanes.
	var point := at + Vector2(HIT_LANES[hit % HIT_LANES.size()], -20)
	var popup := _group(self, "Recovery" if healing else "Damage", point)
	var color := Color("92ffbf") if healing else (Color("ffe47e") if weak else Color.WHITE)
	var amount := ("+" if healing else "") + str(value)
	_label(popup, amount, Vector2.ZERO, 66 if weak and value < 1000 else 57, color, _figures)
	if weak:
		_label(popup, "WEAK", Vector2(0, -46), 33, Color("ff963e"), _figures)
	var bounce := _timeline(popup, 0.64)
	bounce.tween_property(popup, "scale", Vector2.ONE, 0.22).from(Vector2.ONE * 1.46).set_trans(Tween.TRANS_ELASTIC)
	bounce.tween_property(popup, "position:y", point.y - 152, 0.64).set_trans(Tween.TRANS_QUAD)
	bounce.tween_property(popup, "modulate:a", 0.0, 0.2).set_delay(0.44)


func _timeline(group: Control, seconds: float) -> Tween:
	var motion := group.create_tween().set_parallel().set_ease(Tween.EASE_OUT)
	motion.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true)
	motion.tween_callback(group.queue_free).set_delay(seconds)
	return motion


func _group(parent: Node, id: String, at: Vector2) -> Control:
	var group := Control.new()
	group.name = id
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.position = at
	parent.add_child(group)
	return group


func _label(parent: Control, caption: String, at: Vector2, pixels: int, tint: Color,
		typeface: Font = null) -> Label:
	var label := Label.new()
	label.text = caption
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", typeface if typeface else _serif)
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", tint)
	label.add_theme_color_override("font_outline_color", INK)
	label.add_theme_constant_override("outline_size", 8 if typeface else 6)
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_y", 4)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	label.size = label.get_combined_minimum_size()
	label.position = at - label.size * 0.5
	return label


func _image(parent: Control, tex: Texture2D, at: Vector2, extent: Vector2) -> TextureRect:
	var image := TextureRect.new()
	image.texture = tex
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.size = extent
	image.pivot_offset = extent * 0.5
	image.position = at - image.pivot_offset
	parent.add_child(image)
	return image


func _glow(parent: Control, extent: Vector2, center: Color) -> void:
	var ink := GradientTexture2D.new()
	ink.width = 256
	ink.height = 128
	ink.fill = GradientTexture2D.FILL_RADIAL
	ink.fill_from = Vector2(0.5, 0.5)
	ink.fill_to = Vector2(1, 0.5)
	ink.gradient = Gradient.new()
	ink.gradient.colors = PackedColorArray([center, Color(center, 0.0)])
	_image(parent, ink, Vector2.ZERO, extent)
