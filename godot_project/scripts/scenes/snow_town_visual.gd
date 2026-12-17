extends Node
## Camera and practical-light grading for Whitehearth. No moving/writing scenery,
## nav, collision, interactions, day/night state or PlayerController.
const AXIS := preload("res://scripts/scenes/whitehearth_central_axis.gd")

var _rig: HD2DCameraRig
var _party: CharacterBody3D


static func install(town: Node3D, rig: HD2DCameraRig, party: CharacterBody3D) -> void:
	var profile := new()
	profile.name = "SnowTownVisual"
	profile._rig = rig
	profile._party = party
	town.add_child(profile)
	profile._grade(town)
	profile._framing(1.0)
	rig.snap_to_target()


func _grade(town: Node3D) -> void:
	var env := town.get_node("World").environment as Environment
	env.background_color = Color("26394f")
	env.ambient_light_color = Color("8a9bb3")
	env.ambient_light_energy = 0.39
	env.tonemap_exposure = 0.98
	env.glow_intensity = 0.48
	env.glow_bloom = 0.090
	env.glow_hdr_threshold = 1.20
	# Contact shadow is what makes close snow touch wood, not more global blue.
	env.ssao_enabled = true
	env.ssao_radius = 0.92
	env.ssao_intensity = 1.72
	env.ssao_light_affect = 0.19
	env.ssao_power = 1.4
	# A shallow cold atmosphere behind the near houses. Keep the face of the
	# upper square sharp inside the far focus interval, not behind a fog curtain.
	env.fog_light_color = Color("50657e")
	env.fog_density = 0.0089
	env.fog_height = 1.2
	env.fog_height_density = 0.011
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0083
	env.volumetric_fog_length = 42.0
	env.volumetric_fog_detail_spread = 2.5
	env.volumetric_fog_albedo = Color("92a8be")
	env.volumetric_fog_emission = Color("28384f")
	env.volumetric_fog_emission_energy = 0.032
	var sun := town.get_node("Sun") as DirectionalLight3D
	sun.light_energy = 0.58
	sun.light_color = Color("b4c5df")
	sun.rotation_degrees = Vector3(-44.0, -46.0, 0.0)
	sun.shadow_blur = 1.82
	sun.directional_shadow_max_distance = 48.0
	sun.light_volumetric_fog_energy = 0.38
	# Bind the grade to authored practicals. Tight pools let adjacent doors read
	# individually; the upper approach stays continuous without a blanketed glow.
	for child in town.get_children():
		if not child is OmniLight3D:
			continue
		var lamp := child as OmniLight3D
		var p := lamp.global_position
		var fixed_main_stair := p.z > -8.0 and p.z < -6.5 and absf(p.x) < 3.6
		var facade_pool := p.z < -15.0 and absf(p.x) < 5.2
		lamp.omni_attenuation = 1.13
		lamp.omni_range *= 0.87 if fixed_main_stair or facade_pool else 0.81
		lamp.light_energy *= 0.94 if fixed_main_stair or facade_pool else 0.86
		lamp.light_volumetric_fog_energy = 0.40
		lamp.light_specular = 0.12


func _process(dt: float) -> void:
	_framing(1.0 - exp(-3.45 * dt))


func _framing(weight: float) -> void:
	var p := _party.position
	var upper := 1.0 - smoothstep(-12.9,-6.9,p.z)
	var gate := smoothstep(6.5,13.1,p.z)
	var lateral := smoothstep(4.8,12.4,absf(p.x))
	# A modest higher sightline accompanies the partial foreground cutaway.
	# The original camera framing and controls remain at both upper mouths.
	var passage := (1.0 - smoothstep(2.65,5.8,absf(p.x))) if AXIS.on_low_lane(p) else 0.0
	var approach := upper * (1.0 - smoothstep(1.6,5.9,absf(p.x))) * (1.0 - smoothstep(-14.0,-11.2,p.z))
	# Slightly longer sightline at street level, separate from the broader
	# upper terrace. Small yaw changes reveal alleys without rotating controls.
	var yaw := -signf(p.x) * lateral * (7.0 - upper * 4.8)
	_rig.rotation_degrees.y = lerpf(_rig.rotation_degrees.y, yaw, weight)
	_rig.camera.rotation_degrees.x = lerpf(_rig.camera.rotation_degrees.x,
			-26.4 - 7.35 * gate - 1.2 * upper + 0.55 * approach - 14.0 * passage, weight)
	_rig.camera.fov = lerpf(_rig.camera.fov, 25.1 + gate * 2.2 + lateral * 1.4 + upper * 4.55 + 1.20 * approach, weight)
	_rig.distance = lerpf(_rig.distance, 25.4 + gate * 1.6 + upper * 2.25 + 2.0 * approach, weight)
	_rig.focus_height = lerpf(_rig.focus_height,1.52 + upper * 0.91 + 0.75 * approach - .45 * passage,weight)
	_rig.focus_bias.z = lerpf(_rig.focus_bias.z,-0.82 - upper * 1.41 + .42 * passage,weight)
	_rig.focus_margin = lerpf(_rig.focus_margin,5.65 + upper * 1.10,weight)
	# Distance and pitch changes are also applied during instant snaps.
	_rig.camera.position = _rig.camera.basis.z * _rig.distance

