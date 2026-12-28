extends Node

const AUDIO_DIR := "res://assets/game/audio/"
const MENU_THEME := "afterglow.ogg"
const CASTLE_THEME := "beneath_the_throne.ogg"
const GUARDIAN_THEME := "sentinels.ogg"
const REGENT_THEME := "usurper.ogg"
const GARGOYLE := "gargoyle.wav"
const BELL := "vesper.wav"
const ROOTS := "bramble.wav"
const CRYSTAL := "starlight.wav"
const RICOCHET := "steel_echo.wav"
const WATER := "sluice.wav"
const FLOCK := "flock.wav"
const APPEAR := "veil.wav"
const CHAINS := "fetters.wav"
const JUMP := "jump.ogg"
const LANDING := "landing.wav"
const CROUCH := "crouch.wav"
const DASH := "blood_dash.wav"
const ARMOR_HITS := ["plate_strike_1.wav", "plate_strike_2.wav", "plate_strike_3.wav", "plate_strike_4.wav"]
const GUARD_HITS := ["buckler_1.wav", "buckler_2.wav"]
const HEAVY_HITS := ["cuirass_1.wav", "cuirass_2.wav"]
const PARRY := "silver_parry.wav"
const CRITICAL := "ruby_edge.wav"
const EVADE := "miststep.wav"
const UPDRAFT := "updraft.wav"
const HUNTER_HIT := "stalker_hit.wav"
const HUNTER_DEATH := "stalker_fall.wav"
const HUNTER_GUARD := "stalker_guard.wav"
const CUTLASS := "cutlass.wav"
const SKILL := "skill_gem.wav"
const RATCHET := "ratchet.wav"
const BOLT := "bolt.wav"
enum Metal { PLATE, SHIELD, HEAVY }
const METAL_BANKS := [ARMOR_HITS, GUARD_HITS, HEAVY_HITS]
const METAL_LEVELS := [-13.0, -15.0, -13.5]
const KNIGHT_LANDING := "knight_landing.wav"
const BLADE_CLASH := "blade_clash.wav"
const HEAVY_SWING := "swing_heavy.wav"
const LIGHT_SWINGS := ["swing_light_1.wav", "swing_light_2.wav"]
const VAMPIRE_HIT := "vampire_hit.wav"
const HUNTRESS_HURT := "huntress_hurt.wav"
const HUNTRESS_DEFEAT := "huntress_defeat.wav"
const MAGE_HURT := "mage_hurt.wav"
const KINDLE := "kindle.wav"
const FIREBALL := "fireball.wav"
const FIRE_HIT := "fire_hit.wav"
const WARD := "ward.wav"
const WARD_BREAK := "ward_break.wav"
const STEPS := ["step_1.ogg", "step_2.ogg"]
const VOICE_COUNT := 12
const GAINS := {MENU_THEME: -14.0, CASTLE_THEME: -14.5, GUARDIAN_THEME: -13.0, REGENT_THEME: -12.5}

var effects := true
var theme := MENU_THEME
var _tracks: Dictionary[String, AudioStreamPlayer] = {}
var _mix: Dictionary[String, float] = {}
var _voices: Array[AudioStreamPlayer2D] = []
var _clips: Dictionary[String, AudioStream] = {}
var _skill_voice: AudioStreamPlayer
var _next_voice := 0
var _last_hit := [-1, -1, -1]
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	get_node("/root/CastleSave").settings_changed.connect(_apply_settings)
	get_tree().scene_changed.connect(_scene_music)
	set_process(false)
	_apply_settings()
	if DisplayServer.get_name() == "headless":
		return
	var clips := [
		PARRY, CRITICAL, EVADE, UPDRAFT, HUNTER_HIT, HUNTER_DEATH, HUNTER_GUARD, CUTLASS, SKILL,
		JUMP, LANDING, CROUCH, DASH, KNIGHT_LANDING, BLADE_CLASH, HEAVY_SWING,
		VAMPIRE_HIT, HUNTRESS_HURT, HUNTRESS_DEFEAT,
		MAGE_HURT, KINDLE, FIREBALL, FIRE_HIT, WARD, WARD_BREAK,
		GARGOYLE, BELL, ROOTS, CRYSTAL, RICOCHET, WATER, FLOCK, APPEAR, CHAINS, RATCHET, BOLT,
	]
	for clip: String in clips + LIGHT_SWINGS + ARMOR_HITS + GUARD_HITS + HEAVY_HITS + STEPS:
		_clips[clip] = load(AUDIO_DIR + clip) as AudioStream
	# Purchases happen in a paused tree. Don't queue them on spatial voices
	# that would all start together when returning to the level.
	_skill_voice = AudioStreamPlayer.new()
	_skill_voice.stream = _clips[SKILL]
	_skill_voice.volume_db = -18.0
	_skill_voice.process_mode = PROCESS_MODE_ALWAYS
	add_child(_skill_voice)
	for file: String in GAINS:
		var stream := AudioStreamPlayer.new()
		stream.process_mode = PROCESS_MODE_ALWAYS
		stream.stream = load(AUDIO_DIR + file)
		stream.volume_db = GAINS[file] if file == theme else -80.0
		add_child(stream)
		_tracks[file] = stream
		_mix[file] = 1.0 if file == theme else 0.0
	_apply_settings()
	for _index in range(VOICE_COUNT):
		var voice := AudioStreamPlayer2D.new()
		voice.max_distance = 600.0
		add_child(voice)
		_voices.append(voice)


func _scene_music() -> void:
	var scene := get_tree().current_scene
	if scene and scene.scene_file_path == CastleSave.MENU:
		for voice in _voices:
			voice.stop()
		select_theme(MENU_THEME)
	else:
		select_theme(CASTLE_THEME)


func _apply_settings() -> void:
	var settings: Dictionary = get_node("/root/CastleSave").settings
	effects = settings.effects
	if not effects:
		if _skill_voice:
			_skill_voice.stop()
		for voice in _voices:
			voice.stop()
	for file in _tracks:
		var stream := _tracks[file]
		var audible: bool = settings.music and (theme == file or _mix[file] > 0.0)
		# Setting stream_paused to false twice can restart the Web Audio
		# sample at zero, even for an unrelated settings change or a fade out.
		if stream.playing and stream.stream_paused == audible:
			stream.stream_paused = not audible
		elif audible and not stream.playing:
			stream.play()


func select_theme(file: String) -> void:
	if theme == file:
		return
	theme = file
	if _tracks.is_empty():
		return
	_apply_settings()
	set_process(true)


func _process(delta: float) -> void:
	var complete := true
	for file in _tracks:
		var stream := _tracks[file]
		var target := 1.0 if file == theme else 0.0
		var value := move_toward(_mix[file], target, delta / 0.72)
		_mix[file] = value
		stream.volume_db = GAINS[file] + linear_to_db(maxf(0.0001, sqrt(value)))
		if value != target:
			complete = false
		elif value == 0 and stream.playing:
			# Resume the travelling music at the same bar. Restart duels on their first beat.
			if file == CASTLE_THEME:
				stream.stream_paused = true
			else:
				stream.stop()
	if complete:
		set_process(false)


func play_purchase(rank: int) -> void:
	if effects and _skill_voice:
		_skill_voice.pitch_scale = 0.94 + 0.07 * rank
		_skill_voice.play()


func play_armor_hit(at: Vector2, metal := Metal.PLATE) -> void:
	var bank: Array = METAL_BANKS[metal]
	var index := _rng.randi_range(0, bank.size() - 1)
	if index == _last_hit[metal]:
		index = (index + _rng.randi_range(1, bank.size() - 1)) % bank.size()
	_last_hit[metal] = index
	play_at(at, bank[index], METAL_LEVELS[metal])


func play_at(at: Vector2, clip: String, volume_db: float, pitch_scale := 1.0) -> void:
	if not effects or _voices.is_empty():
		return
	# Reuse an idle voice first so a flurry of impacts won't cut off a longer spell.
	for i in _voices.size():
		var index := (_next_voice + i) % _voices.size()
		if not _voices[index].playing:
			_next_voice = index
			break
	var sound := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	sound.stop()
	sound.stream = _clips[clip]
	sound.volume_db = volume_db
	var variation := 0.015 if clip in [WARD, WARD_BREAK, KINDLE] else 0.045
	sound.pitch_scale = pitch_scale * _rng.randf_range(1.0 - variation, 1.0 + variation)
	sound.global_position = at
	sound.play()
