extends Node2D

# ===== Game state =====
enum State { PLAYING, UPGRADE, GAMEOVER, VICTORY }
var state: State = State.PLAYING
var level: int = 1
const MAX_LEVELS: int = 6

# ===== Init =====
var _init_done: bool = false
var font: Font

# ===== Player =====
var player_pos: Vector2
var player_hp: float = 100.0
var player_max_hp: float = 100.0
var player_speed: float = 260.0
const PLAYER_RADIUS: float = 18.0
var damage_cooldown: float = 0.0
const DAMAGE_COOLDOWN_MAX: float = 0.7

# ===== Weapon =====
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

# ===== Entities =====
var bullets: Array = []
var zombies: Array = []
var particles: Array = []
var damage_texts: Array = []

# ===== Level =====
var switches: Array = []
var door_pos: Vector2
var door_open: bool = false
var spawn_timer: float = 0.5
var kills: int = 0
var switch_pulse: float = 0.0

# ===== Visual =====
var screen_shake: float = 0.0
var shake_offset: Vector2 = Vector2.ZERO
var screen_size: Vector2

# ===== Input =====
var joy_active: bool = false
var joy_id: int = -1
var joy_base: Vector2 = Vector2.ZERO
var joy_dir: Vector2 = Vector2.ZERO
var fire_active: bool = false
var fire_id: int = -1
const JOY_MAX_DIST: float = 60.0

# ===== Upgrade =====
var upgrade_options: Array = []

# ===== Init phase =====
func _ready() -> void:
	randomize()
	font = ThemeDB.fallback_font
	set_process(true)
	queue_redraw()
	get_tree().create_timer(0.5).timeout.connect(_force_init)

func _force_init() -> void:
	if not _init_done:
		screen_size = _get_screen_size()
		start_game()
		_init_done = true
		queue_redraw()

func _get_screen_size() -> Vector2:
	var win := get_window()
	if win != null:
		var ws := win.size
		if ws.x > 1 and ws.y > 1:
			return Vector2(ws)
	var vp := get_viewport_rect().size
	if vp.x > 1 and vp.y > 1:
		return vp
	var ds := DisplayServer.window_get_size()
	if ds.x > 1 and ds.y > 1:
		return Vector2(ds)
	return Vector2(1080, 1920)

func _process(delta: float) -> void:
	if not _init_done:
		var vp := _get_screen_size()
		if vp.x < 1.0 or vp.y < 1.0:
			queue_redraw()
			return
		screen_size = vp
		start_game()
		_init_done = true
		queue_redraw()
		return

	if state == State.PLAYING:
		update_playing(delta)
	update_particles(delta)
	update_damage_texts(delta)

	if screen_shake > 0.0:
		screen_shake = maxf(0.0, screen_shake - delta * 30.0)
		shake_offset = Vector2(randf_range(-screen_shake, screen_shake), randf_range(-screen_shake, screen_shake))
	else:
		shake_offset = Vector2.ZERO
	switch_pulse += delta * 4.0
	queue_redraw()

func start_game() -> void:
	level = 1
	kills = 0
	player_hp = 100.0
	player_max_hp = 100.0
	player_speed = 260.0
	damage_mult = 1.0
	fire_rate_mult = 1.0
	speed_mult = 1.0
	pierce = 0
	current_weapon = WeaponType.PISTOL
	setup_weapon(current_weapon)
	bullets.clear()
	zombies.clear()
	particles.clear()
	damage_texts.clear()
	joy_active = false
	joy_id = -1
	joy_dir = Vector2.ZERO
	fire_active = false
	fire_id = -1
	setup_level()
	state = State.PLAYING

func setup_level() -> void:
	player_pos = screen_size / 2.0
	damage_cooldown = 0.0
	fire_cooldown = 0.0
	door_open = false
	spawn_timer = 0.6
	door_pos = Vector2(screen_size.x / 2.0 - 50.0, 80.0)
	switches.clear()
	for i in 3:
		var pos := Vector2.ZERO
		for attempt in 50:
			pos = Vector2(
				randf_range(80.0, screen_size.x - 80.0),
				randf_range(200.0, screen_size.y - 140.0)
			)
			if pos.distance_to(player_pos) < 200.0:
				continue
			var ok := true
			for s in switches:
				if pos.distance_to(s.pos) < 140.0:
					ok = false
					break
			if ok:
				break
		switches.append({"pos": pos, "on": false})

func setup_weapon(w: WeaponType) -> void:
	current_weapon = w
	match w:
		WeaponType.PISTOL:
			weapon_name = "Pistol"; base_damage = 22.0; base_fire_rate = 0.35
			pellets = 1; spread = 0.0; pierce = 0; explosive = false
		WeaponType.SMG:
			weapon_name = "SMG"; base_damage = 12.0; base_fire_rate = 0.09
			pellets = 1; spread = 0.06; pierce = 0; explosive = false
		WeaponType.SHOTGUN:
			weapon_name = "Shotgun"; base_damage = 14.0; base_fire_rate = 0.65
			pellets = 7; spread = 0.45; pierce = 0; explosive = false
		WeaponType.RIFLE:
			weapon_name = "Rifle"; base_damage = 65.0; base_fire_rate = 0.75
			pellets = 1; spread = 0.0; pierce = 3; explosive = false
		WeaponType.ROCKET:
			weapon_name = "Rocket"; base_damage = 35.0; base_fire_rate = 1.0
			pellets = 1; spread = 0.0; pierce = 0; explosive = true
			explode_radius = 90.0; explode_damage = 70.0

func level_config() -> Dictionary:
	match level:
		1: return {"spawn_interval": 1.8, "walker_pct": 90, "runner_pct": 10, "brute_pct": 0, "hp_mult": 1.0, "speed_mult": 1.0}
		2: return {"spawn_interval": 1.5, "walker_pct": 60, "runner_pct": 35, "brute_pct": 5, "hp_mult": 1.15, "speed_mult": 1.08}
		3: return {"spawn_interval": 1.3, "walker_pct": 45, "runner_pct": 40, "brute_pct": 15, "hp_mult": 1.35, "speed_mult": 1.15}
		4: return {"spawn_interval": 1.1, "walker_pct": 35, "runner_pct": 40, "brute_pct": 25, "hp_mult": 1.55, "speed_mult": 1.22}
		5: return {"spawn_interval": 0.9, "walker_pct": 25, "runner_pct": 40, "brute_pct": 35, "hp_mult": 1.85, "speed_mult": 1.3}
		6: return {"spawn_interval": 0.7, "walker_pct": 20, "runner_pct": 30, "brute_pct": 50, "hp_mult": 2.2, "speed_mult": 1.4}
	return {"spawn_interval": 1.5, "walker_pct": 50, "runner_pct": 30, "brute_pct": 20, "hp_mult": 1.0, "speed_mult": 1.0}

func update_playing(delta: float) -> void:
	player_pos += joy_dir * player_speed * speed_mult * delta
	player_pos.x = clampf(player_pos.x, PLAYER_RADIUS, screen_size.x - PLAYER_RADIUS)
	player_pos.y = clampf(player_pos.y, PLAYER_RADIUS, screen_size.y - PLAYER_RADIUS)

	if damage_cooldown > 0.0:
		damage_cooldown -= delta
	if fire_cooldown > 0.0:
		fire_cooldown -= delta

	if fire_active and fire_cooldown <= 0.0 and not zombies.is_empty():
		shoot()

	update_bullets(delta)
	update_zombies(delta)

	var cfg := level_config()
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_timer = cfg.spawn_interval
		spawn_zombie()

	for s in switches:
		if not s.on and player_pos.distance_to(s.pos) < 22.0 + PLAYER_RADIUS:
			s.on = true
			emit_particles(s.pos, Color(0.3, 1.0, 0.4), 10, 150.0)

	if not door_open:
		var all_on := true
		for s in switches:
			if not s.on:
				all_on = false
				break
		if all_on:
			door_open = true
	elif player_pos.distance_to(door_pos + Vector2(50, 15)) < 60.0:
		complete_level()

func shoot() -> void:
	var nearest_idx := -1
	var nearest_dist := 1e20
	for i in zombies.size():
		var d: float = player_pos.distance_to(zombies[i].pos)
		if d < nearest_dist:
			nearest_dist = d
			nearest_idx = i
	if nearest_idx < 0:
		return
	var base_dir: Vector2 = (zombies[nearest_idx].pos - player_pos).normalized()

	for i in pellets:
		var dir := base_dir
		if spread > 0.0:
			dir = base_dir.rotated(randf_range(-spread, spread) if pellets == 1 else randf_range(-spread / 2.0, spread / 2.0))
		bullets.append({
			"pos": player_pos + dir * (PLAYER_RADIUS + 6.0),
			"vel": dir * bullet_speed,
			"damage": base_damage * damage_mult,
			"pierce": pierce,
			"hit": [],
			"explosive": explosive,
			"explode_radius": explode_radius,
			"explode_damage": explode_damage * damage_mult,
			"life": 2.0
		})

	fire_cooldown = base_fire_rate / fire_rate_mult

	for i in 5:
		particles.append({
			"pos": player_pos + base_dir * (PLAYER_RADIUS + 12.0),
			"vel": base_dir.rotated(randf_range(-0.6, 0.6)) * randf_range(150, 300),
			"life": 0.15, "max_life": 0.15, "color": Color(1.0, 0.85, 0.3), "radius": randf_range(2.0, 4.0)
		})

func update_bullets(delta: float) -> void:
	var bullets_to_remove := []
	for i in range(bullets.size()):
		var b: Dictionary = bullets[i]
		b.pos += b.vel * delta
		b.life -= delta
		if b.life <= 0.0 or b.pos.x < -50 or b.pos.x > screen_size.x + 50 or b.pos.y < -50 or b.pos.y > screen_size.y + 50:
			bullets_to_remove.append(i)
			continue
		var hit_list := []
		var should_die := false
		for j in range(zombies.size()):
			var z: Dictionary = zombies[j]
			if b.hit.has(z.uid):
				continue
			if b.pos.distance_to(z.pos) < z.radius + 5.0:
				b.hit.append(z.uid)
				hit_list.append(z)
				b.pierce -= 1
				if b.pierce < 0 or b.explosive:
					should_die = true
					break
		for z in hit_list:
			damage_zombie(z, b.damage, b.pos)
		if b.explosive and hit_list.size() > 0:
			do_explosion(b.pos, b.explode_radius, b.explode_damage)
		if should_die:
			bullets_to_remove.append(i)
	for i in range(bullets_to_remove.size() - 1, -1, -1):
		bullets.remove_at(bullets_to_remove[i])

func damage_zombie(z: Dictionary, dmg: float, hit_pos: Vector2) -> void:
	z.hp -= dmg
	z.hit_flash = 0.15
	emit_particles(hit_pos, z.color, 5, 180.0)
	damage_texts.append({"pos": hit_pos, "text": str(int(dmg)), "life": 0.6, "max_life": 0.6, "color": Color(1, 0.9, 0.3)})
	if z.hp <= 0.0:
		emit_particles(z.pos, z.color, 14, 220.0)
		zombies.erase(z)
		kills += 1
		screen_shake = maxf(screen_shake, 3.0)

func do_explosion(pos: Vector2, radius: float, dmg: float) -> void:
	var targets := []
	for z in zombies:
		if z.pos.distance_to(pos) < radius:
			targets.append(z)
	for z in targets:
		damage_zombie(z, dmg, z.pos)
	for i in 24:
		particles.append({
			"pos": pos,
			"vel": Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized() * randf_range(200, 450),
			"life": 0.4, "max_life": 0.4, "color": Color(1.0, 0.55, 0.15), "radius": randf_range(3.0, 7.0)
		})
	screen_shake = 15.0

func update_zombies(delta: float) -> void:
	for i in range(zombies.size() - 1, -1, -1):
		var z: Dictionary = zombies[i]
		z.wobble += delta * 6.0
		if z.hit_flash > 0.0:
			z.hit_flash -= delta
		var dir: Vector2 = (player_pos - z.pos).normalized()
		var wobble_offset := Vector2(sin(z.wobble) * 0.18, cos(z.wobble * 0.7) * 0.18)
		z.pos += (dir + wobble_offset) * z.speed * delta
		for j in range(zombies.size()):
			if i == j:
				continue
			var other: Dictionary = zombies[j]
			var d: float = z.pos.distance_to(other.pos)
			var min_d: float = z.radius + other.radius
			if d < min_d and d > 0.01:
				z.pos += (z.pos - other.pos) / d * (min_d - d) * 0.6
		if z.pos.distance_to(player_pos) < z.radius + PLAYER_RADIUS:
			if damage_cooldown <= 0.0:
				player_hp -= z.damage
				damage_cooldown = DAMAGE_COOLDOWN_MAX
				screen_shake = 12.0
				emit_particles(player_pos, Color(0.9, 0.15, 0.15), 8, 200.0)
				if player_hp <= 0.0:
					player_hp = 0.0
					state = State.GAMEOVER
					joy_active = false
					fire_active = false

func spawn_zombie() -> void:
	var cfg := level_config()
	var roll := randi() % 100
	var ztype := 0
	if roll < cfg.walker_pct:
		ztype = 0
	elif roll < cfg.walker_pct + cfg.runner_pct:
		ztype = 1
	else:
		ztype = 2
	var side := randi() % 4
	var pos: Vector2
	match side:
		0: pos = Vector2(randf() * screen_size.x, -30.0)
		1: pos = Vector2(screen_size.x + 30.0, randf() * screen_size.y)
		2: pos = Vector2(randf() * screen_size.x, screen_size.y + 30.0)
		3: pos = Vector2(-30.0, randf() * screen_size.y)
	var hp: float
	var spd: float
	var rad: float
	var dmg: float
	var col: Color
	match ztype:
		0:
			hp = 35.0 * cfg.hp_mult; spd = 80.0 * cfg.speed_mult; rad = 14.0
			dmg = 10.0; col = Color(0.55, 0.13, 0.13)
		1:
			hp = 22.0 * cfg.hp_mult; spd = 195.0 * cfg.speed_mult; rad = 11.0
			dmg = 8.0; col = Color(0.9, 0.2, 0.25)
		2:
			hp = 130.0 * cfg.hp_mult; spd = 65.0 * cfg.speed_mult; rad = 23.0
			dmg = 24.0; col = Color(0.35, 0.1, 0.4)
	zombie_uid_counter += 1
	zombies.append({
		"uid": zombie_uid_counter, "type": ztype,
		"pos": pos, "hp": hp, "max_hp": hp, "speed": spd,
		"radius": rad, "damage": dmg, "color": col,
		"hit_flash": 0.0, "wobble": randf() * TAU
	})

func emit_particles(pos: Vector2, color: Color, count: int, max_speed: float) -> void:
	for i in count:
		particles.append({
			"pos": pos,
			"vel": Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized() * randf_range(60.0, max_speed),
			"life": 0.5, "max_life": 0.5, "color": color, "radius": randf_range(2.0, 5.0)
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
	else:
		state = State.UPGRADE
		generate_upgrades()
		joy_active = false
		fire_active = false
		joy_dir = Vector2.ZERO
		player_hp = minf(player_hp + 25.0, player_max_hp)

func generate_upgrades() -> void:
	var pool := []
	pool.append({"name": "DAMAGE", "desc": "+25% damage", "type": "damage", "value": 0.25})
	pool.append({"name": "FIRE RATE", "desc": "+20% fire rate", "type": "fire_rate", "value": 0.20})
	pool.append({"name": "MAX HP", "desc": "+30 max HP and heal", "type": "max_hp", "value": 30.0})
	pool.append({"name": "SPEED", "desc": "+15% move speed", "type": "speed", "value": 0.15})
	pool.append({"name": "PIERCE", "desc": "Bullets pierce +1 enemy", "type": "pierce", "value": 1})
	if current_weapon != WeaponType.SMG:
		pool.append({"name": "SMG", "desc": "Rapid fire, low dmg", "type": "weapon", "value": WeaponType.SMG})
	if current_weapon != WeaponType.SHOTGUN:
		pool.append({"name": "SHOTGUN", "desc": "7-pellet spread", "type": "weapon", "value": WeaponType.SHOTGUN})
	if current_weapon != WeaponType.RIFLE:
		pool.append({"name": "RIFLE", "desc": "High dmg, pierces 3", "type": "weapon", "value": WeaponType.RIFLE})
	if current_weapon != WeaponType.ROCKET:
		pool.append({"name": "ROCKET", "desc": "Explosive AoE", "type": "weapon", "value": WeaponType.ROCKET})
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
		"weapon":
			setup_weapon(up.value)
	upgrade_options.clear()
	level += 1
	bullets.clear()
	zombies.clear()
	particles.clear()
	damage_texts.clear()
	setup_level()
	state = State.PLAYING

func _input(event: InputEvent) -> void:
	if not _init_done:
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
	var margin: float = screen_size.x * 0.05
	var gap: float = screen_size.x * 0.03
	var card_w: float = (screen_size.x - margin * 2.0 - gap * 2.0) / 3.0
	var card_h: float = card_w * 1.5
	var start_x: float = margin
	var card_y: float = screen_size.y * 0.5 - card_h * 0.5 + 40.0
	for i in 3:
		var cx: float = start_x + i * (card_w + gap)
		if Rect2(cx, card_y, card_w, card_h).has_point(pos):
			apply_upgrade(i)
			return

func _draw() -> void:
	draw_circle(Vector2(100, 100), 40, Color(0, 1, 0))
	if not _init_done:
		var vp := _get_screen_size()
		draw_rect(Rect2(Vector2.ZERO, vp), Color(0.2, 0.0, 0.3))
		if font:
			draw_string(font, Vector2(40, 200), "LOADING...", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE)
			draw_string(font, Vector2(40, 240), "SIZE: " + str(vp), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
		return
	if state == State.UPGRADE:
		draw_upgrade_screen()
		return

	draw_set_transform(shake_offset)
	draw_world()
	draw_set_transform(Vector2.ZERO)
	draw_ui()

	if state == State.GAMEOVER:
		draw_overlay("YOU DIED", Color(0.95, 0.2, 0.2), "Tap to restart")
	elif state == State.VICTORY:
		draw_overlay("VICTORY!", Color(0.3, 1.0, 0.4), "You survived all %d levels!\nTap to play again" % MAX_LEVELS)

func draw_world() -> void:
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.04, 0.03, 0.06))
	var rail_color := Color(0.15, 0.12, 0.18)
	draw_line(Vector2(55, 0), Vector2(55, screen_size.y), rail_color, 5.0)
	draw_line(Vector2(screen_size.x - 55, 0), Vector2(screen_size.x - 55, screen_size.y), rail_color, 5.0)
	var beam_col := Color(0.1, 0.08, 0.13)
	for y in range(150, int(screen_size.y), 180):
		draw_line(Vector2(0, y), Vector2(screen_size.x, y), beam_col, 3.0)
	var door_rect := Rect2(door_pos, Vector2(100, 30))
	if door_open:
		draw_rect(door_rect, Color(0.15, 0.5, 0.2))
		draw_rect(door_rect, Color(0.3, 1.0, 0.4), false, 4.0)
		var pulse: float = 0.5 + sin(switch_pulse) * 0.5
		draw_rect(door_rect.grow(pulse * 6.0), Color(0.3, 1.0, 0.4, 0.3), false, 2.0)
	else:
		draw_rect(door_rect, Color(0.3, 0.3, 0.38))
		draw_rect(door_rect, Color(0.5, 0.5, 0.6), false, 3.0)
	draw_string(font, door_pos + Vector2(22, 22), "EXIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	for s in switches:
		var col := Color(0.2, 1.0, 0.4) if s.on else Color(1.0, 0.5, 0.05)
		var pulse_size: float = 22.0 + sin(switch_pulse + s.pos.x) * 2.0
		draw_circle(s.pos, pulse_size, col)
		draw_circle(s.pos, 16.0, col.lightened(0.3))
		draw_circle(s.pos, 8.0, Color(1, 1, 1, 0.6))
		if s.on:
			draw_arc(s.pos, 30.0, 0, TAU, 32, Color(0.3, 1.0, 0.4, 0.5), 3.0)
	for p in particles:
		var alpha: float = p.life / p.max_life
		var c: Color = p.color
		c.a = alpha
		draw_circle(p.pos, p.radius, c)
	for b in bullets:
		draw_circle(b.pos, 6.0, Color(1.0, 0.85, 0.2))
		draw_circle(b.pos, 3.0, Color(1.0, 1.0, 0.9))
	for z in zombies:
		draw_zombie(z)
	draw_player()
	for t in damage_texts:
		var alpha: float = t.life / t.max_life
		var c: Color = t.color
		c.a = alpha
		draw_string(font, t.pos - Vector2(20, 0), t.text, HORIZONTAL_ALIGNMENT_CENTER, 40, 16, c)

func draw_zombie(z: Dictionary) -> void:
	var c: Color = z.color
	if z.hit_flash > 0.0:
		c = Color.WHITE
	var r: float = z.radius
	draw_circle(z.pos + Vector2(2, 4), r * 0.9, Color(0, 0, 0, 0.4))
	draw_circle(z.pos, r, c)
	draw_circle(z.pos, r * 0.75, c.darkened(0.35))
	var eye_r: float = r * 0.22
	var eye_offset: float = r * 0.38
	draw_circle(z.pos + Vector2(-eye_offset, -r * 0.15), eye_r * 1.4, Color(0.6, 0.0, 0.0, 0.5))
	draw_circle(z.pos + Vector2(eye_offset, -r * 0.15), eye_r * 1.4, Color(0.6, 0.0, 0.0, 0.5))
	draw_circle(z.pos + Vector2(-eye_offset, -r * 0.15), eye_r, Color(1.0, 0.15, 0.1))
	draw_circle(z.pos + Vector2(eye_offset, -r * 0.15), eye_r, Color(1.0, 0.15, 0.1))
	draw_circle(z.pos + Vector2(-eye_offset, -r * 0.15), eye_r * 0.4, Color(1.0, 0.9, 0.3))
	draw_circle(z.pos + Vector2(eye_offset, -r * 0.15), eye_r * 0.4, Color(1.0, 0.9, 0.3))
	var mouth_y: float = z.pos.y + r * 0.4
	var mouth_w: float = r * 0.5
	for k in 4:
		var x1: float = z.pos.x - mouth_w + (float(k) / 4.0) * (2.0 * mouth_w)
		var x2: float = z.pos.x - mouth_w + (float(k + 1) / 4.0) * (2.0 * mouth_w)
		var y1: float = mouth_y if k % 2 == 0 else mouth_y + 3.0
		var y2: float = mouth_y + 3.0 if k % 2 == 0 else mouth_y
		draw_line(Vector2(x1, y1), Vector2(x2, y2), Color(0.05, 0.0, 0.0), 2.5)
	if z.hp < z.max_hp:
		var hp_pct: float = clampf(z.hp / z.max_hp, 0.0, 1.0)
		var bar_w: float = r * 2.0
		var bar_pos := z.pos + Vector2(-r, -r - 12.0)
		draw_rect(Rect2(bar_pos, Vector2(bar_w, 4.0)), Color(0.2, 0.0, 0.0))
		draw_rect(Rect2(bar_pos, Vector2(bar_w * hp_pct, 4.0)), Color(0.9, 0.2, 0.2))

func draw_player() -> void:
	draw_circle(player_pos + Vector2(2, 4), PLAYER_RADIUS * 0.9, Color(0, 0, 0, 0.5))
	var col := Color(0.3, 0.6, 1.0)
	if damage_cooldown > DAMAGE_COOLDOWN_MAX * 0.7:
		col = Color(1.0, 0.4, 0.4)
	draw_circle(player_pos, PLAYER_RADIUS, col)
	draw_circle(player_pos, PLAYER_RADIUS * 0.75, col.lightened(0.4))
	draw_circle(player_pos, PLAYER_RADIUS * 0.4, Color(1, 1, 1, 0.7))
	if not zombies.is_empty():
		var nearest_dist := 1e20
		var nearest_pos := player_pos
		for z in zombies:
			var d: float = player_pos.distance_to(z.pos)
			if d < nearest_dist:
				nearest_dist = d
				nearest_pos = z.pos
		var dir: Vector2 = (nearest_pos - player_pos).normalized()
		draw_line(player_pos + dir * (PLAYER_RADIUS + 2.0), player_pos + dir * (PLAYER_RADIUS + 22.0), Color(1, 1, 1, 0.3), 3.0)

func draw_ui() -> void:
	var hp_pct: float = player_hp / player_max_hp
	var hp_col := Color(0.3, 1.0, 0.3) if hp_pct > 0.5 else (Color(1.0, 0.8, 0.2) if hp_pct > 0.25 else Color(1.0, 0.3, 0.3))
	var bar_w: float = screen_size.x * 0.45
	var bar_h: float = 22.0
	draw_rect(Rect2(20, 20, bar_w, bar_h), Color(0.15, 0, 0))
	draw_rect(Rect2(20, 20, bar_w * hp_pct, bar_h), hp_col)
	draw_rect(Rect2(20, 20, bar_w, bar_h), Color.WHITE, false, 2.0)
	draw_string(font, Vector2(28, 37), "HP %d/%d" % [int(player_hp), int(player_max_hp)], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	draw_string(font, Vector2(22, 72), "LEVEL %d/%d" % [level, MAX_LEVELS], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.9, 0.9, 1.0))
	draw_string(font, Vector2(22, 94), "Kills: %d" % kills, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.75, 0.75, 0.8))
	draw_string(font, Vector2(screen_size.x - 200, 30), weapon_name, HORIZONTAL_ALIGNMENT_RIGHT, 180, 20, Color(1.0, 0.9, 0.3))
	var on_count := 0
	for s in switches:
		if s.on:
			on_count += 1
	draw_string(font, Vector2(screen_size.x - 200, 56), "Switches %d/%d" % [on_count, switches.size()], HORIZONTAL_ALIGNMENT_RIGHT, 180, 14, Color.WHITE)
	var obj := "Activate all switches, then reach EXIT at top"
	var obj_col := Color(0.85, 0.85, 0.9)
	if door_open:
		obj = "EXIT is open! Run to the top"
		obj_col = Color(0.3, 1.0, 0.4)
	draw_string(font, Vector2(0, screen_size.y - 20), obj, HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 14, obj_col)
	if joy_active:
		draw_circle(joy_base, JOY_MAX_DIST, Color(1, 1, 1, 0.1))
		draw_circle(joy_base, JOY_MAX_DIST, Color(1, 1, 1, 0.4), false, 2.0)
		draw_circle(joy_base + joy_dir * JOY_MAX_DIST, 24.0, Color(1, 1, 1, 0.6))
	else:
		draw_arc(Vector2(130, screen_size.y - 130), 72.0, 0, TAU, 32, Color(1, 1, 1, 0.15), 2.0)
		draw_arc(Vector2(130, screen_size.y - 130), 40.0, 0, TAU, 32, Color(1, 1, 1, 0.1), 2.0)
	var fire_center := Vector2(screen_size.x - 130, screen_size.y - 130)
	var fire_col := Color(1, 0.35, 0.35, 0.75) if fire_active else Color(1, 0.35, 0.35, 0.28)
	draw_circle(fire_center, 72.0, fire_col)
	draw_circle(fire_center, 72.0, Color(1, 0.5, 0.5, 0.5), false, 2.0)
	draw_string(font, fire_center + Vector2(-26, 8), "FIRE", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	draw_string(font, Vector2(screen_size.x - 90, screen_size.y - 10), "v2.1", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 0, 0.7))

func draw_upgrade_screen() -> void:
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.05, 0.03, 0.09))
	for y in range(80, int(screen_size.y), 120):
		draw_line(Vector2(0, y), Vector2(screen_size.x, y), Color(0.08, 0.06, 0.12), 2.0)
	draw_string(font, Vector2(0, screen_size.y * 0.15), "LEVEL %d COMPLETE" % level, HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 36, Color(0.4, 1.0, 0.5))
	draw_string(font, Vector2(0, screen_size.y * 0.2), "Choose your upgrade", HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 20, Color(0.85, 0.85, 0.9))
	var margin: float = screen_size.x * 0.05
	var gap: float = screen_size.x * 0.03
	var card_w: float = (screen_size.x - margin * 2.0 - gap * 2.0) / 3.0
	var card_h: float = card_w * 1.5
	var start_x: float = margin
	var card_y: float = screen_size.y * 0.5 - card_h * 0.5 + 40.0
	for i in 3:
		var cx: float = start_x + i * (card_w + gap)
		var rect := Rect2(cx, card_y, card_w, card_h)
		var up: Dictionary = upgrade_options[i]
		var is_weapon: bool = up.type == "weapon"
		var bg := Color(0.2, 0.1, 0.3) if not is_weapon else Color(0.3, 0.1, 0.15)
		var border := Color(0.6, 0.4, 1.0) if not is_weapon else Color(1.0, 0.5, 0.3)
		draw_rect(rect, bg)
		draw_rect(rect, border, false, 3.0)
		draw_string(font, Vector2(cx, card_y + 45), up.name, HORIZONTAL_ALIGNMENT_CENTER, card_w, 22, Color.WHITE)
		draw_line(Vector2(cx + 15, card_y + 60), Vector2(cx + card_w - 15, card_y + 60), border, 2.0)
		draw_multiline_string(font, Vector2(cx + 12, card_y + 90), up.desc, HORIZONTAL_ALIGNMENT_LEFT, card_w - 24, 16, -1, Color(0.9, 0.9, 0.95))
	draw_string(font, Vector2(0, screen_size.y - 40), "Tap a card to choose", HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 16, Color(0.7, 0.7, 0.8))

func draw_overlay(title: String, title_col: Color, subtitle: String) -> void:
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0, 0, 0, 0.75))
	draw_string(font, Vector2(0, screen_size.y * 0.4), title, HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 54, title_col)
	draw_multiline_string(font, Vector2(0, screen_size.y * 0.5), subtitle, HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 20, -1, Color.WHITE)
	draw_string(font, Vector2(0, screen_size.y * 0.62), "Level reached: %d/%d" % [level, MAX_LEVELS], HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 16, Color(0.8, 0.8, 0.9))
	draw_string(font, Vector2(0, screen_size.y * 0.66), "Total kills: %d" % kills, HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 16, Color(0.8, 0.8, 0.9))
