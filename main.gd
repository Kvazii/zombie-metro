extends Node2D

enum State { PLAYING, UPGRADE, GAMEOVER, VICTORY }
var state: State = State.PLAYING
var level: int = 1
const MAX_LEVELS: int = 6

const MAZE_COLS := 9
const MAZE_ROWS := 5
const WALL_THICK := 14.0
const VIEW_RADIUS := 480.0
var maze_cells: Array = []
var wall_rects: Array = []
var cell_w: float = 0.0
var cell_h: float = 0.0

const SPRITE_PLAYER_F0 := [
	"................",
	"......HHHHHH....",
	".....HHHHHHHH...",
	".....HSSSSSSH...",
	".....HSESSESH...",
	".....HSSSSSSH...",
	"......SSMMSS....",
	".....BBBBBBBB...",
	"....BBBBBBBBBB..",
	"....SBBBBBBBBS..",
	"....SBBBBBBBBS..",
	"....BBBBBBBBBB..",
	"....GGGGGGGGGG..",
	".....BB....BB...",
	".....LL....BB...",
	".....LL....LL...",
]

const SPRITE_PLAYER_F1 := [
	"................",
	"......HHHHHH....",
	".....HHHHHHHH...",
	".....HSSSSSSH...",
	".....HSESSESH...",
	".....HSSSSSSH...",
	"......SSMMSS....",
	".....BBBBBBBB...",
	"....BBBBBBBBBB..",
	"....SBBBBBBBBS..",
	"....SBBBBBBBBS..",
	"....BBBBBBBBBB..",
	"....GGGGGGGGGG..",
	".....BB....BB...",
	".....BB....LL...",
	".....LL....LL...",
]

const SPRITE_WALKER_F0 := [
	"............",
	".....HHHH...",
	"....HHHHHH..",
	"....HSSSSH..",
	"....HSESSH..",
	"....HSSSSH..",
	".....SMMS...",
	"....BBBBBB..",
	"...SBBBBBBS.",
	"...SBBBBBBS.",
	"....BB..BB..",
	"....LL..BB..",
]

const SPRITE_WALKER_F1 := [
	"............",
	".....HHHH...",
	"....HHHHHH..",
	"....HSSSSH..",
	"....HSESSH..",
	"....HSSSSH..",
	".....SMMS...",
	"....BBBBBB..",
	"...SBBBBBBS.",
	"...SBBBBBBS.",
	"....BB..BB..",
	"....BB..LL..",
]

const SPRITE_RUNNER_F0 := [
	"............",
	"......HHHH..",
	".....HHHHHH.",
	".....HSSSSH.",
	".....HSESSH.",
	".....HSSSSH.",
	"......SMMS..",
	".....BBBBB..",
	"....SBBBBBS.",
	"....SBBBBBS.",
	".....BB.BB..",
	".....LL.BB..",
]

const SPRITE_RUNNER_F1 := [
	"............",
	"......HHHH..",
	".....HHHHHH.",
	".....HSSSSH.",
	".....HSESSH.",
	".....HSSSSH.",
	"......SMMS..",
	".....BBBBB..",
	"....SBBBBBS.",
	"....SBBBBBS.",
	".....BB.BB..",
	".....BB.LL..",
]

const SPRITE_BRUTE_F0 := [
	"................",
	"......HHHHHH....",
	".....HHHHHHHH...",
	".....HSSSSSSH...",
	".....HSESSESH...",
	".....HSSSSSSH...",
	"......SSMMSS....",
	"....BBBBBBBBBB..",
	"...SBBBBBBBBBBS.",
	"...SBBBBBBBBBBS.",
	"....BBBBBBBBBB..",
	"....BBBBBBBBBB..",
	"....GGGGGGGGGG..",
	".....BB....BB...",
	".....LL....BB...",
	".....LL....LL...",
]

const SPRITE_BRUTE_F1 := [
	"................",
	"......HHHHHH....",
	".....HHHHHHHH...",
	".....HSSSSSSH...",
	".....HSESSESH...",
	".....HSSSSSSH...",
	"......SSMMSS....",
	"....BBBBBBBBBB..",
	"...SBBBBBBBBBBS.",
	"...SBBBBBBBBBBS.",
	"....BBBBBBBBBB..",
	"....BBBBBBBBBB..",
	"....GGGGGGGGGG..",
	".....BB....BB...",
	".....BB....LL...",
	".....LL....LL...",
]

const SPRITE_BOSS_F0 := [
	"....................",
	".......HHHHHHHH.....",
	"......HHHHHHHHHH....",
	"......HSSSSSSSSH....",
	"......HSESSSSESH....",
	"......HSSSSSSSSH....",
	"......HSSMMMMSSH....",
	".......SSSSSSSS.....",
	".....BBBBBBBBBBBB...",
	"....SBBBBBBBBBBBBS..",
	"....SBBBBBBBBBBBBS..",
	".....BBBBBBBBBBBB...",
	".....BBBBBBBBBBBB...",
	".....BBBBBBBBBBBB...",
	".....GGGGGGGGGGGG...",
	"......BB......BB....",
	"......BB......BB....",
	"......LL......BB....",
	"......LL......LL....",
	".....LLL......LLL...",
]

const SPRITE_BOSS_F1 := [
	"....................",
	".......HHHHHHHH.....",
	"......HHHHHHHHHH....",
	"......HSSSSSSSSH....",
	"......HSESSSSESH....",
	"......HSSSSSSSSH....",
	"......HSSMMMMSSH....",
	".......SSSSSSSS.....",
	".....BBBBBBBBBBBB...",
	"....SBBBBBBBBBBBBS..",
	"....SBBBBBBBBBBBBS..",
	".....BBBBBBBBBBBB...",
	".....BBBBBBBBBBBB...",
	".....BBBBBBBBBBBB...",
	".....GGGGGGGGGGGG...",
	"......BB......BB....",
	"......BB......BB....",
	"......BB......LL....",
	"......LL......LL....",
	".....LLL......LLL...",
]

var tex_player_frames: Array = []
var tex_walker_frames: Array = []
var tex_runner_frames: Array = []
var tex_brute_frames: Array = []
var tex_boss_frames: Array = []

var player_pos: Vector2 = Vector2.ZERO
var player_speed: float = 260.0
var player_hp: float = 100.0
var player_max_hp: float = 100.0
var player_angle: float = 0.0
const PLAYER_RADIUS: float = 26.0
var damage_cooldown: float = 0.0
var player_walk_phase: float = 0.0
var player_moving: bool = false
var muzzle_flash_timer: float = 0.0
var step_timer: float = 0.0

enum WeaponType { PISTOL, SMG, SHOTGUN, RIFLE, ROCKET }
var current_weapon: WeaponType = WeaponType.PISTOL
var weapon_name: String = "Pistol"
var base_damage: float = 22.0
var base_fire_rate: float = 0.35
var bullet_speed: float = 900.0
var pellets: int = 1
var spread: float = 0.0
var pierce: int = 0
var explosive: bool = false
var explode_radius: float = 0.0
var explode_damage: float = 0.0

var damage_mult: float = 1.0
var fire_rate_mult: float = 1.0
var speed_mult: float = 1.0

var fire_cooldown: float = 0.0
var zombie_uid_counter: int = 0

var zombies: Array = []
var bullets: Array = []
var particles: Array = []
var damage_texts: Array = []
var crates: Array = []
var blood_pool: Array = []
var wall_blood: Array = []
var smoke_puffs: Array = []
var kills: int = 0

var zombie_paths: Dictionary = {}
var path_recalc_timer: float = 0.0
var zombie_visible: Dictionary = {}
var los_timer: float = 0.0

var dust: Array = []
var shells: Array = []
var explosion_rings: Array = []
var fire_trails: Array = []
var floor_details: Array = []
var damage_flash: float = 0.0
var boss_kill_flash: float = 0.0
var victory_fireworks: Array = []

var switches: Array = []
var door_pos: Vector2 = Vector2.ZERO
var door_open: bool = false
var switch_pulse: float = 0.0
var spawn_timer: float = 1.0
var screen_shake: float = 0.0
var shake_offset: Vector2 = Vector2.ZERO
var pickup_message: String = ""
var pickup_message_timer: float = 0.0
var boss_message: String = ""
var boss_message_timer: float = 0.0

var joy_active: bool = false
var joy_id: int = -1
var joy_base: Vector2 = Vector2.ZERO
var joy_dir: Vector2 = Vector2.ZERO
const JOY_MAX_DIST: float = 60.0
var fire_active: bool = false
var fire_id: int = -1

var upgrade_options: Array = []

var font: Font
var screen_size: Vector2 = Vector2.ZERO
var _started: bool = false

var sfx_shoot: AudioStreamWAV
var sfx_death: AudioStreamWAV
var sfx_pickup: AudioStreamWAV
var sfx_hurt: AudioStreamWAV
var sfx_boss_shot: AudioStreamWAV
var sfx_step: AudioStreamWAV
var sfx_boss_death: AudioStreamWAV
var sfx_explosion: AudioStreamWAV

var music_calm: AudioStreamWAV
var music_tense: AudioStreamWAV
var music_combat: AudioStreamWAV
var music_player: AudioStreamPlayer
var current_music_state: int = -1

func _ready() -> void:
	font = ThemeDB.fallback_font
	set_process(true)
	queue_redraw()
	create_sounds()
	create_sprite_textures()
	create_music()

func make_sprite_texture(matrix: Array, palette: Dictionary) -> ImageTexture:
	var h: int = matrix.size()
	if h == 0:
		return null
	var w: int = matrix[0].length()
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var row: String = matrix[y]
		for x in range(min(w, row.length())):
			var ch: String = row[x]
			if ch == ".":
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			else:
				var col: Color = palette.get(ch, Color.MAGENTA)
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

func create_sprite_frames(frames: Array, palette: Dictionary) -> Array:
	var result: Array = []
	for m in frames:
		result.append(make_sprite_texture(m, palette))
	return result

func create_sprite_textures() -> void:
	var player_pal := {
		"H": Color(0.25, 0.15, 0.05),
		"S": Color(0.95, 0.8, 0.65),
		"E": Color(0.1, 0.1, 0.15),
		"M": Color(0.6, 0.1, 0.1),
		"B": Color(0.25, 0.5, 0.85),
		"G": Color(0.75, 0.6, 0.2),
		"L": Color(0.15, 0.1, 0.05),
	}
	var walker_pal := {
		"H": Color(0.4, 0.08, 0.08),
		"S": Color(0.55, 0.6, 0.4),
		"E": Color(1.0, 0.15, 0.1),
		"M": Color(0.2, 0.02, 0.02),
		"B": Color(0.28, 0.16, 0.1),
		"L": Color(0.12, 0.08, 0.05),
	}
	var runner_pal := {
		"H": Color(0.7, 0.3, 0.05),
		"S": Color(0.9, 0.55, 0.25),
		"E": Color(1.0, 0.85, 0.1),
		"M": Color(0.3, 0.05, 0.02),
		"B": Color(0.75, 0.35, 0.1),
		"L": Color(0.15, 0.08, 0.02),
	}
	var brute_pal := {
		"H": Color(0.28, 0.08, 0.4),
		"S": Color(0.55, 0.35, 0.65),
		"E": Color(1.0, 0.1, 0.1),
		"M": Color(0.15, 0.02, 0.2),
		"B": Color(0.22, 0.06, 0.32),
		"G": Color(0.5, 0.3, 0.1),
		"L": Color(0.08, 0.02, 0.1),
	}
	var boss_pal := {
		"H": Color(0.1, 0.03, 0.15),
		"S": Color(0.5, 0.35, 0.55),
		"E": Color(1.0, 0.05, 0.05),
		"M": Color(0.35, 0.05, 0.05),
		"B": Color(0.3, 0.06, 0.45),
		"G": Color(0.7, 0.5, 0.15),
		"L": Color(0.04, 0.01, 0.06),
	}
	tex_player_frames = create_sprite_frames([SPRITE_PLAYER_F0, SPRITE_PLAYER_F1], player_pal)
	tex_walker_frames = create_sprite_frames([SPRITE_WALKER_F0, SPRITE_WALKER_F1], walker_pal)
	tex_runner_frames = create_sprite_frames([SPRITE_RUNNER_F0, SPRITE_RUNNER_F1], runner_pal)
	tex_brute_frames = create_sprite_frames([SPRITE_BRUTE_F0, SPRITE_BRUTE_F1], brute_pal)
	tex_boss_frames = create_sprite_frames([SPRITE_BOSS_F0, SPRITE_BOSS_F1], boss_pal)

func create_sounds() -> void:
	sfx_shoot = make_sfx(1100.0, 380.0, 0.09, false, 0.35)
	sfx_death = make_sfx(280.0, 60.0, 0.35, true, 0.5)
	sfx_pickup = make_sfx(520.0, 1040.0, 0.16, false, 0.35)
	sfx_hurt = make_sfx(200.0, 80.0, 0.22, true, 0.5)
	sfx_boss_shot = make_sfx(600.0, 180.0, 0.25, true, 0.45)
	sfx_step = make_sfx(130.0, 90.0, 0.09, true, 0.28)
	sfx_boss_death = make_sfx(120.0, 30.0, 1.5, true, 0.7)
	sfx_explosion = make_sfx(400.0, 40.0, 0.55, true, 0.65)

func make_sfx(f0: float, f1: float, dur: float, noise: bool, amp_scale: float) -> AudioStreamWAV:
	var sr := 22050
	var n := int(dur * sr)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var env: float = (1.0 - t) * amp_scale
		var s: int
		if noise:
			s = int((randf() * 2.0 - 1.0) * env * 32767.0)
		else:
			var f: float = lerpf(f0, f1, t)
			phase += TAU * f / sr
			s = int(sin(phase) * env * 32767.0)
		s = clampi(s, -32767, 32767)
		data.encode_s16(i * 2, s)
	var st := AudioStreamWAV.new()
	st.data = data
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = sr
	st.stereo = false
	return st

func play_sfx(s: AudioStreamWAV, vol: float = 0.0) -> void:
	if s == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = vol
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

func vib(_duration: int) -> void:
	pass

func make_music(beat: float, bass_notes: Array, lead_notes: Array, hat_vol: float) -> AudioStreamWAV:
	var sr: int = 22050
	var total_sec: float = beat * 16.0
	var n: int = int(total_sec * sr)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var t: float = float(i) / float(sr)
		var beat_i: int = int(t / beat) % 16
		var beat_phase: float = fmod(t, beat) / beat
		var bass_freq: float = 440.0 * pow(2.0, (bass_notes[beat_i] - 69) / 12.0)
		var lead_freq: float = 440.0 * pow(2.0, (lead_notes[beat_i] - 69) / 12.0)
		var bphase: float = fmod(t * bass_freq, 1.0)
		var bass: float = 0.28 * (1.0 if bphase < 0.5 else -1.0)
		bass *= (1.0 - beat_phase * 0.6)
		var lphase: float = fmod(t * lead_freq, 1.0)
		var tri: float = 1.0 - 4.0 * abs(lphase - 0.5)
		var lead: float = 0.18 * tri
		lead *= (1.0 - beat_phase * 0.4)
		var hat: float = 0.0
		if beat_phase < 0.05:
			hat = (randf() * 2.0 - 1.0) * hat_vol
		var sample: float = bass + lead + hat
		var s: int = clampi(int(sample * 32767.0), -32767, 32767)
		data.encode_s16(i * 2, s)
	var st := AudioStreamWAV.new()
	st.data = data
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = sr
	st.stereo = false
	st.loop_mode = AudioStreamWAV.LOOP_FORWARD
	st.loop_begin = 0
	st.loop_end = n
	return st

func make_combat_music() -> AudioStreamWAV:
	# Боевая музыка: быстрый темп, kick, snare, sawtooth-лид, distortion-бас
	var beat: float = 0.14
	var sr: int = 22050
	var total_sec: float = beat * 16.0
	var n: int = int(total_sec * sr)
	var data := PackedByteArray()
	data.resize(n * 2)
	var bass_notes := [45, 45, 45, 45, 45, 45, 45, 45, 43, 43, 43, 43, 41, 41, 41, 41]
	var lead_notes := [81, 84, 88, 84, 81, 84, 88, 84, 79, 83, 86, 83, 77, 81, 84, 81]
	for i in range(n):
		var t: float = float(i) / float(sr)
		var beat_i: int = int(t / beat) % 16
		var beat_phase: float = fmod(t, beat) / beat
		var bass_freq: float = 440.0 * pow(2.0, (bass_notes[beat_i] - 69) / 12.0)
		var lead_freq: float = 440.0 * pow(2.0, (lead_notes[beat_i] - 69) / 12.0)
		# Bass: square with distortion
		var bphase: float = fmod(t * bass_freq, 1.0)
		var bass_sq: float = 1.0 if bphase < 0.5 else -1.0
		var bass: float = 0.32 * bass_sq
		bass *= (1.0 - beat_phase * 0.7)
		# Lead: sawtooth
		var lphase: float = fmod(t * lead_freq, 1.0)
		var lead_saw: float = 2.0 * lphase - 1.0
		var lead: float = 0.15 * lead_saw
		lead *= (1.0 - beat_phase * 0.5)
		# Kick: low noise burst at start of every beat
		var kick: float = 0.0
		if beat_phase < 0.06:
			var kt: float = beat_phase / 0.06
			kick = (randf() * 2.0 - 1.0) * (1.0 - kt) * 0.35
			kick += sin(kt * TAU * 30.0) * (1.0 - kt) * 0.25
		# Snare on beats 2 and 4
		var snare: float = 0.0
		var in_bar: int = beat_i % 4
		if (in_bar == 1 or in_bar == 3) and beat_phase < 0.03:
			var st: float = beat_phase / 0.03
			snare = (randf() * 2.0 - 1.0) * (1.0 - st) * 0.28
		# Hi-hat: fast tick
		var hat: float = 0.0
		if beat_phase < 0.04:
			hat = (randf() * 2.0 - 1.0) * 0.12
		var sample: float = bass + lead + kick + snare + hat
		sample = clampf(sample, -1.0, 1.0)
		var s: int = int(sample * 32767.0)
		data.encode_s16(i * 2, s)
	var st2 := AudioStreamWAV.new()
	st2.data = data
	st2.format = AudioStreamWAV.FORMAT_16_BITS
	st2.mix_rate = sr
	st2.stereo = false
	st2.loop_mode = AudioStreamWAV.LOOP_FORWARD
	st2.loop_begin = 0
	st2.loop_end = n
	return st2

func create_music() -> void:
	# Calm: slow ambient
	music_calm = make_music(0.55, [45, 45, 45, 45, 45, 45, 45, 45, 45, 45, 45, 45, 45, 45, 45, 45], [69, 69, 69, 69, 72, 72, 72, 72, 69, 69, 69, 69, 67, 67, 67, 67], 0.02)
	# Tense: mid tempo, tension
	music_tense = make_music(0.30, [45, 45, 45, 45, 43, 43, 43, 43, 41, 41, 41, 41, 43, 43, 43, 43], [69, 72, 69, 72, 67, 71, 67, 71, 65, 69, 65, 69, 67, 71, 67, 71], 0.08)
	# Combat: very fast, aggressive
	music_combat = make_combat_music()

func update_music() -> void:
	var new_state: int = 0
	if not zombies.is_empty():
		var nd: float = 1e20
		for z in zombies:
			var d: float = player_pos.distance_to(z.pos)
			if d < nd:
				nd = d
		if nd < 250.0:
			new_state = 2
		elif nd < 500.0:
			new_state = 1
	if new_state == current_music_state:
		return
	current_music_state = new_state
	if music_player == null:
		music_player = AudioStreamPlayer.new()
		music_player.volume_db = -20.0
		add_child(music_player)
	music_player.stop()
	match new_state:
		0:
			music_player.stream = music_calm
		1:
			music_player.stream = music_tense
		2:
			music_player.stream = music_combat
	music_player.play()

func init_ambient() -> void:
	dust.clear()
	for i in 35:
		dust.append({
			"pos": Vector2(randf() * screen_size.x, randf() * screen_size.y),
			"vel": Vector2(randf_range(-6, 6), randf_range(-12, -3)),
			"life": randf_range(4, 10),
			"max_life": randf_range(4, 10),
			"radius": randf_range(2.0, 3.5)
		})

func generate_floor_details() -> void:
	floor_details.clear()
	var tile_size := 80.0
	var tile_cols := int(screen_size.x / tile_size) + 1
	var tile_rows := int(screen_size.y / tile_size) + 1
	for i in 35:
		var tx = randi() % tile_cols
		var ty = randi() % tile_rows
		var px = tx * tile_size + randf_range(10, tile_size - 10)
		var py = ty * tile_size + randf_range(10, tile_size - 10)
		floor_details.append({
			"pos": Vector2(px, py),
			"type": randi() % 3,
			"size": randf_range(0.7, 1.3)
		})

func _process(delta: float) -> void:
	if not _started:
		queue_redraw()
		return
	if pickup_message_timer > 0.0:
		pickup_message_timer -= delta
		if pickup_message_timer <= 0.0:
			pickup_message = ""
	if boss_message_timer > 0.0:
		boss_message_timer -= delta
		if boss_message_timer <= 0.0:
			boss_message = ""
	if muzzle_flash_timer > 0.0:
		muzzle_flash_timer -= delta
	if damage_flash > 0.0:
		damage_flash = maxf(0.0, damage_flash - delta * 3.0)
	if boss_kill_flash > 0.0:
		boss_kill_flash = maxf(0.0, boss_kill_flash - delta * 1.5)
	update_dust(delta)
	update_shells(delta)
	update_smoke(delta)
	update_explosion_rings(delta)
	update_fire_trails(delta)
	update_victory_fireworks(delta)
	if state == State.PLAYING:
		switch_pulse += delta * 4.0
		update_los(delta)
		update_player(delta)
		update_shooting(delta)
		update_bullets(delta)
		update_zombies(delta)
		update_particles(delta)
		update_damage_texts(delta)
		update_crates()
		update_music()
		spawn_timer -= delta
		if spawn_timer <= 0.0:
			var cfg = level_config()
			spawn_timer = cfg.spawn_interval
			spawn_zombie()
		if screen_shake > 0.0:
			screen_shake = maxf(0.0, screen_shake - delta * 30.0)
			shake_offset = Vector2(randf_range(-screen_shake, screen_shake), randf_range(-screen_shake, screen_shake))
		else:
			shake_offset = Vector2.ZERO
	queue_redraw()

func update_fire_trails(delta: float) -> void:
	for i in range(fire_trails.size() - 1, -1, -1):
		var ft = fire_trails[i]
		ft.life -= delta
		ft.pos += ft.vel * delta
		ft.vel *= 0.94
		ft.radius = ft.max_radius * (1.0 - ft.life / ft.max_life)
		if ft.life <= 0.0:
			fire_trails.remove_at(i)

func update_victory_fireworks(delta: float) -> void:
	for i in range(victory_fireworks.size() - 1, -1, -1):
		var f = victory_fireworks[i]
		f.pos += f.vel * delta
		f.vel.y += 200.0 * delta
		f.vel *= 0.98
		f.life -= delta
		if f.life <= 0.0:
			victory_fireworks.remove_at(i)

func update_los(delta: float) -> void:
	los_timer -= delta
	if los_timer > 0.0:
		return
	los_timer = 0.1
	zombie_visible.clear()
	for z in zombies:
		var d: float = player_pos.distance_to(z.pos)
		var vis: bool = false
		if d <= VIEW_RADIUS:
			vis = has_los_simple(player_pos, z.pos)
		zombie_visible[z.uid] = vis

func has_los_simple(from: Vector2, to: Vector2) -> bool:
	var d: float = from.distance_to(to)
	var steps: int = int(d / 14.0) + 1
	for i in range(1, steps):
		var t: float = float(i) / float(steps)
		var p: Vector2 = from.lerp(to, t)
		if point_in_wall(p):
			return false
	return true

func update_dust(delta: float) -> void:
	for d in dust:
		d.pos += d.vel * delta
		d.vel.x += randf_range(-8, 8) * delta
		d.life -= delta
		if d.life <= 0.0 or d.pos.y < -20.0 or d.pos.x < -20.0 or d.pos.x > screen_size.x + 20.0:
			d.pos = Vector2(randf() * screen_size.x, screen_size.y + 10)
			d.vel = Vector2(randf_range(-8, 8), randf_range(-25, -8))
			d.life = randf_range(5, 12)
			d.max_life = d.life

func update_shells(delta: float) -> void:
	for i in range(shells.size() - 1, -1, -1):
		var s = shells[i]
		s.pos += s.vel * delta
		s.vel.y += 500.0 * delta
		s.vel *= 0.97
		s.rot += s.rot_speed * delta
		s.life -= delta
		if s.life <= 0.0:
			shells.remove_at(i)

func update_smoke(delta: float) -> void:
	for i in range(smoke_puffs.size() - 1, -1, -1):
		var s = smoke_puffs[i]
		s.pos += s.vel * delta
		s.vel.y -= 30.0 * delta
		s.vel *= 0.96
		s.life -= delta
		s.radius += 25.0 * delta
		if s.life <= 0.0:
			smoke_puffs.remove_at(i)

func update_explosion_rings(delta: float) -> void:
	for i in range(explosion_rings.size() - 1, -1, -1):
		var r = explosion_rings[i]
		r.life -= delta
		r.radius = r.max_radius * (1.0 - r.life / r.max_life)
		if r.life <= 0.0:
			explosion_rings.remove_at(i)

func spawn_shell(fire_dir: Vector2) -> void:
	var perp := Vector2(-fire_dir.y, fire_dir.x)
	if randf() < 0.5:
		perp = -perp
	shells.append({
		"pos": player_pos + fire_dir * 20.0,
		"vel": perp * randf_range(80, 150) + Vector2(randf_range(-30, 30), randf_range(-80, -30)),
		"rot": randf() * TAU,
		"rot_speed": randf_range(-15, 15),
		"life": 1.2,
		"max_life": 1.2
	})

func spawn_smoke(pos: Vector2, count: int, dir: Vector2) -> void:
	for i in count:
		smoke_puffs.append({
			"pos": pos + Vector2(randf_range(-5, 5), randf_range(-5, 5)),
			"vel": dir.rotated(randf_range(-0.5, 0.5)) * randf_range(40, 100) + Vector2(randf_range(-20, 20), randf_range(-40, -10)),
			"life": randf_range(0.5, 0.9),
			"max_life": 0.9,
			"radius": randf_range(6, 12)
		})

func level_config() -> Dictionary:
	match level:
		1: return {"spawn_interval": 2.0, "walker_pct": 90, "runner_pct": 10, "brute_pct": 0, "hp_mult": 1.0}
		2: return {"spawn_interval": 1.8, "walker_pct": 70, "runner_pct": 25, "brute_pct": 5, "hp_mult": 1.15}
		3: return {"spawn_interval": 1.6, "walker_pct": 55, "runner_pct": 30, "brute_pct": 15, "hp_mult": 1.35}
		4: return {"spawn_interval": 1.4, "walker_pct": 40, "runner_pct": 35, "brute_pct": 25, "hp_mult": 1.6}
		5: return {"spawn_interval": 1.2, "walker_pct": 30, "runner_pct": 35, "brute_pct": 35, "hp_mult": 1.9}
		6: return {"spawn_interval": 1.6, "walker_pct": 40, "runner_pct": 40, "brute_pct": 20, "hp_mult": 2.0}
	return {"spawn_interval": 1.8, "walker_pct": 60, "runner_pct": 30, "brute_pct": 10, "hp_mult": 1.0}

func start_game() -> void:
	level = 1
	kills = 0
	player_max_hp = 100.0
	player_hp = 100.0
	player_speed = 260.0
	damage_mult = 1.0
	fire_rate_mult = 1.0
	speed_mult = 1.0
	current_weapon = WeaponType.PISTOL
	setup_weapon(current_weapon)
	joy_active = false
	fire_active = false
	joy_dir = Vector2.ZERO
	setup_level()
	state = State.PLAYING

func setup_weapon(w: WeaponType) -> void:
	current_weapon = w
	match w:
		WeaponType.PISTOL:
			weapon_name = "Pistol"
			base_damage = 22.0
			base_fire_rate = 0.35
			pellets = 1
			spread = 0.0
			pierce = 0
			explosive = false
		WeaponType.SMG:
			weapon_name = "SMG"
			base_damage = 12.0
			base_fire_rate = 0.09
			pellets = 1
			spread = 0.06
			pierce = 0
			explosive = false
		WeaponType.SHOTGUN:
			weapon_name = "Shotgun"
			base_damage = 14.0
			base_fire_rate = 0.65
			pellets = 7
			spread = 0.45
			pierce = 0
			explosive = false
		WeaponType.RIFLE:
			weapon_name = "Rifle"
			base_damage = 65.0
			base_fire_rate = 0.75
			pellets = 1
			spread = 0.0
			pierce = 3
			explosive = false
		WeaponType.ROCKET:
			weapon_name = "Rocket"
			base_damage = 35.0
			base_fire_rate = 1.0
			pellets = 1
			spread = 0.0
			pierce = 0
			explosive = true
			explode_radius = 90.0
			explode_damage = 70.0

func setup_level() -> void:
	generate_maze()
	var start_cx = MAZE_COLS / 2
	var start_cy = MAZE_ROWS - 1
	player_pos = cell_center(start_cx, start_cy)
	player_angle = 0.0
	player_walk_phase = 0.0
	player_moving = false
	damage_cooldown = 0.0
	fire_cooldown = 0.0
	muzzle_flash_timer = 0.0
	damage_flash = 0.0
	boss_kill_flash = 0.0
	step_timer = 0.0
	var door_cx = MAZE_COLS / 2
	var door_cy = 0
	door_pos = cell_center(door_cx, door_cy)
	door_open = false
	switches.clear()
	crates.clear()
	zombies.clear()
	bullets.clear()
	particles.clear()
	damage_texts.clear()
	blood_pool.clear()
	wall_blood.clear()
	smoke_puffs.clear()
	shells.clear()
	explosion_rings.clear()
	fire_trails.clear()
	victory_fireworks.clear()
	zombie_paths.clear()
	zombie_visible.clear()
	path_recalc_timer = 0.0
	los_timer = 0.0
	var used_cells = [start_cy * MAZE_COLS + start_cx, door_cy * MAZE_COLS + door_cx]
	var attempts = 0
	while switches.size() < 3 and attempts < 200:
		attempts += 1
		var cx = randi() % MAZE_COLS
		var cy = randi() % MAZE_ROWS
		var idx = cy * MAZE_COLS + cx
		if used_cells.has(idx):
			continue
		used_cells.append(idx)
		switches.append({"pos": cell_center(cx, cy), "on": false})
	var weapon_pool = [WeaponType.SMG, WeaponType.SHOTGUN, WeaponType.RIFLE, WeaponType.ROCKET]
	var crate_weapons: Array = []
	for w in weapon_pool:
		if w != current_weapon:
			crate_weapons.append(w)
	crate_weapons.shuffle()
	attempts = 0
	while crates.size() < 3 and attempts < 200:
		attempts += 1
		var cx = randi() % MAZE_COLS
		var cy = randi() % MAZE_ROWS
		var idx = cy * MAZE_COLS + cx
		if used_cells.has(idx):
			continue
		used_cells.append(idx)
		var widx = crates.size() % crate_weapons.size()
		crates.append({
			"pos": cell_center(cx, cy),
			"weapon": crate_weapons[widx],
			"opened": false,
			"type": "weapon"
		})
	# Сокровищница: 2 аптечки в соседних клетках
	var treasure_cx = -1
	var treasure_cy = -1
	attempts = 0
	while attempts < 200:
		attempts += 1
		var cx = randi() % MAZE_COLS
		var cy = randi() % MAZE_ROWS
		var idx = cy * MAZE_COLS + cx
		if used_cells.has(idx):
			continue
		used_cells.append(idx)
		treasure_cx = cx
		treasure_cy = cy
		crates.append({
			"pos": cell_center(cx, cy),
			"weapon": 0,
			"opened": false,
			"type": "medkit"
		})
		break
	if treasure_cx >= 0:
		# Вторая аптечка рядом
		var neighbor_offsets = [[1, 0], [-1, 0], [0, 1], [0, -1]]
		neighbor_offsets.shuffle()
		for off in neighbor_offsets:
			var ncx = treasure_cx + off[0]
			var ncy = treasure_cy + off[1]
			if ncx < 0 or ncx >= MAZE_COLS or ncy < 0 or ncy >= MAZE_ROWS:
				continue
			var nidx = ncy * MAZE_COLS + ncx
			if used_cells.has(nidx):
				continue
			# Проверяем что путь из текущей клетки в соседнюю открыт
			var cell_a = maze_cells[treasure_cy * MAZE_COLS + treasure_cx]
			var path_open = false
			if off[0] == 1 and not cell_a.e:
				path_open = true
			elif off[0] == -1 and not cell_a.w:
				path_open = true
			elif off[1] == 1 and not cell_a.s:
				path_open = true
			elif off[1] == -1 and not cell_a.n:
				path_open = true
			if not path_open:
				continue
			used_cells.append(nidx)
			crates.append({
				"pos": cell_center(ncx, ncy),
				"weapon": 0,
				"opened": false,
				"type": "medkit"
			})
			break
	# Мини-босс на 4-5 уровнях
	if level == 4 or level == 5:
		zombie_uid_counter += 1
		zombies.append({
			"uid": zombie_uid_counter,
			"type": 2,
			"pos": cell_center(MAZE_COLS / 2, 2),
			"speed": 60.0,
			"radius": 36.0,
			"hp": 200.0,
			"max_hp": 200.0,
			"damage": 28.0,
			"color": Color(0.6, 0.15, 0.6),
			"hit_flash": 0.0,
			"wobble": randf() * TAU,
			"walk_phase": randf() * TAU,
			"angle": 0.0,
			"is_mini_boss": true,
			"next_shot": 3.0,
			"blood_timer": 1.0
		})
		boss_message = "MINI-BOSS!"
		boss_message_timer = 3.0
	# Босс на 6 уровне
	if level == 6:
		zombie_uid_counter += 1
		zombies.append({
			"uid": zombie_uid_counter,
			"type": 3,
			"pos": cell_center(MAZE_COLS / 2, 2),
			"speed": 40.0,
			"radius": 50.0,
			"hp": 500.0,
			"max_hp": 500.0,
			"damage": 30.0,
			"color": Color(0.4, 0.12, 0.55),
			"hit_flash": 0.0,
			"wobble": randf() * TAU,
			"walk_phase": randf() * TAU,
			"angle": 0.0,
			"is_boss": true,
			"next_shot": 2.0,
			"blood_timer": 1.0
		})
		boss_message = "BOSS! Kill the alpha zombie!"
		boss_message_timer = 4.0
	spawn_timer = 1.0
	init_ambient()
	generate_floor_details()

func update_crates() -> void:
	for c in crates:
		if not c.opened:
			if player_pos.distance_to(c.pos) < PLAYER_RADIUS + 30.0:
				c.opened = true
				if c.get("type", "weapon") == "medkit":
					player_hp = minf(player_hp + 30.0, player_max_hp)
					pickup_message = "Medkit +30 HP!"
					pickup_message_timer = 2.0
					emit_particles(c.pos, Color(0.3, 1.0, 0.4), 15, 200.0)
					play_sfx(sfx_pickup, -6.0)
				else:
					setup_weapon(c.weapon)
					var names = {0: "Pistol", 1: "SMG", 2: "Shotgun", 3: "Rifle", 4: "Rocket"}
					pickup_message = "Picked up " + names.get(c.weapon, "?") + "!"
					pickup_message_timer = 2.0
					emit_particles(c.pos, Color(1.0, 0.85, 0.2), 15, 200.0)
					play_sfx(sfx_pickup, -6.0)
				add_blood(c.pos, 18.0, 0.35)

func add_blood(pos: Vector2, size: float, alpha: float) -> void:
	blood_pool.append({
		"pos": pos + Vector2(randf_range(-8, 8), randf_range(-8, 8)),
		"r": size * randf_range(0.8, 1.3),
		"a": alpha
	})
	if blood_pool.size() > 70:
		blood_pool.pop_front()

func add_wall_blood(pos: Vector2) -> void:
	wall_blood.append({
		"pos": pos + Vector2(randf_range(-6, 6), randf_range(-6, 6)),
		"r": randf_range(5, 12),
		"a": randf_range(0.5, 0.85)
	})
	if wall_blood.size() > 60:
		wall_blood.pop_front()

func generate_maze() -> void:
	cell_w = screen_size.x / MAZE_COLS
	cell_h = screen_size.y / MAZE_ROWS
	maze_cells.clear()
	for i in MAZE_COLS * MAZE_ROWS:
		maze_cells.append({"n": true, "s": true, "e": true, "w": true})
	var visited: Array = []
	for i in MAZE_COLS * MAZE_ROWS:
		visited.append(false)
	var stack: Array = []
	var current := 0
	visited[current] = true
	stack.append(current)
	while stack.size() > 0:
		var cx: int = current % MAZE_COLS
		var cy: int = int(current / MAZE_COLS)
		var neighbors: Array = []
		if cy > 0 and not visited[current - MAZE_COLS]:
			neighbors.append([current - MAZE_COLS, "n", "s"])
		if cy < MAZE_ROWS - 1 and not visited[current + MAZE_COLS]:
			neighbors.append([current + MAZE_COLS, "s", "n"])
		if cx > 0 and not visited[current - 1]:
			neighbors.append([current - 1, "w", "e"])
		if cx < MAZE_COLS - 1 and not visited[current + 1]:
			neighbors.append([current + 1, "e", "w"])
		if neighbors.size() > 0:
			var pick: Array = neighbors[randi() % neighbors.size()]
			var next: int = pick[0]
			maze_cells[current][pick[1]] = false
			maze_cells[next][pick[2]] = false
			visited[next] = true
			stack.append(current)
			current = next
		else:
			stack.pop_back()
			if stack.size() > 0:
				current = stack[stack.size() - 1]
	var loops_added := 0
	var loop_attempts := 0
	while loops_added < 3 and loop_attempts < 60:
		loop_attempts += 1
		var cx = randi() % MAZE_COLS
		var cy = randi() % MAZE_ROWS
		var idx = cy * MAZE_COLS + cx
		if cx < MAZE_COLS - 1 and maze_cells[idx].e:
			maze_cells[idx].e = false
			maze_cells[idx + 1].w = false
			loops_added += 1
		elif cy < MAZE_ROWS - 1 and maze_cells[idx].s:
			maze_cells[idx].s = false
			maze_cells[idx + MAZE_COLS].n = false
			loops_added += 1
	wall_rects.clear()
	wall_rects.append(Rect2(0, 0, screen_size.x, WALL_THICK))
	wall_rects.append(Rect2(0, screen_size.y - WALL_THICK, screen_size.x, WALL_THICK))
	wall_rects.append(Rect2(0, 0, WALL_THICK, screen_size.y))
	wall_rects.append(Rect2(screen_size.x - WALL_THICK, 0, WALL_THICK, screen_size.y))
	for cy in range(1, MAZE_ROWS):
		for cx in range(MAZE_COLS):
			var idx = cy * MAZE_COLS + cx
			if maze_cells[idx].n:
				var x = cx * cell_w
				var y = cy * cell_h
				wall_rects.append(Rect2(x, y - WALL_THICK / 2.0, cell_w, WALL_THICK))
	for cy in range(MAZE_ROWS):
		for cx in range(1, MAZE_COLS):
			var idx = cy * MAZE_COLS + cx
			if maze_cells[idx].w:
				var x = cx * cell_w
				var y = cy * cell_h
				wall_rects.append(Rect2(x - WALL_THICK / 2.0, y, WALL_THICK, cell_h))

func cell_center(cx: int, cy: int) -> Vector2:
	return Vector2((cx + 0.5) * cell_w, (cy + 0.5) * cell_h)

func pos_to_cell(pos: Vector2) -> int:
	var cx: int = clampi(int(pos.x / cell_w), 0, MAZE_COLS - 1)
	var cy: int = clampi(int(pos.y / cell_h), 0, MAZE_ROWS - 1)
	return cy * MAZE_COLS + cx

func calculate_path(from_pos: Vector2, to_pos: Vector2) -> Array:
	var from_cell = pos_to_cell(from_pos)
	var to_cell = pos_to_cell(to_pos)
	if from_cell == to_cell:
		return [from_cell]
	var queue: Array = [from_cell]
	var visited: Dictionary = {from_cell: -1}
	while queue.size() > 0:
		var cur: int = queue.pop_front()
		if cur == to_cell:
			break
		var cx: int = cur % MAZE_COLS
		var cy: int = int(cur / MAZE_COLS)
		var cell: Dictionary = maze_cells[cur]
		if not cell.n and cy > 0:
			var n: int = cur - MAZE_COLS
			if not visited.has(n):
				visited[n] = cur
				queue.append(n)
		if not cell.s and cy < MAZE_ROWS - 1:
			var s: int = cur + MAZE_COLS
			if not visited.has(s):
				visited[s] = cur
				queue.append(s)
		if not cell.w and cx > 0:
			var w: int = cur - 1
			if not visited.has(w):
				visited[w] = cur
				queue.append(w)
		if not cell.e and cx < MAZE_COLS - 1:
			var e: int = cur + 1
			if not visited.has(e):
				visited[e] = cur
				queue.append(e)
	if not visited.has(to_cell):
		return [from_cell]
	var path: Array = []
	var cur: int = to_cell
	while cur != -1:
		path.append(cur)
		cur = visited[cur]
	path.reverse()
	return path

func point_in_wall(pos: Vector2) -> bool:
	for w in wall_rects:
		if w.has_point(pos):
			return true
	return false

func player_can_move(pos: Vector2) -> bool:
	var r = PLAYER_RADIUS
	var points = [
		pos + Vector2(r, 0),
		pos + Vector2(-r, 0),
		pos + Vector2(0, r),
		pos + Vector2(0, -r),
		pos + Vector2(r * 0.7, r * 0.7),
		pos + Vector2(-r * 0.7, r * 0.7),
		pos + Vector2(r * 0.7, -r * 0.7),
		pos + Vector2(-r * 0.7, -r * 0.7),
		pos
	]
	for p in points:
		if point_in_wall(p):
			return false
	return true

func zombie_can_move(pos: Vector2, r: float) -> bool:
	var points = [
		pos + Vector2(r, 0),
		pos + Vector2(-r, 0),
		pos + Vector2(0, r),
		pos + Vector2(0, -r),
		pos
	]
	for p in points:
		if point_in_wall(p):
			return false
	return true

func update_player(delta: float) -> void:
	player_moving = joy_dir.length() > 0.1
	var v = joy_dir * player_speed * speed_mult * delta
	var new_pos = player_pos + v
	if player_can_move(new_pos):
		player_pos = new_pos
	else:
		if player_can_move(Vector2(new_pos.x, player_pos.y)):
			player_pos.x = new_pos.x
		if player_can_move(Vector2(player_pos.x, new_pos.y)):
			player_pos.y = new_pos.y
	if player_moving:
		player_walk_phase += delta * 14.0
		step_timer -= delta
		if step_timer <= 0.0:
			step_timer = 0.35
			play_sfx(sfx_step, -20.0)
	if damage_cooldown > 0.0:
		damage_cooldown -= delta
	var nd := 1e20
	var np := player_pos
	var found := false
	for z in zombies:
		if not zombie_visible.get(z.uid, false):
			continue
		var d: float = player_pos.distance_to(z.pos)
		if d < nd:
			nd = d
			np = z.pos
			found = true
	if found:
		player_angle = (np - player_pos).angle()
	for s in switches:
		if not s.on and player_pos.distance_to(s.pos) < 22.0 + PLAYER_RADIUS:
			s.on = true
			emit_particles(s.pos, Color(0.3, 1.0, 0.4), 10, 150.0)
			play_sfx(sfx_pickup, -10.0)
	if not door_open:
		var all_on := true
		for s in switches:
			if not s.on:
				all_on = false
				break
		if all_on:
			door_open = true
			play_sfx(sfx_pickup, -4.0)
	elif player_pos.distance_to(door_pos) < 40.0:
		complete_level()

func update_shooting(delta: float) -> void:
	if fire_cooldown > 0.0:
		fire_cooldown -= delta
	if not fire_active or fire_cooldown > 0.0:
		return
	var nearest_idx := -1
	var nearest_dist := 1e20
	for i in zombies.size():
		var z: Dictionary = zombies[i]
		if not zombie_visible.get(z.uid, false):
			continue
		var d: float = player_pos.distance_to(z.pos)
		if d < nearest_dist:
			nearest_dist = d
			nearest_idx = i
	if nearest_idx < 0:
		return
	var target: Vector2 = zombies[nearest_idx].pos
	var base_dir: Vector2 = (target - player_pos).normalized()
	for i in pellets:
		var dir := base_dir
		if spread > 0.0:
			if pellets == 1:
				dir = base_dir.rotated(randf_range(-spread, spread))
			else:
				dir = base_dir.rotated(randf_range(-spread / 2.0, spread / 2.0))
		bullets.append({
			"pos": player_pos + dir * (PLAYER_RADIUS + 8.0),
			"vel": dir * bullet_speed,
			"damage": base_damage * damage_mult,
			"pierce": pierce,
			"hit": [],
			"explosive": explosive,
			"explode_radius": explode_radius,
			"explode_damage": explode_damage * damage_mult,
			"life": 2.0,
			"enemy": false
		})
		spawn_shell(base_dir)
	fire_cooldown = base_fire_rate / fire_rate_mult
	muzzle_flash_timer = 0.07
	play_sfx(sfx_shoot, -12.0)
	spawn_smoke(player_pos + base_dir * (PLAYER_RADIUS + 20.0), 3, base_dir)
	for i in 7:
		particles.append({
			"pos": player_pos + base_dir * (PLAYER_RADIUS + 16.0),
			"vel": base_dir.rotated(randf_range(-0.7, 0.7)) * randf_range(140, 280),
			"life": 0.18, "max_life": 0.18,
			"color": Color(1.0, 0.85, 0.3),
			"radius": randf_range(2.0, 4.5)
		})

func update_bullets(delta: float) -> void:
	var to_remove: Array = []
	for i in range(bullets.size()):
		var b: Dictionary = bullets[i]
		b.pos += b.vel * delta
		b.life -= delta
		if b.life <= 0.0:
			to_remove.append(i)
			continue
		if point_in_wall(b.pos):
			add_wall_blood(b.pos)
			to_remove.append(i)
			continue
		if b.get("enemy", false):
			if b.pos.distance_to(player_pos) < PLAYER_RADIUS + 6.0:
				if damage_cooldown <= 0.0:
					player_hp -= b.damage
					damage_cooldown = 0.7
					damage_flash = 1.0
					screen_shake = 12.0
					emit_particles(player_pos, Color(0.9, 0.15, 0.15), 8, 200.0)
					play_sfx(sfx_hurt, -6.0)
					if player_hp <= 0.0:
						player_hp = 0.0
						state = State.GAMEOVER
						joy_active = false
						fire_active = false
				to_remove.append(i)
			continue
		# Огненный след ракеты
		if b.get("explosive", false):
			var d: Vector2 = b.vel.normalized()
			fire_trails.append({
				"pos": b.pos - d * 14.0,
				"vel": Vector2(randf_range(-25, 25), randf_range(-25, 25)),
				"life": 0.35, "max_life": 0.35,
				"radius": 4.0, "max_radius": randf_range(8.0, 14.0)
			})
			if randf() < 0.4:
				particles.append({
					"pos": b.pos - d * 12.0,
					"vel": Vector2(randf_range(-30, 30), randf_range(-30, 30)),
					"life": 0.25, "max_life": 0.25,
					"color": Color(1.0, 0.55, 0.15),
					"radius": randf_range(2.0, 4.0)
				})
		var hit_list: Array = []
		var should_die := false
		for j in range(zombies.size()):
			var z: Dictionary = zombies[j]
			if b.hit.has(z.uid):
				continue
			if b.pos.distance_to(z.pos) < z.radius + 6.0:
				b.hit.append(z.uid)
				hit_list.append(z)
				if b.explosive:
					should_die = true
					break
				if b.pierce > 0:
					b.pierce -= 1
				else:
					should_die = true
					break
		for z in hit_list:
			damage_zombie(z, b.damage, b.pos)
		if b.explosive and hit_list.size() > 0:
			do_explosion(b.pos, b.explode_radius, b.explode_damage)
		if should_die:
			to_remove.append(i)
	for i in range(to_remove.size() - 1, -1, -1):
		bullets.remove_at(to_remove[i])

func damage_zombie(z: Dictionary, dmg: float, hit_pos: Vector2) -> void:
	z.hp -= dmg
	z.hit_flash = 0.15
	emit_particles(hit_pos, Color(1.0, 0.85, 0.3), 6, 240.0)
	emit_particles(hit_pos, Color(0.9, 0.15, 0.15), 5, 180.0)
	damage_texts.append({
		"pos": hit_pos, "text": str(int(dmg)),
		"life": 0.6, "max_life": 0.6,
		"color": Color(1, 0.9, 0.3)
	})
	if z.hp <= 0.0:
		var was_boss: bool = z.get("is_boss", false)
		var was_mini: bool = z.get("is_mini_boss", false)
		emit_particles(z.pos, Color(0.9, 0.15, 0.15), 20, 300.0)
		emit_particles(z.pos, Color(0.4, 0.05, 0.05), 12, 220.0)
		emit_particles(z.pos, Color(1.0, 0.7, 0.3), 8, 260.0)
		add_blood(z.pos, z.radius * 1.1, 0.45)
		add_blood(z.pos, z.radius * 0.6, 0.35)
		play_sfx(sfx_death, -8.0)
		zombies.erase(z)
		kills += 1
		screen_shake = maxf(screen_shake, 3.0)
		if was_boss:
			boss_message = "BOSS DEFEATED!"
			boss_message_timer = 3.5
			boss_kill_flash = 1.0
			play_sfx(sfx_boss_death, -2.0)
			screen_shake = 25.0
		elif was_mini:
			boss_message = "MINI-BOSS DEFEATED!"
			boss_message_timer = 2.5
			boss_kill_flash = 0.6
			play_sfx(sfx_boss_death, -6.0)
			screen_shake = 15.0

func do_explosion(pos: Vector2, radius: float, dmg: float) -> void:
	explosion_rings.append({
		"pos": pos,
		"radius": 5.0,
		"max_radius": radius,
		"life": 0.5,
		"max_life": 0.5
	})
	play_sfx(sfx_explosion, -4.0)
	var targets: Array = []
	for z in zombies:
		if z.pos.distance_to(pos) < radius:
			targets.append(z)
	for z in targets:
		damage_zombie(z, dmg, z.pos)
	for i in 32:
		particles.append({
			"pos": pos,
			"vel": Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized() * randf_range(220, 550),
			"life": 0.6, "max_life": 0.6,
			"color": Color(1.0, randf_range(0.3, 0.7), 0.15),
			"radius": randf_range(3.0, 9.0)
		})
	screen_shake = 15.0

func update_zombies(delta: float) -> void:
	path_recalc_timer -= delta
	var recalc: bool = path_recalc_timer <= 0.0
	if recalc:
		path_recalc_timer = 0.35
	for i in range(zombies.size() - 1, -1, -1):
		var z: Dictionary = zombies[i]
		z.wobble += delta * 6.0
		z.walk_phase += delta * 8.0
		if z.hit_flash > 0.0:
			z.hit_flash -= delta
		z.blood_timer -= delta
		if z.blood_timer <= 0.0:
			z.blood_timer = randf_range(2.0, 4.5)
			add_blood(z.pos, 5.0, 0.18)
		var path: Array = zombie_paths.get(z.uid, [])
		if recalc or path.is_empty():
			path = calculate_path(z.pos, player_pos)
			zombie_paths[z.uid] = path
		var target: Vector2 = player_pos
		var from_cell = pos_to_cell(z.pos)
		var to_cell = pos_to_cell(player_pos)
		if from_cell == to_cell:
			target = player_pos
		elif path.size() > 1:
			var next_cell: int = path[1]
			target = cell_center(next_cell % MAZE_COLS, int(next_cell / MAZE_COLS))
		var dir: Vector2 = (target - z.pos).normalized()
		z.angle = dir.angle()
		var v = dir * z.speed * delta
		var new_pos = z.pos + v
		if zombie_can_move(new_pos, z.radius):
			z.pos = new_pos
		else:
			if zombie_can_move(Vector2(new_pos.x, z.pos.y), z.radius):
				z.pos.x = new_pos.x
			if zombie_can_move(Vector2(z.pos.x, new_pos.y), z.radius):
				z.pos.y = new_pos.y
		if z.get("is_boss", false):
			z.next_shot -= delta
			if z.next_shot <= 0.0:
				z.next_shot = 2.5
				var base_dir: Vector2 = (player_pos - z.pos).normalized()
				for ang in [-0.25, 0.0, 0.25]:
					var sdir = base_dir.rotated(ang)
					bullets.append({
						"pos": z.pos + sdir * (z.radius + 10.0),
						"vel": sdir * 320.0,
						"damage": 15.0,
						"pierce": 0,
						"hit": [],
						"explosive": false,
						"explode_radius": 0.0,
						"explode_damage": 0.0,
						"life": 5.0,
						"enemy": true
					})
				play_sfx(sfx_boss_shot, -8.0)
		elif z.get("is_mini_boss", false):
			z.next_shot -= delta
			if z.next_shot <= 0.0:
				z.next_shot = 3.5
				var base_dir: Vector2 = (player_pos - z.pos).normalized()
				bullets.append({
					"pos": z.pos + base_dir * (z.radius + 10.0),
					"vel": base_dir * 280.0,
					"damage": 12.0,
					"pierce": 0,
					"hit": [],
					"explosive": false,
					"explode_radius": 0.0,
					"explode_damage": 0.0,
					"life": 5.0,
					"enemy": true
				})
				play_sfx(sfx_boss_shot, -12.0)
		if z.pos.distance_to(player_pos) < z.radius + PLAYER_RADIUS:
			if damage_cooldown <= 0.0:
				player_hp -= z.damage
				damage_cooldown = 0.7
				damage_flash = 1.0
				screen_shake = 12.0
				emit_particles(player_pos, Color(0.9, 0.15, 0.15), 8, 200.0)
				add_blood(player_pos, 14.0, 0.3)
				play_sfx(sfx_hurt, -6.0)
				if player_hp <= 0.0:
					player_hp = 0.0
					state = State.GAMEOVER
					joy_active = false
					fire_active = false

func spawn_zombie() -> void:
	var cfg = level_config()
	var roll = randi() % 100
	var ztype = 0
	if roll < cfg.walker_pct:
		ztype = 0
	elif roll < cfg.walker_pct + cfg.runner_pct:
		ztype = 1
	else:
		ztype = 2
	var pos = Vector2.ZERO
	var found = false
	for attempt in 40:
		var cx = randi() % MAZE_COLS
		var cy = randi() % MAZE_ROWS
		var candidate = cell_center(cx, cy)
		if candidate.distance_to(player_pos) < 300.0:
			continue
		if point_in_wall(candidate):
			continue
		pos = candidate
		found = true
		break
	if not found:
		return
	var hp: float = 30.0 * cfg.hp_mult
	var spd: float = 80.0
	var rad: float = 20.0
	var dmg: float = 10.0
	match ztype:
		0:
			hp = 30.0 * cfg.hp_mult
			spd = 80.0
			rad = 20.0
			dmg = 10.0
		1:
			hp = 20.0 * cfg.hp_mult
			spd = 180.0
			rad = 16.0
			dmg = 8.0
		2:
			hp = 100.0 * cfg.hp_mult
			spd = 55.0
			rad = 30.0
			dmg = 22.0
	zombie_uid_counter += 1
	zombies.append({
		"uid": zombie_uid_counter,
		"type": ztype,
		"pos": pos,
		"speed": spd,
		"radius": rad,
		"hp": hp,
		"max_hp": hp,
		"damage": dmg,
		"color": Color(0.55, 0.13, 0.13),
		"hit_flash": 0.0,
		"wobble": randf() * TAU,
		"walk_phase": randf() * TAU,
		"angle": 0.0,
		"blood_timer": randf_range(1.0, 3.0)
	})

func emit_particles(pos: Vector2, color: Color, count: int, max_speed: float) -> void:
	for i in count:
		particles.append({
			"pos": pos,
			"vel": Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized() * randf_range(60.0, max_speed),
			"life": 0.5, "max_life": 0.5,
			"color": color,
			"radius": randf_range(2.0, 5.0)
		})

func update_particles(delta: float) -> void:
	for i in range(particles.size() - 1, -1, -1):
		var p: Dictionary = particles[i]
		p.pos += p.vel * delta
		p.vel *= 0.9
		p.life -= delta
		if p.life <= 0.0:
			particles.remove_at(i)

func update_damage_texts(delta: float) -> void:
	for i in range(damage_texts.size() - 1, -1, -1):
		var t: Dictionary = damage_texts[i]
		t.pos.y -= 50.0 * delta
		t.life -= delta
		if t.life <= 0.0:
			damage_texts.remove_at(i)

func complete_level() -> void:
	if level >= MAX_LEVELS:
		state = State.VICTORY
		joy_active = false
		fire_active = false
		boss_kill_flash = 1.0
		spawn_victory_fireworks()
	else:
		state = State.UPGRADE
		generate_upgrades()
		joy_active = false
		fire_active = false
		joy_dir = Vector2.ZERO
		player_hp = minf(player_hp + 25.0, player_max_hp)

func spawn_victory_fireworks() -> void:
	for k in 12:
		var center := Vector2(randf() * screen_size.x, randf() * screen_size.y * 0.7)
		var col := Color(randf_range(0.3, 1.0), randf_range(0.3, 1.0), randf_range(0.3, 1.0))
		for i in 15:
			var dir := Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()
			victory_fireworks.append({
				"pos": center,
				"vel": dir * randf_range(150, 400),
				"life": randf_range(1.0, 1.8),
				"max_life": 1.8,
				"color": col,
				"radius": randf_range(3.0, 6.0)
			})

func generate_upgrades() -> void:
	var pool: Array = []
	pool.append({"name": "DAMAGE", "desc": "+25% damage", "type": "damage", "value": 0.25})
	pool.append({"name": "FIRE RATE", "desc": "+20% fire rate", "type": "fire_rate", "value": 0.20})
	pool.append({"name": "MAX HP", "desc": "+30 max HP and heal", "type": "max_hp", "value": 30.0})
	pool.append({"name": "SPEED", "desc": "+15% move speed", "type": "speed", "value": 0.15})
	pool.append({"name": "PIERCE", "desc": "Bullets pierce +1", "type": "pierce", "value": 1})
	pool.shuffle()
	upgrade_options = pool.slice(0, 3)

func apply_upgrade(idx: int) -> void:
	if idx < 0 or idx >= upgrade_options.size():
		return
	var up: Dictionary = upgrade_options[idx]
	match up.type:
		"damage":
			damage_mult += up.value
		"fire_rate":
			fire_rate_mult += up.value
		"max_hp":
			player_max_hp += up.value
			player_hp = minf(player_hp + up.value, player_max_hp)
		"speed":
			speed_mult += up.value
		"pierce":
			pierce += up.value
	upgrade_options.clear()
	level += 1
	setup_level()
	state = State.PLAYING

func _input(event: InputEvent) -> void:
	if not _started:
		return
	if state == State.PLAYING:
		handle_playing_input(event)
	elif state == State.UPGRADE:
		if event is InputEventScreenTouch and event.pressed:
			handle_upgrade_tap(event.position)
	elif state == State.GAMEOVER or state == State.VICTORY:
		if event is InputEventScreenTouch and event.pressed:
			start_game()

func handle_playing_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < screen_size.x / 2.0:
				if not joy_active:
					joy_active = true
					joy_id = event.index
					joy_base = event.position
					joy_dir = Vector2.ZERO
			else:
				if not fire_active:
					fire_active = true
					fire_id = event.index
		else:
			if event.index == joy_id:
				joy_active = false
				joy_id = -1
				joy_dir = Vector2.ZERO
			if event.index == fire_id:
				fire_active = false
				fire_id = -1
	elif event is InputEventScreenDrag:
		if event.index == joy_id:
			var offset: Vector2 = event.position - joy_base
			if offset.length() > JOY_MAX_DIST:
				joy_base = event.position - offset.normalized() * JOY_MAX_DIST
				offset = offset.normalized() * JOY_MAX_DIST
			joy_dir = Vector2.ZERO if offset.length() < 10.0 else offset / JOY_MAX_DIST

func handle_upgrade_tap(pos: Vector2) -> void:
	var margin: float = screen_size.x * 0.15
	var gap: float = screen_size.x * 0.04
	var card_w: float = (screen_size.x - margin * 2.0 - gap * 2.0) / 3.0
	var card_h: float = screen_size.y * 0.5
	var start_x: float = margin
	var card_y: float = screen_size.y * 0.5 - card_h * 0.5 + 20.0
	for i in 3:
		var cx: float = start_x + i * (card_w + gap)
		if Rect2(cx, card_y, card_w, card_h).has_point(pos):
			apply_upgrade(i)
			return

func _draw() -> void:
	var s: Vector2 = get_viewport_rect().size
	if s.x < 10.0 or s.y < 10.0:
		return
	if not _started:
		screen_size = s
		_started = true
		start_game()
		return
	if state == State.UPGRADE:
		draw_upgrade_screen()
		return
	draw_set_transform(shake_offset)
	draw_world()
	draw_set_transform(Vector2.ZERO)
	if damage_flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, screen_size), Color(1.0, 0.0, 0.0, damage_flash * 0.35))
	if boss_kill_flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, screen_size), Color(1.0, 1.0, 1.0, boss_kill_flash * 0.45))
	draw_vignette()
	draw_ui()
	draw_minimap()
	draw_victory_fireworks()
	if state == State.GAMEOVER:
		draw_overlay("YOU DIED", Color(0.95, 0.2, 0.2), "Tap to restart")
	elif state == State.VICTORY:
		draw_overlay("VICTORY!", Color(0.3, 1.0, 0.4), "All %d levels survived!\nTap to play again" % MAX_LEVELS)

func draw_victory_fireworks() -> void:
	for f in victory_fireworks:
		var alpha: float = f.life / f.max_life
		var c: Color = f.color
		c.a = alpha
		draw_circle(f.pos, f.radius, c)
		draw_circle(f.pos, f.radius * 0.5, Color(1, 1, 1, alpha * 0.7))

func draw_vignette() -> void:
	var vig: float = 120.0
	var c: Color = Color(0, 0, 0, 0.5)
	draw_rect(Rect2(0, 0, screen_size.x, vig), c)
	draw_rect(Rect2(0, screen_size.y - vig, screen_size.x, vig), c)
	draw_rect(Rect2(0, 0, vig, screen_size.y), c)
	draw_rect(Rect2(screen_size.x - vig, 0, vig, screen_size.y), c)
	var vig2: float = 80.0
	var c2: Color = Color(0, 0, 0, 0.25)
	draw_rect(Rect2(0, vig, screen_size.x, vig2), c2)
	draw_rect(Rect2(0, screen_size.y - vig - vig2, screen_size.x, vig2), c2)
	draw_rect(Rect2(vig, 0, vig2, screen_size.y), c2)
	draw_rect(Rect2(screen_size.x - vig - vig2, 0, vig2, screen_size.y), c2)

func draw_minimap() -> void:
	var mm_w: float = 200.0
	var mm_h: float = 110.0
	var mm_x: float = screen_size.x - mm_w - 20.0
	var mm_y: float = 130.0
	draw_rect(Rect2(mm_x, mm_y, mm_w, mm_h), Color(0.0, 0.0, 0.0, 0.75))
	draw_rect(Rect2(mm_x, mm_y, mm_w, mm_h), Color(1, 1, 1, 0.5), false, 1.5)
	var cw: float = mm_w / MAZE_COLS
	var ch: float = mm_h / MAZE_ROWS
	for cy in range(MAZE_ROWS):
		for cx in range(MAZE_COLS):
			var idx = cy * MAZE_COLS + cx
			var cell: Dictionary = maze_cells[idx]
			var x0 = mm_x + cx * cw
			var y0 = mm_y + cy * ch
			if cell.n and cy > 0:
				draw_line(Vector2(x0, y0), Vector2(x0 + cw, y0), Color(0.7, 0.7, 0.8), 1.0)
			if cell.w and cx > 0:
				draw_line(Vector2(x0, y0), Vector2(x0, y0 + ch), Color(0.7, 0.7, 0.8), 1.0)
			if cy == MAZE_ROWS - 1:
				draw_line(Vector2(x0, y0 + ch), Vector2(x0 + cw, y0 + ch), Color(0.7, 0.7, 0.8), 1.0)
			if cx == MAZE_COLS - 1:
				draw_line(Vector2(x0 + cw, y0), Vector2(x0 + cw, y0 + ch), Color(0.7, 0.7, 0.8), 1.0)
	for c in crates:
		if c.opened:
			continue
		var px: float = mm_x + (c.pos.x / screen_size.x) * mm_w
		var py: float = mm_y + (c.pos.y / screen_size.y) * mm_h
		var ccol: Color = Color(1.0, 0.85, 0.3)
		if c.get("type", "weapon") == "medkit":
			ccol = Color(0.3, 1.0, 0.4)
		draw_rect(Rect2(px - 3, py - 3, 6, 6), ccol)
	for sw in switches:
		var px: float = mm_x + (sw.pos.x / screen_size.x) * mm_w
		var py: float = mm_y + (sw.pos.y / screen_size.y) * mm_h
		var col: Color = Color(0.3, 1.0, 0.4) if sw.on else Color(1.0, 0.5, 0.05)
		draw_circle(Vector2(px, py), 3.0, col)
	var dx: float = mm_x + (door_pos.x / screen_size.x) * mm_w
	var dy: float = mm_y + (door_pos.y / screen_size.y) * mm_h
	var door_col: Color = Color(0.3, 1.0, 0.4) if door_open else Color(0.5, 0.5, 0.6)
	draw_rect(Rect2(dx - 4, dy - 4, 8, 8), door_col)
	for z in zombies:
		if not zombie_visible.get(z.uid, false):
			continue
		var zx: float = mm_x + (z.pos.x / screen_size.x) * mm_w
		var zy: float = mm_y + (z.pos.y / screen_size.y) * mm_h
		var zcol: Color = Color(1.0, 0.3, 0.3)
		if z.get("is_boss", false):
			zcol = Color(0.9, 0.2, 1.0)
		elif z.get("is_mini_boss", false):
			zcol = Color(1.0, 0.4, 0.8)
		draw_circle(Vector2(zx, zy), 2.5, zcol)
	var px: float = mm_x + (player_pos.x / screen_size.x) * mm_w
	var py: float = mm_y + (player_pos.y / screen_size.y) * mm_h
	draw_circle(Vector2(px, py), 3.5, Color(0.3, 0.6, 1.0))
	draw_circle(Vector2(px, py), 2.0, Color(1.0, 1.0, 1.0))

func draw_world() -> void:
	draw_floor()
	draw_floor_details()
	draw_player_light()
	for bp in blood_pool:
		var c = Color(0.4, 0.04, 0.04, bp.a)
		draw_circle(bp.pos, bp.r, c)
		draw_circle(bp.pos + Vector2(-bp.r * 0.2, -bp.r * 0.2), bp.r * 0.8, Color(0.55, 0.06, 0.06, bp.a))
		draw_circle(bp.pos + Vector2(bp.r * 0.3, bp.r * 0.2), bp.r * 0.5, Color(0.3, 0.02, 0.02, bp.a))
	draw_dust()
	draw_wall_shadows()
	for w in wall_rects:
		draw_wall(w)
	draw_wall_blood()
	draw_door()
	for sw in switches:
		draw_switch(sw)
	for c in crates:
		if c.get("type", "weapon") == "medkit":
			draw_medkit(c)
		else:
			draw_crate(c)
	draw_shells()
	draw_smoke()
	# Огненный след
	for ft in fire_trails:
		var alpha: float = ft.life / ft.max_life
		draw_circle(ft.pos, ft.radius, Color(1.0, 0.55, 0.15, alpha * 0.7))
		draw_circle(ft.pos, ft.radius * 0.6, Color(1.0, 0.85, 0.4, alpha * 0.85))
	for p in particles:
		var c = p.color
		c.a = p.life / p.max_life
		draw_circle(p.pos, p.radius, c)
	for b in bullets:
		if b.get("enemy", false):
			draw_circle(b.pos, 11.0, Color(0.7, 0.2, 1.0, 0.4))
			draw_circle(b.pos, 7.0, Color(0.9, 0.3, 1.0))
			draw_circle(b.pos, 3.0, Color(1.0, 0.7, 1.0))
		elif b.get("explosive", false):
			draw_circle(b.pos, 14.0, Color(1.0, 0.4, 0.1, 0.5))
			draw_circle(b.pos, 9.0, Color(1.0, 0.7, 0.3))
			draw_circle(b.pos, 5.0, Color(1.0, 1.0, 0.8))
		else:
			var dir: Vector2 = b.vel.normalized()
			var tail: Vector2 = b.pos - dir * 22.0
			draw_line(tail, b.pos, Color(1.0, 0.85, 0.3, 0.5), 7.0)
			draw_line(tail, b.pos, Color(1.0, 0.95, 0.5), 3.0)
			draw_circle(b.pos, 5.0, Color(1.0, 1.0, 0.9))
	for r in explosion_rings:
		var alpha: float = r.life / r.max_life
		draw_arc(r.pos, r.radius, 0, TAU, 32, Color(1.0, 0.75, 0.25, alpha), 6.0)
		draw_arc(r.pos, r.radius * 0.75, 0, TAU, 32, Color(1.0, 0.9, 0.5, alpha * 0.7), 4.0)
		draw_arc(r.pos, r.radius * 0.5, 0, TAU, 32, Color(1.0, 1.0, 0.9, alpha * 0.5), 3.0)
	for z in zombies:
		draw_zombie(z)
	draw_player()
	if font != null:
		for t in damage_texts:
			var c = t.color
			c.a = t.life / t.max_life
			draw_string(font, t.pos - Vector2(20, 0), t.text, HORIZONTAL_ALIGNMENT_CENTER, 40, 20, c)
	var nd := 1e20
	var np := player_pos
	var found := false
	for z in zombies:
		if not zombie_visible.get(z.uid, false):
			continue
		var d: float = player_pos.distance_to(z.pos)
		if d < nd:
			nd = d
			np = z.pos
			found = true
	if found:
		var dir: Vector2 = (np - player_pos).normalized()
		draw_arc(player_pos + dir * (PLAYER_RADIUS + 35.0), 8.0, -0.6, 0.6, 8, Color(1, 0.9, 0.3, 0.7), 2.5)
		draw_arc(player_pos + dir * (PLAYER_RADIUS + 35.0), 8.0, PI - 0.6, PI + 0.6, 8, Color(1, 0.9, 0.3, 0.7), 2.5)

func draw_floor() -> void:
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.06, 0.05, 0.08))
	var tile := 80.0
	for tx in range(0, int(screen_size.x / tile) + 1):
		for ty in range(0, int(screen_size.y / tile) + 1):
			var alt := (tx + ty) % 2 == 0
			var col = Color(0.10, 0.09, 0.13) if alt else Color(0.07, 0.06, 0.10)
			draw_rect(Rect2(tx * tile, ty * tile, tile - 2, tile - 2), col)
			draw_rect(Rect2(tx * tile, ty * tile + tile - 2, tile, 2), Color(0.03, 0.02, 0.04))
			draw_rect(Rect2(tx * tile + tile - 2, ty * tile, 2, tile), Color(0.03, 0.02, 0.04))
			draw_rect(Rect2(tx * tile + 4, ty * tile + 4, 16, 3), Color(0.14, 0.13, 0.17))
			draw_rect(Rect2(tx * tile + 4, ty * tile + 4, 3, 10), Color(0.14, 0.13, 0.17))

func draw_floor_details() -> void:
	for d in floor_details:
		var pos: Vector2 = d.pos
		var s: float = d.size
		match d.type:
			0:
				draw_line(pos, pos + Vector2(15 * s, 8 * s), Color(0.03, 0.02, 0.04), 1.5)
				draw_line(pos + Vector2(15 * s, 8 * s), pos + Vector2(22 * s, 6 * s), Color(0.03, 0.02, 0.04), 1.5)
			1:
				draw_rect(Rect2(pos.x - 8 * s, pos.y - 8 * s, 16 * s, 16 * s), Color(0.04, 0.03, 0.05))
				for k in 3:
					draw_line(
						Vector2(pos.x - 6 * s, pos.y - 4 * s + k * 4 * s),
						Vector2(pos.x + 6 * s, pos.y - 4 * s + k * 4 * s),
						Color(0.15, 0.13, 0.18), 1.5
					)
			2:
				draw_circle(pos, 4 * s, Color(0.35, 0.05, 0.05, 0.5))

func draw_player_light() -> void:
	var g := 200.0
	draw_circle(player_pos, g, Color(1.0, 0.85, 0.5, 0.04))
	draw_circle(player_pos, g * 0.75, Color(1.0, 0.85, 0.5, 0.07))
	draw_circle(player_pos, g * 0.5, Color(1.0, 0.85, 0.5, 0.11))
	draw_circle(player_pos, g * 0.3, Color(1.0, 0.9, 0.6, 0.16))
	for sw in switches:
		var col: Color = Color(0.2, 1.0, 0.4) if sw.on else Color(1.0, 0.5, 0.05)
		draw_circle(sw.pos, 60.0, Color(col.r, col.g, col.b, 0.12))
		draw_circle(sw.pos, 40.0, Color(col.r, col.g, col.b, 0.20))
	if door_open:
		draw_circle(door_pos, 80.0, Color(0.3, 1.0, 0.4, 0.15))
		draw_circle(door_pos, 50.0, Color(0.3, 1.0, 0.4, 0.25))

func draw_wall_shadows() -> void:
	for w in wall_rects:
		draw_rect(Rect2(w.position.x + 6, w.position.y + 6, w.size.x, w.size.y), Color(0, 0, 0, 0.35))

func draw_wall(w: Rect2) -> void:
	draw_rect(w, Color(0.28, 0.25, 0.34))
	var mortar_col = Color(0.18, 0.15, 0.22, 0.85)
	var y = w.position.y + 12.0
	while y < w.position.y + w.size.y - 4:
		draw_rect(Rect2(w.position.x + 3, y, w.size.x - 6, 1), mortar_col)
		y += 12.0
	var row = 0
	var cy = w.position.y
	while cy < w.position.y + w.size.y - 4:
		var offset = 20.0 if row % 2 == 0 else 0.0
		var x = w.position.x + offset + 20.0
		while x < w.position.x + w.size.x - 4:
			draw_rect(Rect2(x, cy + 4, 1, 8), mortar_col)
			x += 40.0
		cy += 12.0
		row += 1
	draw_rect(Rect2(w.position.x, w.position.y, w.size.x, 4), Color(0.5, 0.45, 0.6))
	draw_rect(Rect2(w.position.x, w.position.y + w.size.y - 4, w.size.x, 4), Color(0.15, 0.12, 0.2))
	draw_rect(Rect2(w.position.x, w.position.y, 4, w.size.y), Color(0.42, 0.37, 0.52))
	draw_rect(Rect2(w.position.x + w.size.x - 4, w.position.y, 4, w.size.y), Color(0.18, 0.15, 0.25))

func draw_wall_blood() -> void:
	for wb in wall_blood:
		var pos: Vector2 = wb.pos
		var r: float = wb.r
		var a: float = wb.a
		draw_circle(pos, r, Color(0.35, 0.02, 0.02, a))
		draw_circle(pos + Vector2(-r * 0.3, -r * 0.3), r * 0.6, Color(0.55, 0.05, 0.05, a * 0.8))
		draw_line(pos + Vector2(0, r * 0.3), pos + Vector2(0, r * 1.8), Color(0.35, 0.02, 0.02, a * 0.7), 3.0)
		draw_circle(pos + Vector2(0, r * 1.9), r * 0.25, Color(0.35, 0.02, 0.02, a * 0.7))

func draw_door() -> void:
	if door_open:
		draw_circle(door_pos + Vector2(4, 8), 42.0, Color(0, 0, 0, 0.5))
		draw_circle(door_pos, 50.0, Color(0.15, 0.5, 0.2, 0.3))
		draw_circle(door_pos, 36.0, Color(0.15, 0.5, 0.2))
		draw_circle(door_pos + Vector2(-8, -8), 24.0, Color(0.3, 1.0, 0.4))
		draw_circle(door_pos + Vector2(-8, -8), 12.0, Color(0.5, 1.0, 0.6))
	else:
		draw_circle(door_pos + Vector2(4, 8), 42.0, Color(0, 0, 0, 0.5))
		draw_circle(door_pos, 50.0, Color(0.3, 0.3, 0.4, 0.3))
		draw_circle(door_pos, 36.0, Color(0.25, 0.25, 0.35))
		draw_circle(door_pos + Vector2(-8, -8), 24.0, Color(0.4, 0.4, 0.5))
		draw_circle(door_pos + Vector2(-8, -8), 12.0, Color(0.55, 0.55, 0.65))
	if font != null:
		draw_string(font, door_pos - Vector2(22, -6), "EXIT", HORIZONTAL_ALIGNMENT_CENTER, 44, 16, Color.WHITE)

func draw_switch(sw: Dictionary) -> void:
	var col = Color(0.2, 1.0, 0.4) if sw.on else Color(1.0, 0.5, 0.05)
	var pulse_size: float = 26.0 + sin(switch_pulse + sw.pos.x) * 2.0
	draw_circle(sw.pos, pulse_size * 2.0, Color(col.r, col.g, col.b, 0.1))
	draw_circle(sw.pos, pulse_size * 1.5, Color(col.r, col.g, col.b, 0.18))
	draw_circle(sw.pos + Vector2(3, 6), pulse_size, Color(0, 0, 0, 0.4))
	draw_circle(sw.pos, pulse_size, col.darkened(0.5))
	draw_circle(sw.pos + Vector2(-4, -4), pulse_size * 0.7, col)
	draw_circle(sw.pos + Vector2(-4, -4), 10.0, Color(1, 1, 1, 0.7))

func draw_dust() -> void:
	for d in dust:
		var alpha = minf(1.0, d.life / d.max_life) * 0.35
		draw_circle(d.pos, d.radius, Color(0.7, 0.65, 0.5, alpha))

func draw_shells() -> void:
	for s in shells:
		var alpha = minf(1.0, s.life / s.max_life * 2.0)
		draw_set_transform(s.pos, s.rot, Vector2.ONE)
		draw_rect(Rect2(-4, -2, 8, 4), Color(0.85, 0.75, 0.35, alpha))
		draw_rect(Rect2(-4, -2, 8, 1), Color(1.0, 0.9, 0.5, alpha))
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func draw_smoke() -> void:
	for s in smoke_puffs:
		var alpha = (s.life / s.max_life) * 0.4
		draw_circle(s.pos, s.radius, Color(0.65, 0.65, 0.7, alpha))

func draw_medkit(c: Dictionary) -> void:
	if c.opened:
		var pos: Vector2 = c.pos
		draw_circle(pos + Vector2(3, 8), 20.0, Color(0, 0, 0, 0.3))
		draw_rect(Rect2(pos.x - 22, pos.y - 22, 44, 44), Color(0.4, 0.4, 0.4))
		return
	var pos: Vector2 = c.pos
	var size = 44.0
	draw_set_transform(pos + Vector2(3, 8), 0, Vector2(1, 0.5))
	draw_circle(Vector2.ZERO, size * 0.6, Color(0, 0, 0, 0.4))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	draw_circle(pos, 42.0, Color(0.3, 1.0, 0.4, 0.15))
	draw_circle(pos, 30.0, Color(0.3, 1.0, 0.4, 0.25))
	draw_rect(Rect2(pos.x - size / 2, pos.y - size / 2, size, size), Color(0.95, 0.95, 0.95))
	draw_rect(Rect2(pos.x - size / 2, pos.y - size / 2 + 3, size - 6, 6), Color(1.0, 1.0, 1.0))
	draw_rect(Rect2(pos.x - size / 2, pos.y - size / 2, size, size), Color(0.5, 0.5, 0.5), false, 3.0)
	draw_rect(Rect2(pos.x - size / 2, pos.y + size / 2 - 4, size, 4), Color(0.3, 0.3, 0.3))
	draw_rect(Rect2(pos.x - 4, pos.y - 14, 8, 28), Color(0.15, 0.7, 0.25))
	draw_rect(Rect2(pos.x - 14, pos.y - 4, 28, 8), Color(0.15, 0.7, 0.25))

func draw_crate(c: Dictionary) -> void:
	var pos: Vector2 = c.pos
	var size = 44.0
	draw_set_transform(pos + Vector2(3, 8), 0, Vector2(1, 0.5))
	draw_circle(Vector2.ZERO, size * 0.6, Color(0, 0, 0, 0.4))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	draw_rect(Rect2(pos.x - size / 2, pos.y - size / 2, size, size), Color(0.5, 0.3, 0.15))
	draw_rect(Rect2(pos.x - size / 2, pos.y - size / 2 + 3, size - 6, 6), Color(0.7, 0.45, 0.22))
	draw_rect(Rect2(pos.x - size / 2, pos.y - size / 2, size, size), Color(0.75, 0.5, 0.25), false, 3.0)
	draw_rect(Rect2(pos.x - size / 2, pos.y + size / 2 - 4, size, 4), Color(0.3, 0.18, 0.08))
	if c.opened:
		draw_rect(Rect2(pos.x - size / 2 + 6, pos.y - size / 2 - 10, size - 12, 12), Color(0.6, 0.35, 0.18))
		draw_circle(pos, 16.0, Color(1.0, 0.85, 0.3, 0.5))
		draw_circle(pos, 10.0, Color(1.0, 0.9, 0.5, 0.8))
	else:
		draw_line(pos + Vector2(-size / 2 + 4, pos.y), pos + Vector2(size / 2 - 4, pos.y), Color(0.4, 0.25, 0.1), 2.0)
		draw_rect(Rect2(pos.x - 8, pos.y - 6, 16, 12), Color(1.0, 0.85, 0.3))
		if font != null:
			draw_string(font, pos - Vector2(6, -size / 2 - 8), "?", HORIZONTAL_ALIGNMENT_CENTER, 12, 18, Color(1.0, 0.9, 0.3))

func draw_zombie(z: Dictionary) -> void:
	if not zombie_visible.get(z.uid, false):
		return
	var r: float = z.radius
	var pos: Vector2 = z.pos
	var bob = sin(z.walk_phase * 2.0) * 3.0
	var size: float = r * 3.2
	var frames: Array = tex_walker_frames
	match z.type:
		0: frames = tex_walker_frames
		1: frames = tex_runner_frames
		2: frames = tex_brute_frames
		3: frames = tex_boss_frames
	draw_set_transform(pos + Vector2(4, r * 0.6), 0, Vector2(1, 0.5))
	draw_circle(Vector2.ZERO, r * 1.15, Color(0, 0, 0, 0.55))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if z.get("is_boss", false):
		draw_circle(pos, r * 1.9, Color(0.6, 0.15, 0.8, 0.12))
		draw_circle(pos, r * 1.5, Color(0.7, 0.2, 0.9, 0.22))
		draw_circle(pos, r * 1.2, Color(0.8, 0.3, 1.0, 0.28))
	elif z.get("is_mini_boss", false):
		draw_circle(pos, r * 1.6, Color(0.8, 0.2, 0.8, 0.15))
		draw_circle(pos, r * 1.3, Color(0.9, 0.3, 0.9, 0.25))
	var frame_idx: int = int(z.walk_phase * 2.0) % 2
	if frames.size() > frame_idx and frames[frame_idx] != null:
		var tint = Color(1, 1, 1, 1)
		if z.hit_flash > 0.0:
			tint = Color(1.8, 1.8, 1.8, 1.0)
		draw_set_transform(pos + Vector2(0, bob), z.angle + PI / 2.0, Vector2.ONE)
		draw_texture_rect(frames[frame_idx], Rect2(-size / 2.0, -size / 2.0, size, size), false, tint)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if z.hp < z.max_hp and not z.get("is_boss", false):
		var hp_pct = clampf(z.hp / z.max_hp, 0.0, 1.0)
		var bar_pos = pos + Vector2(-r * 1.1, -r * 1.1 - 32.0)
		draw_rect(Rect2(bar_pos, Vector2(r * 2.2, 7.0)), Color(0.2, 0.0, 0.0))
		draw_rect(Rect2(bar_pos, Vector2(r * 2.2 * hp_pct, 7.0)), Color(0.9, 0.2, 0.2))
		draw_rect(Rect2(bar_pos, Vector2(r * 2.2, 7.0)), Color(0, 0, 0, 0.6), false, 1.5)

func draw_player() -> void:
	var bob = (sin(player_walk_phase * 2.0) * 3.0) if player_moving else 0.0
	var r: float = PLAYER_RADIUS
	var size: float = r * 3.2
	draw_set_transform(player_pos + Vector2(4, r * 0.6), 0, Vector2(1, 0.5))
	draw_circle(Vector2.ZERO, r * 1.15, Color(0, 0, 0, 0.55))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var frame_idx: int = 0
	if player_moving:
		frame_idx = int(player_walk_phase * 2.0) % 2
	if tex_player_frames.size() > frame_idx and tex_player_frames[frame_idx] != null:
		var tint = Color(1, 1, 1, 1)
		if damage_cooldown > 0.5:
			tint = Color(1.5, 0.7, 0.7, 1.0)
		draw_set_transform(player_pos + Vector2(0, bob), player_angle + PI / 2.0, Vector2.ONE)
		draw_texture_rect(tex_player_frames[frame_idx], Rect2(-size / 2.0, -size / 2.0, size, size), false, tint)
		draw_rect(Rect2(-5, -size * 0.95, 10, size * 0.65), Color(0.2, 0.2, 0.25))
		draw_rect(Rect2(-5, -size * 0.95, 10, 7), Color(0.4, 0.4, 0.45))
		draw_rect(Rect2(-2, -size * 1.05, 4, 6), Color(0.1, 0.1, 0.15))
		if muzzle_flash_timer > 0.0:
			var fl = muzzle_flash_timer / 0.07
			draw_circle(Vector2(0, -size * 1.1), 34.0 * fl, Color(1.0, 0.65, 0.2, 0.35 * fl))
			draw_circle(Vector2(0, -size * 1.1), 20.0 * fl, Color(1.0, 0.9, 0.3, 0.75 * fl))
			draw_circle(Vector2(0, -size * 1.1), 10.0 * fl, Color(1.0, 1.0, 0.85, 1.0 * fl))
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func draw_ui() -> void:
	if font == null:
		return
	var hp_pct = player_hp / player_max_hp
	var hp_col = Color(0.3, 1.0, 0.3) if hp_pct > 0.5 else (Color(1.0, 0.8, 0.2) if hp_pct > 0.25 else Color(1.0, 0.3, 0.3))
	var bar_w = 320.0
	var bar_h = 26.0
	draw_rect(Rect2(20, 20, bar_w, bar_h), Color(0.15, 0, 0))
	draw_rect(Rect2(20, 20, bar_w * hp_pct, bar_h), hp_col)
	draw_rect(Rect2(20, 20, bar_w, bar_h), Color.WHITE, false, 2.0)
	draw_string(font, Vector2(28, 40), "HP %d/%d" % [int(player_hp), int(player_max_hp)], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	draw_string(font, Vector2(22, 78), "LEVEL %d/%d" % [level, MAX_LEVELS], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.9, 0.9, 1.0))
	draw_string(font, Vector2(22, 102), "Kills: %d" % kills, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.9, 0.9, 0.4))
	draw_string(font, Vector2(22, 126), "Weapon: " + weapon_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.9, 0.3))
	var on_count = 0
	for sw in switches:
		if sw.on:
			on_count += 1
	draw_string(font, Vector2(screen_size.x - 260, 36), "Switches %d/3" % on_count, HORIZONTAL_ALIGNMENT_RIGHT, 240, 16, Color.WHITE)
	var visible_count = 0
	for z in zombies:
		if zombie_visible.get(z.uid, false):
			visible_count += 1
	draw_string(font, Vector2(screen_size.x - 260, 62), "Visible: %d / %d" % [visible_count, zombies.size()], HORIZONTAL_ALIGNMENT_RIGHT, 240, 16, Color(0.9, 0.5, 0.5))
	var obj = "Find 3 switches, 3 crates, 2 medkits. Reach EXIT"
	if door_open:
		obj = "EXIT is open! Run to the top"
	draw_string(font, Vector2(0, screen_size.y - 20), obj, HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 16, Color(0.85, 0.85, 0.9))
	if pickup_message != "" and pickup_message_timer > 0.0:
		var alpha = minf(1.0, pickup_message_timer)
		draw_rect(Rect2(screen_size.x / 2.0 - 220, 130, 440, 50), Color(0, 0, 0, 0.7))
		draw_string(font, Vector2(0, 165), pickup_message, HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 26, Color(1.0, 0.9, 0.3, alpha))
	if boss_message != "" and boss_message_timer > 0.0:
		var alpha = minf(1.0, boss_message_timer)
		draw_rect(Rect2(screen_size.x / 2.0 - 260, 200, 520, 60), Color(0.3, 0.0, 0.3, 0.8))
		draw_string(font, Vector2(0, 240), boss_message, HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 30, Color(1.0, 0.4, 0.6, alpha))
	if joy_active:
		draw_circle(joy_base, JOY_MAX_DIST, Color(1, 1, 1, 0.1))
		draw_circle(joy_base, JOY_MAX_DIST, Color(1, 1, 1, 0.4), false, 2.0)
		draw_circle(joy_base + joy_dir * JOY_MAX_DIST, 24.0, Color(1, 1, 1, 0.6))
	else:
		draw_arc(Vector2(140, screen_size.y - 140), 80.0, 0, TAU, 32, Color(1, 1, 1, 0.15), 2.0)
	var fire_center = Vector2(screen_size.x - 140, screen_size.y - 140)
	var fire_col = Color(1, 0.35, 0.35, 0.75) if fire_active else Color(1, 0.35, 0.35, 0.28)
	draw_circle(fire_center, 80.0, fire_col)
	draw_circle(fire_center, 80.0, Color(1, 0.5, 0.5, 0.5), false, 2.0)
	draw_string(font, fire_center + Vector2(-30, 8), "FIRE", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
	draw_string(font, Vector2(screen_size.x - 90, screen_size.y - 15), "v10.3", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 0, 0.7))

func draw_upgrade_screen() -> void:
	if font == null:
		return
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.05, 0.03, 0.09))
	draw_string(font, Vector2(0, screen_size.y * 0.13), "LEVEL %d COMPLETE" % level, HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 40, Color(0.4, 1.0, 0.5))
	draw_string(font, Vector2(0, screen_size.y * 0.19), "Choose your upgrade", HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 22, Color(0.85, 0.85, 0.9))
	var margin = screen_size.x * 0.15
	var gap = screen_size.x * 0.04
	var card_w = (screen_size.x - margin * 2.0 - gap * 2.0) / 3.0
	var card_h = screen_size.y * 0.5
	var start_x = margin
	var card_y = screen_size.y * 0.5 - card_h * 0.5 + 20.0
	for i in 3:
		var cx = start_x + i * (card_w + gap)
		var rect = Rect2(cx, card_y, card_w, card_h)
		var up: Dictionary = upgrade_options[i]
		draw_rect(rect, Color(0.2, 0.1, 0.3))
		draw_rect(rect, Color(0.6, 0.4, 1.0), false, 3.0)
		draw_string(font, Vector2(cx, card_y + 50), up.name, HORIZONTAL_ALIGNMENT_CENTER, card_w, 28, Color.WHITE)
		draw_line(Vector2(cx + 15, card_y + 70), Vector2(cx + card_w - 15, card_y + 70), Color(0.6, 0.4, 1.0), 2.0)
		draw_multiline_string(font, Vector2(cx + 16, card_y + 110), up.desc, HORIZONTAL_ALIGNMENT_LEFT, card_w - 32, 20, -1, Color(0.9, 0.9, 0.95))
	draw_string(font, Vector2(0, screen_size.y - 40), "Tap a card to choose", HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 18, Color(0.7, 0.7, 0.8))

func draw_overlay(title: String, title_col: Color, subtitle: String) -> void:
	if font == null:
		return
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0, 0, 0, 0.75))
	draw_string(font, Vector2(0, screen_size.y * 0.4), title, HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 60, title_col)
	draw_multiline_string(font, Vector2(0, screen_size.y * 0.5), subtitle, HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 22, -1, Color.WHITE)
	draw_string(font, Vector2(0, screen_size.y * 0.62), "Level: %d  Kills: %d" % [level, kills], HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 18, Color(0.8, 0.8, 0.9))
