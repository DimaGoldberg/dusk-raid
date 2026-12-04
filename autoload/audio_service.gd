extends Node
## Music and sound effects. The music is "80s Mysterywave music" by DesertDev
## (CC0; see assets/music/License.txt). Gun,
## missile, hit, pickup and fanfare sounds are from Kenney's Space Shooter
## Remastered pack (CC0). The wind, explosion and a few small sounds are
## still synthesised at startup, for want of recordings.

const MUSIC: AudioStream = preload("res://assets/music/mysterywave.ogg")
const SFX_RATE: int = 22050
const WIND_RATE: int = 11025
## Music loudness on menus and results, and in the thick of a fight, 0 to 1.
const MUSIC_QUIET: float = 0.5
const MUSIC_FULL: float = 1.0
## Semitones the orb chime can climb during a combo.
const MAX_COMBO_STEPS: int = 12
const MIX_SMOOTHING: float = 2.5
const MUSIC_BUS: StringName = &"Music"
const PACK: String = "res://assets/kenney_space_shooter_remastered/"
const SFX_BUS: StringName = &"Sfx"

var _orb: AudioStreamPlayer
var _swoop: AudioStreamPlayer
var _crash: AudioStreamPlayer
var _click: AudioStreamPlayer
var _gun: AudioStreamPlayer
var _boom: AudioStreamPlayer
var _bonus: AudioStreamPlayer
var _hit: AudioStreamPlayer
var _lose: AudioStreamPlayer
var _fanfare: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _music: AudioStreamPlayer
var _music_level: float = 0.0
var _music_target: float = MUSIC_QUIET
var _wind_level: float = 0.0
var _wind_target: float = 0.0
var _wind_pitch: float = 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_add_bus(MUSIC_BUS)
	_add_bus(SFX_BUS)
	_orb = _add_player(_make_sound(880.0, 1320.0, 0.18, 0.0), -10.0, SFX_BUS)
	_swoop = _add_player(preload(PACK + "sfx_laser2.ogg"), -8.0, SFX_BUS)
	_crash = _add_player(_make_sound(150.0, 45.0, 0.45, 0.5), -4.0, SFX_BUS)
	_click = _add_player(_make_sound(520.0, 620.0, 0.07, 0.0), -12.0, SFX_BUS)
	_gun = _add_player(preload(PACK + "sfx_laser1.ogg"), -22.0, SFX_BUS)
	_boom = _add_player(_make_sound(140.0, 35.0, 0.5, 0.85), -5.0, SFX_BUS)
	_bonus = _add_player(preload(PACK + "sfx_shieldUp.ogg"), -8.0, SFX_BUS)
	_hit = _add_player(preload(PACK + "sfx_shieldDown.ogg"), -4.0, SFX_BUS)
	_lose = _add_player(preload(PACK + "sfx_lose.ogg"), -6.0, SFX_BUS)
	_fanfare = _add_player(preload(PACK + "sfx_twoTone.ogg"), -6.0, SFX_BUS)
	_wind = _add_player(_make_wind(), -80.0, SFX_BUS)
	_wind.play()
	# The track fades out at its end and starts again; the copy made here
	# leaves the shared resource untouched.
	var track: AudioStreamOggVorbis = MUSIC.duplicate()
	track.loop = true
	_music = _add_player(track, -80.0, MUSIC_BUS)
	_music.play()


func _process(delta: float) -> void:
	var blend: float = 1.0 - exp(-MIX_SMOOTHING * delta)
	_music_level = lerpf(_music_level, _music_target, blend)
	_music.volume_db = linear_to_db(maxf(_music_level, 0.0001))
	_wind_level = lerpf(_wind_level, _wind_target, blend)
	_wind.volume_db = linear_to_db(maxf(_wind_level * 0.5, 0.0001))
	_wind.pitch_scale = lerpf(_wind.pitch_scale, _wind_pitch, blend)


## Sets the mix for a fight: intensity and tension are both 0 to 1. The
## music is at its loudest when a boss is on screen.
## Goes silent while the game is in the background (another tab or app, or
## the phone locked) and comes back when it returns.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		AudioServer.set_bus_mute(0, true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		AudioServer.set_bus_mute(0, false)


func set_flight(intensity: float, tension: float) -> void:
	_music_target = lerpf(MUSIC_FULL * 0.8, MUSIC_FULL, maxf(intensity, tension))
	_wind_target = 0.5 + 0.5 * intensity
	_wind_pitch = lerpf(0.9, 1.4, intensity)


## Music turned down and wind off, for menus and the results screen.
func set_idle() -> void:
	_music_target = MUSIC_QUIET
	_wind_target = 0.0


## combo is how many orbs in a row came before this one; the chime rises with it.
func play_orb(combo: int) -> void:
	_orb.pitch_scale = pow(2.0, mini(combo, MAX_COMBO_STEPS) / 12.0)
	_orb.play()


func play_swoop() -> void:
	_swoop.play()


func play_crash() -> void:
	_crash.play()


func play_click() -> void:
	_click.play()


func play_gun() -> void:
	_gun.play()


func play_launch() -> void:
	_swoop.play()


func play_explosion() -> void:
	_boom.play()


func play_hit() -> void:
	_hit.play()


func play_lose() -> void:
	_lose.play()


func play_level_clear() -> void:
	_fanfare.play()


## special marks a missile or repair pickup, which gets a brighter chime.
func play_pickup(special: bool) -> void:
	if special:
		_bonus.play()
	else:
		_orb.pitch_scale = 1.0
		_orb.play()


## volume is 0 to 1.
func set_bus_volume(bus: StringName, volume: float) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, volume <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.001)))


func _add_bus(bus: StringName) -> void:
	if AudioServer.get_bus_index(bus) != -1:
		return
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)


func _add_player(stream: AudioStream, volume_db: float, bus: StringName) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.bus = bus
	add_child(player)
	return player


## A pitch sweep with a quick attack and a fading tail. noise blends in soft
## hiss, from 0 (pure tone) to 1 (all hiss).
func _make_sound(from_hz: float, to_hz: float, seconds: float, noise: float) -> AudioStreamWAV:
	var count: int = int(seconds * SFX_RATE)
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	var hiss: float = 0.0
	for i: int in count:
		var t: float = float(i) / count
		phase += TAU * lerpf(from_hz, to_hz, t) / SFX_RATE
		hiss = lerpf(hiss, randf_range(-1.0, 1.0), 0.25)
		var envelope: float = minf(t * 20.0, 1.0) * (1.0 - t) * (1.0 - t)
		var sample: float = lerpf(sin(phase), hiss * 2.0, noise) * envelope
		data.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 20000.0))
	return _make_stream(data, SFX_RATE, false)


## Two seconds of soft looping hiss; the last stretch fades into the start.
func _make_wind() -> AudioStreamWAV:
	var count: int = WIND_RATE * 2
	var blend_length: int = WIND_RATE / 4
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count + blend_length)
	var hiss: float = 0.0
	for i: int in samples.size():
		hiss = lerpf(hiss, randf_range(-1.0, 1.0), 0.08)
		samples[i] = hiss
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	for i: int in count:
		var sample: float = samples[i]
		if i < blend_length:
			sample = lerpf(samples[count + i], sample, float(i) / blend_length)
		data.encode_s16(i * 2, int(clampf(sample * 3.0, -1.0, 1.0) * 16000.0))
	return _make_stream(data, WIND_RATE, true)


func _make_stream(data: PackedByteArray, rate: int, loops: bool) -> AudioStreamWAV:
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	if loops:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = data.size() / 2
	return stream
