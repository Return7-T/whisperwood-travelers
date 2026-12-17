extends "res://scripts/scenes/stage.gd"
## Actual greenwood patrol encounter, not the training glade or guardian shrine.

const EARTH := preload("res://shaders/greenwood_clearing.gdshader")
const DEPTH_SHADER := preload("res://shaders/greenwood_painted_depths.gdshader")
const PAINTING := preload("res://assets/backdrops/bg_greenwood_painted_depths.webp")
const OAK := preload("res://assets/models/town/tree_oak_green.glb")
const MAPLE := preload("res://assets/models/town/tree_maple_gold.glb")
const PINE := preload("res://assets/models/town/tree_pine_forest.glb")
const COPSE := preload("res://assets/models/field/tree_cliff_pines.glb")
const SNAG := preload("res://assets/models/field/tree_dead_mossy.glb")
const ROCK := preload("res://assets/models/town/cliff_boulder_moss.glb")
const ROCK_WIDE := preload("res://assets/models/town/cliff_rock_wide.glb")
const ROCK_TALL := preload("res://assets/models/town/cliff_rock_tall.glb")
const LOG := preload("res://assets/models/field/prop3d_fallen_moss_log.glb")
const BRACKEN := preload("res://assets/models/town/town_verge_bracken.glb")
const GRASS := preload("res://assets/models/town/foliage_grass_cluster.glb")
const BELL := preload("res://assets/models/field/gorge_shadebell_cluster.glb")
const OLD_WOOD := preload("res://resources/materials/hd2d_v4/v4_timber_dark.tres")

static func install(stage: Node3D) -> void:
	var grove := new()
	grove.name = "GreenwoodPatrolGlade"
	stage.add_child(grove)
	grove._light_levels(stage)
	grove._lens(stage.get_node("CameraRig"))
	grove._floor()
	grove._painted_depth()
	grove._look_into_forest()
	grove._edges()
	grove._fern_fringe()
	grove._trail_chips()
	grove._litter()
	grove._air()


func _light_levels(stage: Node3D) -> void:
	# Keep World/Sun on BattleStage: cinematic effects also use these paths.
	stage.lighting(Color("718293"),Color("fae7c2"),1.03)
	var world := stage.get_node("World").environment as Environment
	world.background_color = Color("243435")
	world.ambient_light_energy = 0.54
	world.tonemap_exposure = 1.10
	world.ssao_enabled = true
	world.ssao_radius = 1.16
	world.ssao_intensity = 2.06
	world.ssao_light_affect = 0.15
	world.glow_intensity = 0.48
	world.glow_bloom = 0.084
	world.glow_hdr_threshold = 1.16
	world.fog_enabled = true
	world.fog_light_color = Color("556359")
	world.fog_density = 0.0092
	world.volumetric_fog_enabled = true
	world.volumetric_fog_density = 0.0058
	world.volumetric_fog_albedo = Color("9d9d75")
	world.volumetric_fog_emission = Color("34454b")
	world.volumetric_fog_emission_energy = 0.10
	world.volumetric_fog_length = 47.0
	world.volumetric_fog_anisotropy = 0.33
	var sun := stage.get_node("Sun") as DirectionalLight3D
	sun.rotation_degrees = Vector3(-44.0,132.0,0.0)
	sun.shadow_blur = 2.42
	sun.light_volumetric_fog_energy = 0.70
	# Soft, separate values on actors and farther layers. The rear light is a
	# moonlit canopy gap; there are no marching rows of cyan practical lights.
	light(Vector3(3.1,5.7,-7.6),Color("eedabc"),1.87,13.2).light_volumetric_fog_energy = 1.40
	light(Vector3(-4.5,4.4,1.7),Color("adc6ce"),1.11,8.0)
	light(Vector3(4.85,3.8,-0.8),Color("e4c7a6"),1.07,7.75)
	light(Vector3(-9.8,1.7,-7.2),Color("869a6f"),0.99,6.15)
	light(Vector3(-7.7,2.20,3.1),Color("aab88a"),0.87,4.4)
	light(Vector3(6.6,2.8,-5.9),Color("9bac8f"),0.98,5.81)


func _lens(rig: HD2DCameraRig) -> void:
	# Same transform/FOV and combat choreography. Keep the rear of the usable
	# glade readable while still letting the distant path dissolve into forest.
	var lens := rig.camera.attributes as CameraAttributesPractical
	rig.focus_margin = 4.80
	rig._base_focus_margin = 4.80
	rig._base_blur_amount = 0.041
	rig._base_far_transition = 18.3
	lens.dof_blur_amount = 0.041
	lens.dof_blur_far_transition = 18.3


func _floor() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = EARTH
	mat.set_shader_parameter(&"moss_texture",preload("res://assets/textures/hd2d_v4/v4_grass_meadow.png"))
	mat.set_shader_parameter(&"leaf_litter",preload("res://assets/textures/tex_forest_leaf_floor.png"))
	mat.set_shader_parameter(&"litter_n",preload("res://assets/textures/normals/tex_forest_leaf_floor_normal.png"))
	mat.set_shader_parameter(&"trail_soil",preload("res://assets/textures/hd2d_v4/v4_dirt_verge.png"))
	mat.set_shader_parameter(&"trail_n",preload("res://assets/textures/hd2d_v4/normals/v4_dirt_verge_normal.png"))
	mat.set_shader_parameter(&"slate",preload("res://assets/textures/hd2d_v4/v4_cliff_rock.png"))
	# Out of the actor's space the earth rises in ragged banks, never making
	# fake 2D hills under feet. Flat y=0 under every slot and attack endpoint.
	const XS := 81
	const ZS := 76
	var terrain := SurfaceTool.new()
	terrain.begin(Mesh.PRIMITIVE_TRIANGLES)
	for zi in ZS:
		var z := lerpf(-23.6, 11.2, float(zi)/float(ZS-1))
		for xi in XS:
			var x := lerpf(-23.0, 23.0, float(xi)/float(XS-1))
			var sides := smoothstep(5.29,9.34,absf(x + sin(z*.37)*.56))
			var retreat := smoothstep(3.4,8.9,-z) * smoothstep(1.6,5.5,absf(x-1.25))
			var shoulder := maxf(sides*.64,retreat*.68)
			var relief := (.46 + .26*sin(x*.82+z*.45) + .19*sin(z*1.81-x*.6)) * shoulder
			var mid := smoothstep(6.5,16.2,-z)*.46
			terrain.set_uv(Vector2(x,z)*.1)
			terrain.add_vertex(Vector3(x,relief + mid, z))
	for zi in ZS-1:
		for xi in XS-1:
			var a := xi + zi*XS
			for i in [a,a+1,a+XS,a+1,a+XS+1,a+XS]:
				terrain.add_index(i)
	terrain.generate_normals()
	terrain.generate_tangents()
	terrain.set_material(mat)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.name = "UnderstoryFloor"
	floor_mesh.mesh = terrain.commit()
	add_child(floor_mesh)


func _painted_depth() -> void:
	var atmosphere := ShaderMaterial.new()
	atmosphere.shader = DEPTH_SHADER
	atmosphere.set_shader_parameter(&"painting",PAINTING)
	atmosphere.set_shader_parameter(&"brightness",0.72)
	var panel := SurfaceTool.new()
	panel.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Physical parallax: upper panel curves around the clearing; its toe runs
	# underneath the back berm, so the dissolve has no floating rectangular edge.
	const COLS := 30
	const ROWS := 9
	# Narrower displays pull the same rest camera back and see more above
	# the glade. Add headroom without vertically rescaling the painted crop.
	const HEADROOM := 7
	for row in ROWS+HEADROOM+1:
		var v := float(row-HEADROOM)/ROWS
		for col in COLS+1:
			var u := float(col)/COLS
			var x := lerpf(-20.7,20.7,u)
			var sweep := -x*x*.0023
			var toe := smoothstep(.66,1.0,v)
			panel.set_uv(Vector2(u,v))
			panel.add_vertex(Vector3(x-1.04,lerpf(5.28,0.055,v),
				-9.05 + sweep + toe*3.18))
	for row in ROWS+HEADROOM:
		for col in COLS:
			var a := col+row*(COLS+1)
			for index in [a,a+1,a+COLS+1,a+1,a+COLS+2,a+COLS+1]:
				panel.add_index(index)
	panel.generate_normals()
	panel.set_material(atmosphere)
	var scenery := MeshInstance3D.new()
	scenery.name = "PaintedCanopyDepth"
	scenery.mesh = panel.commit()
	scenery.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(scenery)


func _look_into_forest() -> void:
	var depth := Node3D.new()
	depth.name = "ThreeDBackground"
	add_child(depth)
	# First planted mass: old oak and a broad dark margin above its roots.
	# Opposite side steps back in layers rather than mirroring its silhouette.
	var left := glb(OAK,Vector3(-11.25,-0.46,-6.68),38.0,Vector3(1.40,1.30,1.35),depth)
	left.name = "RootedOak"
	glb(SNAG,Vector3(-8.60,-0.57,-10.32),-31.0,Vector3(0.82,1.12,0.82),depth)
	glb(PINE,Vector3(-13.2,-0.55,-10.71),-19.0,Vector3(0.84,1.32,0.84),depth)
	glb(MAPLE,Vector3(9.14,-0.52,-8.12),40.0,Vector3(1.12,1.0,1.16),depth)
	glb(PINE,Vector3(6.37,-0.56,-12.67),-47.0,Vector3(0.95,1.30,0.96),depth)
	glb(COPSE,Vector3(13.80,-0.62,-11.6),58.0,Vector3(0.90,1.09,0.90),depth)
	glb(OAK,Vector3(9.25,-0.72,-17.3),-21.0,Vector3(1.31,1.21,1.28),depth)
	# The painted axial space shows between actual trunks and through a rocky
	# notch. Only side trunks are present in the physical midground.
	for d in [
		[Vector3(-13.9,-0.37,-12.5),1.19,-34.0],
		[Vector3(-7.05,-0.35,-12.7),0.82,22.0],
		[Vector3(11.7,-0.42,-12.8),1.08,52.0],
		[Vector3(16.1,-0.40,-10.7),1.14,-26.0],
	]:
		var trees := glb(PINE,d[0],d[2],Vector3(d[1]*0.79,d[1],d[1]*0.82),depth)
		trees.name = "FarTrunk"
	var bark := OLD_WOOD.duplicate() as StandardMaterial3D
	bark.vertex_color_use_as_albedo = false
	bark.albedo_color = Color("857c63")
	bark.uv1_triplanar = true
	bark.uv1_world_triplanar = true
	bark.uv1_scale = Vector3.ONE/1.49
	# Small dark shoulders form the depth break; none spans the open trail.
	glb(ROCK_WIDE,Vector3(-5.38,-0.47,-9.41),-21.0,Vector3(1.72,0.83,1.20),depth)
	glb(ROCK_WIDE,Vector3(6.91,-0.60,-9.45),31.0,Vector3(1.36,0.97,0.94),depth)
	glb(ROCK_TALL,Vector3(9.40,-0.67,-8.95),26.0,Vector3(0.91,1.2,0.84),depth)
	glb(ROCK_WIDE,Vector3(-5.1,-0.55,-15.10),-13.0,Vector3(1.30,0.71,1.35),depth)
	glb(ROCK,Vector3(5.33,-0.44,-16.5),26.0,Vector3.ONE*1.29,depth)
	# A half-buried, visibly segmented root fan that belongs to the old oak.
	for root in [
		[Vector3(-10.85,-0.07,-6.02),Vector3(-8.31,0.15,-5.48),0.36],
		[Vector3(-10.85,-0.12,-5.91),Vector3(-9.66,0.09,-3.86),0.27],
		[Vector3(-10.78,-0.10,-6.5),Vector3(-7.89,0.04,-6.7),0.27],
		[Vector3(-8.31,0.075,-5.48),Vector3(-7.86,-0.07,-4.84),0.18],
	]:
		var a: Vector3=root[0]
		var b: Vector3=root[1]
		var width: float=root[2]
		var root_mesh := CylinderMesh.new()
		root_mesh.bottom_radius = width*0.80
		root_mesh.top_radius = width*0.29
		root_mesh.height = a.distance_to(b)
		root_mesh.radial_segments = 6
		root_mesh.rings=1
		root_mesh.material = bark
		var cut := MeshInstance3D.new()
		cut.name = "EmergingOakRoot"
		cut.mesh = root_mesh
		add_child(cut)
		cut.position = (a+b)*0.5
		cut.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))


func _edges() -> void:
	glb(LOG,Vector3(-4.80,-0.30,-4.97),-26.0,Vector3(1.07,0.94,0.89))
	glb(ROCK_WIDE,Vector3(3.59,-0.43,-5.4),-31.0,Vector3(.96,.70,.84))
	glb(ROCK,Vector3(3.92,-0.39,-4.78),41.0,Vector3(0.89,0.58,0.98))
	glb(ROCK_WIDE,Vector3(-7.71,-0.53,-3.67),16.0,Vector3(1.19,0.75,0.85))
	glb(ROCK,Vector3(-5.92,-0.48,-4.52),-24.0,Vector3(0.90,0.68,1.0))
	glb(ROCK,Vector3(4.96,-0.40,-5.10),22.0,Vector3(0.77,0.78,0.85))
	glb(ROCK_WIDE,Vector3(6.63,-0.58,-6.72),-19.0,Vector3(1.35,0.78,0.86))
	glb(LOG,Vector3(7.88,-0.18,-4.74),59.0,Vector3(0.71,0.70,0.82))
	# Unequal margins: front-left a broad fern against two overlapping rocks,
	# right one low shoulder below HUD, neither entering the actors' footprints.
	glb(ROCK_WIDE,Vector3(-7.63,-0.43,5.42),27.0,Vector3(.95,.72,.90))
	glb(ROCK,Vector3(-8.80,-0.35,5.87),48.0,Vector3.ONE*0.92)
	glb(ROCK,Vector3(7.87,-0.39,6.16),-28.0,Vector3(1.22,0.73,1.0))
	glb(ROCK_WIDE,Vector3(7.39,-0.41,-5.74),23.0,Vector3(0.80,0.52,0.83))
	glb(COPSE,Vector3(-12.9,-1.1,5.34),-24.0,Vector3(0.94,1.10,0.87))
	glb(PINE,Vector3(12.88,-0.71,1.5),-35.0,Vector3(1.03,1.37,1.07))
	for p in [Vector3(-10.5,-0.20,-2.3),Vector3(-7.35,-0.10,-5.52),Vector3(7.5,-0.24,-7.2),
			Vector3(5.37,-0.16,-11.5),Vector3(-8.88,-0.15,6.56),Vector3(7.7,-0.18,6.72)]:
		glb(BRACKEN,p,p.z*15.5,Vector3.ONE*(0.92+0.40*absf(sin(p.x*2.0))))
	for p in [Vector3(-6.34,-0.08,5.94),Vector3(-7.31,0,-2.4),Vector3(-4.5,-0.04,-5.7),
			Vector3(8.1,-0.10,3.54),Vector3(3.88,-0.12,-9.42),Vector3(1.3,-0.14,-17.5),Vector3(-2.9,-0.1,-11.87)]:
		glb(GRASS,p,p.x*22.0+12.0,Vector3.ONE*0.70)
	# A tiny cluster recalls the actual Gorge ecology; no hard neon spots.
	glb(BELL,Vector3(6.11,-0.09,-7.59),-24.0, Vector3.ONE*0.70)


func _fern_fringe() -> void:
	# Fine compound fronds with lifted midribs, not the big flat green cards
	# the default forest town props use. Mounds place this under the canopy.
	var fern_mat := StandardMaterial3D.new()
	fern_mat.vertex_color_use_as_albedo = true
	fern_mat.vertex_color_is_srgb = true
	fern_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	fern_mat.roughness = .91
	var rng := RandomNumberGenerator.new()
	rng.seed = 40429
	var fern := SurfaceTool.new()
	fern.begin(Mesh.PRIMITIVE_TRIANGLES)
	var clumps := [
		Vector3(-6.97,.08,4.68), Vector3(-6.45,.06,4.40), Vector3(-7.5,.12,5.22),
		Vector3(-8.16,.06,1.65), Vector3(-8.0,.21,-3.68), Vector3(-6.16,.27,-5.74),
		Vector3(-4.72,.30,-4.82), Vector3(-4.53,.29,-5.37), Vector3(-6.19,.44,-8.65),
		Vector3(3.34,.19,-4.62), Vector3(3.78,.35,-5.46), Vector3(4.02,.34,-5.59),
		Vector3(5.12,.38,-6.54), Vector3(5.82,.71,-8.72), Vector3(7.75,.18,-2.35),
		Vector3(7.50,.13,4.26), Vector3(8.64,.17,5.10), Vector3(-3.86,.43,-9.10)]
	for pos: Vector3 in clumps:
		var crowded: bool = pos.z < -4.5
		var fronds: int = rng.randi_range(5,8) if crowded else rng.randi_range(6,9)
		var phase: float = rng.randf_range(-PI,PI)
		for frond in fronds:
			var angle: float = phase + frond*TAU/fronds + rng.randf_range(-.31,.31)
			var forward := Vector3(sin(angle),0,cos(angle))
			var crosswise := Vector3(forward.z,0,-forward.x)
			var reach: float = rng.randf_range(.45,1.10)
			var rise: float = rng.randf_range(.19,.48)
			var paint: Color = Color("4c6540").lerp(Color("7e8a56"),rng.randf())
			if pos.x < -3.8:
				paint = paint.darkened(.11)
			for n in range(2,13):
				var t := float(n)/13.0
				var stem_at: Vector3 = pos + forward*(reach*t)
				stem_at.y += rise*sin(t*2.4)*(.6+.4*t) + t*.045
				var v: float = (.079 + .085*sin(t*PI)) * (1.0 - pow(t,3.0)) * reach
				for flip: float in [-1.0,1.0]:
					var point: Vector3 = stem_at + crosswise*(flip*v*1.38) + forward*(v*.94)
					point.y += v*.23
					var shoulder: Vector3 = stem_at + crosswise*(flip*v*.56) + forward*(v*.23)
					var ridge: Vector3 = shoulder + forward*(v*.2) + Vector3.UP*.010
					var end: Vector3 = stem_at + forward*(v*.79) + crosswise*(flip*v*.44)
					end.y += .008
					_leaf_facet(fern,stem_at,shoulder,ridge,paint.darkened(.15))
					_leaf_facet(fern,shoulder,point,ridge,paint.lightened(.14))
					_leaf_facet(fern,point,end,ridge,paint.darkened(.05))
					_leaf_facet(fern,end,stem_at,ridge,paint)
				var ahead: Vector3 = pos + forward*(reach*(t+.082))
				ahead.y += rise*sin((t+.082)*2.4)*(.6+.4*(t+.082)) + (t+.082)*.045
				_leaf_facet(fern,stem_at-crosswise*.008,stem_at+crosswise*.007,ahead,paint.lightened(.09))
	fern.generate_normals()
	fern.set_material(fern_mat)
	var detail := MeshInstance3D.new()
	detail.name = "FiligreeFronds"
	detail.mesh = fern.commit()
	add_child(detail)


func _leaf_facet(surface_tool: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,paint: Color) -> void:
	# Keep every triangle's illumination consistent regardless of leaflet side.
	if (b-a).cross(c-a).y > 0:
		var other := b
		b = c
		c = other
	for p: Vector3 in [a,b,c]:
		surface_tool.set_color(paint)
		surface_tool.add_vertex(p)


func _trail_chips() -> void:
	# Flat, half-buried shale fragments with irregular edges border the route.
	# Scatter the clusters around deliberate clear areas, not over ally feet.
	var slate := StandardMaterial3D.new()
	slate.albedo_texture = preload("res://assets/textures/hd2d_v4/v4_rock_grain.png")
	slate.normal_enabled = true
	slate.normal_texture = preload("res://assets/textures/hd2d_v4/normals/v4_rock_grain_normal.png")
	slate.uv1_triplanar = true
	slate.uv1_world_triplanar = true
	slate.uv1_scale = Vector3.ONE * 3.50
	slate.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	slate.vertex_color_use_as_albedo = true
	slate.vertex_color_is_srgb = true
	slate.metallic_specular = .19
	slate.roughness = .97
	var stonework := SurfaceTool.new()
	stonework.begin(Mesh.PRIMITIVE_TRIANGLES)
	var picks := RandomNumberGenerator.new()
	picks.seed=11926
	var patches := [
		Vector3(-2.80,0,4.43),Vector3(-3.28,0,4.02),Vector3(-2.57,0,1.48),
		Vector3(-2.49,0,-1.61),Vector3(-3.59,.075,-4.32),Vector3(.58,.084,-6.32),
		Vector3(2.39,.082,-5.86),Vector3(1.91,0,-3.83),Vector3(3.77,0,.63),
		Vector3(3.94,.005,4.48),Vector3(1.95,0,5.2),Vector3(2.07,0,5.51),
		Vector3(-.15,0,4.19),Vector3(-.99,0,6.02)]
	for pile: Vector3 in patches:
		var chips: int = picks.randi_range(6,13)
		for i in chips:
			var at := pile + Vector3(picks.randfn(0,.24),0,picks.randfn(0,.19))
			var width: float = picks.randf_range(.028,.092) * (1.39 if i % 5 == 0 else 1.0)
			var height: float = picks.randf_range(.009,.028)
			var length: float = width*picks.randf_range(.75,1.92)
			var lean: float = picks.randf_range(0,TAU)
			var turn := Basis(Vector3.UP,lean)
			var tone: Color = Color("5e604e").lerp(Color("8b8771"),picks.randf())
			var apex := at + Vector3(.009,height,0.0)
			var rim: Array[Vector3] = []
			for n in 6:
				var a: float = float(n)*TAU/6.0
				var shake: float = picks.randf_range(.72,1.33)
				var p := Vector3(cos(a)*length*shake,.004,sin(a)*width*shake)
				rim.append(at + turn*p)
			for n in 6:
				_leaf_facet(stonework,apex,rim[n],rim[(n+1)%6],
					tone.darkened(.12) if n>2 else tone)
	stonework.generate_normals()
	stonework.set_material(slate)
	var fragments := MeshInstance3D.new()
	fragments.name = "FootpathShaleFragments"
	fragments.mesh = stonework.commit()
	add_child(fragments)


func _litter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 729133
	var litter := Node3D.new()
	litter.name = "LeafLitterAndGravel"
	add_child(litter)
	var palette := [
		Color("927249"),Color("75572f"),Color("594a31"),
		Color("b68c53"),Color("847543"),Color("6d7570")]
	for variant in palette.size():
		var material := StandardMaterial3D.new()
		material.albedo_color = palette[variant]
		material.vertex_color_use_as_albedo = true
		material.roughness = 0.95
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		var sprig := SurfaceTool.new()
		sprig.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pebble := variant == 5
		var half_length := 0.063 + float(variant % 4)*0.017
		var margin := [
			Vector3(-half_length,0.002,0.0),Vector3(-half_length*0.49,0.002,-0.032),
			Vector3(half_length*0.31,0.003,-0.041),Vector3(half_length,0.006,-0.008),
			Vector3(half_length*0.21,0.003,0.038),Vector3(-half_length*0.43,0.002,0.029)]
		for i in margin.size():
			sprig.set_color(Color.WHITE if i%2==0 else Color(0.80,0.78,0.74))
			sprig.add_vertex(Vector3(0.003,0.037 if pebble else 0.011,0.0))
			sprig.set_color(Color(0.68,0.66,0.62))
			sprig.add_vertex(margin[i])
			sprig.add_vertex(margin[(i+1)%margin.size()])
		sprig.generate_normals()
		sprig.set_material(material)
		var mesh := MultiMesh.new()
		mesh.mesh = sprig.commit()
		mesh.transform_format = MultiMesh.TRANSFORM_3D
		mesh.instance_count = 54 if pebble else 36
		var cluster_points := [Vector2(-5.25,2.4),Vector2(-5.6,-3.7),
			Vector2(-4.0,3.9),Vector2(5.2,-2.65),Vector2(5.4,2.55),
			Vector2(-2.1,-2.75),Vector2(2.67,4.20),Vector2(3.26,-5.85),
			Vector2(-1.33,5.9),Vector2(-2.25,-6.1),Vector2(5.4,-6.9)]
		for i in mesh.instance_count:
			var centre: Vector2 = cluster_points[rng.randi_range(0,cluster_points.size()-1)]
			var x: float = centre.x + rng.randfn(0,0.62)
			var z: float = centre.y + rng.randfn(0,0.61)
			var at := Vector3(x,0.004,z)
			var sides := smoothstep(5.29,9.34,absf(x + sin(z*.37)*.56))
			var retreat := smoothstep(3.4,8.9,-z) * smoothstep(1.6,5.5,absf(x-1.25))
			at.y += (.46+.26*sin(x*.82+z*.45)+.19*sin(z*1.81-x*.6))*maxf(sides*.64,retreat*.68)
			at.y += smoothstep(6.5,16.2,-z)*.46
			var basis := Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled_local(
				Vector3(rng.randf_range(.40,1.59),1.0,rng.randf_range(.58,1.57)))
			mesh.set_instance_transform(i,Transform3D(basis,at))
		var instances := MultiMeshInstance3D.new()
		instances.multimesh = mesh
		instances.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		litter.add_child(instances)


func _air() -> void:
	# A narrow shaft between canopy crowns. Small airborne points read as
	# fireflies instead of a screen full of overexposed particles.
	var shafts := ShaderMaterial.new()
	shafts.shader = preload("res://shaders/sunbeams.gdshader")
	shafts.set_shader_parameter(&"strength",0.45)
	var ray := surface(Vector3(3.55,4.75,-9.65),Vector2(4.7,12.0),shafts,true)
	ray.rotation.z = -0.37
	ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.23,1.36,0.87)
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var mote := QuadMesh.new()
	mote.size = Vector2(0.034,0.043)
	mote.material = glow
	var drift := ParticleProcessMaterial.new()
	drift.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	drift.emission_box_extents = Vector3(10.7,1.65,8.0)
	drift.direction = Vector3(-0.14,1.0,0.0)
	drift.gravity=Vector3.ZERO
	drift.initial_velocity_min=0.12
	drift.initial_velocity_max=0.38
	drift.spread=55.0
	drift.scale_min=0.36
	drift.scale_max=0.98
	var flies := GPUParticles3D.new()
	flies.name = "WildFireflies"
	flies.amount = 23
	flies.lifetime=8.1
	flies.preprocess=8.1
	flies.position=Vector3(-0.10,1.1,-3.9)
	flies.draw_pass_1=mote
	flies.process_material=drift
	flies.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flies.visibility_aabb=AABB(Vector3(-12,-2,-12),Vector3(24,8,25))
	add_child(flies)

