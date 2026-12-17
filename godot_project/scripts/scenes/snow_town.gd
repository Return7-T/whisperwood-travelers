extends "res://scripts/scenes/stage.gd"
## Whitehearth Hamlet, a stand-alone exploration map with two real travel exits.

const CASA := preload("res://assets/models/snow_town/snow_town_cottage.glb")
const WEST_JETTY := preload("res://assets/models/snow_town/artpass/snow_town_jetty_inn.glb")
const MARKET_SHED := preload("res://assets/models/snow_town/artpass/snow_town_market_shed.glb")
const WEAVE_HOUSE := preload("res://assets/models/snow_town/artpass/snow_town_weave_house.glb")
const KEEPER_HOUSE := preload("res://assets/models/snow_town/artpass/snow_town_keeper_house.glb")
const CLOISTER_HOUSE := preload("res://assets/models/snow_town/artpass/snow_town_cloister_house.glb")
const GATE_KEEP := preload("res://assets/models/snow_town/artpass/snow_town_gatehouse.glb")
const DARK_SPRUCE := preload("res://assets/models/snow_town/artpass/snow_town_dark_spruce.glb")
const DEEPWHITE := preload("res://assets/models/snow_region/snow_tree_deepwhite.glb")
const GREEN_SHELF := preload("res://assets/models/snow_region/snow_tree_green_shelf.glb")
const WINDGATE := preload("res://assets/models/snow_town/artpass/snow_town_south_windgate.glb")
const DISTRICT := preload("res://scripts/scenes/whitehearth_district.gd")
const AXIS := preload("res://scripts/scenes/whitehearth_central_axis.gd")
const OUTSKIRTS := preload("res://scripts/scenes/whitehearth_outskirts.gd")
const DRESSING := preload("res://scripts/scenes/snow_town_dressing.gd")
const WAYMARK := preload("res://assets/models/town/prop3d_ridge_waymark_wood.glb")
const INN := preload("res://assets/models/snow_town/snow_town_inn.glb")
const CHAPEL_FRONT := preload("res://assets/models/snow_town/artpass/snow_town_textured_cathedral.glb")
const FIR := preload("res://assets/models/snow_town/snow_town_frost_fir.glb")
const DRIFT := preload("res://assets/models/snow_town/artpass/snow_town_drift_curved.glb")
const BRAZIER := preload("res://assets/models/town/prop3d_brazier_pillar.glb")
const CRATES := preload("res://assets/models/town/prop3d_crates_barrels.glb")
const LANTERN := preload("res://assets/models/town/prop3d_stair_lantern.glb")
const BENCH := preload("res://assets/models/town/prop3d_bench.glb")
const RAILING := preload("res://assets/models/town/prop3d_wood_fence.glb")
const CABIN_SMOKE := preload("res://shaders/chimney_smoke.gdshader")
const GROUND := preload("res://shaders/snow_town_ground.gdshader")
const ASHLAR := preload("res://resources/materials/hd2d_v4/v4_ashlar_wall.tres")
const TIMBER := preload("res://resources/materials/hd2d_v4/v4_timber_dark.tres")
const STEP_MAT := preload("res://resources/materials/hd2d_v4/v4_plaza_flagstone.tres")
const STALL := preload("res://assets/models/snow_town/snow_town_market_stall.glb")
const ICEWELL := preload("res://assets/models/snow_town/snow_town_ice_well.glb")
const NPC_STOPS := preload("res://scripts/exploration/snow_town_interactions.gd")
const MARKET_FRAMES := preload("res://resources/frames/whitehearth_api_cordial_vendor.tres")
const BELL_STEWARD_FRAMES := preload("res://resources/frames/whitehearth_api_bell_steward.tres")

const TOP := 2.16
const STAIR_TOP := -7.7
const STAIR_FOOT := -3.65
const STEPS := 12
const STAIR_HALF := 2.78
const WEST_STAIR := -10.55
const WEST_HALF := 1.55
const TRAIL_GATE := Vector3(0.0, 0.0, 16.35)
const CHAPEL_DOOR := Vector3(0.0, TOP, -16.85)
const ENTRY_TRAIL := Vector3(-0.48, 0.0, 13.55)
const ENTRY_CHAPEL := Vector3(0.0, TOP, -15.20)

var _crossing_deck: Node3D
var _crossing_visibility := 0.0

@onready var _party: PartyController = $Party
@onready var _camera: HD2DCameraRig = $CameraRig
@onready var _actions := $Interactions


func _ready() -> void:
	vignette()
	_evening()
	_terrain()
	DISTRICT.build(self,_crossing_deck)
	_build_hamlet()
	_market_and_inn_lane()
	DRESSING.install(self)
	OUTSKIRTS.install(self)
	_forest_and_banks()
	preload("res://scripts/scenes/snow_town_verges.gd").install(self)
	_falling_snow()
	_inhabit()
	_party.ground_height = _walking_height_at
	_party.surface_at = surface_at
	_party.position = ENTRY_CHAPEL if GameManager.entry_point == &"from_chapel" else ENTRY_TRAIL
	_party.reset_formation(Vector3.BACK if GameManager.entry_point == &"from_chapel" else Vector3.FORWARD)
	preload("res://scripts/scenes/snow_town_visual.gd").install(self, _camera, _party)
	preload("res://scripts/scenes/snow_town_atmosphere.gd").install(self, _camera.camera, _party)


func height_at(x: float, z: float) -> float:
	if AXIS.contains(x,z):
		return AXIS.high_at(z)
	var district_height := DISTRICT.deck_height(x,z)
	if district_height >= 0.0:
		return district_height
	if z <= STAIR_TOP:
		return TOP
	var on_flight := absf(x-WEST_STAIR) <= WEST_HALF+0.13
	if z < STAIR_FOOT and on_flight:
		var amount := (STAIR_FOOT - z) / (STAIR_FOOT - STAIR_TOP)
		return TOP * float(clampi(ceili(amount * STEPS), 1, STEPS)) / STEPS
	return 0.0


func _walking_height_at(x: float, z: float) -> float:
	# Preserve floor ownership when the original cross-street goes beneath
	# the original stair axis. Followers use the leader's saved 3D trail.
	if AXIS.contains(x,z) and _party.position.y < .80:
		return 0.0
	return height_at(x,z)


func _process(delta: float) -> void:
	var p := _party.position
	# An unobtrusive HD-2D cutaway only while the party is actually in the
	# lower lane. Ground, walls, light, and collision remain intact.
	var t := (1.0 - smoothstep(2.78,4.30,absf(p.x))) * .94 if AXIS.on_low_lane(p) else 0.0
	var next := move_toward(_crossing_visibility,t,delta*5.0)
	if not is_equal_approx(next,_crossing_visibility):
		_crossing_visibility = next
		for piece: MeshInstance3D in _crossing_deck.get_children():
			piece.transparency = next


func surface_at(_x: float, _z: float) -> StringName:
	# Packed snow and cobble share a muted existing footstep cue.
	return &"stone"


func _evening() -> void:
	lighting(Color("8da6c9"), Color("a2b9e7"), 0.68)
	var env: Environment = $World.environment
	env.background_color = Color("344a68")
	env.ambient_light_color = Color("849ec4")
	env.ambient_light_energy = 0.43
	env.tonemap_exposure = 0.91
	env.glow_enabled = true
	env.glow_intensity = 0.39
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.23
	env.fog_enabled = true
	env.fog_light_color = Color("546d92")
	env.fog_density = 0.0076
	env.fog_height = 2.5
	env.fog_height_density = 0.037
	var sun := $Sun as DirectionalLight3D
	sun.rotation_degrees = Vector3(-29.0, -40.0, 0.0)
	sun.shadow_blur = 1.55
	light(Vector3(-6.20,4.95,3.75), Color("ffaf61"), 2.35, 7.2)
	light(Vector3(5.54,3.9,5.02), Color("ffc176"), 1.95, 5.4)
	light(Vector3(-6.81,3.65,-1.43), Color("efad69"), 2.31, 5.0)
	light(Vector3(6.05,3.60,-0.95), Color("ffc18b"), 2.36, 6.4)
	light(Vector3(0.0, TOP+2.2, -16.27), Color("ffbc82"), 2.77, 7.0)
	light(Vector3(-2.82, TOP+2.08, -7.28), Color("ff9f56"), 3.4, 8.0)
	light(Vector3(2.82, TOP+2.08, -7.28), Color("ffc06a"), 3.35, 7.9)
	light(Vector3(0.0, 2.95, 11.70), Color("f1a56d"), 1.34, 4.6)


func _terrain() -> void:
	var powder := ShaderMaterial.new()
	powder.shader = GROUND
	powder.set_shader_parameter(&"cobble", preload("res://assets/textures/hd2d_v4/v4_cobble_street.png"))
	powder.set_shader_parameter(&"stone_normal", preload("res://assets/textures/hd2d_v4/normals/v4_cobble_street_normal.png"))
	powder.set_shader_parameter(&"verge_earth", preload("res://assets/textures/hd2d_v4/v4_dirt_verge.png"))
	powder.set_shader_parameter(&"packed_frost", preload("res://assets/textures/hd2d_v4/v4_plaster_ivory.png"))
	surface(Vector3(0.0, -0.012, 2.0), Vector2(64.0, 55.0), powder).name = "FrostedHamlet"
	surface(Vector3(0.0, TOP-0.012, -18.7), Vector2(53.5, 22.0), powder).name = "ChapelTerrace"

	var course := ASHLAR.duplicate() as StandardMaterial3D
	course.albedo_color = Color("7b899b")
	course.roughness = 0.98
	# Keep physical retaining walls off both stair mouths. Their risers,
	# landings and the cross-street above all share the same height function.
	var spans := [
		Vector2(-19.25, WEST_STAIR-WEST_HALF),
		Vector2(WEST_STAIR+WEST_HALF, -STAIR_HALF),
		Vector2(STAIR_HALF, 19.25),
	]
	for span: Vector2 in spans:
		var width := span.y-span.x
		var centre := (span.x+span.y)*0.5
		var flank := block(Vector3(centre,TOP*0.5,STAIR_TOP-0.085),Vector3(width,TOP,0.32),course)
		flank.name = "UpperStreetRetainingWall"
		obstacle(Vector2(centre,STAIR_TOP+0.04),Vector2(width,0.23))
		# Hand-stacked courses catch frost and shadow on three separate tiers.
		for course_i in 3:
			var n := maxi(1,floori(width/1.06))
			for j in n:
				var pitch := width/n
				var place := span.x + (float(j)+0.50)*pitch
				var offset := 0.11 * sin(place*3.9+float(course_i)*1.63)
				var stone_width := pitch * lerpf(0.80,0.91,absf(cos(place*2.2+course_i)))
				var stone_h := 0.56 + 0.044*sin(place*4.9-course_i)
				block(Vector3(place + offset,0.36 + course_i * 0.68,STAIR_TOP+0.057),
					Vector3(stone_width,stone_h,0.23 + 0.045*cos(place*4.9)),course)
		for item in maxi(1, floori(width/2.55)):
			var count := maxi(1, floori(width/2.55))
			var rail_x := span.x + (float(item)+0.5)*width/count
			glb(RAILING,Vector3(rail_x,TOP,STAIR_TOP-0.09),0.0,
				Vector3(minf(1.0,width/float(count)/2.7),0.75,0.75))
	var slab := STEP_MAT.duplicate() as StandardMaterial3D
	slab.albedo_color = Color("a1acba")
	slab.roughness = 0.98
	slab.metallic_specular = 0.05
	slab.uv1_scale = Vector3(2.7, 1.05, 1.0)
	_crossing_deck = AXIS.build(self,course,slab,powder)
	_flight(WEST_STAIR,WEST_HALF,course,slab,powder)
	for side in [-1.0,1.0]:
		var pillar := Vector3(side*(STAIR_HALF+0.51),TOP,STAIR_TOP+0.02)
		glb(BRAZIER,pillar)
		obstacle(Vector2(pillar.x,pillar.z),Vector2(0.51,0.51))
		var west := Vector3(WEST_STAIR + side*(WEST_HALF+0.24),TOP,STAIR_TOP-0.18)
		glb(LANTERN,west,0.0,Vector3.ONE*0.81)
		light(west+Vector3(0,0.93,0.27),Color("ffbe83"),2.15,5.0)
		obstacle(Vector2(west.x,west.z),Vector2(0.30,0.30))
	glb(DRIFT,Vector3(-5.16,TOP,-7.93),-9.0,Vector3(1.2,0.86,1.15))
	glb(DRIFT,Vector3(5.41,TOP,-7.93),13.0,Vector3(1.2,0.82,1.15))


func _flight(centre: float, half: float, course: StandardMaterial3D,
		slab: StandardMaterial3D, powder: ShaderMaterial) -> void:
	var run := STAIR_FOOT-STAIR_TOP
	var step_len := run/STEPS
	for side in [-1.0,1.0]:
		var rim_x: float = centre+side*(half+0.39)
		obstacle(Vector2(rim_x,(STAIR_FOOT+STAIR_TOP)*0.5),Vector2(0.43,run-0.11))
	for i in STEPS:
		var rise := TOP*float(i+1)/STEPS
		var z := STAIR_FOOT-step_len*(float(i)+0.5)
		block(Vector3(centre,rise*0.5,z),Vector3(half*2.0,rise,step_len+0.015),slab)
		surface(Vector3(centre,rise+0.003,z),Vector2(half*2.0,step_len+0.009),powder)
		if i % 2 == 0:
			for side in [-1.0,1.0]:
				var rim_x: float = centre+side*(half+0.39)
				var h := rise+0.39
				block(Vector3(rim_x,h*0.5,z-step_len*0.50),Vector3(0.58,h,2.01*step_len),course)
				block(Vector3(rim_x,h+0.05,z-step_len*0.50),Vector3(0.66,0.11,2.01*step_len),slab)


func _build_hamlet() -> void:
	# Line up alternating warm doors and leave a broad navigable pedestrian lane.
	_house(WEST_JETTY, Vector3(-6.70, DISTRICT.TOP, 1.90), 8.0, 0.98, Vector2(4.85,3.38)).name = "CarvedPineInn"
	_house(KEEPER_HOUSE,Vector3(4.62,DISTRICT.TOP,4.13),7.0,1.02,Vector2(3.85,2.92)).name = "MarketRaisedGabledHouse"
	_house(WEAVE_HOUSE, Vector3(14.70, 0.0, 8.30), -16.0, 0.92, Vector2(4.3,3.06)).name = "WeaverCottage"
	_house(GATE_KEEP, Vector3(0.81, 0.0, 12.10), 9.0, 0.80, Vector2(3.52,2.63)).name = "GateKeepersCottage"
	_house(MARKET_SHED, Vector3(-14.20, 0.0, -3.07), 19.0, 0.88, Vector2(4.43,2.98)).name = "SnowGlenStore"
	_house(KEEPER_HOUSE, Vector3(-8.4, TOP, -12.43), 13.0, 1.02, Vector2(4.3,3.29)).name = "BellKeepersCottage"
	_house(CLOISTER_HOUSE, Vector3(8.72, TOP, -13.26), -14.0, 0.94, Vector2(4.15,3.16)).name = "UpperCottage"
	_house(CASA,Vector3(-14.6,TOP,-11.49),18.0,0.98,Vector2(4.15,3.15)).name = "UpperWalkHouse"
	_house(MARKET_SHED,Vector3(14.5,TOP,-12.25),-18.0,0.94,Vector2(4.04,3.02)).name = "UpperEastHome"
	glb(CHAPEL_FRONT, Vector3(0, TOP, -17.63), 0.0, Vector3(1.54, 1.37, 1.39)).name = "WhiteCandleFacade"
	obstacle(Vector2(0.0,-19.46), Vector2(10.46,3.66))
	for side in [-1.0,1.0]:
		var lantern := Vector3(side*4.44,TOP,-14.50)
		glb(BRAZIER,lantern,side*12.0,Vector3.ONE*0.78)
		light(lantern+Vector3(0.0,1.86,0.21),Color("ffaf70"),2.8,6.8)
		obstacle(Vector2(lantern.x,lantern.z),Vector2(0.45,0.45))

	# Close roofs frame the gate without crossing the walkable screen lane.
	glb(GATE_KEEP, Vector3(-8.36, -0.29, 20.19), -16.0, Vector3.ONE*0.84).name = "ArrivalForegroundLeft"
	glb(MARKET_SHED, Vector3(9.24, -0.48, 20.80), 22.0, Vector3.ONE*0.90).name = "ArrivalForegroundRight"
	for p in [Vector3(-3.60,DISTRICT.TOP,6.20),Vector3(3.22,0.0,8.65),
			Vector3(-3.56,DISTRICT.TOP,1.72),Vector3(3.64,DISTRICT.TOP,-2.04)]:
		glb(LANTERN, p, 0.0, Vector3.ONE*0.79)
		light(p + Vector3(0.0,0.75,0.21), Color("ffb573"), 1.52, 4.16)
		obstacle(Vector2(p.x,p.z), Vector2(0.31,0.31))
	for p in [Vector3(-7.52,DISTRICT.TOP,2.32),Vector3(6.01,DISTRICT.TOP,4.55),Vector3(6.02,0.0,8.91)]:
		glb(CRATES,p, p.x * 11.2, Vector3.ONE*0.72)
		obstacle(Vector2(p.x,p.z), Vector2(1.46,0.64))
	glb(BENCH,Vector3(-4.4,TOP,-10.85),21.0)
	obstacle(Vector2(-4.4,-10.85),Vector2(1.30,0.44))
	_gate()
	_hanging_board(Vector3(3.53,TOP,-14.8),"白烛大教堂")
	_smoke(Vector3(-5.06,8.18,-0.85))
	_smoke(Vector3(16.21,4.68,6.51))


func _market_and_inn_lane() -> void:
	# Four doors and market surfaces take the new side lanes from dead space
	# to real districts. Doors face the packed snow paving at different angles.
	_house(CASA,Vector3(-14.7,0.0,9.75),42.0,1.03,Vector2(3.3,2.8)).name = "SouthInnAlleyCottage"
	_house(INN,Vector3(-14.3,0.0,2.28),26.0,0.88,Vector2(4.14,3.05)).name = "WestLanternHouse"
	_house(GATE_KEEP,Vector3(16.15,0.0,12.00),-24.0,0.91,Vector2(3.04,2.89)).name = "EastMarketBaker"
	_house(KEEPER_HOUSE,Vector3(15.92,0.0,-1.15),-18.0,0.94,Vector2(3.34,3.13)).name = "MarketColdStore"
	glb(STALL,Vector3(13.45,0.0,5.47),-25.0,Vector3.ONE*0.98).name = "MarketCiderStall"
	glb(STALL,Vector3(13.63,0.0,-1.54),10.0,Vector3.ONE*0.90).name = "MarketBreadStall"
	glb(STALL,Vector3(-12.35,0.0,10.1),43.0,Vector3.ONE*0.72).name = "InnLaneHandcart"
	obstacle(Vector2(13.45,5.36),Vector2(2.18,1.04))
	obstacle(Vector2(13.63,-1.65),Vector2(1.98,1.04))
	obstacle(Vector2(-12.35,10.0),Vector2(1.52,0.71))
	glb(ICEWELL,Vector3(14.51,0.0,3.31),-23.0).name = "MarketIceWell"
	obstacle(Vector2(14.51,3.31),Vector2(1.65,1.63))
	for p in [Vector3(-12.13,0.0,7.55),Vector3(-11.63,0.0,2.17),
			Vector3(-11.88,0.0,-2.73),Vector3(12.61,0.0,8.42),
			Vector3(12.87,0.0,0.59),Vector3(7.8,0.0,10.00),
			Vector3(-6.3,TOP,-11.43),Vector3(5.90,TOP,-12.60),
			Vector3(-8.0,TOP,-8.31),Vector3(-13.1,TOP,-8.31),Vector3(-4.9,TOP,-8.17)]:
		glb(LANTERN,p,0.0,Vector3.ONE*0.62)
		light(p+Vector3(0.0,0.66,0.27),Color("ffc58b"),1.81,4.98)
		obstacle(Vector2(p.x,p.z),Vector2(0.25,0.26))
	for p in [Vector3(-13.0,0.0,7.75),Vector3(-15.68,0.0,4.90),
			Vector3(13.75,0.0,8.85),Vector3(12.84,0.0,-3.65),Vector3(7.3,TOP,-11.18)]:
		glb(BENCH,p,p.x*3.8,Vector3.ONE*0.85)
		obstacle(Vector2(p.x,p.z),Vector2(1.33,0.49))
	var drift_anchors := [Vector3(-12.2,0.0,8.87),Vector3(-14.56,0.0,4.39),Vector3(-12.49,0.0,-2.24),
		Vector3(13.51,0.0,9.37),Vector3(15.30,0.0,4.11),Vector3(12.20,0.0,-2.32),
		Vector3(-8.55,TOP,-14.1),Vector3(9.80,TOP,-15.0),Vector3(-7.90,TOP,-9.00)]
	for p: Vector3 in drift_anchors:
		glb(DRIFT,p,p.x*9.2,Vector3.ONE*0.88)


func _house(model: PackedScene, at: Vector3, yaw: float, size: float, footprint: Vector2) -> Node3D:
	var home := glb(model,at,yaw,Vector3.ONE*size)
	obstacle(Vector2(at.x, at.z-footprint.y*0.53),footprint)
	return home


func _gate() -> void:
	const GATE_Z := 17.51
	glb(WINDGATE,Vector3(0,0,GATE_Z)).name = "WhitehearthSouthWindgate"
	for side in [-1.0,1.0]:
		obstacle(Vector2(side*2.15,GATE_Z),Vector2(0.37,0.38)).name = "OldGatePostFootprint"
	# Inlaid lettering on both wood faces. No stand-alone sign is added.
	_board_text(Vector3(0,2.551,GATE_Z+.620),"白炉镇",Color("e4be8c"),32)
	_board_text(Vector3(0,2.551,GATE_Z-.620),"白炉镇",Color("e4be8c"),32,PI)
	light(Vector3(-2.232,1.807,GATE_Z+.438),Color("ffd095"),1.19,3.32)
	light(Vector3(2.232,1.807,GATE_Z-.438),Color("ffc17e"),1.48,3.53)


func _hanging_board(at: Vector3, words: String) -> void:
	glb(WAYMARK,at,0.0,Vector3(1.47,1.02,1.0))
	_board_text(at + Vector3(0.07,1.492,0.287),words,Color("e1c8a0"),34)
	obstacle(Vector2(at.x,at.z),Vector2(0.25,0.24))


func _board_text(at: Vector3, words: String, ink: Color, size: int, yaw := 0.0) -> void:
	var glyphs := Label3D.new()
	glyphs.text = words
	glyphs.font_size = size
	glyphs.pixel_size = 0.0064
	glyphs.outline_size = 1
	glyphs.shaded = true
	glyphs.modulate = ink
	glyphs.outline_modulate = Color("514239")
	glyphs.position = at
	glyphs.rotation.y = yaw
	add_child(glyphs)


func _forest_and_banks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4336872
	for i in 22:
		var x := -28.0 + i * 2.60 + rng.randf_range(-0.85,0.85)
		var z := -22.4 - rng.randf_range(0.2,5.5)
		var y := TOP - 0.14 if z >= -29.5 else 0.0
		var size := rng.randf_range(0.81,1.79)
		var model := DARK_SPRUCE if i % 3 == 0 else FIR
		if i >= 4 and i <= 17:
			model = DEEPWHITE if i % 4 == 0 or i % 7 == 0 else GREEN_SHELF
		var visual_size := 0.88 if model == GREEN_SHELF else (0.94 if model == DEEPWHITE else 1.0)
		glb(model,Vector3(x,y,z),rng.randf_range(0.0,360.0),Vector3.ONE*size*visual_size)
	for side in [-1.0,1.0]:
		for i in 7:
			var p := Vector3(side*(18.85 + rng.randf_range(0.2,4.6)),0.0,-10+i*4.27)
			if p.z < STAIR_TOP: p.y = TOP-0.06
			var model := DEEPWHITE if (i + (1 if side > 0.0 else 0)) % 3 == 0 else GREEN_SHELF
			var visual_size := 0.88 if model == GREEN_SHELF else 0.94
			glb(model,p,rng.randf_range(0.0,360.0),Vector3.ONE*rng.randf_range(0.88,1.45)*visual_size)
		for i in 9:
			var p := Vector3(side * (3.3+rng.randf_range(0.24,4.6)),0.0,9.80-i*1.68)
			if p.z < STAIR_TOP: p.y = TOP+0.013
			glb(DRIFT,p,rng.randf_range(-31.0,31.0),Vector3.ONE*rng.randf_range(0.69,1.36))
	glb(DEEPWHITE,Vector3(-17.85,0.0,23.37),-62.0,Vector3.ONE*1.03)
	glb(GREEN_SHELF,Vector3(17.63,0.0,22.90),42.0,Vector3.ONE*1.15)


func _smoke(at: Vector3) -> void:
	var puff := CPUParticles3D.new()
	puff.position = at
	puff.amount = 19
	puff.lifetime = 3.25
	puff.preprocess = 2.95
	puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	puff.emission_sphere_radius = 0.09
	puff.direction = Vector3(0.29,1.0,-0.13)
	puff.spread = 13.0
	puff.initial_velocity_min = 0.23
	puff.initial_velocity_max = 0.48
	puff.gravity = Vector3(0.22,0.11,-0.04)
	puff.scale_amount_min = 0.20
	puff.scale_amount_max = 0.49
	var mist := QuadMesh.new()
	mist.size = Vector2(1.08,1.08)
	var vapour := ShaderMaterial.new()
	vapour.shader = CABIN_SMOKE
	mist.material = vapour
	puff.color = Color(0.89, 0.91, 0.97, 0.60)
	puff.mesh = mist
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(puff)


func _falling_snow() -> void:
	var flakes := CPUParticles3D.new()
	flakes.name = "SoftSnow"
	flakes.position = Vector3(0.0,10.5,-0.8)
	flakes.amount = 331
	flakes.lifetime = 7.5
	flakes.preprocess = 7.4
	flakes.randomness = 0.38
	flakes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flakes.emission_box_extents = Vector3(20.0,3.8,19.0)
	flakes.direction = Vector3(0.37,-1.0,0.10)
	flakes.spread = 31.0
	flakes.initial_velocity_min = 0.31
	flakes.initial_velocity_max = 0.69
	flakes.gravity = Vector3(0.08,-0.18,0.01)
	flakes.scale_amount_min = 0.019
	flakes.scale_amount_max = 0.059
	var crystal := BoxMesh.new()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color("cfdfec")
	crystal.material = paint
	flakes.mesh = crystal
	flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flakes)


func _inhabit() -> void:
	_actions.point(&"snow_trail",TRAIL_GATE,"返回初雪林道",2.25,
		func(): GameManager.travel_to(&"snow_trail",0,&"from_town"))
	_actions.point(&"snow_chapel",CHAPEL_DOOR,"进入白烛大教堂",2.25,
		func(): GameManager.travel_to(&"snow_chapel",0,&"from_town"))
	NPC_STOPS.install(self,_actions)
	_townsfolk(&"snow_market_vendor","东市集热饮摊 · 诺雅",Vector3(11.12,0.0,5.48),MARKET_FRAMES,true,[
		"锅里是热果饮，刚搁了两片橙皮。风一下来，壶嘴都快冻住了。",
		"要上去看钟楼，走中央石阶。从中街一直朝钟楼走，上原来正对大门的宽石阶即可。"])
	_townsfolk(&"snow_square_choir","白烛巡钟人 · 弥洛",Vector3(3.08,TOP,-12.84),BELL_STEWARD_FRAMES,false,[
		"今夜该我巡钟。西阶风大，我刚撒过一遍盐，踩在石缝那一侧稳些。",
		"教堂大门在广场尽头。左边风铃灯还没点，你可以拉一下铃绳。"])


func _townsfolk(id: StringName, spoken_name: String, foot: Vector3, frames: SpriteFrames,
		face_left: bool, lines: Array) -> void:
	var figure := AnimatedSprite3D.new()
	figure.name = id
	figure.sprite_frames = frames
	var pose: StringName = &"idle_loop" if frames.has_animation(&"idle_loop") else frames.get_animation_names()[0]
	figure.play(pose)
	figure.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	figure.flip_h = face_left
	var tile := frames.get_frame_texture(pose,0)
	paper(figure,foot,tile.get_height(),0.0264)
	npc_grounding(figure, foot, .28 if face_left else .26)
	npc_footprint(id, foot)
	# Dialogue shows the character's face and collar at an integer-friendly
	# pixel scale. The world sprite still uses the complete side-facing pose.
	var portrait: AtlasTexture
	if frames.has_animation(&"front"):
		var front := frames.get_frame_texture(&"front",0) as AtlasTexture
		if front != null:
			portrait = AtlasTexture.new()
			portrait.atlas = front.atlas
			portrait.region = Rect2(front.region.position + Vector2(15,0),Vector2(34,34))
			portrait.filter_clip = true
	_actions.point(id,foot,"与%s交谈" % spoken_name.get_slice(" · ",1),1.57,
		func(): _actions.show_notice(spoken_name,lines,portrait,false))


## Ground the real sprite volume without extruding a second copy behind it.
func npc_grounding(actor: SpriteBase3D, foot: Vector3, width: float) -> void:
	var shade := ShaderMaterial.new()
	shade.shader = preload("res://shaders/foot_shadow.gdshader")
	shade.set_shader_parameter(&"opacity",0.54)
	var patch := QuadMesh.new()
	patch.orientation = PlaneMesh.FACE_Y
	patch.size = Vector2(width*2.82,width*1.65)
	patch.material = shade
	var shadow := MeshInstance3D.new()
	shadow.name = "WhitehearthFootContact"
	shadow.mesh = patch
	shadow.position.y = foot.y + .020 - actor.position.y
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	actor.add_child(shadow)


func npc_footprint(id: StringName, foot: Vector3) -> void:
	# Only these two stationary side-street vendors. Keep the south gate
	# watch, doorways and steps clear, and don't change talk distance.
	var body := StaticBody3D.new()
	body.name = "%sFootprint" % id
	body.position = foot + Vector3.UP * .53
	var shell := CapsuleShape3D.new()
	shell.radius = .16
	shell.height = 1.06
	var collision := CollisionShape3D.new()
	collision.shape = shell
	body.add_child(collision)
	add_child(body)
