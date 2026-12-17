extends RefCounted
## Whitehearth's snow margins. Mesh-only: no physics, new paths, or interaction points.

const WHITE := preload("res://assets/models/snow_region/snow_tree_deepwhite.glb")
const GREEN := preload("res://assets/models/snow_region/snow_tree_green_shelf.glb")
# Deliberately discrete pockets. The cathedral walkway and both entrances stay empty.
# Centre at x/z, spread, number of tussocks, blooms, shrubs, half-buried stones, seed.
const POCKETS := [
	["WestChapelWall", Vector2(-6.35,-15.52), Vector2(1.15,.63), 7, 4, 2, 3, 719],
	["EastChapelWall", Vector2(6.28,-15.72), Vector2(1.06,.74), 8, 4, 2, 2, 399],
	["ShelteredWestButtress", Vector2(-7.20,-17.60), Vector2(1.24,.61), 5, 1, 3, 2, 328],
	["ShelteredEastButtress", Vector2(7.48,-17.97), Vector2(1.19,.83), 4, 2, 3, 2, 813],
	["EastOuterTerrace", Vector2(12.37,-16.80), Vector2(1.55,.82), 8, 0, 2, 3, 862],
	["WestOuterTerrace", Vector2(-11.74,-16.36), Vector2(1.40,1.06), 6, 0, 3, 2, 343],
	["EastBakerWallFoot", Vector2(18.57,12.82), Vector2(1.29,1.11), 8, 3, 3, 3, 956],
	["EastSnowbankTaper", Vector2(17.21,15.56), Vector2(1.38,.73), 4, 0, 2, 2, 187],
	["WestLaneSnowbank", Vector2(-16.78,5.75), Vector2(1.29,.83), 5, 0, 2, 2, 532],
	["WestSouthGateFoot", Vector2(-5.57,17.28), Vector2(1.02,.85), 6, 2, 1, 2, 114],
	["EastSouthGateFoot", Vector2(6.23,18.08), Vector2(1.33,.63), 5, 0, 2, 3, 877],
	["SouthGateInnerEdge", Vector2(5.35,14.36), Vector2(.96,.67), 6, 2, 2, 2, 640],
]
const CONIFERS := [
	[WHITE, Vector2(-12.86,-17.94), 0.42, -31.0],
	[GREEN, Vector2(13.80,-17.30), 0.46, 39.0],
	[GREEN, Vector2(18.41,6.96), 0.42, -13.0],
]
const STEM_DARK := Color("8d8260")
const STRAW := Color("b4a473")
const FROST_STRAW := Color("d3c8a5")
const NEEDLE_BASE := Color("263d38")
const NEEDLE_LIT := Color("54705d")
const GRANITE := Color("526371")
const RIME := Color("8cabc0")
const POWDER := Color("cbdce5")
const WINTER_IVORY := Color("e7dac0")
const WINTER_ROSE := Color("ad8e7f")


static func install(town: Node3D) -> void:
	var garden := Node3D.new()
	garden.name = "WhitehearthWinterVerges"
	town.add_child(garden)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.98
	mat.metallic_specular = 0.028
	for point: Array in POCKETS:
		var p: Vector2 = point[1]
		var span: Vector2 = point[2]
		var rng := RandomNumberGenerator.new()
		rng.seed = int(point[7])
		var patch := MeshInstance3D.new()
		patch.name = point[0]
		patch.position = Vector3(p.x, town.height_at(p.x,p.y) - 0.009, p.y)
		var geom := SurfaceTool.new()
		geom.begin(Mesh.PRIMITIVE_TRIANGLES)
		geom.set_material(mat)
		for i in int(point[6]):
			var off := _scatter(rng, span * 0.77, 0.7)
			_rock(geom,off,rng.randf_range(0.18,0.40),rng.randf_range(0.095,0.20),rng)
		for i in int(point[5]):
			var off := _scatter(rng,span * 0.97, 0.57)
			_shrub(geom, off, rng.randf_range(0.24,0.42),rng)
		for i in int(point[3]):
			var off := _scatter(rng,span,0.53)
			_grass(geom, off, rng.randf_range(0.20,0.44),rng)
		for i in int(point[4]):
			var off := _scatter(rng,span * 0.69,0.80)
			_bloom(geom, off, rng.randf_range(0.25,0.41),rng,i%3==1)
		geom.generate_normals()
		patch.mesh = geom.commit()
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		garden.add_child(patch)
	for j in CONIFERS.size():
		var pick: Array = CONIFERS[j]
		var q: Vector2 = pick[1]
		var glb := (pick[0] as PackedScene).instantiate() as Node3D
		glb.name = "WinterEdgeSapling_%d" % j
		glb.position = Vector3(q.x,town.height_at(q.x,q.y),q.y)
		glb.scale = Vector3.ONE * float(pick[2])
		glb.rotation_degrees.y = float(pick[3])
		garden.add_child(glb)


static func _scatter(rng: RandomNumberGenerator, span: Vector2, power: float) -> Vector3:
	var a := rng.randf_range(0.0,TAU)
	var f := pow(rng.randf(), power)
	return Vector3(cos(a)*span.x*f,0.0,sin(a)*span.y*f)


static func _triangle(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3,
		ca: Color, cb: Color, cc: Color) -> void:
	mesh.set_color(ca)
	mesh.add_vertex(a)
	mesh.set_color(cb)
	mesh.add_vertex(b)
	mesh.set_color(cc)
	mesh.add_vertex(c)


static func _quad(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		c_low: Color, c_hi: Color) -> void:
	_triangle(mesh,a,b,c,c_low,c_low,c_hi)
	_triangle(mesh,a,c,d,c_low,c_hi,c_hi)


static func _blade(mesh: SurfaceTool, root: Vector3, end: Vector3, lateral: Vector3,
		w: float, low: Color, mid: Color, tip: Color) -> void:
	var elbow := root.lerp(end,0.56)
	elbow.x = lerpf(root.x,end.x,0.31)
	elbow.z = lerpf(root.z,end.z,0.31)
	_quad(mesh,root-lateral*w*.33,root+lateral*w*.33,elbow+lateral*w,elbow-lateral*w,low,mid)
	_triangle(mesh,elbow-lateral*w,elbow+lateral*w,end,mid,mid,tip)


static func _grass(mesh: SurfaceTool, p: Vector3, h: float, rng: RandomNumberGenerator) -> void:
	var yaw := rng.randf_range(0,TAU)
	for blade in rng.randi_range(6,10):
		var a := yaw + float(blade)*2.401
		var foot := p + Vector3(cos(a)*.037,0.0,sin(a)*.037)
		var out := Vector3(cos(a),0.0,sin(a))
		var lift := h*rng.randf_range(.62,1.12)
		var tip := foot + out*rng.randf_range(.07,.19) + Vector3(.048,lift,-.013)
		var lit := STRAW.lerp(FROST_STRAW,rng.randf_range(.12,.62))
		_blade(mesh,foot,tip,out.cross(Vector3.UP),rng.randf_range(.018,.030),STEM_DARK,lit,FROST_STRAW)
		if blade%4 == 1:
			_seed(mesh,tip-Vector3.UP*.026,.032,h*.115,rng,lit)


static func _seed(mesh: SurfaceTool, center: Vector3, r: float, h: float,
		rng: RandomNumberGenerator, color: Color) -> void:
	var angle := rng.randf_range(0,TAU)
	var crown := center + Vector3.UP*h
	var sole := center - Vector3.UP*h*.54
	for i in 5:
		var a := angle+float(i)*TAU/5
		var b := angle+float(i+1)*TAU/5
		var pa := center+Vector3(cos(a)*r,rng.randf_range(-.015,.014),sin(a)*r)
		var pb := center+Vector3(cos(b)*r,0.0,sin(b)*r)
		_triangle(mesh,pa,pb,crown,color.darkened(.14),color,color.lightened(.18))
		_triangle(mesh,pb,pa,sole,color,color.darkened(.19),color.darkened(.31))


static func _bloom(mesh: SurfaceTool, p: Vector3, h: float,
		rng: RandomNumberGenerator, blush: bool) -> void:
	var turn := rng.randf_range(0,TAU)
	var drift := Vector3(.046,h,.027)
	_blade(mesh,p,p+drift,Vector3.RIGHT,.011,NEEDLE_BASE,NEEDLE_LIT,STRAW)
	_blade(mesh,p+Vector3.UP*h*.31,p+Vector3(.17,h*.57,-.033),Vector3.BACK,.035,NEEDLE_BASE,NEEDLE_LIT,NEEDLE_LIT)
	var core := p + drift
	var petal := WINTER_ROSE.lerp(WINTER_IVORY,.45) if blush else WINTER_IVORY
	_seed(mesh,core + Vector3.UP*.012,.044,.038,rng,STRAW)
	for i in 6:
		var a := turn+float(i)*TAU/6
		var u := Vector3(cos(a),0,sin(a))
		var sideways := u.cross(Vector3.UP)
		var end := core + u*.094 - Vector3.UP*.012
		var ridge := core + u*.068 + Vector3.UP*.031
		var hinge := core + u*.022
		_triangle(mesh,hinge,ridge+sideways*.038,end,petal.darkened(.19),petal,petal.lightened(.12))
		_triangle(mesh,hinge,end,ridge-sideways*.034,petal.darkened(.19),petal.lightened(.12),petal)


static func _shrub(mesh: SurfaceTool, p: Vector3, radius: float,rng: RandomNumberGenerator) -> void:
	var twist := rng.randf_range(0,TAU)
	for layer in 3:
		var h := float(layer)*radius*.50
		var reach := radius*(1.32-float(layer)*.29)
		for j in 6:
			var a := twist + float(j)*TAU/6 + float(layer)*.62 + rng.randf_range(-.16,.17)
			var u := Vector3(cos(a),0.0,sin(a))
			var side := u.cross(Vector3.UP)
			var root := p + Vector3.UP*(h+.045)
			var tip := root + u*reach + Vector3.UP*reach*.16
			var shoulder := root.lerp(tip,.55) + Vector3.UP*reach*.25
			var tipc := NEEDLE_LIT.darkened(rng.randf_range(.03,.23))
			_triangle(mesh,root,shoulder+side*reach*.31,tip,NEEDLE_BASE,NEEDLE_LIT,tipc)
			_triangle(mesh,root,tip,shoulder-side*reach*.35,NEEDLE_BASE,tipc,NEEDLE_LIT.darkened(.12))
			for wing: float in [-1.0,1.0]:
				var point := root.lerp(tip,.47) + side*wing*reach*.53 + Vector3.UP*reach*.18
				_blade(mesh,root.lerp(tip,.23),point,u,reach*.14,NEEDLE_BASE,NEEDLE_LIT,tipc)
			if (j+layer)%3 == 0:
				# A small shoulder of caught snow, not an entirely mint-green card.
				var cap := shoulder + Vector3.UP*.017
				_triangle(mesh,root.lerp(tip,.25)+Vector3.UP*reach*.16,cap+side*reach*.25,
					cap + u*reach*.31, RIME, POWDER, POWDER)
				_triangle(mesh,root.lerp(tip,.25)+Vector3.UP*reach*.16,cap+u*reach*.31,
					cap-side*reach*.22,RIME,POWDER,RIME)


static func _rock(mesh: SurfaceTool,p: Vector3,r: float,h: float,rng: RandomNumberGenerator) -> void:
	var low: Array[Vector3] = []
	var middle: Array[Vector3] = []
	var brim: Array[Vector3] = []
	var yaw := rng.randf_range(0,TAU)
	var crown := p + Vector3(r*.13,h*1.51,r*.09)
	for i in 8:
		var a := yaw + float(i)*TAU/8
		var radius := r*rng.randf_range(.81,1.13)
		var u := Vector3(cos(a),0,sin(a))
		low.append(p+u*radius*.93+Vector3.DOWN*.017)
		middle.append(p+u*radius+Vector3.UP*h*rng.randf_range(.37,.60))
		brim.append(p+u*radius*rng.randf_range(.63,.84)+Vector3.UP*h*rng.randf_range(.91,1.18))
	for i in 8:
		var j := (i+1)%8
		var mineral := GRANITE.lightened(rng.randf_range(0.0,.19))
		_quad(mesh,low[i],low[j],middle[j],middle[i],GRANITE.darkened(.18),mineral)
		_quad(mesh,middle[i],middle[j],brim[j],brim[i],mineral,RIME)
		_triangle(mesh,brim[i],brim[j],crown,RIME,POWDER,POWDER.lightened(.08))
