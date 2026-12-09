extends Node

const SFX_PATHS := {
	"step": "res://assets/audio/sfx_step.wav",
	"jump": "res://assets/audio/sfx_jump.wav",
	"land": "res://assets/audio/sfx_land.wav",
	"machete": "res://assets/audio/sfx_machete.wav",
	"machete_heavy": "res://assets/audio/sfx_machete_heavy.wav",
	"hit": "res://assets/audio/sfx_hit.wav",
	"hurt": "res://assets/audio/sfx_hurt.wav",
	"bark": "res://assets/audio/sfx_moro_bark.wav",
	"pickup": "res://assets/audio/sfx_pickup.wav",
	"lament": "res://assets/audio/sfx_llorona_lament.wav",
	"whistle": "res://assets/audio/sfx_silbon_whistle.wav",
}

const BGM_PATHS := {
	"exploration": "res://assets/audio/bgm_finca_exploracion.wav",
	"boss": "res://assets/audio/bgm_llorona_boss.wav",
	"llanos": "res://assets/audio/bgm_llanos_arpa.wav",
	"umbral": "res://assets/audio/bgm_umbral_final.wav",
}

var _bgm_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _current_bgm_key: String = ""
var _sfx_cache := {}
var _bgm_cache := {}

func _exit_tree() -> void:
	_current_bgm_key = ""
	if _bgm_player:
		_bgm_player.stop()
		_bgm_player.stream = null
	for p in _sfx_players:
		if p:
			p.stop()
			p.stream = null
	_sfx_cache.clear()
	_bgm_cache.clear()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bgm_player = AudioStreamPlayer.new()
	add_child(_bgm_player)
	_bgm_player.finished.connect(_on_bgm_finished)

	for i in range(8):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_players.append(p)

	for k in SFX_PATHS.keys():
		_sfx_cache[k] = load(SFX_PATHS[k])
	for k in BGM_PATHS.keys():
		_bgm_cache[k] = load(BGM_PATHS[k])

	update_volumes()

func update_volumes() -> void:
	var m_vol: float = float(GameState.settings.get("music_volume", 0.7))
	var s_vol: float = float(GameState.settings.get("sfx_volume", 0.85))
	if _bgm_player:
		_bgm_player.volume_db = linear_to_db(max(0.001, m_vol))
	for p in _sfx_players:
		p.volume_db = linear_to_db(max(0.001, s_vol))

func play_bgm(key: String) -> void:
	if _current_bgm_key == key and _bgm_player.playing:
		return
	var stream: AudioStream = _bgm_cache.get(key, null)
	if stream == null:
		return
	_current_bgm_key = key
	_bgm_player.stream = stream
	update_volumes()
	_bgm_player.play()

func stop_bgm() -> void:
	_current_bgm_key = ""
	if _bgm_player:
		_bgm_player.stop()

func _on_bgm_finished() -> void:
	if _current_bgm_key != "" and _bgm_player.stream != null:
		_bgm_player.play()

func play_sfx(key: String, pitch_jitter: float = 0.06) -> void:
	var stream: AudioStream = _sfx_cache.get(key, null)
	if stream == null:
		return
	for p in _sfx_players:
		if not p.playing:
			p.stream = stream
			p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
			p.play()
			return
	_sfx_players[0].stream = stream
	_sfx_players[0].pitch_scale = 1.0
	_sfx_players[0].play()


func play_distant_lament(distance_factor: float = 0.35) -> void:
	play_scaled_sfx("lament", distance_factor, 0.92, 0.98)


func play_whistle(volume_factor: float = 0.45) -> void:
	play_scaled_sfx("whistle", volume_factor, 0.96, 1.04)


func play_scaled_sfx(
	key: String,
	volume_factor: float,
	pitch_min: float = 0.95,
	pitch_max: float = 1.05
) -> void:
	var stream: AudioStream = _sfx_cache.get(key, null)
	if stream == null:
		return
	var s_vol: float = float(GameState.settings.get("sfx_volume", 0.85))
	var scaled_vol: float = max(0.01, s_vol * clampf(volume_factor, 0.08, 0.95))
	for p in _sfx_players:
		if not p.playing:
			p.stream = stream
			p.volume_db = linear_to_db(scaled_vol)
			p.pitch_scale = randf_range(pitch_min, pitch_max)
			p.play()
			return
