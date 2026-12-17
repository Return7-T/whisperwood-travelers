extends RefCounted
## Audible leader footfalls, independent from animation rate and follower trail.
## The exploration controller passes real horizontal distance AFTER grounding.

const WALK_STRIDE_METERS := 1.88
const RUN_STRIDE_METERS := 2.20
const CONTACT_SWING := [0.97, 1.034, 1.00, 1.021, 0.96, 1.04, 1.005, 0.985]
const PITCH_SWING := [1.00, 0.973, 1.018, 0.989, 1.027, 0.982, 1.008, 0.996]
const START_PHASE := 0.37
const CLEAR_AFTER_IDLE := 0.16
const WALK_GAIN_DB := -7.2
const RUN_GAIN_DB := -5.5
const STEP_MIX_TRIM_DB := -3.0
const CHAPEL_STEP_TRIM_DB := -5.0

var gain_db := WALK_GAIN_DB + STEP_MIX_TRIM_DB
var pitch_scale := 1.0
var contact_count := 0
var _phase := START_PHASE
var _elapsed := 1.0
var _idle := 0.0


func reset() -> void:
	_phase = START_PHASE
	_elapsed = 1.0
	_idle = 0.0


func pause(delta: float) -> void:
	_elapsed += maxf(0.0, delta)
	_idle += maxf(0.0, delta)
	if _idle >= CLEAR_AFTER_IDLE:
		_phase = START_PHASE


func advance(horizontal_meters: float, sprint_amount: float, delta: float) -> bool:
	if horizontal_meters <= 0.001:
		pause(delta)
		return false
	# A reposition is not a sudden burst of steps.
	if horizontal_meters > 0.75:
		reset()
		return false

	_elapsed += maxf(0.0, delta)
	_idle = 0.0
	var effort := clampf(sprint_amount, 0.0, 1.0)
	var index := contact_count % CONTACT_SWING.size()
	var stride := lerpf(WALK_STRIDE_METERS, RUN_STRIDE_METERS, effort) * float(CONTACT_SWING[index])
	_phase += horizontal_meters / stride
	if _phase < 1.0:
		return false
	if _elapsed < lerpf(0.30, 0.235, effort):
		_phase = 1.0
		return false

	_phase -= 1.0
	_elapsed = 0.0
	gain_db = lerpf(WALK_GAIN_DB, RUN_GAIN_DB, effort) + (0.33 if index % 2 == 0 else -0.36)
	# Apply only to physical footfalls, never the music, dialogue or SFX bus.
	gain_db += STEP_MIX_TRIM_DB
	# The step clock is also instantiated by tools before the game autoloads.
	var tree := Engine.get_main_loop() as SceneTree
	var travel := tree.root.get_node_or_null("GameManager") if is_instance_valid(tree) else null
	if travel != null and travel.get("current_location") == &"snow_chapel":
		gain_db += CHAPEL_STEP_TRIM_DB
	pitch_scale = float(PITCH_SWING[index]) * lerpf(0.985, 1.01, effort)
	contact_count += 1
	return true
