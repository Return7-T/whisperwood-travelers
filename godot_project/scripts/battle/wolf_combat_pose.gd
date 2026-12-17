extends Node
## Illustrated combat poses for two grounded wolves. Frames are painted pixels
## transformed by a local two-asset rig, not a full-body pulse or new combat turn.
## The stage owns all character movement, timing, fade and hit resolution.

const MATERIAL := preload("res://shaders/wolf_combat_pose.gdshader")
const NAME := "WolfCombatPose"

enum Beat { IDLE, WINDUP, BREATH, STRIKE, RELEASE, HURT, RECOVER, DEFEAT }

# Pixel deltas at the original forest wolf resolution. Pairs are muzzle /
# ribcage and tail / forepaw. Positive Y means sinking toward a planted foot.
const ZERO := Vector4.ZERO
const HURT_TRUNK := Vector4(-9.0, 2.6, -3.7, 4.1)
const HURT_LIMBS := Vector4(0.8, -4.5, -1.8, -2.2)
const CROUCH_TRUNK := Vector4(1.2, 5.6, -1.75, 4.35)
const CROUCH_LIMBS := Vector4(0.1, -2.4, 0.0, 0.0)
const BREATH_TRUNK := Vector4(3.8, -3.7, -1.1, 1.75)
const BREATH_LIMBS := Vector4(-0.5, -2.25, 0.0, 0.0)
const STRIKE_TRUNK := Vector4(7.15, -3.3, 2.7, 0.1)
const STRIKE_LIMBS := Vector4(-1.9, 1.6, 7.5, -3.6)
const LAND_TRUNK := Vector4(-0.2, 3.4, 0.0, 2.4)
const LAND_LIMBS := Vector4(0.0, -1.1, 2.6, -0.4)
const FALL_TRUNK := Vector4(-6.0, 12.4, -1.8, 8.85)
const FALL_LIMBS := Vector4(0.6, 5.25, -2.0, 0.0)
const BREAK_TRUNK := Vector4(-1.65, 5.4, -0.8, 2.95)
const BREAK_LIMBS := Vector4(-0.3, 2.8, 0.0, 0.0)

var beat := Beat.IDLE
var _age := 0.0
var _clock := 0.0
var _fatigue := false
var _size_scale := 1.0
var _material: ShaderMaterial
var _from_trunk := ZERO
var _from_limbs := ZERO
var _now_trunk := ZERO
var _now_limbs := ZERO
var _now_crown := 0.0


static func install(actor: SpriteBase3D, id: StringName, texture: Texture2D) -> bool:
	if not actor is Sprite3D or id not in [&"thorn_wolf", &"snow_wolf_patrol"]:
		return false
	var rig = load("res://scripts/battle/wolf_combat_pose.gd").new()
	rig.name = NAME
	var snow := id == &"snow_wolf_patrol"
	var finish := ShaderMaterial.new()
	finish.shader = MATERIAL
	finish.set_shader_parameter(&"base_texture", texture)
	finish.set_shader_parameter(&"sprite_pixels", Vector2(texture.get_width(),texture.get_height()))
	finish.set_shader_parameter(&"mirror_source", snow)
	finish.set_shader_parameter(&"head_joint", 0.638 if snow else 0.689)
	finish.set_shader_parameter(&"foot_line", 0.963 if snow else 0.960)
	rig._size_scale = float(texture.get_width()) / 160.0
	rig._material = finish
	actor.material_override = finish
	actor.add_child(rig)
	return true


func stance(fatigued: bool) -> void:
	_fatigue = fatigued


func play(next: Beat) -> void:
	if beat == Beat.DEFEAT:
		return
	_from_trunk = _now_trunk
	_from_limbs = _now_limbs
	_age = 0.0
	beat = next
	_process(0.0)


func _process(delta: float) -> void:
	_clock += delta
	_age += delta
	if (beat == Beat.HURT and _age > 0.235) or (beat == Beat.RECOVER and _age > 0.27):
		beat = Beat.IDLE
	var breath := sin(_clock * (2.8 if not _fatigue else 2.15))
	var calm_trunk := Vector4(breath*0.36,-breath*0.70,0.0,-breath*0.90)
	var calm_limbs := Vector4(0.16,cos(_clock*2.17)*1.15,0.0,0.0)
	var calm_crown := 1.80 + breath * 1.44
	if _fatigue:
		calm_trunk += BREAK_TRUNK
		calm_limbs += BREAK_LIMBS
		calm_crown *= 0.47
	var target_trunk := calm_trunk
	var target_limbs := calm_limbs
	var mix_in := 1.0
	var crown_push := calm_crown
	match beat:
		Beat.WINDUP:
			target_trunk = CROUCH_TRUNK
			target_limbs = CROUCH_LIMBS
			mix_in = smoothstep(0.0,0.125,_age)
			crown_push = -1.15
		Beat.BREATH:
			target_trunk = BREATH_TRUNK
			target_limbs = BREATH_LIMBS
			mix_in = smoothstep(0.0,0.19,_age)
			crown_push = 4.0
		Beat.STRIKE:
			target_trunk = STRIKE_TRUNK
			target_limbs = STRIKE_LIMBS
			var soften := smoothstep(0.12,0.41,_age)
			target_trunk = target_trunk.lerp(target_trunk.lerp(LAND_TRUNK,0.55),soften)
			target_limbs = target_limbs.lerp(target_limbs.lerp(LAND_LIMBS,0.57),soften)
			mix_in = smoothstep(0.0,0.046,_age)
			crown_push = 2.35
		Beat.RELEASE:
			target_trunk = Vector4(5.0,-1.7,1.0,1.0)
			target_limbs = BREATH_LIMBS
			mix_in = smoothstep(0.0,0.070,_age)
			crown_push = 3.2
		Beat.HURT:
			var ease_out := smoothstep(0.076,0.232,_age)
			target_trunk = HURT_TRUNK.lerp(calm_trunk,ease_out)
			target_limbs = HURT_LIMBS.lerp(calm_limbs,ease_out)
			# Set the recoil immediately so an existing hit stop holds it.
			mix_in = 1.0
			crown_push = lerpf(-3.4,calm_crown,ease_out)
		Beat.RECOVER:
			var rise := smoothstep(0.085,0.265,_age)
			target_trunk = LAND_TRUNK.lerp(calm_trunk,rise)
			target_limbs = LAND_LIMBS.lerp(calm_limbs,rise)
			mix_in = smoothstep(0.0,0.060,_age)
			crown_push = lerpf(-1.3,calm_crown,rise)
		Beat.DEFEAT:
			target_trunk = FALL_TRUNK
			target_limbs = FALL_LIMBS
			mix_in = smoothstep(-0.032,0.18,_age)
			crown_push = -4.4
	if beat == Beat.IDLE:
		_from_trunk = target_trunk
		_from_limbs = target_limbs
	_now_trunk = _from_trunk.lerp(target_trunk,mix_in)
	_now_limbs = _from_limbs.lerp(target_limbs,mix_in)
	_now_crown = crown_push
	_apply()


func _apply() -> void:
	_material.set_shader_parameter(&"head_torso",_now_trunk*_size_scale)
	_material.set_shader_parameter(&"tail_paw",_now_limbs*_size_scale)
	_material.set_shader_parameter(&"crown",_now_crown*_size_scale)

