extends "res://scripts/scenes/stage.gd"
## Hand-placed, purely visual landforms for the original narrow pass.
## Roots, stream shelves and high ledges leave the real path and patrols alone.

const ROCK := preload("res://resources/materials/hd2d_v4/v4_cliff_rock.tres")
const LOAM := preload("res://resources/materials/hd2d_v4/v4_grass_meadow.tres")
const PINE := preload("res://assets/models/town/tree_pine_forest.glb")
const GREEN_FIR := preload("res://assets/models/snow_region/snow_tree_green_shelf.glb")
const WHITECAP := preload("res://assets/models/snow_region/snow_tree_deepwhite.glb")
const WOOD_FALL := preload("res://assets/models/field/prop3d_fallen_moss_log.glb")
const FERN := preload("res://assets/models/town/foliage_fern_tuft.glb")
const GRASS := preload("res://assets/models/town/foliage_grass_cluster.glb")
const LAMP := preload("res://assets/models/field/prop3d_vine_lantern.glb")

const LANDMARKS := [
	# id | centre xz | footprint half-lengths | height | yaw° | powder | side-zone
	[&"RidgeRootShelf", Vector2(-7.19,10.26),Vector2(2.90,2.02),1.40,-16.0,.07,&"OldRidgeEdge"],
	[&"EntryShalePocket",Vector2(3.63,12.70),Vector2(2.15,1.58),.74,29.0,0.0,&"OldRidgeEdge"],
	[&"FrostStartsHere",Vector2(-6.38,3.72),Vector2(2.47,1.71),1.06,13.0,.28,&"OldRidgeEdge"],
	[&"RightMeltwaterShelf",Vector2(9.65,-8.71),Vector2(2.44,1.33),.84,11.0,.59,&"FrozenRun"],
	[&"WestCreekUndercut",Vector2(-4.57,-7.68),Vector2(2.32,1.25),.78,-8.0,.64,&"FrozenRun"],
	[&"StoneBelowWolfGlade",Vector2(5.64,-13.61),Vector2(2.28,1.52),.89,-26.0,.69,&"FrozenRun"],
	[&"WolfGladeShoulder",Vector2(-6.24,-12.08),Vector2(1.93,1.12),.78,19.0,.79,&"FrozenRun"],
	[&"LeftPassRib",Vector2(-13.63,-24.68),Vector2(2.86,2.91),2.32,-24.0,.98,&"HighFirPass"],
	[&"HighFirBreak",Vector2(.69,-26.35),Vector2(1.70,2.54),1.36,-26.0,.92,&"HighFirPass"],
	[&"OuterTownShoulder",Vector2(13.06,-28.18),Vector2(2.24,2.07),1.47,21.0,.96,&"HighFirPass"],
	[&"FarCrown1",Vector2(4.45,-31.48),Vector2(3.33,2.63),2.39,-8.0,.99,&"HighFirPass"],
	[&"FarCrown2",Vector2(-7.84,-31.66),Vector2(2.76,2.14),1.95,11.0,.99,&"HighFirPass"],
]

var _ground: Node3D
var _rock: StandardMaterial3D
var _soil: StandardMaterial3D
var _snow: StandardMaterial3D
var _ice: StandardMaterial3D


static func install(stage: Node3D, ground: Node3D) -> Node3D:
	var kit := new()
	kit.name = "RimewoodLandforms"
	kit._ground = ground
	stage.add_child(kit)
	kit._build()
	return kit


func _build() -> void:
	_rock = _surface_material(ROCK, Color("b1bbc1"), .47)
	_soil = _surface_material(LOAM, Color("786e59"), .57)
	_snow = _pigment(Color("f2f5f4"))
	_ice = _pigment(Color("c3d9e1"),0.80)
	_ice.metallic_specular=.19
	var edge := _chapter(&"OldRidgeEdge")
	var stream := _chapter(&"FrozenRun")
	var crown := _chapter(&"HighFirPass")
	for row: Array in LANDMARKS:
		var section := get_node(NodePath(String(row[6]))) as Node3D
		_ledge(section,row[0],row[1],row[2],row[3],row[4],row[5])
	_lower_edge(edge)
	_creek_glade(stream)
	_frozen_pass(crown)
	_depth_lighting()
	# The two close framing pieces stay off the playable lane. Darker trunks
	# make the ground beyond feel like a place the player can walk into.
	var near_fir := _model(edge,&"NearDarkFir",PINE,Vector2(-7.86,15.18),-60.0,Vector3(.87,1.10,.96),.31)
	_tone_canopy(near_fir,Color("8d9d9a"),.35)
	var overhang := _model(stream,&"CreekForegroundPine",PINE,Vector2(8.68,-1.48),42.0,Vector3(.74,.96,.78),.20)
	_tone_canopy(overhang,Color("829ca2"),.37)
	var blue_rim := _model(crown,&"RearWinterSilhouette",GREEN_FIR,Vector2(-4.75,-31.70),31.0,Vector3(1.09,1.23,1.10),.21)
	_tone_canopy(blue_rim,Color("91aab8"),.48)


func _depth_lighting() -> void:
	var world: WorldEnvironment = get_parent().get_node("World")
	var env := world.environment
	# Old uniform exponential haze washed out the foreground. Keep the floor
	# nearest the player clear; fade the remote firs into cooler recesses.
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 17.0
	env.fog_depth_end = 52.0
	env.fog_depth_curve = .86
	env.fog_density = .69
	env.fog_light_color = Color("819aaa")
	env.ambient_light_energy = .61
	env.tonemap_exposure = 1.00


func _tone_canopy(tree: Node3D,tint: Color,amount: float) -> void:
	for part: MeshInstance3D in tree.find_children("*","MeshInstance3D",true,false):
		if not part.mesh:
			continue
		for s in part.mesh.get_surface_count():
			var old := part.get_active_material(s) as StandardMaterial3D
			if old:
				var mat := old.duplicate() as StandardMaterial3D
				mat.albedo_color = old.albedo_color.lerp(tint,amount)
				part.set_surface_override_material(s,mat)


func _chapter(label: StringName) -> Node3D:
	var zone := Node3D.new()
	zone.name=label
	add_child(zone)
	return zone


func _lower_edge(group: Node3D) -> void:
	# A true visible transition: rooted moss, dark earth, then small trapped
	# powder only beside north-facing roots. No snow carpet by the entrance.
	_model(group,&"OldRootfall",WOOD_FALL,Vector2(-5.97,7.83),-19.0,Vector3(1.07,0.93,1.08),.12)
	_model(group,&"WindDownOak",WOOD_FALL,Vector2(5.91,3.18),57.0,Vector3(.82,.84,.84),.08)
	_model(group,&"RidgeOutlyingFir",PINE,Vector2(-8.58,12.19),-15.0,Vector3(1.16,1.16,1.07),.26)
	for zone in [
		[Vector2(-4.83,9.44),.94,4, .25],
		[Vector2(-4.91,5.65),.70,5, .30],
		[Vector2(2.12,10.19),1.24,6, .25],
		[Vector2(-8.54,0.95),1.40,7, .40],
		[Vector2(6.36,5.65),1.37,6, .47],
		[Vector2(6.76,9.90),1.37,5, .27],
	]:
		_tufts(group,zone[0],zone[1],zone[2],zone[3])


func _creek_glade(group: Node3D) -> void:
	# The lake-blue bank is broken into irregular layers, not lined with
	# identical props. Existing bridge, footing, hare and wolf paths stay open.
	for row in [
		[Vector2(-6.91,-6.54),Vector2(1.29,.68),.32,17.0,.59],
		[Vector2(-2.03,-7.32),Vector2(1.12,.88),.24,-39.0,.65],
		[Vector2(5.98,-7.19),Vector2(1.32,.73),.26,8.0,.75],
		[Vector2(8.63,-6.83),Vector2(1.42,.71),.38,35.0,.76],
	]:
		_ledge(group,&"HalfFrozenBank",row[0],row[1],row[2],row[3],row[4])
	for x in [-10.35,-9.17,-7.84,-5.91,-4.35,-2.86,5.59,6.84,8.75,10.94]:
		var z: float = -7.1-.57*sin(x*.40)
		_ice_plate(group,Vector2(x,z),Vector2(.78+.22*absf(sin(x)),.52),x*19.0)
	_model(group,&"CreekBrokenLimb",WOOD_FALL,Vector2(-6.15,-5.11),-31.0,Vector3(.79,.80,.85),.13)
	_model(group,&"FirBehindWolf",GREEN_FIR,Vector2(4.58,-15.5),67.0,Vector3(.94,1.19,.96),.14)
	_model(group,&"CreekDistantTree",GREEN_FIR,Vector2(10.92,-11.62),131.0,Vector3(.86,.79,.83),.20)
	for zone in [
		[Vector2(-4.35,-4.78),1.1,6,.58],
		[Vector2(-5.49,-9.25),.96,5,.72],
		[Vector2(8.47,-9.65),1.14,6,.78],
		[Vector2(5.76,-11.05),.72,5,.80],
		[Vector2(-7.39,-14.57),1.13,5,.81],
	]:
		_tufts(group,zone[0],zone[1],zone[2],zone[3])


func _frozen_pass(group: Node3D) -> void:
	# The cold pair follows the chapel's existing hint. Amber remains reserved
	# for the town direction. They do not add objectives or reveal weaknesses.
	_way_cairn(group,&"AltarWayLightLower",Vector2(-6.94,-20.88),.92)
	_way_cairn(group,&"AltarWayLightUpper",Vector2(-8.81,-23.13),.87)
	_model(group,&"WhiteFirAtHighRib",WHITECAP,Vector2(-12.35,-25.32),103.0,Vector3(1.03,1.16,1.05),.16)
	_model(group,&"LowBrokenFirAtNorth",GREEN_FIR,Vector2(-2.88,-26.46),-38.0,Vector3(.56,.63,.63),.14)
	_model(group,&"TownSideShadow",WHITECAP,Vector2(11.4,-28.21),94.0,Vector3(.72,.82,.73),.13)
	_model(group,&"SoftAnglesBeyondGate",WHITECAP,Vector2(9.29,-31.52),15.0,Vector3(.73,.96,.79),.13)
	for zone in [
		[Vector2(-5.89,-23.55),.94,6,.89],
		[Vector2(3.26,-24.49),1.02,6,.97],
		[Vector2(7.63,-23.23),1.05,6,.89],
		[Vector2(10.20,-25.37),.92,5,.95],
		[Vector2(-11.96,-20.37),1.22,7,.90],
		[Vector2(-12.26,-28.35),1.22,6,.99],
	]:
		_tufts(group,zone[0],zone[1],zone[2],zone[3])


func _way_cairn(group: Node3D,id: StringName,pos: Vector2,sc: float) -> void:
	var foot := _at(pos)
	var little := _model(group,id,LAMP,pos,33.0,Vector3(sc*.73,sc*.71,sc*.73),.051)
	little.set_meta(&"path_distance",_path_dist(pos))
	for mesh: MeshInstance3D in little.find_children("*","MeshInstance3D",true,false):
		if mesh.mesh==null:
			continue
		for i in mesh.mesh.get_surface_count():
			var old := mesh.get_active_material(i) as StandardMaterial3D
			if old!=null and old.emission_enabled:
				var mat := old.duplicate() as StandardMaterial3D
				mat.emission=Color("c0e6ff")
				mat.emission_energy_multiplier=1.36
				mat.albedo_color=Color("c6def0")
				mesh.set_surface_override_material(i,mat)
	_ledge(group,&"SnowPackedCairnFoot",pos,Vector2(.54,.44),.34,26.0,.83)
	var glow := light(foot+Vector3(.10,1.41,.13),Color("b4d6fb"),1.32,4.20)
	glow.name=String(id)+"Spill"
	glow.light_specular=.15
	glow.omni_attenuation=1.58
	glow.reparent(group,true)


func _tufts(group: Node3D,center: Vector2,radius: float,total: int,cold: float) -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed = hash(Vector3(center.x,center.y,cold))
	for i in total:
		var q := rng.randf_range(0.0,TAU)
		var a := center+Vector2.from_angle(q)*sqrt(rng.randf())*radius
		if _path_dist(a) < 1.76 or _too_close_to_patrol(a,.66):
			continue
		var sc := rng.randf_range(.40,.88)*(1.-cold*.36)
		var f := _model(group,&"Bristle",FERN if i%3==0 and cold<.92 else GRASS,
			a,rng.randf_range(0.0,360.0),Vector3(sc,sc*rng.randf_range(.62,.87),sc),
			.025 if cold<.5 else .009)
		f.set_meta(&"path_distance",_path_dist(a))
		# Tiny undergrowth can stay out of the main shadow pass. Later
		# groups age into frost, with the leaves' normal texture preserved.
		for part: MeshInstance3D in f.find_children("*","MeshInstance3D",true,false):
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if cold > .60 and part.mesh!=null:
				for s in part.mesh.get_surface_count():
					var old := part.get_active_material(s) as StandardMaterial3D
					if old == null:
						continue
					# Preserve alpha cut and roughness of the planted model.
					var frosted := old.duplicate() as StandardMaterial3D
					frosted.albedo_color = frosted.albedo_color.lerp(Color("aebcb7"),(cold-.59)*.66)
					part.set_surface_override_material(s,frosted)


func _ledge(group: Node3D,label: StringName,center: Vector2,radius: Vector2,h: float,yaw: float,powder: float) -> void:
	var rot := deg_to_rad(yaw)
	var host := Node3D.new()
	host.name=label
	host.set_meta(&"path_distance",_path_dist(center))
	group.add_child(host)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3(center.x,center.y,yaw))
	var mm := SurfaceTool.new()
	mm.begin(Mesh.PRIMITIVE_TRIANGLES)
	mm.set_material(_soil if powder<.13 else _rock)
	var cap := SurfaceTool.new()
	cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	cap.set_material(_snow)
	var has_cap := false
	var ridge: Array[PackedVector3Array]=[]
	var sides := 11
	var count := 4
	var lifts := PackedFloat32Array()
	var widths := PackedFloat32Array()
	for s in sides:
		lifts.push_back(rng.randf_range(-.20,.18))
		widths.push_back(rng.randf_range(.85,1.07))
	for layer in count:
		var ring := PackedVector3Array()
		for s in sides:
			var angle:=TAU*s/sides
			var u:=Vector2(cos(angle)*radius.x,sin(angle)*radius.y)
			var carve: float = [1.17,1.12,1.04,.72][layer]
			var lip := 1.0+(.1*sin(angle*3.+2.0*layer)+.035*cos(s*2.2))*float(layer)/3.
			var point := center+(u*carve*widths[s]*lip).rotated(rot)
			var stone_y: float = [-.13,.22,.61,.98][layer]*h
			var floor_y := _at(point).y
			ring.push_back(Vector3(point.x,floor_y+stone_y+h*lifts[s]*layer/3.0,point.y))
		ridge.append(ring)
	for r in count-1:
		for s in sides:
			var n: int=(s+1)%sides
			var a:=ridge[r][s]; var b:=ridge[r][n]
			var c:=ridge[r+1][s]; var e:=ridge[r+1][n]
			var toward:=Vector3((a.x+b.x)*.5-center.x,0,(a.z+b.z)*.5-center.y)
			var col := Color.WHITE.lightened(.02+r*.105).darkened(.30+rng.randf_range(.0,.19)-r*.10)
			_tri(mm,a,b,c,toward,col)
			_tri(mm,b,e,c,toward,col.darkened(.055))
	var crest := _at(center) + Vector3.UP * h*1.045
	for s in sides:
		var a := ridge[3][s]
		var b := ridge[3][(s+1)%sides]
		_tri(mm,a,b,crest,Vector3.UP,Color("cdced0") if powder>.35 else Color("c0b89d"))
	if powder>.25:
		# A continuous, gently curved snow skin over the same stone relief.
		# Do not leave hard radial cuts/holes that read as white polygons.
		has_cap = true
		for j in sides:
			var next := (j+1)%sides
			var hold_a := .18+.11*cos(j*1.41+center.x)
			var hold_b := .18+.11*cos(next*1.41+center.x)
			var a := ridge[3][j].lerp(ridge[2][j],hold_a)+Vector3.UP*.033
			var b := ridge[3][next].lerp(ridge[2][next],hold_b)+Vector3.UP*.033
			var arc_a := ridge[3][j]+Vector3.UP*(.082+.017*sin(j*3.17))
			var arc_b := ridge[3][next]+Vector3.UP*(.082+.017*sin(next*3.17))
			var tp := crest+Vector3.UP*.101
			var mid_a := arc_a.lerp(tp,.47)+Vector3.UP*.039
			var mid_b := arc_b.lerp(tp,.47)+Vector3.UP*.039
			_snow_tri(cap,a,b,arc_b,crest,.68,tint_for(powder))
			_snow_tri(cap,a,arc_b,arc_a,crest,.68,tint_for(powder))
			_snow_tri(cap,arc_a,arc_b,mid_b,crest,.39,tint_for(powder))
			_snow_tri(cap,arc_a,mid_b,mid_a,crest,.39,tint_for(powder))
			_snow_tri(cap,mid_a,mid_b,tp,crest,.18,tint_for(powder))
	_mesh(host,&"FacetedShale",mm,true)
	if has_cap:
		_mesh(host,&"WindPackedSnow",cap,false)


func _ice_plate(group: Node3D,centre: Vector2,radius: Vector2,yaw: float) -> void:
	if _path_dist(centre)<2.35:
		return
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_ice)
	var rim:=PackedVector3Array()
	for i in 7:
		var angle := TAU*i/7.0
		var amp := .81+.19*cos(angle*2.28+centre.x*3.5)
		var wedge := Vector2(cos(angle)*radius.x,sin(angle)*radius.y)*amp
		rim.push_back(_at(centre+wedge.rotated(deg_to_rad(yaw)))+Vector3.UP*.026)
	var c := _at(centre)+Vector3.UP*.031
	for i in 7:
		_tri(tool,rim[i],rim[(i+1)%7],c,Vector3.UP,
			Color("738eaa").lerp(Color("abbfc9"),.55+.31*cos(i*2.41+centre.x)))
	_mesh(group,StringName("GlazedCreekFragment_%02d" % group.get_child_count()),tool,false)


func _mesh(parent: Node3D,label: StringName,tool: SurfaceTool,shadow: bool) -> void:
	var model:=MeshInstance3D.new()
	model.name=label
	model.mesh=tool.commit()
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(model)


func tint_for(powder: float) -> Color:
	return Color("bdcdd9").lerp(Color("dce5e8"),powder*.68)


func _snow_tri(tool: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,center: Vector3,profile: float,col: Color) -> void:
	var face := (c-a).cross(b-a).normalized()
	for p: Vector3 in ([a,b,c] if face.y>=0.0 else [a,c,b]):
		var spread := Vector3(p.x-center.x,0.0,p.z-center.z)
		var n := (Vector3.UP + spread.normalized()*minf(.60,spread.length()*.24)*profile).normalized()
		tool.set_normal(n)
		tool.set_color(col.lerp(Color("e2e7e6"),clampf(p.y-center.y+.12,0.0,.18)))
		tool.add_vertex(p)


func _tri(tool: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,normal_hint: Vector3,col: Color) -> void:
	var v := (c-a).cross(b-a).normalized()
	var winding := [a,b,c] if v.dot(normal_hint)>=0.0 else [a,c,b]
	if v.dot(normal_hint)<0.0:
		v=-v
	for p: Vector3 in winding:
		tool.set_normal(v)
		tool.set_color(col)
		tool.add_vertex(p)


func _pigment(color: Color,roughness := .99) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=roughness
	mat.metallic_specular=.063
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	return mat


func _surface_material(source: StandardMaterial3D,color: Color,uv: float) -> StandardMaterial3D:
	var mat:=source.duplicate() as StandardMaterial3D
	mat.albedo_color=color
	mat.uv1_triplanar=true
	mat.uv1_world_triplanar=true
	mat.uv1_scale=Vector3.ONE*uv
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.985
	mat.metallic_specular=.053
	return mat


func _model(group: Node3D,label: StringName,model: PackedScene,at: Vector2,yaw: float,sc: Vector3,sunk: float) -> Node3D:
	var thing:=glb(model,_at(at)-Vector3.UP*sunk,yaw,sc,group)
	thing.name=label
	return thing


func _too_close_to_patrol(q: Vector2,gap: float) -> bool:
	# Clearance only; don't mutate patrol data, animation, the party or physics.
	var points := [Vector2(-3.0,-13.35),Vector2(-1.15,-13.35),Vector2(.85,-13.35),
		Vector2(5.35,-3.65),Vector2(6.2,-4.0),Vector2(7.05,-4.35),Vector2(-7.65,-19.45)]
	for p: Vector2 in points:
		if p.distance_to(q)<gap:
			return true
	return false


func _at(p: Vector2) -> Vector3:
	return _ground.world_at(p)


func _path_dist(p: Vector2) -> float:
	return _ground.distance_from_path(p)
