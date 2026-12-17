extends RefCounted
## Planted and worked edges, not a repeating line of set dressing. No new
## blockers, lights, or breadcrumb changes in central walking approaches.

const VERGES := preload("res://scripts/scenes/snow_town_verges.gd")
const OAK := preload("res://resources/materials/hd2d_v4/v4_timber_dark.tres")
const ASH := preload("res://resources/materials/hd2d_v4/v4_ashlar_wall.tres")
const SNOW := preload("res://assets/models/snow_town/artpass/snow_town_drift_curved.glb")
const FIR := preload("res://assets/models/snow_region/snow_tree_green_shelf.glb")
const WHITE := preload("res://assets/models/snow_region/snow_tree_deepwhite.glb")
const RAIL := preload("res://assets/models/town/prop3d_wood_fence.glb")
const CRATES := preload("res://assets/models/town/prop3d_crates_barrels.glb")

const BEDS := [
	["CloisterHerbBorder",Vector2(-11.46,-15.22),Vector2(1.64,.51),10,4,2,3,98],
	["SandstoneYewBed",Vector2(6.88,-16.39),Vector2(1.27,.62),12,2,4,4,198],
	["EastChapelLedge",Vector2(12.37,-14.67),Vector2(1.83,.61),11,3,4,2,582],
	["CiderStorePlanting",Vector2(15.84,6.47),Vector2(1.43,.59),11,0,3,3,432],
	["FarMarketSnowShoulder",Vector2(16.62,1.93),Vector2(.84,1.16),7,2,3,4,185],
	["FarInnSnowShoulder",Vector2(-15.94,-.15),Vector2(.71,1.10),8,0,4,4,672],
	["GateEastDitch",Vector2(7.53,15.48),Vector2(1.41,.64),8,0,3,3,885],
	["GateWestSledYard",Vector2(-8.48,14.88),Vector2(1.18,1.09),10,2,3,4,236],
]


static func install(town: Node3D) -> void:
	var root := Node3D.new()
	root.name = "WhitehearthInhabitedMargins"
	town.add_child(root)
	var vegetation := StandardMaterial3D.new()
	vegetation.vertex_color_use_as_albedo = true
	vegetation.vertex_color_is_srgb = true
	vegetation.cull_mode = BaseMaterial3D.CULL_DISABLED
	vegetation.metallic_specular = .024
	vegetation.roughness = .99
	var stone := ASH.duplicate() as StandardMaterial3D
	stone.albedo_color = Color("8f929a")
	stone.roughness = .98
	var wood := OAK.duplicate() as StandardMaterial3D
	wood.albedo_color = Color("dcc1a2")
	wood.roughness = .98
	var runner := StandardMaterial3D.new()
	runner.albedo_color = Color("555d68")
	runner.roughness = .87

	for row: Array in BEDS:
		_bed(town,root,row,vegetation)
	# A low, broken stone edge by the bellkeeper's winter beds. A lower
	# snow taper is visible from the square, not a new wall across it.
	_border(town,root,"BellkeepersBedEdge",Vector2(-12.96,-14.67),Vector2(-10.03,-14.70),stone,5)
	_border(town,root,"ChapelYewBedEdge",Vector2(6.12,-15.86),Vector2(8.17,-16.01),stone,4)
	for item: Array in [
		[WHITE,Vector2(-13.22,-16.97),.38,-24.0],
		[FIR,Vector2(12.06,-16.10),.39,29.0],
		[FIR,Vector2(16.67,2.00),.32,13.0],
		[WHITE,Vector2(-8.98,15.92),.29,46.0],
		[FIR,Vector2(9.22,17.31),.33,-32.0],
	]:
		_group_model(town,root,item[0],item[1],float(item[2]),float(item[3]),"PlantedSnowSapling")
	# The market keeps delivery crates near the store doors. The lower
	# gate sleds sit in a sheltered service pocket, away from movement.
	_group_model(town,root,CRATES,Vector2(16.92,.78),.69,24.0,"ColdStoreDelivery")
	_group_model(town,root,CRATES,Vector2(15.98,8.29),.64,-12.0,"MarketSpareCrates")
	_group_model(town,root,RAIL,Vector2(8.19,16.19),.88,-31.0,"SplitFenceEast")
	_group_model(town,root,RAIL,Vector2(-9.51,15.44),.71,16.0,"SplitFenceWest")
	_group_model(town,root,SNOW,Vector2(7.42,16.67),.69,-23.0,"DriftAgainstFence")
	_group_model(town,root,SNOW,Vector2(-9.71,15.85),.70,18.0,"DriftBySledRack")
	_sled(town,root,Vector2(-8.08,15.45),wood,runner,-17.0)
	_sled(town,root,Vector2(-6.81,15.23),wood,runner,-28.0)


static func _bed(town: Node3D, root: Node3D, row: Array, surface: Material) -> void:
	var site: Vector2 = row[1]
	var span: Vector2 = row[2]
	var p := Vector3(site.x,town.height_at(site.x,site.y)-.006,site.y)
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_material(surface)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(row[7])
	for i in int(row[3]):
		VERGES._grass(mesh, VERGES._scatter(rng,span,.60),rng.randf_range(.24,.51),rng)
	for i in int(row[4]):
		VERGES._bloom(mesh,VERGES._scatter(rng,span*.74,.77),rng.randf_range(.24,.37),rng,i%2==0)
	for i in int(row[5]):
		VERGES._shrub(mesh,VERGES._scatter(rng,span*.85,.6),rng.randf_range(.30,.45),rng)
	for i in int(row[6]):
		VERGES._rock(mesh,VERGES._scatter(rng,span*.95,.75),rng.randf_range(.19,.35),rng.randf_range(.13,.24),rng)
	mesh.generate_normals()
	var scatter := MeshInstance3D.new()
	scatter.name = row[0]
	scatter.mesh = mesh.commit()
	scatter.position = p
	scatter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(scatter)


static func _group_model(town: Node3D,root: Node3D,model: PackedScene,
		p: Vector2, size: float,yaw: float, kind: String) -> void:
	var node: Node3D = town.glb(model,Vector3(p.x,town.height_at(p.x,p.y),p.y),yaw,Vector3.ONE*size)
	node.name = kind
	node.reparent(root)


static func _border(town: Node3D, root: Node3D, id: String, a:Vector2,b:Vector2,
		stone: Material, n: int) -> void:
	var v := (b-a)/n
	for i in n:
		var c := a+v*(i+.5)
		var h := .21+.052*cos(i*1.7)
		var rock: MeshInstance3D = town.block(Vector3(c.x,town.height_at(c.x,c.y)+h*.36,c.y),
				Vector3(v.length()*(.86+.035*cos(i)),h,.315),stone)
		rock.rotation.y = -atan2(v.y,v.x)+.035*sin(i*1.1)
		rock.name = id
		rock.reparent(root)


static func _sled(town: Node3D, root: Node3D, at: Vector2, wood: Material,
		runner: Material, yaw: float) -> void:
	var rack := Node3D.new()
	rack.name = "WinterDeliverySled"
	rack.position = Vector3(at.x,town.height_at(at.x,at.y),at.y)
	rack.rotation_degrees.y = yaw
	root.add_child(rack)
	for x: float in [-.23,.23]:
		_sled_bar(town,rack,Vector3(x,.062,.04),Vector3(.048,.09,1.19),runner)
		var curl := _sled_bar(town,rack,Vector3(x,.12,-.56),Vector3(.05,.077,.26),runner)
		curl.rotation_degrees.x = 38.0
		for z: float in [-.31,.31]:
			_sled_bar(town,rack,Vector3(x,.145,z),Vector3(.075,.162,.076),wood)
	for j in 5:
		_sled_bar(town,rack,Vector3((j-2)*.107,.239,-.055),Vector3(.099,.083,.97),wood)


static func _sled_bar(town: Node3D,root: Node3D,position: Vector3,size: Vector3,
		material: Material) -> MeshInstance3D:
	var piece: MeshInstance3D = town.block(position,size,material)
	piece.reparent(root,false)
	return piece
