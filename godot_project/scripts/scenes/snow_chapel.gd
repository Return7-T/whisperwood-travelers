extends "res://scripts/scenes/stage.gd"
## Stand-alone playable Whitecandle Cathedral. Full enclosure, no exterior,
## camera always inside the same architectural volume as the party.

const MASONRY := preload("res://shaders/cathedral_masonry.gdshader")
const GLOW := preload("res://shaders/cathedral_candle_glow.gdshader")
const NAVE_PEW := preload("res://assets/models/snow_chapel/whitecandle_furniture/whitecandle_pew.glb")
const SIDE_BENCH := preload("res://assets/models/snow_chapel/whitecandle_furniture/whitecandle_side_bench.glb")
const OAK := preload("res://resources/materials/hd2d_v4/v4_wood_plank.tres")
const DOOR := Vector3(0.0,0.0,10.25)
const LECTERN := Vector3(2.32,0.0,-37.66)
const VOTIVES := Vector3(-13.15,0.0,-28.6)
const WARDEN := Vector3(8.20,0.0,3.6)
const CANTOR := Vector3(12.35,0.0,-25.65)
const WEST_X := -19.80
const EAST_X := 19.80
const CHANCEL_Z := -47.0
const NARTHEX_Z := 32.2
const ROOF_LIMIT := 19.8
const CHANCEL_LIP := -40.5
const BAYS := [-38.60,-30.23,-20.24,-10.27,-0.30,9.52,19.5,29.5]
const COLORS: Array[Color] = [
	Color("a4bfd1"),Color("7081ad"),Color("b5d2dc"),Color("2d617e"),
	Color("d09a72"),Color("977186"),Color("e6d3c0"),Color("63869e"),
]

var _ash := _masonry(Color("8d8279"),Color("706264"),Vector2(1.16,.55),.29)
var _rib := _masonry(Color("9f9185"),Color("786a6a"),Vector2(.85,.51),.26)
var _wall := _masonry(Color("77727b"),Color("5f5864"),Vector2(1.31,.58),.32)
var _vault := _masonry(Color("4c4e61"),Color("373646"),Vector2(1.33,.59),.26)
var _floor := _masonry(Color("8e8277"),Color("786d67"),Vector2(1.29,.84),.20)
var _dais := _masonry(Color("b4a79a"),Color("817181"),Vector2(.86,.53),.14)
var _brass := _solid(Color("a88350"))
var _dark_brass := _solid(Color("5b4945"))
var _lead := _solid(Color("322e44"))
var _trim := _solid(Color("bbc7ba"))
var _wax := _solid(Color("f7e6c9"))
var _terracotta := _solid(Color("b2815e"))
var _runner := _solid(Color("574a5d"))
var _west_rug := _solid(Color("65414b"))
var _east_rug := _solid(Color("3b555e"))
var _soot := _solid(Color("2d3344"))
var _red_book := _solid(Color("793f37"))
var _blue_book := _solid(Color("424d65"))
var _wood: StandardMaterial3D
var _flame := _solid(Color("ffd38e"),4.9)
var _hot_flame := _solid(Color("fff6da"),6.1)
var _embers: Array[OmniLight3D] = []
var _ember_power: Array[float] = []
var _wick_sets: Array[Node3D] = []
var _visitors: Array[AnimatedSprite3D] = []
var _batch: Dictionary = {}
var _cutaway: Dictionary = {}
var _lens_cutback := false
var _vault_marks: Node3D
var _people: Node3D
var _wood_furniture: Dictionary = {}
var _prayer_bodies: Array[Dictionary] = []
var _book_count := 0
var _tick := 0.0

@onready var _party: PartyController = $Party
@onready var _actions := $Interactions
@onready var _camera: HD2DCameraRig = $CameraRig


func _ready() -> void:
	_wood = OAK.duplicate() as StandardMaterial3D
	_wood.albedo_color = Color("8d6b60")
	_wood.roughness = .98
	_wood.metallic_specular = .08
	_wood.uv1_triplanar = true
	_wood.uv1_world_triplanar = true
	_wood.uv1_scale = Vector3(.64,.64,.64)
	_wood.vertex_color_use_as_albedo = false
	_vault_marks = Node3D.new()
	_vault_marks.name = "CathedralEnclosure"
	add_child(_vault_marks)
	_people = Node3D.new()
	_people.name = "Congregation"
	add_child(_people)
	vignette()
	_lighting()
	_masonry_shell()
	_floor_design()
	_colonnade()
	_nave_furnish()
	_transept()
	_chancel()
	_narthex()
	_congregation()
	_flush_shape_batches()
	_flush_wood_furniture()
	_title()
	_party.surface_at = func(_x: float,_z: float) -> StringName: return &"stone"
	_party.reset_formation(Vector3.BACK)
	_frame_lens()
	_camera.snap_to_target()
	_actions.point(&"chapel_exit",DOOR,"返回白炉镇",1.68,
		func(): GameManager.travel_to(&"snow_town",0,&"from_chapel"))
	_actions.point(&"winter_lectern",LECTERN,"翻阅白烛守望录",1.92,_read_lectern)
	_actions.point(&"chapel_votives",VOTIVES,"看一眼祈愿烛",1.8,_read_votives)


func _process(delta: float) -> void:
	_frame_lens()
	_tick += delta
	for i in _embers.size():
		_embers[i].light_energy = _ember_power[i] * (
			1.0 + .058*sin(_tick*7.3+i*1.63) + .035*sin(_tick*12.7+i*.73))
	for i in _wick_sets.size():
		var beats := _tick*(5.7+float(i%5)*.6)+float(i)*.97
		_wick_sets[i].scale = Vector3(1.0+sin(beats*.72)*.13,1.0+sin(beats)*.20,1.0)
		_wick_sets[i].rotation.z = sin(beats*.67)*.09
	for i in _prayer_bodies.size():
		var pose := _prayer_bodies[i]
		var actor := pose.actor as AnimatedSprite3D
		var anchor: Vector3 = pose.anchor
		var breathe := 1.0 + .011*sin(_tick*1.14+float(i)*1.85)
		actor.scale.y = breathe
		# Breathing is a shallow torso-height shift around a planted floor
		# contact, not unrelated art frames or a floating prayer pose.
		actor.global_position.y = anchor.y + 30.0 * actor.pixel_size * breathe


func _frame_lens() -> void:
	# Drift a little toward the middle aisle only when traversing the actual
	# line of its pillars. Continuous in x; the normal follow dampens it.
	# Very-near bits of arch are handled by their separate local shader.
	var x := _party.global_position.x
	var shift := 1.0-smoothstep(.40,2.13,absf(absf(x)-6.55))
	_camera.focus_bias = Vector3(-signf(x)*shift*2.32,0,-2.75)


func _lighting() -> void:
	lighting(Color("a9a2bd"),Color("b0c4db"),0.0)
	var fill := $Sun as DirectionalLight3D
	fill.shadow_enabled = false
	fill.light_energy = .29
	fill.rotation_degrees = Vector3(-70,-32,0)
	var world := $World.environment as Environment
	world.background_color = Color("1d202b")
	world.ambient_light_energy = .44
	world.tonemap_exposure = 1.21
	world.ssao_enabled = true
	world.ssao_radius = .82
	world.ssao_intensity = 2.04
	world.glow_intensity = .43
	world.glow_bloom = .14
	world.glow_hdr_threshold = 1.18
	world.volumetric_fog_enabled = false


func _masonry_shell() -> void:
	# Six opaque sides. Playable bounds keep the lens and every party member
	# inside this volume, including the southern entry and extreme side bays.
	_enclosure(&"Paving",Vector3(0,-.38,(NARTHEX_Z+CHANCEL_Z)*.5),
		Vector3(EAST_X-WEST_X+.12,.75,NARTHEX_Z-CHANCEL_Z+.42),_floor)
	_enclosure(&"WestWall",Vector3(WEST_X-.34,ROOF_LIMIT*.5,(NARTHEX_Z+CHANCEL_Z)*.5),
		Vector3(.68,ROOF_LIMIT,NARTHEX_Z-CHANCEL_Z+.30),_wall)
	_enclosure(&"EastWall",Vector3(EAST_X+.34,ROOF_LIMIT*.5,(NARTHEX_Z+CHANCEL_Z)*.5),
		Vector3(.68,ROOF_LIMIT,NARTHEX_Z-CHANCEL_Z+.30),_wall)
	_enclosure(&"SanctuaryWall",Vector3(0,ROOF_LIMIT*.5,CHANCEL_Z-.3),
		Vector3(EAST_X-WEST_X+.62,ROOF_LIMIT,.60),_wall)
	_enclosure(&"EntryRearWall",Vector3(0,ROOF_LIMIT*.5,NARTHEX_Z+.30),
		Vector3(EAST_X-WEST_X+.62,ROOF_LIMIT,.60),_wall)
	_enclosure(&"RoofCap",Vector3(0,ROOF_LIMIT+.32,(NARTHEX_Z+CHANCEL_Z)*.5),
		Vector3(EAST_X-WEST_X+.82,.64,NARTHEX_Z-CHANCEL_Z+.82),_vault)
	for s in [-1.0,1.0]:
		for y in [.32,.68,4.04,8.4,10.42]:
			_box(Vector3(s*19.73,y,-7.38),Vector3(.34,.18 if y>1.0 else .29,79.04),_rib)
		# Steep painted nave vault, then lower west/east aisle roof.
		var deck := block(Vector3(s*3.68,16.56,-7.42),Vector3(9.36,.24,79.0),_vault)
		deck.rotation_degrees.z = -27.45*s
		deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var side_deck := block(Vector3(s*14.48,12.22,-7.42),Vector3(12.13,.22,79.0),_vault)
		side_deck.rotation_degrees.z = -9.0*s
		side_deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for n in range(10):
			var z := -42.7 + n*7.42
			# Wall panelling at the floor, narrow triple stained lights above it.
			_wall_shaft(Vector3(s*19.39,0,z))
			if n%2 == 1:
				_lancet(Vector3(s*19.38,5.25,z+2.32),1.25,5.15,-s*90.0,n)
			else:
				_lancet(Vector3(s*19.38,4.88,z+2.02),1.02,4.15,-s*90.0,n)


func _floor_design() -> void:
	var step := Vector3(0,.012,-14.78)
	_box(step,Vector3(6.75,.026,55.50),_runner)
	for s in [-1.0,1.0]:
		for n in [3.06,3.17]:
			_box(Vector3(s*n,.031,-14.78),Vector3(.029,.007,55.34),_brass)
		_box(Vector3(s*11.64,.015,-13.2),Vector3(.12,.012,53.4),_ash)
		_box(Vector3(s*11.86,.013,-13.2),Vector3(.033,.012,53.4),_brass)
	for i in range(9):
		var z := 9.40-i*6.22
		_medallion(Vector3(0,.033,z),.80,_brass)
	for s in [-1.0,1.0]:
		_rug(Vector3(s*13.55,.022,-25.92),Vector2(6.22,13.4),_west_rug if s<0.0 else _east_rug)
	# White-and-blue mosaic marks the meeting of the three rooms, not an exterior tile.
	for i in range(43):
		var x := (i-21.0)*.74
		for j in range(2):
			var z := -21.30-j*.74
			if absf(x)<3.5:
				continue
			_box(Vector3(x,.014,z),Vector3(.36,.026,.36),_dais if (i+j)%2==0 else _navy_mosaic(),Vector3(0,PI*.25,0))


func _colonnade() -> void:
	_lens_cutback = true
	for i in BAYS.size():
		var z: float = BAYS[i]
		for s in [-1.0,1.0]:
			_pillar(Vector3(s*6.55,0,z),10.45 if i!=6 else 10.20,s,i%2==0)
			if i<6:
				# Smaller transverse aisle arches branch away from each tall pier.
				_arch(Vector3(s*13.18,0,z),6.65,6.83,4.05,0.0,.34,_rib)
			# Each pair along the nave makes a perspective arcade in world space.
			if i+1 < BAYS.size():
				var next_z: float = BAYS[i+1]
				_arch(Vector3(s*6.56,0,(z+next_z)*.5),(next_z-z)*.5,7.56,3.94,PI*.5,.49,_rib)
		_arch(Vector3(0,0,z),6.58,9.71,6.26,0.0,.62 if i%2==0 else .45,_rib)
	for s in [-1.0,1.0]:
		_box(Vector3(s*6.55,11.78,-7.42),Vector3(.35,.30,78.83),_ash)
	_lens_cutback = false


func _nave_furnish() -> void:
	for s in [-1.0,1.0]:
		for z in [5.38,1.70,-2.86,-6.6,-11.1,-15.1,-17.97,-34.31]:
			_pew(Vector3(s*5.02,0,z),2.75)
			if z>-18.0:
				_pew(Vector3(s*9.44,0,z+.16),2.28)
		for i in range(8):
			var z := 7.17-i*5.54
			_candelabrum(Vector3(s*(3.83+(0.04 if i%2==0 else 0)),0,z),
				1.27+(i%3)*.14,.7 if i==5 else .86,i%2==0)
		for z in [-7.1,3.9]:
			_candle_glass(Vector3(s*17.85,0,z),1.65)
			_warm(Vector3(s*17.65,2.35,z),1.57,7.0)
		for z in [-15.3,1.7,8.0]:
			_box(Vector3(s*15.64,.01,z),Vector3(3.0,.02,1.35),_east_rug if s>0 else _west_rug)
		for z in [-8.7,-4.7]:
			_low_bench(Vector3(s*17.66,0,z),2.61,PI*.5)


func _transept() -> void:
	# West: a red candle chapel you can walk into around both sides of its kneelers.
	_side_reredos(Vector3(-13.70,0,-33.11),5.35,false)
	for i in range(11):
		_candle(Vector3(-16.23+i*.49,1.11,-32.76),.16+(i*11%7)*.052,i%3==0)
	for z in [-25.9,-28.1]:
		_low_bench(Vector3(-15.20,0,z),2.07)
	_warm(Vector3(-13.53,2.35,-31.40),2.62,8.9)
	_warm(Vector3(-16.8,1.75,-26.90),1.51,5.5)
	_candle_glass(Vector3(-17.02,0,-28.6),2.10)
	_obstacle_at(Vector3(-13.70,0,-33.11),Vector2(5.30,1.23))
	# East: a textile aisle and old choir archive rather than a mirrored altar.
	_side_reredos(Vector3(13.85,0,-33.18),5.94,true)
	for z in [-26.87,-29.52]:
		_low_bench(Vector3(16.19,0,z),2.28,PI*.5)
	_candelabrum(Vector3(10.83,0,-28.90),1.75,1.42,true)
	_candle_glass(Vector3(17.08,0,-27.91),2.32)
	_warm(Vector3(14.92,2.14,-30.17),1.88,7.92)
	_obstacle_at(Vector3(13.85,0,-33.18),Vector2(6.04,1.30))
	for x in [-17.2,-10.26,10.26,17.2]:
		_medallion(Vector3(x,.05,-22.81),.59,_brass)


func _chancel() -> void:
	# Cold light from the deep apse. The nave and both side aisles still run
	# right through the crossing; only these actual altar stairs block walking.
	for i in range(4):
		var h := .30+i*.33
		var depth := 6.15-i*.62
		var p := Vector3(0,h*.5-.01,CHANCEL_LIP-depth*.5-.37-i*.61)
		_box(p,Vector3(12.65-i*.83,h,depth),_dais)
		_box(Vector3(0,h-.05,p.z+depth*.5),Vector3(12.67-i*.83,.09,.21),_rib)
	_obstacle_at(Vector3(0,0,CHANCEL_LIP-2.7),Vector2(12.60,5.72))
	_rug(Vector3(0,1.308,-43.65),Vector2(5.40,4.28),_east_rug)
	_box(Vector3(0,1.80,-43.93),Vector3(5.44,1.04,1.34),_rib)
	_box(Vector3(0,2.36,-43.93),Vector3(5.83,.20,1.56),_dais)
	_box(Vector3(0,2.483,-43.76),Vector3(3.42,.05,1.26),_runner)
	for x in [-2.26,-2.02,-1.81,1.81,2.02,2.26]:
		_candle(Vector3(x,2.49,-43.82),.24+absf(x)*.11,true)
	for x in [-4.88,4.88]:
		_candelabrum(Vector3(x,1.0,-42.04),1.60,.93,true)
	_medallion(Vector3(0,2.95,-44.38),.54,_brass,true)
	_lectern_visual()
	# Recessed multicolour side glass and sacred circular tracery.
	_rose(Vector3(0,10.25,-46.68),3.43)
	for x in [-12.64,-8.85,8.85,12.64]:
		_wall_shaft(Vector3(x,0,-46.39),true)
		_lancet(Vector3(x,4.6,-46.58),1.43 if absf(x)>10 else 1.19,7.45,0.0,int(x+15.0))
	_arch(Vector3(0,0,-46.63),6.14,5.02,10.14,0.0,.40,_dais)
	for x in [-14.7,-5.4,5.4,14.7]:
		var cold := light(Vector3(x,6.6,-44.87),Color("91b4fb"),1.48 if absf(x)>10 else 2.39,11.7)
		cold.light_specular = .12
	var lower := light(Vector3(0,3.4,-41.64),Color("bfd7ff"),2.0,12.9)
	lower.light_specular = .16
	for x in [-2.55,2.37]:
		_warm(Vector3(x,3.7,-42.22),1.51,5.9)


func _narthex() -> void:
	# The exit is a real threshold behind the starting party. The architectural
	# wall behind the camera is deliberately distant; it is never a blue void.
	for x in [-8.11,8.11]:
		_low_bench(Vector3(x,0,10.8),2.65)
		_candle_glass(Vector3(x*1.38,0,10.66),2.0)
		_warm(Vector3(x*1.38,2.55,9.28),1.67,7.6)
	for x in [-3.28,3.28]:
		_box(Vector3(x,.07,11.08),Vector3(1.62,.14,1.15),_dais)
	_candelabrum(Vector3(-5.22,0,7.97),1.4,1.06,true)
	_candelabrum(Vector3(5.22,0,7.97),1.4,1.06,true)
	for z in [10.98,11.32]:
		_box(Vector3(0,.029,z),Vector3(6.90,.048,.22),_dais)
	# Inlaid direction cues moulded into the floor instead of world-space labels.
	for s in [-1.0,1.0]:
		_medallion(Vector3(s*2.22,.048,10.67),.31,_brass)
		_box(Vector3(s*2.93,.04,10.99),Vector3(.055,.029,.75),_brass)


func _congregation() -> void:
	_speaker(&"chapel_warden",WARDEN,"守烛人 · 阿箬","与守烛人交谈",
		preload("res://assets/npcs/snow_chapel/warden.png"),
		["进门吧。中间留给晚祷，左右两廊都可以走。",
		"西廊的烛是留给还没回家的人。东廊的唱诗人知道山上的雪是怎么变重的。"],true)
	_speaker(&"chapel_cantor",CANTOR,"唱诗人 · 伊蕾","与唱诗人交谈",
		preload("res://assets/npcs/snow_chapel/cantor.png"),
		["霜鬃背上的古钟一响，连雪都会停半拍。别把这一拍当成它累了。",
		"让它们听见火；来不及击破冰盾，就先站稳。祭坛前的守望录还记着去寒月祭坛的路。"],false)
	_prayer(&"VotiveVillager",Vector3(-13.80,0,-30.54),
		preload("res://assets/npcs/snow_chapel/whitecandle_votive_elder_kneeling.png"),false,&"kneeling")
	_prayer(&"KneelingTraveler",Vector3(-16.29,0,-29.53),
		preload("res://assets/npcs/snow_chapel/whitecandle_pilgrim_one_knee.png"),true,&"kneeling")
	_prayer(&"SouthPewPrayer",Vector3(-4.82,0,-3.13),
		preload("res://assets/npcs/snow_chapel/whitecandle_pew_hymnal_man.png"),true,&"seated",
		Vector3(-4.82,0,-3.49))
	_prayer(&"NavePewPrayer",Vector3(9.7,0,-11.21),
		preload("res://assets/npcs/snow_chapel/whitecandle_pew_hymnal_woman.png"),false,&"seated",
		Vector3(9.7,0,-11.68))
	_prayer(&"ChancelPrayer",Vector3(-7.93,0,-36.2),
		preload("res://assets/npcs/snow_chapel/whitecandle_chancel_clasped_standing.png"),true,&"standing")


func _read_lectern() -> void:
	_actions.show_notice("白烛守望录",[
		"「风把山灵的脚印吹成了环。沿初雪林道，走有两盏白灯的岔路，便能找到寒月祭坛。」",
		"「霜鬃伏身聚雪时，暴雪就要来了。冰甲畏火，趁它扑来前破盾；来不及就先防御。」",
	])


func _read_votives() -> void:
	_actions.show_notice("雪路祈愿",["当第一场雪盖过松枝，镇民会替还在古道上的人留下一盏灯。"])


func _enclosure(label: StringName,p: Vector3,size: Vector3,mat: Material) -> void:
	var mesh := block(p,size,mat)
	mesh.name=label
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.reparent(_vault_marks,true)


func _pillared_base(p: Vector3,r: float) -> void:
	_box(p+Vector3.UP*.13,Vector3(r*2.83,.26,r*2.83),_rib)
	_box(p+Vector3.UP*.34,Vector3(r*2.43,.18,r*2.43),_ash)
	_round(p+Vector3.UP*.51,r*1.24,r*1.33,.21,_rib)
	_round(p+Vector3.UP*.70,r*.88,r*1.15,.18,_dais)


func _pillar(p: Vector3,h: float,side: float,major: bool) -> void:
	var r := .60 if major else .48
	_pillared_base(p,r)
	_round(p+Vector3.UP*(h*.5),r*.95,r, h-.99,_ash)
	for k in range(4):
		var angle := k*PI*.5+.78
		var offset := Vector3(sin(angle)*r*.76,0,cos(angle)*r*.76)
		_round(p+offset+Vector3.UP*(h*.50),r*.36,r*.44,h-1.17,_rib)
		_round(p+offset+Vector3.UP*1.02,r*.40,r*.44,.16,_dais)
	_round(p+Vector3.UP*(h-.24),r*1.33,r*.95,.27,_rib)
	_box(p+Vector3.UP*(h-.05),Vector3(r*2.64,.24,r*2.64),_ash)
	_box(p+Vector3.UP*(h+.16),Vector3(r*2.90,.18,r*2.90),_dais)
	_box(p+Vector3.UP*(h+.34),Vector3(r*2.69,.19,r*2.69),_rib)
	_obstacle_at(p,Vector2.ONE*r*2.65)
	# Cloth hangs toward the side; it frames the carry-through without hiding
	# the characters across the central corridor.
	if major and p.z>-31.0 and p.z<11.0:
		var at := p+Vector3(-side*.78,4.55,.19)
		_box(at+Vector3.UP*.95,Vector3(.91,.068,.09),_brass)
		_box(at,Vector3(.73,1.90,.060),_west_rug if side<0 else _east_rug)
		_box(at-Vector3.UP*.96,Vector3(.73,.075,.066),_brass)
		_medallion(at+Vector3(0,.22,.036),.20,_brass,true)


func _wall_shaft(p: Vector3,rear := false) -> void:
	var shape := Vector3(.68,.39,.82) if not rear else Vector3(.82,.39,.68)
	_box(p+Vector3.UP*.19,shape,_rib)
	_box(p+Vector3.UP*4.40,Vector3(shape.x*.65,8.47,shape.z*.65),_ash)
	for y in [.57,4.63,8.56]:
		_box(p+Vector3.UP*y,Vector3(shape.x,.21,shape.z),_dais)
	_box(p+Vector3.UP*8.80,Vector3(shape.x*1.18,.23,shape.z*1.18),_rib)


func _arch(center: Vector3,half_w: float,spring: float,rise: float,yaw: float,depth: float,mat: Material) -> void:
	var count := 21
	var axis := Basis(Vector3.UP,yaw)
	var prev := Vector3(-half_w,spring,0)
	for i in range(1,count+1):
		var u := i/float(count)
		var q := 2.0*u-1.0
		# Definition has a steep rise out of its column and a fine point at the
		# crown, not a curve approximated by opaque wall/sprite foreground.
		var joint := Vector3(q*half_w,spring+rise*(1.0-pow(absf(q),1.53)),0)
		var tangent := atan2(joint.y-prev.y,joint.x-prev.x)
		var rot := axis*Basis(Vector3.BACK,tangent)
		var mid := center+axis*((joint+prev)*.5)
		var width := joint.distance_to(prev)+.022
		_put_box(mid,Vector3(width,.35,depth),mat,rot)
		_put_box(mid+rot*Vector3(0,-.186,depth*.51),Vector3(width+.018,.084,.112),_ash,rot)
		_put_box(mid+rot*Vector3(0,.160,-depth*.48),Vector3(width+.017,.055,.091),_dais,rot)
		prev=joint
	_put_box(center+Vector3.UP*(spring+rise+.05),Vector3(.28,.40,depth+.18),_dais,axis)


func _rug(p: Vector3,size: Vector2,mat: Material) -> void:
	_box(p,Vector3(size.x,.029,size.y),mat)
	for s in [-1.0,1.0]:
		_box(p+Vector3(s*(size.x*.5-.14),.022,0),Vector3(.035,.009,size.y-.30),_brass)
		_box(p+Vector3(0,.022,s*(size.y*.5-.14)),Vector3(size.x-.28,.009,.035),_brass)
		for a in [-1.0,1.0]:
			_medallion(p+Vector3(s*(size.x*.5-.49),.020,a*(size.y*.5-.46)),.23,_brass)


func _medallion(p: Vector3,r: float,mat: Material,vertical := false) -> void:
	for i in range(6):
		var a := i*TAU/6.0
		var v := Vector3(sin(a),cos(a),0) if vertical else Vector3(sin(a),0,cos(a))
		var rot := Vector3(0,0,-a) if vertical else Vector3(0,a,0)
		if vertical:
			_box(p+v*r*.50,Vector3(.028,r,.045),mat,rot)
			_box(p+v*r*1.13,Vector3(.050,.076,.060),mat,rot)
		else:
			_box(p+v*r*.48,Vector3(.031,.013,r*.93),mat,rot)
			_box(p+v*r*1.11,Vector3(.063,.012,.080),mat,rot)
	if vertical:
		_box(p,Vector3(.115,.115,.058),mat,Vector3(0,0,PI*.25))
	else:
		_box(p,Vector3(.115,.013,.115),mat,Vector3(0,PI*.25,0))


func _pew(p: Vector3,w: float) -> void:
	_wood_instance(&"WhitecandleNavePews",NAVE_PEW,Transform3D(
		Basis.IDENTITY.scaled_local(Vector3(w/2.75,1.0,1.0)),p))
	_obstacle_at(p,Vector2(w+.03,.83))


func _low_bench(p: Vector3,w: float,yaw := 0.0) -> void:
	_wood_instance(&"WhitecandleSideBenches",SIDE_BENCH,Transform3D(
		Basis(Vector3.UP,yaw).scaled_local(Vector3(w/2.60,1.0,1.0)),p))
	_obstacle_at(p,Vector2(w,.64) if is_zero_approx(yaw) else Vector2(.64,w))


func _wood_instance(id: StringName,piece: PackedScene,where: Transform3D) -> void:
	if not _wood_furniture.has(id):
		_wood_furniture[id]={"scene":piece,"poses":[]}
	_wood_furniture[id].poses.append(where)


func _flush_wood_furniture() -> void:
	# The nave contains repeating original joinery, so instance the imported
	# meshes rather than issuing a separate set of material draws for each row.
	for name_id in _wood_furniture:
		var group: Dictionary = _wood_furniture[name_id]
		var source := (group.scene as PackedScene).instantiate() as Node3D
		var parts: Array[Node] = source.find_children("*","MeshInstance3D",true,false)
		if source is MeshInstance3D:
			parts.push_front(source)
		for item in parts:
			var mesh := item as MeshInstance3D
			if mesh.mesh == null:
				continue
			var mount := Transform3D.IDENTITY
			var cursor: Node3D = mesh
			while cursor != null:
				mount = cursor.transform * mount
				if cursor == source:
					break
				cursor = cursor.get_parent() as Node3D
			for i in range(mesh.mesh.get_surface_count()):
				var material := mesh.mesh.surface_get_material(i) as BaseMaterial3D
				if material != null:
					material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
					material.roughness = maxf(.93,material.roughness)
					material.metallic_specular = minf(.065,material.metallic_specular)
			var placed := MultiMesh.new()
			placed.transform_format = MultiMesh.TRANSFORM_3D
			placed.mesh = mesh.mesh
			placed.instance_count = group.poses.size()
			for i in range(placed.instance_count):
				placed.set_instance_transform(i,group.poses[i] * mount)
			var batch := MultiMeshInstance3D.new()
			batch.name = name_id
			batch.multimesh = placed
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			add_child(batch)
		source.free()


func _side_reredos(p: Vector3,w: float,archive: bool) -> void:
	_box(p+Vector3.UP*.11,Vector3(w+.18,.23,1.28),_rib)
	_box(p+Vector3.UP*.65,Vector3(w,.93,.91),_wood if archive else _ash)
	_box(p+Vector3.UP*1.11,Vector3(w+.18,.14,1.18),_dais)
	_box(p+Vector3(0,2.53,-.40),Vector3(w,.29,.72),_wood if archive else _rib)
	_box(p+Vector3(0,1.72,-.69),Vector3(w,.66,.18),_vault)
	for s in [-1.0,1.0]:
		_box(p+Vector3(s*w*.44,1.95,-.30),Vector3(.37,1.74,.54),_ash if archive else _wood)
		_box(p+Vector3(s*w*.44,2.02,.03),Vector3(.21,1.32,.096),_brass)
		if not archive:
			_lancet(p+Vector3(s*1.41,1.23,-.54),.62,1.27,0.0,2)
	if archive:
		for n in range(18):
			var x: float = -.40*w+.246*n
			_book(p+Vector3(x,1.17,-.20),.35+float(n*7%5)*.112)
		for x in [-2.03,2.12]:
			_candle(p+Vector3(x,2.69,-.40),.29,true)
	else:
		_medallion(p+Vector3(0,1.98,-.48),.48,_brass,true)


func _book(p: Vector3,h: float) -> void:
	_book_count+=1
	var mat := _blue_book if _book_count%3==0 else (_red_book if _book_count%3==1 else _runner)
	_box(p+Vector3.UP*h*.5,Vector3(.189,h,.23),mat,Vector3(0,0,-.09 if _book_count%6==0 else 0.0))
	for y in [h*.18,h*.77]:
		_box(p+Vector3(0,y,.118),Vector3(.13,.019,.01),_brass)


func _lectern_visual() -> void:
	var p := LECTERN + Vector3.FORWARD*.52
	_box(p+Vector3.UP*.09,Vector3(1.09,.18,.77),_rib)
	_box(p+Vector3.UP*.62,Vector3(.43,1.1,.38),_wood)
	_box(p+Vector3.UP*1.16,Vector3(1.05,.16,.69),_wood,Vector3(-.24,0,0))
	for s in [-1.0,1.0]:
		_box(p+Vector3(.22*s,1.26,.040),Vector3(.414,.055,.557),_wax,Vector3(-.24,0,.035*s))
		for i in range(4):
			_box(p+Vector3(.22*s,1.276-.014*i,.17-.075*i),Vector3(.290,.013,.012),_dark_brass,Vector3(-.24,0,.035*s))
	_obstacle_at(p,Vector2(1.11,.77))
	_candle_glass(Vector3(3.78,0,-37.9),1.34)
	_warm(Vector3(3.71,2.13,-37.9),1.45,6.0)


func _candelabrum(p: Vector3,h: float,power: float,triple: bool) -> void:
	_round(p+Vector3.UP*.07,.25,.29,.14,_brass)
	_round(p+Vector3.UP*.202,.12,.17,.13,_dark_brass)
	_round(p+Vector3.UP*(h*.52),.045,.065,h*.85,_brass)
	_round(p+Vector3.UP*(h*.79),.078,.078,.099,_dark_brass)
	_round(p+Vector3.UP*h,.243,.098,.11,_brass)
	_candle(p+Vector3.UP*(h+.075),.32,true)
	if triple:
		for s in [-1.0,1.0]:
			_box(p+Vector3(s*.185,h-.04,0),Vector3(.38,.045,.053),_brass,Vector3(0,0,s*.53))
			_round(p+Vector3(s*.294,h+.075,0),.124,.060,.075,_brass)
			_candle(p+Vector3(s*.294,h+.103,0),.19,false)
	_warm(p+Vector3.UP*(h+.45),power,5.9)


func _candle_glass(p: Vector3,h: float) -> void:
	_round(p+Vector3.UP*.10,.24,.26,.19,_rib)
	_round(p+Vector3.UP*(h*.50),.066,.095,h-.22,_brass)
	_box(p+Vector3.UP*h,Vector3(.31,.09,.29),_brass)
	_box(p+Vector3.UP*(h+.38),Vector3(.38,.085,.367),_dark_brass)
	for x in [-.13,.13]:
		for z in [-.121,.121]:
			_box(p+Vector3(x,h+.20,z),Vector3(.027,.35,.027),_brass)
	_round(p+Vector3.UP*(h+.452),.024,.28,.14,_brass)
	_candle(p+Vector3.UP*(h+.045),.19,true)


func _candle(p: Vector3,h: float,halo: bool) -> void:
	_round(p+Vector3.UP*h*.5,.055,.061,h,_wax)
	_round(p+Vector3.UP*(h-.057),.062,.070,.068,_wax)
	_box(p+Vector3.UP*(h+.020),Vector3(.017,.043,.017),_dark_brass)
	if halo:
		var carrier := Node3D.new()
		add_child(carrier)
		carrier.position = p+Vector3.UP*(h+.040)
		var wick := MeshInstance3D.new()
		var taper := CylinderMesh.new()
		taper.top_radius = .011
		taper.bottom_radius = .044
		taper.height = .126
		taper.radial_segments = 5
		taper.material = _flame
		wick.mesh = taper
		wick.position.y = .064
		wick.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		carrier.add_child(wick)
		_wick_sets.append(carrier)
		var glow := ShaderMaterial.new()
		glow.shader = GLOW
		glow.set_shader_parameter(&"phase",float(_wick_sets.size())*1.24)
		glow.set_shader_parameter(&"light_color",Color(1.0,.60,.25,.31))
		var plume := surface(p+Vector3(0,h+.11,.043),Vector2(.84,.84),glow,true)
		plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		_round(p+Vector3.UP*(h+.071),.020,.044,.112,_flame)
	_round(p+Vector3.UP*(h+.047),.020,.026,.044,_hot_flame)


func _warm(p: Vector3,power: float,r: float) -> void:
	var bulb := light(p,Color("ffb167"),power,r)
	bulb.light_specular = .11
	bulb.omni_attenuation = 1.22
	_embers.append(bulb)
	_ember_power.append(power)


func _rose(p: Vector3,r: float) -> void:
	_round(p-Vector3.BACK*.035,r*1.095,r*1.095,.15,_dais,Vector3(PI*.5,0,0))
	_round(p+Vector3.BACK*.03,r,r,.14,_lead,Vector3(PI*.5,0,0))
	var origin := p+Vector3.BACK*.12
	var visual := SurfaceTool.new()
	visual.begin(Mesh.PRIMITIVE_TRIANGLES)
	visual.set_material(_vitreous())
	for i in range(16):
		var a := Vector2.from_angle(i*TAU/16)
		var b := Vector2.from_angle((i+1)*TAU/16)
		var m := Vector2.from_angle((i+.5)*TAU/16)
		var outer_a := origin+Vector3(a.x,a.y,0)*r*.97
		var outer_b := origin+Vector3(b.x,b.y,0)*r*.97
		var mid := origin+Vector3(m.x,m.y,0)*r*.82
		var in_a := origin+Vector3(a.x,a.y,0)*r*.48
		var in_b := origin+Vector3(b.x,b.y,0)*r*.48
		var hub_a := origin+Vector3(a.x,a.y,0)*r*.20
		var hub_b := origin+Vector3(b.x,b.y,0)*r*.20
		_pane(visual,outer_a,outer_b,mid,COLORS[i%4])
		_pane(visual,outer_a,mid,in_a,COLORS[(i+2)%4])
		_pane(visual,outer_b,in_b,mid,COLORS[(i+1)%4])
		_pane(visual,in_a,mid,in_b,COLORS[4+i%4])
		_pane(visual,in_a,in_b,hub_b,COLORS[4+(i+2)%4])
		_pane(visual,in_a,hub_b,hub_a,COLORS[2+i%3])
		_pane(visual,hub_a,hub_b,origin,COLORS[6])
		for ab in [[outer_a,outer_b],[outer_a,in_a],[outer_b,mid],[outer_a,mid],
				[in_a,mid],[in_a,in_b],[in_a,hub_a],[hub_a,hub_b]]:
			_lead_line(ab[0]+Vector3.BACK*.014,ab[1]+Vector3.BACK*.014,
				.048 if i%2==0 else .036,_lead,0.0)
	_glazing(visual,&"SanctuaryRose")


func _lancet(p: Vector3,w: float,h: float,yaw: float,seed: int) -> void:
	var a := Basis(Vector3.UP,yaw)
	_put_box(p+a*Vector3(0,h*.5-.12,-.11),Vector3(w+.214,h+.25,.20),_rib,a)
	_put_box(p+a*Vector3(0,.011,.07),Vector3(w+.41,.162,.43),_dais,a)
	var crown := p+a*Vector3(0,h*.98,.11)
	var visual := SurfaceTool.new()
	visual.begin(Mesh.PRIMITIVE_TRIANGLES)
	visual.set_material(_vitreous())
	var rows := 5
	for i in range(rows):
		var y0 := .1+(h*.76-.16)*i/rows
		var y1 := .1+(h*.76-.16)*(i+1)/rows
		for j in range(3):
			var x0 := w*((j-1.5)/3.0)
			var x1 := w*((j-.5)/3.0)
			var va := p+a*Vector3(x0,y0,.110)
			var vb := p+a*Vector3(x1,y0,.110)
			var vc := p+a*Vector3(x1,y1,.110)
			var vd := p+a*Vector3(x0,y1,.110)
			var index := posmod(i+j*3+seed, COLORS.size())
			_pane(visual,va,vb,vc,COLORS[index])
			_pane(visual,va,vc,vd,COLORS[(index+1)%COLORS.size()].darkened(.13))
			for ab in [[va,vb],[va,vc],[va,vd]]:
				_lead_line(ab[0]+a.z*.019,ab[1]+a.z*.019,.027,_lead,yaw)
	var left := p+a*Vector3(-w*.50,h*.76-.06,.115)
	var mid := p+a*Vector3(0,h*.76-.06,.115)
	var right := p+a*Vector3(w*.50,h*.76-.06,.115)
	_pane(visual,left,mid,crown,COLORS[posmod(seed+3,COLORS.size())])
	_pane(visual,mid,right,crown,COLORS[posmod(seed+4,COLORS.size())])
	for ab in [[left,crown],[mid,crown],[right,crown]]:
		_lead_line(ab[0]+a.z*.021,ab[1]+a.z*.021,.038,_lead,yaw)
	_glazing(visual,&"LeadedGlass")


func _pane(tool: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,col: Color) -> void:
	for q in [a,b,c]:
		tool.set_color(col.srgb_to_linear())
		tool.set_normal(Vector3.BACK)
		tool.add_vertex(q)


func _vitreous() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(1.36,1.31,1.25)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


func _glazing(tool: SurfaceTool,what: StringName) -> void:
	var n := MeshInstance3D.new()
	n.name = what
	n.mesh = tool.commit()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


func _lead_line(a: Vector3,b: Vector3,width: float,mat: Material,yaw: float) -> void:
	var axis := Basis(Vector3.UP,yaw)
	var d := axis.inverse()*(b-a)
	_put_box((a+b)*.5,Vector3(d.length(),width,.030),mat,axis*Basis(Vector3.BACK,atan2(d.y,d.x)))


func _speaker(id: StringName,p: Vector3,speaker: String,hint: String,sheet: Texture2D,lines: Array,faces_right: bool) -> void:
	var actor := _actor(id,p,sheet,faces_right,1.0,false)
	_obstacle_at(p,Vector2(.58,.53))
	_actions.point(id,p,hint,1.73)
	# Reuse the real NPC interaction route: speaking portrait, animation and
	# genuine key/close state. No fake plaque or borrowed town NPC ID.
	_actions.points[id].dialogue = {"name":speaker,"lines":lines}
	_actions.points[id].actor = actor
	_actions.points[id].portrait = actor.sprite_frames.get_frame_texture(&"idle_loop",0)
	_actions.points[id].has_gift = false
	actor.animation_looped.connect(_actions._on_npc_looped.bind(actor))


func _prayer(id: StringName,p: Vector3,sheet: Texture2D,faces_right: bool,
		kind: StringName,collision_at := Vector3.INF) -> void:
	var frames := SpriteFrames.new()
	frames.add_animation(&"prayer_pose")
	frames.set_animation_loop(&"prayer_pose",false)
	frames.add_frame(&"prayer_pose",sheet)
	var actor := AnimatedSprite3D.new()
	actor.name = id
	actor.sprite_frames = frames
	actor.animation = &"prayer_pose"
	actor.shaded = true
	actor.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	actor.flip_h = not faces_right
	actor.set_meta(&"whitecandle_pose",kind)
	paper(actor,p,64,.028*1.07)
	PartyController.foot_shadow(actor)
	actor.reparent(_people,true)
	actor.modulate = Color(1.19,1.15,1.10)
	_prayer_bodies.append({"actor":actor,"anchor":p})
	_obstacle_at(p if not collision_at.is_finite() else collision_at,Vector2(.50,.43))


func _actor(id: StringName,p: Vector3,sheet: Texture2D,faces_right: bool,size: float,kneels: bool) -> AnimatedSprite3D:
	var frames := SpriteFrames.new()
	frames.add_animation(&"idle_loop")
	frames.set_animation_speed(&"idle_loop",5.1 if kneels else 3.90)
	for i in range(3):
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(i*64,0,64,64)
		frames.add_frame(&"idle_loop",atlas,3.1 if i==0 else (1.25 if i==1 else .65))
	var actor := AnimatedSprite3D.new()
	actor.name = id
	actor.sprite_frames = frames
	actor.animation = &"idle_loop"
	actor.shaded = true
	actor.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	actor.flip_h = not faces_right
	paper(actor,p,64,.028*size)
	PartyController.foot_shadow(actor)
	actor.reparent(_people,true)
	actor.modulate = Color(1.28,1.22,1.18)
	_visitors.append(actor)
	return actor


func _obstacle_at(p: Vector3,size: Vector2) -> void:
	obstacle(Vector2(p.x,p.z),size)


func _box(p: Vector3,size: Vector3,mat: Material,euler := Vector3.ZERO) -> void:
	_put_box(p,size,mat,Basis.from_euler(euler))


func _put_box(p: Vector3,size: Vector3,mat: Material,basis: Basis) -> void:
	mat = _occluder_material(mat)
	var key := "box:"+str(mat.get_instance_id())
	if not _batch.has(key):
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE
		mesh.material = mat
		_batch[key] = {"mesh":mesh,"t":[]}
	_batch[key].t.append(Transform3D(basis.scaled_local(size),p))


func _round(p: Vector3,top: float,bottom: float,h: float,mat: Material,rotation := Vector3.ZERO) -> void:
	mat = _occluder_material(mat)
	var ratio := snappedf(top/bottom,.02)
	var key := "round:%s:%.2f" % [mat.get_instance_id(),ratio]
	if not _batch.has(key):
		var mesh := CylinderMesh.new()
		mesh.top_radius = ratio
		mesh.bottom_radius = 1.0
		mesh.height = 1.0
		mesh.radial_segments = 10 if bottom<1.0 else 24
		mesh.rings = 0
		mesh.material = mat
		_batch[key] = {"mesh":mesh,"t":[]}
	var dims := Vector3(bottom,h,bottom)
	_batch[key].t.append(Transform3D(Basis.from_euler(rotation).scaled_local(dims),p))


# Hide only lens-intersecting fins of the tall bay structure. The enclosure,
# floor and wall materials are never cut away. Scene draws behind every ray.
func _occluder_material(mat: Material) -> Material:
	if not _lens_cutback or not mat is ShaderMaterial:
		return mat
	var id := mat.get_instance_id()
	if not _cutaway.has(id):
		var local := mat.duplicate() as ShaderMaterial
		local.set_shader_parameter(&"fade_for_lens",true)
		_cutaway[id] = local
	return _cutaway[id]


func _flush_shape_batches() -> void:
	for entry: Dictionary in _batch.values():
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = entry.mesh
		multi.instance_count = entry.t.size()
		for i in entry.t.size():
			multi.set_instance_transform(i,entry.t[i])
		var instances := MultiMeshInstance3D.new()
		instances.multimesh = multi
		instances.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instances)
	_batch.clear()


func _solid(col: Color,emission := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = .96
	m.metallic_specular = .10
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emission
	return m


func _masonry(color: Color,joints: Color,size: Vector2,strength: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = MASONRY
	m.set_shader_parameter(&"tint",color)
	m.set_shader_parameter(&"grout",joints)
	m.set_shader_parameter(&"block_size",size)
	m.set_shader_parameter(&"contrast",strength)
	return m


func _navy_mosaic() -> Material:
	return _soot


func _title() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var card := Label.new()
	card.text = "白烛大教堂  ·  Whitecandle Cathedral"
	card.add_theme_font_size_override("font_size",36)
	card.add_theme_color_override("font_color",Color("f3e4cd"))
	card.add_theme_color_override("font_outline_color",Color("202231"))
	card.add_theme_constant_override("outline_size",6)
	layer.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT,Control.PRESET_MODE_KEEP_SIZE)
	card.offset_left = 46
	card.offset_top = -119
	card.offset_bottom = -76
	var fade := create_tween()
	fade.tween_interval(3.18)
	fade.tween_property(card,"modulate:a",0.0,.65)
	fade.tween_callback(card.queue_free)
