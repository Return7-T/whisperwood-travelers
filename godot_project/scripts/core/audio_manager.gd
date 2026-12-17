extends Node

## Preloads keep the music and sound effects in exported games.
const BGM: Dictionary[StringName, AudioStreamMP3] = {
	&"bgm_boss_dragon": preload("res://assets/audio/bgm/bgm_boss_dragon.mp3"),
	&"bgm_field_glowwood": preload("res://assets/audio/bgm/bgm_field_glowwood.mp3"),
	&"bgm_tavern_cozy": preload("res://assets/audio/bgm/bgm_tavern_cozy.mp3"),
	&"bgm_town_forest": preload("res://assets/audio/bgm/bgm_town_forest.mp3"),
}
# Path-based loading keeps the autoload valid during Godot's first asset scan.
# Exported games use each normal Vorbis resource; cold local runs can use the
# original Ogg file without first writing an editor cache.
const WINTER_INTRO_SECONDS := 3.8
const WINTER_ENTRY_FADE_SECONDS := 2.6
const WINTER_PREVIOUS_FADE_SECONDS := 1.15
const WINTER_SCORE: Dictionary[StringName, String] = {
	&"bgm_snow_whitehearth": "res://assets/audio/bgm/bgm_snow_whitehearth.ogg",
	&"bgm_snow_whitecandle": "res://assets/audio/bgm/bgm_snow_whitecandle.ogg",
	&"bgm_snow_trail": "res://assets/audio/bgm/bgm_snow_trail.ogg",
	&"bgm_snow_wild": "res://assets/audio/bgm/bgm_snow_wild.ogg",
	&"bgm_snow_frostmane": "res://assets/audio/bgm/bgm_snow_frostmane.ogg",
}
const SFX: Dictionary[StringName, AudioStreamWAV] = {
	&"sfx_attack_slash": preload("res://assets/audio/sfx/sfx_attack_slash.wav"),
	&"sfx_boost_lv1": preload("res://assets/audio/sfx/sfx_boost_lv1.wav"),
	&"sfx_boost_lv2": preload("res://assets/audio/sfx/sfx_boost_lv2.wav"),
	&"sfx_boost_lv3": preload("res://assets/audio/sfx/sfx_boost_lv3.wav"),
	&"sfx_boost_up": preload("res://assets/audio/sfx/sfx_boost_up.wav"),
	&"sfx_boss_roar": preload("res://assets/audio/sfx/sfx_boss_roar.wav"),
	&"sfx_break_shatter": preload("res://assets/audio/sfx/sfx_break_shatter.wav"),
	&"sfx_chest_open": preload("res://assets/audio/sfx/sfx_chest_open.wav"),
	&"sfx_cutin_flash": preload("res://assets/audio/sfx/sfx_cutin_flash.wav"),
	&"sfx_door_open": preload("res://assets/audio/sfx/sfx_door_open.wav"),
	&"sfx_dragon_breath": preload("res://assets/audio/sfx/sfx_dragon_breath.wav"),
	&"sfx_encounter_slash": preload("res://assets/audio/sfx/sfx_encounter_slash.wav"),
	&"sfx_fire_crackle": preload("res://assets/audio/sfx/sfx_fire_crackle.wav"),
	&"sfx_gift_jingle": preload("res://assets/audio/sfx/sfx_gift_jingle.wav"),
	&"sfx_heal_chime": preload("res://assets/audio/sfx/sfx_heal_chime.wav"),
	&"sfx_magic_cast": preload("res://assets/audio/sfx/sfx_magic_cast.wav"),
	&"sfx_shield_break": preload("res://assets/audio/sfx/sfx_shield_break.wav"),
	&"sfx_shield_crack": preload("res://assets/audio/sfx/sfx_shield_crack.wav"),
	&"sfx_step_grass": preload("res://assets/audio/sfx/sfx_step_grass.wav"),
	&"sfx_step_stone": preload("res://assets/audio/sfx/sfx_step_stone.wav"),
	&"sfx_step_water": preload("res://assets/audio/sfx/sfx_step_water.wav"),
	&"sfx_step_wood": preload("res://assets/audio/sfx/sfx_step_wood.wav"),
	&"sfx_ui_cancel": preload("res://assets/audio/sfx/sfx_ui_cancel.wav"),
	&"sfx_ui_confirm": preload("res://assets/audio/sfx/sfx_ui_confirm.wav"),
	&"sfx_ui_move": preload("res://assets/audio/sfx/sfx_ui_move.wav"),
	&"sfx_victory_fanfare": preload("res://assets/audio/sfx/sfx_victory_fanfare.wav"),
	&"sfx_waterwheel_ambience": preload("res://assets/audio/sfx/sfx_waterwheel_ambience.wav"),
	&"sfx_weakness_reveal": preload("res://assets/audio/sfx/sfx_weakness_reveal.wav"),
}
const VOICES: Dictionary[StringName, AudioStreamWAV] = {
	&"vo_return7_turn": preload("res://assets/audio/voices/vo_return7_turn.wav"),
	&"vo_return7_boost": preload("res://assets/audio/voices/vo_return7_boost.wav"),
	&"vo_return7_skill": preload("res://assets/audio/voices/vo_return7_skill.wav"),
	&"vo_return7_ultimate": preload("res://assets/audio/voices/vo_return7_ultimate.wav"),
	&"vo_deepseek_turn": preload("res://assets/audio/voices/vo_deepseek_turn.wav"),
	&"vo_deepseek_boost": preload("res://assets/audio/voices/vo_deepseek_boost.wav"),
	&"vo_deepseek_skill": preload("res://assets/audio/voices/vo_deepseek_skill.wav"),
	&"vo_deepseek_ultimate": preload("res://assets/audio/voices/vo_deepseek_ultimate.wav"),
	&"vo_gpt_turn": preload("res://assets/audio/voices/vo_gpt_turn.wav"),
	&"vo_gpt_boost": preload("res://assets/audio/voices/vo_gpt_boost.wav"),
	&"vo_gpt_skill": preload("res://assets/audio/voices/vo_gpt_skill.wav"),
	&"vo_gpt_ultimate": preload("res://assets/audio/voices/vo_gpt_ultimate.wav"),
	&"vo_claude_turn": preload("res://assets/audio/voices/vo_claude_turn.wav"),
	&"vo_claude_boost": preload("res://assets/audio/voices/vo_claude_boost.wav"),
	&"vo_claude_skill": preload("res://assets/audio/voices/vo_claude_skill.wav"),
	&"vo_claude_ultimate": preload("res://assets/audio/voices/vo_claude_ultimate.wav"),
}
const AMBIENCE_IDS := [&"sfx_waterwheel_ambience", &"sfx_fire_crackle"]
const SFX_VOICES := 12
const BGM_BASE_DB := -9.0
const VOICE_DUCK_DB := -3.0
const VOICE_DUCK_ATTACK := 0.06
const VOICE_DUCK_RELEASE := 0.35

var current_bgm: StringName
var current_ambience: StringName
var last_voice_id: StringName
var _music: Dictionary[StringName, AudioStreamPlayer] = {}
var _ambience: Dictionary[StringName, AudioStreamPlayer] = {}
var _bgm_fade: Tween
var _ambience_fade: Tween
var _duck_tween: Tween
var _bgm_duck_db := 0.0
var _voices: Array[AudioStreamPlayer] = []
var _voice_player: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id in BGM:
		var music := BGM[id].duplicate() as AudioStreamMP3
		music.loop = true
		_music[id] = _new_player(id, music)
	for id in WINTER_SCORE:
		var path := WINTER_SCORE[id]
		var music: AudioStreamOggVorbis
		var loose := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(loose):
			# Prefer the actual source during local development; a previously
			# imported mix may still be sitting in the editor cache.
			music = AudioStreamOggVorbis.load_from_file(loose)
		elif ResourceLoader.exists(path):
			var imported := ResourceLoader.load(path) as AudioStreamOggVorbis
			if imported:
				music = imported.duplicate() as AudioStreamOggVorbis
		if not music:
			# Asset import may not have completed on a very first editor scan.
			# Existing score/voice bank should still be available in that case.
			continue
		music.loop = true
		# Play the specially scored soft entrance only on scene entry, not
		# every time the track comes back around.
		music.loop_offset = WINTER_INTRO_SECONDS
		_music[id] = _new_player(id, music)
	for id in AMBIENCE_IDS:
		# Keep the original WAV available as a one-shot in the SFX pool.
		var loop := SFX[id].duplicate() as AudioStreamWAV
		loop.loop_begin = 0
		loop.loop_end = roundi(loop.get_length() * loop.mix_rate)
		loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		_ambience[id] = _new_player(id, loop)
	for i in SFX_VOICES:
		_voices.append(_new_player("SFX%d" % i))
	_voice_player = _new_player(&"VoicePlayer")
	_voice_player.finished.connect(_on_voice_finished)


func _new_player(id: StringName, stream: AudioStream = null) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = id
	# Web sample playback synchronously decodes the full track at first play.
	# Stream long scores and leave latency-sensitive effects on the default path.
	if OS.has_feature("web") and (stream is AudioStreamMP3 or stream is AudioStreamOggVorbis):
		player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	player.stream = stream
	add_child(player)
	return player


## Pass an empty ID to fade the channel to silence.
func play_bgm(id: StringName, fade_seconds: float = 0.8) -> void:
	if id == current_bgm:
		return
	if id != &"" and not _music.has(id):
		push_warning("Unknown BGM: %s" % id)
		return
	current_bgm = id
	var winter_pickup := WINTER_SCORE.has(id) and fade_seconds > 0.0
	var duration := maxf(fade_seconds, WINTER_ENTRY_FADE_SECONDS) if winter_pickup else fade_seconds
	_bgm_fade = _crossfade(_music, id, BGM_BASE_DB + _bgm_duck_db, duration, _bgm_fade, winter_pickup)
	if _bgm_fade:
		_bgm_fade.finished.connect(func(): _set_bgm_duck(_bgm_duck_db), CONNECT_ONE_SHOT)


func play_ambience(id: StringName, fade_seconds: float = 0.6) -> void:
	if id == current_ambience:
		return
	if id != &"" and not _ambience.has(id):
		push_warning("Unknown ambience: %s" % id)
		return
	current_ambience = id
	_ambience_fade = _crossfade(_ambience, id, -13.0, fade_seconds, _ambience_fade)


func _crossfade(players: Dictionary[StringName, AudioStreamPlayer], id: StringName,
		gain_db: float, seconds: float, previous: Tween, winter_pickup := false) -> Tween:
	# A rapid scene change retargets every audible track at its current gain.
	if previous:
		previous.kill()
	var fade := create_tween().set_parallel().set_ignore_time_scale(true) if seconds > 0 else null
	for key in players:
		var player := players[key]
		if not player.playing:
			if key != id:
				continue
			player.volume_linear = 0.0
			player.play()
		var gain := db_to_linear(gain_db) if key == id else 0.0
		if fade:
			# Don't keep the departing tune at full level while the next cue
			# breathes in. The slower easing is only for the new winter cue.
			var step := minf(seconds, WINTER_PREVIOUS_FADE_SECONDS) if winter_pickup and key != id else seconds
			var ramp := fade.tween_property(player, "volume_linear", gain, step)
			if winter_pickup and key == id:
				ramp.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			if key != id:
				fade.tween_callback(player.stop).set_delay(step)
		else:
			player.volume_linear = gain
			if key != id:
				player.stop()
	return fade


func play_sfx(id: StringName, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	if not SFX.has(id):
		push_warning("Unknown SFX: %s" % id)
		return
	# Reuse an idle player first. At capacity, replace the oldest voice.
	var slot := 0
	for i in _voices.size():
		if not _voices[i].playing:
			slot = i
			break
	var player := _voices[slot]
	_voices.remove_at(slot)
	_voices.append(player)
	player.stream = SFX[id]
	player.volume_db = volume_db
	player.pitch_scale = maxf(pitch_scale, 0.01)
	player.play()


## Play a character battle voice line on the dedicated VoicePlayer channel.
## Interrupts any active voice to prevent overlap and softly ducks BGM by 3.0 dB.
func play_voice(id: StringName, volume_db: float = 1.2) -> void:
	if not VOICES.has(id):
		push_warning("Unknown voice: %s" % id)
		return
	if _voice_player.playing:
		_voice_player.stop()
	last_voice_id = id
	_voice_player.stream = VOICES[id]
	_voice_player.volume_db = volume_db
	_voice_player.pitch_scale = 1.0
	_voice_player.play()
	_tween_bgm_duck(VOICE_DUCK_DB, VOICE_DUCK_ATTACK)


func stop_voice() -> void:
	if _voice_player and _voice_player.playing:
		_voice_player.stop()
	_tween_bgm_duck(0.0, VOICE_DUCK_RELEASE)


func is_voice_playing() -> bool:
	return _voice_player != null and _voice_player.playing


func bgm_duck_db() -> float:
	return _bgm_duck_db


func _on_voice_finished() -> void:
	_tween_bgm_duck(0.0, VOICE_DUCK_RELEASE)


func _tween_bgm_duck(target_db: float, seconds: float) -> void:
	if _duck_tween:
		_duck_tween.kill()
		_duck_tween = null
	if seconds <= 0.0:
		_set_bgm_duck(target_db)
		return
	_duck_tween = create_tween().set_ignore_time_scale(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_duck_tween.tween_method(_set_bgm_duck, _bgm_duck_db, target_db, seconds)


func _set_bgm_duck(value_db: float) -> void:
	_bgm_duck_db = value_db
	if current_bgm == &"" or not _music.has(current_bgm):
		return
	if _bgm_fade and _bgm_fade.is_running():
		return
	var player := _music[current_bgm]
	if player.playing:
		player.volume_linear = db_to_linear(BGM_BASE_DB + _bgm_duck_db)
