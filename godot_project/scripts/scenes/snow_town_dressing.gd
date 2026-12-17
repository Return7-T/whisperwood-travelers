extends RefCounted
## A few job-specific details at the inn, covered produce stand, and chapel.
## Existing travel directions and gate colliders remain unchanged.

const ASHLAR := preload("res://resources/materials/hd2d_v4/v4_ashlar_wall.tres")
const OAK := preload("res://resources/materials/hd2d_v4/v4_timber_dark.tres")
const SNOW := preload("res://assets/models/snow_town/artpass/snow_town_drift_curved.glb")

static func install(town: Node3D) -> void:
	var ash := ASHLAR.duplicate() as StandardMaterial3D
	ash.albedo_color = Color("8f97a0")
	ash.roughness = 0.98
	var wood := OAK.duplicate() as StandardMaterial3D
	wood.roughness = 0.98
	var bark := _paint(Color("4c3830"))
	var split := _paint(Color("b99168"))
	var hoop := _paint(Color("655144"))
	var wax := _paint(Color("e6c6a2"))
	var flame := _paint(Color("ffc477"))
	flame.emission_enabled = true
	flame.emission = Color("ffac5f")
	flame.emission_energy_multiplier = 1.25
	# The inn keeps useful delivery material close to the low entrance. The
	# guest-facing area and side-stair approach stay clear of storage.
	_wood_bin(town,Vector3(-8.13,1.62,3.39),wood,bark,split,.68,false)
	_wood_bin(town,Vector3(-11.75,0,3.26),wood,bark,split,1.0,true)
	town.glb(SNOW,Vector3(-11.79,.01,3.47),-8.0,Vector3(.61,.52,.56))
	# Two piles tucked into existing market furniture/collider areas. Muted fruit
	# and a folded cloth suggest a trade, not a traffic island.
	_basket(town,Vector3(14.15,.07,5.87),wood,hoop,[Color("a36b4f"),Color("ae7951"),Color("8b5147")])
	_basket(town,Vector3(14.53,.05,5.59),wood,hoop,[Color("697259"),Color("897d51"),Color("9a945e")],.81)
	var canvas := _paint(Color("81595b"))
	town.block(Vector3(13.21,.97,-1.38),Vector3(.69,.056,.44),canvas).name="FoldedMarketCloth"
	town.block(Vector3(13.21,.94,-1.15),Vector3(.64,.16,.046),canvas)
	# A small votive on each temple shoulder (different heights and screen
	# space), placed just against the façade. No competing flood light.
	_votives(town,Vector3(-3.48,2.16,-16.71),ash,wax,flame,3)
	_votives(town,Vector3(3.81,2.16,-16.41),ash,wax,flame,4)


static func _paint(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color=col
	m.roughness=0.98
	m.metallic_specular=0.045
	return m


static func _wood_bin(town: Node3D, p: Vector3, wood: Material, bark: Material,
		end: Material, scale: float, cover: bool) -> void:
	town.block(p+Vector3(0,.12,0)*scale,Vector3(1.19,.23,.57)*scale,wood).name="InnDeliveryRack"
	for s in [-.60,.60]:
		town.block(p+Vector3(float(s),.33,0)*scale,Vector3(.086,.61,.51)*scale,wood)
	for row in 3:
		for bit in 4-row:
			var xx := (float(bit)-float(3-row)*.5)*.25+.026*sin(float(bit)*3.27+row*1.7)
			var y := .24+row*.152
			var dr := (.098+.016*absf(sin(float(bit+row*3))))*scale
			var log_at := p+Vector3(xx,y,-.046)*scale
			_cyl(town,log_at,dr,.46*scale,bark,true,9)
			_cyl(town,log_at+Vector3(0,0,.233)*scale,dr*.82,.020*scale,end,true,8)
			_cyl(town,log_at+Vector3(.02,-.01,.247)*scale,dr*.33,.011*scale,bark,true,7)
	if cover:
		var shelf: MeshInstance3D = town.block(p+Vector3(0,.80,-.035)*scale,Vector3(1.45,.10,.79)*scale,wood)
		shelf.rotation_degrees.x=7.0
		for s in [-.59,.59]:
			town.block(p+Vector3(float(s),.44,-.28)*scale,Vector3(.087,.69,.103)*scale,wood)
	town.obstacle(Vector2(p.x,p.z),Vector2(1.19,.57)*scale).name="InnWoodRackFootprint"


static func _basket(town: Node3D, at: Vector3, wood: Material, hoop: Material,
		colors: Array[Color], scale:=1.0) -> void:
	_cyl(town,at+Vector3.UP*.18*scale,.29*scale,.32*scale,wood,false,9)
	for y in [.114,.283]:
		_cyl(town,at+Vector3.UP*float(y)*scale,.307*scale,.028*scale,hoop,false,9)
	var harvest: Array[StandardMaterial3D] = []
	for color in colors:
		harvest.append(_paint(color))
	for i in 8:
		var a := float(i)*TAU/8
		var fruit := SphereMesh.new()
		fruit.radius=(.084+.011*sin(a*3.2))*scale
		fruit.height=fruit.radius*1.58
		fruit.radial_segments=6
		fruit.rings=3
		fruit.material=harvest[i%harvest.size()]
		var bit := MeshInstance3D.new()
		bit.mesh=fruit
		bit.position=at+Vector3(.184*cos(a),.345+.031*sin(a*2.7),.179*sin(a))*scale
		town.add_child(bit)


static func _votives(town: Node3D, at: Vector3, stone: Material, wax: Material,
		flame: Material, count: int) -> void:
	town.block(at+Vector3(0,.136,0),Vector3(.81,.272,.57),stone).name="ChapelVotiveLedge"
	for i in count:
		var x := (float(i)-float(count-1)*.5)*.185
		var h := .105+.13*absf(sin(i*2.38+at.x))
		var z := .061*sin(float(i)*2.0)
		_cyl(town,at+Vector3(x,.272+h*.5,z),.046,h,wax,false,7)
		_cyl(town,at+Vector3(x,.272+h+.029,z),.021,.064,flame,false,6)
	town.light(at+Vector3(0,.53,.17),Color("ffb85f"),.46,1.92)


static func _cyl(town: Node3D, at: Vector3, r: float, h: float, mat: Material, flat: bool,
		segs: int) -> void:
	var body := CylinderMesh.new()
	body.top_radius=r
	body.bottom_radius=r*.912
	body.height=h
	body.radial_segments=segs
	body.rings=0
	body.material=mat
	var m := MeshInstance3D.new()
	m.mesh=body
	m.position=at
	if flat:
		m.rotation_degrees.x=90.0
	town.add_child(m)
