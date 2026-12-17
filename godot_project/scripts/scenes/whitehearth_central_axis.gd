extends RefCounted
## The existing front stair now makes one continuous, shallow descent to
## Middle Street. The old transversal lane still passes below the landing.

const HALF := 2.78
const HEAD := -7.70
const FOOT := -2.65
const THREE_STEP_END := -5.55
const LOW_START := -4.72
const LOW_FLOOR := 1.62
const HIGH_FLOOR := 2.16
const PITCH := (THREE_STEP_END - HEAD)/3.0
const BASEMENT := 1.46
const RAIL := preload("res://resources/materials/hd2d_v4/v4_timber_dark.tres")
const LANTERN := preload("res://assets/models/town/prop3d_stair_lantern.glb")


static func contains(x: float, z: float) -> bool:
	# Overlap threshold with polygon edges by more than one sprint frame.
	# Otherwise an exact near-boundary sample can return ground for one frame
	# and lock the upper traveler into the unrelated lower lane.
	return absf(x) <= HALF+.055 and z >= HEAD-.14 and z <= FOOT+.15


static func high_at(z: float) -> float:
	return LOW_FLOOR + .18 * float(clampi(ceili((THREE_STEP_END-z)/PITCH-.00001),0,3))


static func on_low_lane(p: Vector3) -> bool:
	return p.y < .8 and p.z > LOW_START-.22 and p.z < FOOT+.10


static func build(town: Node3D, stone: StandardMaterial3D, slab: StandardMaterial3D, powder: ShaderMaterial) -> Node3D:
	var structure := Node3D.new()
	structure.name = "WhitehearthCentralLanding"
	town.add_child(structure)
	var deck := Node3D.new()
	deck.name = "VisibleCrossing"
	structure.add_child(deck)
	var rail := RAIL.duplicate() as StandardMaterial3D
	rail.albedo_color = Color("526171")
	rail.roughness = .97

	for i in 3:
		var z := HEAD+(float(i)+.5)*PITCH
		var h := high_at(z)
		_block(town,structure,"MainStoneTread",Vector3(0,h*.5,z),Vector3(2.0*HALF,h,PITCH+.009),slab)
		var weather: MeshInstance3D = town.surface(Vector3(0,h+.004,z),Vector2(2.0*HALF,PITCH+.008),powder)
		weather.reparent(structure)
	var foundation_len := LOW_START-THREE_STEP_END
	_block(town,structure,"StoneAbutment",Vector3(0,LOW_FLOOR*.5,(LOW_START+THREE_STEP_END)*.5),
			Vector3(HALF*2.0,LOW_FLOOR,foundation_len),stone)
	var span := FOOT-LOW_START
	var centre := (FOOT+LOW_START)*.5
	_block(town,deck,"PavedBridgeDeck",Vector3(0,(LOW_FLOOR+BASEMENT)*.5,centre),
			Vector3(HALF*2.0,LOW_FLOOR-BASEMENT,span+.008),slab)
	# The rear face of the middle district remains solid at ground level.
	_block(town,deck,"MiddleStreetFooting",Vector3(0,BASEMENT*.5,FOOT+.035),Vector3(2.0*HALF,BASEMENT,.27),stone)
	_solid(town,structure,"LowerNorthWall",Vector3(0,BASEMENT*.5,LOW_START-.07),Vector3(2.0*HALF+.03,BASEMENT,.21))
	_solid(town,structure,"LowerSouthWall",Vector3(0,BASEMENT*.5,FOOT+.035),Vector3(2.0*HALF+.03,BASEMENT,.26))
	for sign in [-1.0,1.0]:
		var x: float = float(sign) * HALF
		for i in 3:
			var z := HEAD+(float(i)+.5)*PITCH
			var h := high_at(z)
			_block(town,structure,"RisingStoneCurbstone",Vector3(x,h+.16,z),Vector3(.24,.35,PITCH+.022),stone)
			if i != 1:
				_block(town,structure,"RisingPier",Vector3(x,h+.37,z),Vector3(.26,.69,.29),stone)
		_block(town,structure,"AbutmentKerb",Vector3(x,LOW_FLOOR+.14,(THREE_STEP_END+LOW_START)*.5),
				Vector3(.24,.30,foundation_len+.025),stone)
		for h: float in [.31,.56]:
			_block(town,deck,"WhitehearthBridgeRail",Vector3(x,LOW_FLOOR+h,centre),Vector3(.125,.10,span+.045),rail)
		for z: float in [LOW_START+.055,FOOT-.055]:
			_block(town,deck,"WhitehearthLandingPier",Vector3(x,LOW_FLOOR+.37,z),Vector3(.23,.71,.25),stone)
			_block(town,deck,"WhitehearthPierCap",Vector3(x,LOW_FLOOR+.75,z),Vector3(.28,.085,.31),slab)
		_solid(town,structure,"UpperRailBoundary",Vector3(x,2.09,(HEAD+FOOT)*.5),Vector3(.23,1.20,FOOT-HEAD+.04))
		var lamp_at := Vector3(x+float(sign)*.24,LOW_FLOOR,FOOT-.12)
		town.glb(LANTERN,lamp_at,0.0,Vector3.ONE*.62)
		town.light(lamp_at+Vector3(0,.66,.13),Color("ffc885"),1.13,3.6)
		# Soft, small low-lane light makes both open mouths legible.
		town.light(Vector3(float(sign)*2.28,.83,LOW_START+.25),Color("cdbdac"),.56,2.75)
	return deck


static func _block(town: Node3D, host: Node3D, label: String, p: Vector3,
		size: Vector3, material: Material) -> void:
	var member: MeshInstance3D = town.block(p, size, material)
	member.name = label
	member.reparent(host)


static func _solid(town: Node3D, host: Node3D, label: String, p: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = p
	body.name = label
	var volume := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = size
	volume.shape = bounds
	body.add_child(volume)
	host.add_child(body)
