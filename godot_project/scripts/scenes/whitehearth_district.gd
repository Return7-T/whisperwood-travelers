extends RefCounted
## An inhabited middle district on a real folded stone retaining platform.
## South stair and east descent are independent of the rear cathedral stairs.
## Gameplay, terrain mesh, and edge colliders all use these same coordinates.
const TOP := 1.62
const AXIS := preload("res://scripts/scenes/whitehearth_central_axis.gd")
const STEPS := 9
const WEST_LEFT := -6.79
const WEST_RIGHT := -4.31
const WEST_THROAT := 6.77
const WEST_FOOT := 10.47
const EAST_THROAT := 8.65
const EAST_FOOT := 11.82
const EAST_NORTH := 1.40
const EAST_SOUTH := 3.90
const OUTLINE: Array[Vector2] = [
	Vector2(-9.82,-2.65), Vector2(7.50,-2.65), Vector2(8.65,-1.20),
	Vector2(8.65,1.40), Vector2(8.65,3.90), Vector2(7.75,5.50),
	Vector2(3.75,6.77), Vector2(-4.31,6.77), Vector2(-6.79,6.77),
	Vector2(-8.65,6.12), Vector2(-9.82,4.31),
]
const RETAINER := preload("res://resources/materials/hd2d_v4/v4_ashlar_wall.tres")
const TREAD := preload("res://resources/materials/hd2d_v4/v4_plaza_flagstone.tres")
const RAIL := preload("res://resources/materials/hd2d_v4/v4_timber_dark.tres")
const DRIFT := preload("res://assets/models/snow_town/artpass/snow_town_drift_curved.glb")
const WICK := preload("res://assets/models/town/prop3d_stair_lantern.glb")
const VERGE := preload("res://assets/textures/hd2d_v4/v4_dirt_verge.png")
static var _outline := PackedVector2Array(OUTLINE)


static func deck_height(x: float,z: float) -> float:
	if x >= WEST_LEFT and x <= WEST_RIGHT and z > WEST_THROAT and z < WEST_FOOT:
		return _rise((WEST_FOOT-z)/(WEST_FOOT-WEST_THROAT))
	if z >= EAST_NORTH and z <= EAST_SOUTH and x > EAST_THROAT and x < EAST_FOOT:
		return _rise((EAST_FOOT-x)/(EAST_FOOT-EAST_THROAT))
	if Geometry2D.is_point_in_polygon(Vector2(x,z),_outline):
		return TOP
	# Keep old low street and the two original rear/upper church approaches.
	return -1.0


static func _rise(v: float) -> float:
	return TOP * float(clampi(ceili(v*STEPS-0.0001),1,STEPS))/STEPS


static func build(town: Node3D, lower_lane_cutaway: Node3D) -> void:
	var masonry := RETAINER.duplicate() as StandardMaterial3D
	masonry.albedo_color = Color("8191a5")
	masonry.roughness=0.99
	var cap := TREAD.duplicate() as StandardMaterial3D
	cap.albedo_color=Color("a6afbc")
	cap.roughness=0.97
	cap.metallic_specular=0.035
	var rail := RAIL.duplicate() as StandardMaterial3D
	rail.albedo_color=Color("465463")
	rail.roughness=0.96
	var paving := cap.duplicate() as StandardMaterial3D
	paving.uv1_scale=Vector3.ONE
	paving.cull_mode=BaseMaterial3D.CULL_DISABLED
	_surface(town,paving,lower_lane_cutaway)
	for i in OUTLINE.size():
		var a := OUTLINE[i]
		var b := OUTLINE[(i+1)%OUTLINE.size()]
		if i == 3 or i == 7: # Actual mouths for perpendicular side flights.
			continue
		if i == 0:
			_wall(town,a,Vector2(-AXIS.HALF,a.y),masonry,cap,rail,i)
			_wall(town,Vector2(AXIS.HALF,a.y),b,masonry,cap,rail,i)
		else:
			_wall(town,a,b,masonry,cap,rail,i)
	_stairs(town,true,Vector2(WEST_LEFT,WEST_RIGHT),WEST_THROAT,WEST_FOOT,masonry,cap,rail,"WestMarketAscent")
	_stairs(town,false,Vector2(EAST_NORTH,EAST_SOUTH),EAST_THROAT,EAST_FOOT,masonry,cap,rail,"EastMarketDescent")
	# Directional groups: not a string of identical white dots.
	for el in [
		[Vector3(-6.91,0,10.57),.76,1.56,4.90],
		[Vector3(-6.84,TOP,6.69),.64,1.52,4.55],
		[Vector3(-1.12,TOP,6.72),.64,1.14,4.68],
		[Vector3(7.80,TOP,5.28),.57,1.26,4.22],
		[Vector3(8.49,TOP,1.32),.71,1.62,4.66],
		[Vector3(12.91,0,1.32),.61,1.46,4.32],
		[Vector3(8.91,0,-2.70),.57,1.22,4.20],
		[Vector3(-2.90,TOP,-2.51),.64,1.44,4.28],
		[Vector3(5.91,TOP,-2.51),.63,1.37,4.24],
	]:
		var at: Vector3 = el[0]
		town.glb(WICK,at,0.0,Vector3.ONE*float(el[1])).name="TerraceWick"
		town.light(at+Vector3(0,.73,.24),Color("ffbb7d"),float(el[2]),float(el[3]))
		town.obstacle(Vector2(at.x,at.z),Vector2(.24,.24))
	for el in [
		[Vector3(-8.92,0.02,6.78),Vector3(1.42,.58,1.07)],
		[Vector3(-1.55,0.02,7.09),Vector3(1.21,.62,.68)],
		[Vector3(2.68,0.02,7.29),Vector3(1.62,.65,.81)],
		[Vector3(6.33,0.02,6.49),Vector3(1.36,.58,.86)],
		[Vector3(7.89,TOP,4.22),Vector3(.62,.65,.89)],
		[Vector3(3.25,TOP,6.33),Vector3(.85,.47,.35)],
		[Vector3(-6.78,TOP,-2.38),Vector3(.70,.63,.35)],
		[Vector3(9.27,0.02,5.37),Vector3(.77,.66,.72)],
	]:
		town.glb(DRIFT,el[0],-12.,el[1]).name="MarketRimeBank"
	# No contact zone under a dwelling roof. A physical door and short local
	# clue are optional, independent from the main route and the cathedral.
	town.get_node("Interactions").point(&"snow_midmarket_window",Vector3(4.62,TOP,4.63),
		"听听石窗边的话",1.05,func():
			town.get_node("Interactions").show_notice("中街石窗小屋",[
				"外头雪紧，沿栏杆走。要去教堂就在中街正对钟楼，宽石阶往上，不用再下低街。",
				"夜里桥会结一层青冰，回林道记得走木桥。"
			]))


static func _surface(town: Node3D, mat: StandardMaterial3D, lower_lane_cutaway: Node3D) -> void:
	# Only the foreground slice hiding the two-level crossing participates
	# in the camera cutaway. The rest of the raised district stays put.
	var cut := PackedVector2Array([
		Vector2(-3.48,-2.651),Vector2(3.48,-2.651),Vector2(3.48,.43),Vector2(-3.48,.43),
	])
	var permanent := Geometry2D.clip_polygons(_outline,cut)
	assert(permanent.size() == 1)
	var visible := Geometry2D.intersect_polygons(_outline,cut)
	assert(visible.size() == 1)
	_surface_piece(town,permanent[0],mat,"WhitehearthRaisedDistrict")
	_surface_piece(lower_lane_cutaway,visible[0],mat,"CentralLandingForeground")


static func _surface_piece(host: Node3D, polygon: PackedVector2Array,
		mat: StandardMaterial3D, label: String) -> void:
	var triangle := Geometry2D.triangulate_polygon(polygon)
	assert(not triangle.is_empty())
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	builder.set_material(mat)
	for index in triangle:
		var p := polygon[index]
		builder.set_normal(Vector3.UP)
		builder.set_uv(p/2.41)
		builder.add_vertex(Vector3(p.x,TOP-0.003,p.y))
	var ground := MeshInstance3D.new()
	ground.name=label
	ground.mesh=builder.commit()
	host.add_child(ground)


static func _bar(town: Node3D,a: Vector2,b: Vector2,h: float,hh: float,depth: float,mat: Material) -> MeshInstance3D:
	var mid := (a+b)*.50
	var v := b-a
	var m: MeshInstance3D = town.block(Vector3(mid.x,h,mid.y),Vector3(v.length()+.014,hh,depth),mat)
	m.rotation.y=-atan2(v.y,v.x)
	return m


static func _block_path(town: Node3D,a: Vector2,b: Vector2,width: float,key: String) -> void:
	var v := b-a
	var collider: StaticBody3D = town.obstacle((a+b)*.50,Vector2(v.length(),width))
	collider.name = key
	collider.rotation.y=-atan2(v.y,v.x)


static func _wall(town: Node3D,a: Vector2,b: Vector2,stone: Material,cap: Material,rail: Material,i: int) -> void:
	_bar(town,a,b,TOP*0.5,TOP,.27,stone).name="FoldedDistrictWall_%d"%i
	_block_path(town,a,b,.17,"RailEdgeCollision_%d"%i)
	var count := maxi(2,roundi(a.distance_to(b)/.74))
	var edge := (b-a)/count
	for j in count:
		for course in 4:
			var v := a+edge*(float(j)+.50+0.104*sin(j*3.02+course*2.9))
			var d := edge*(.392+.048*sin(j*2.76+course*0.95))
			_bar(town,v-d,v+d,.20 + course*.398,.392,.36+.040*cos(i*3.4+j*2.6),stone)
	_bar(town,a,b,TOP+.04,.11,.39,cap)
	for h in [.33,.57]:
		_bar(town,a,b,TOP+float(h),.105,.14,rail)
	var posts := maxi(2,roundi(a.distance_to(b)/1.5))
	for j in posts+1:
		var p := a.lerp(b,float(j)/posts)
		var pier := j==0 or j==posts
		town.block(Vector3(p.x,TOP+.38,p.y),Vector3(.28,.72,.28) if pier else Vector3(.147,.71,.147),stone if pier else rail)
		town.block(Vector3(p.x,TOP+.75,p.y),Vector3(.34,.094,.34) if pier else Vector3(.185,.092,.185),cap)


static func _stairs(town: Node3D,is_north: bool, lane:Vector2, head: float,toe: float,
		stone: Material,cap: Material,rail: Material,key:String) -> void:
	var span := lane.y-lane.x
	var center := (lane.y+lane.x)*.50
	var run := toe-head
	var pitch := run/STEPS
	for i in STEPS:
		var coord := toe-pitch*(float(i)+.5)
		var h := TOP*(i+1)/STEPS
		var pos := Vector3(center,h*.50,coord) if is_north else Vector3(coord,h*.50,center)
		var dim := Vector3(span,h,pitch+.012) if is_north else Vector3(pitch+.012,h,span)
		town.block(pos,dim,stone).name="%s_%d"%[key,i]
		pos.y=h-.056
		dim.y=.110
		town.block(pos,dim,cap)
		for side in [lane.x,lane.y]:
			var at := Vector3(float(side),h+.17,coord) if is_north else Vector3(coord,h+.17,float(side))
			var rim := Vector3(.20,.35,pitch+.035) if is_north else Vector3(pitch+.035,.35,.20)
			town.block(at,rim,stone)
			if i % 4 == 0:
				town.block(at+Vector3.UP*.30,Vector3(.19,.66,.19),rail)
				town.block(at+Vector3.UP*.61,Vector3(.24,.09,.24),cap)
	for side in [lane.x,lane.y]:
		var a := Vector2(side,head) if is_north else Vector2(head,side)
		var b := Vector2(side,toe-.06) if is_north else Vector2(toe-.06,side)
		_block_path(town,a,b,.155,key+"Edge")
