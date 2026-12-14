extends Node2D

var font: Font
var screen_size: Vector2 = Vector2.ZERO
var _started: bool = false
var gameover: bool = false

var player_pos: Vector2 = Vector2.ZERO
var player_speed: float = 260.0
var player_hp: float = 100.0
var player_max_hp: float = 100.0
var player_angle: float = 0.0
const PLAYER_RADIUS: float = 18.0
var damage_cooldown: float = 0.0

var fire_cooldown: float = 0.0

var zombies: Array = []
var bullets: Array = []
var particles: Array = []
var damage_texts: Array = []
var kills: int = 0
var zombie_uid_counter: int = 0

var switches: Array = []
var door_pos: Vector2
var door_open: bool = false
var level: int = 1
var switch_pulse: float = 0.0
var spawn_timer: float = 1.0
var screen_shake: float = 0.0
var shake_offset: Vector2 = Vector2.ZERO

var joy_active: bool = false
var joy_id: int = -1
var joy_base: Vector2 = Vector2.ZERO
var joy_dir: Vector2 = Vector2.ZERO
const JOY_MAX_DIST: float = 60.0
var fire_active: bool = false
var fire_id: int = -1

func _ready() -> void:
	font = ThemeDB.fallback_font
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	if not _started:
		queue_redraw()
		return
	if gameover:
		queue_redraw()
		return
	switch_pulse += delta * 4.0
	update_player(delta)
	update_shooting(delta)
	update_bullets(delta)
	update_zombies(delta)
	update_particles(delta)
	update_damage_texts(delta)
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_timer = maxf(0.5, 2.5 - float(level - 1) * 0.2)
		spawn_zombie()
	if screen_shake > 0.0:
		screen_shake = maxf(0.0, screen_shake - delta * 30.0)
		shake_offset = Vector2(randf_range(-screen_shake, screen_shake), randf_range(-screen_shake, screen_shake))
	else:
		shake_offset = Vector2.ZERO
	queue_redraw()

func start_game() -> void:
	player_pos = screen_size / 2.0
	player_hp = player_max_hp
	player_angle = 0.0
	damage_cooldown = 0.0
	fire_cooldown = 0.0
	door_pos = Vector2(screen_size.x / 2.0 - 50.0, 80.0)
	door_open = false
	switches.clear()
	for i in 3:
		var pos := Vector2.ZERO
		for attempt in 50:
			pos = Vector2(
				randf_range(80.0, maxf(120.0, screen_size.x - 80.0)),
				randf_range(220.0, maxf(260.0, screen_size.y - 240.0))
			)
			if pos.distance_to(player_pos) < 250.0:
				continue
			var ok := true
			for s in switches:
				if pos.distance_to(s.pos) < 160.0:
					ok = false
					break
			if ok:
				break
		switches.append({"pos": pos, "on": false})
	zombies.clear()
	bullets.clear()
	particles.clear()
	damage_texts.clear()
	spawn_timer = 1.0
	gameover = false

func update_player(delta: float) -> void:
	player_pos += joy_dir * player_speed * delta
	player_pos.x = clampf(player_pos.x, PLAYER_RADIUS, screen_size.x - PLAYER_RADIUS)
	player_pos.y = clampf(player_pos.y, PLAYER_RADIUS, screen_size.y - PLAYER_RADIUS)
	if damage_cooldown > 0.0:
		damage_cooldown -= delta
	if not zombies.is_empty():
		var nd := 1e20
		var np := player_pos
		for z in zombies:
			var d: float = player_pos.distance_to(z.pos)
			if d < nd:
				nd = d
				np = z.pos
		player_angle = (np - player_pos).angle()
	for s in switches:
		if not s.on and player_pos.distance_to(s.pos) < 22.0 + PLAYER_RADIUS:
			s.on = true
	if not door_open:
		var all_on := true
		for s in switches:
			if not s.on:
				all_on = false
				break
		if all_on:
			door_open = true
	elif player_pos.distance_to(door_pos + Vector2(50, 15)) < 60.0:
		level += 1
		start_game()

func update_shooting(delta: float) -> void:
	if fire_cooldown > 0.0:
		fire_cooldown -= delta
	if not fire_active or fire_cooldown > 0.0 or zombies.is_empty():
		return
	var nearest_idx := -1
	var nearest_dist := 1e20
	for i in zombies.size():
		var d: float = player_pos.distance_to(zombies[i].pos)
		if d < nearest_dist:
			nearest_dist = d
			nearest_idx = i
	if nearest_idx < 0:
		return
	var target: Vector2 = zombies[nearest_idx].pos
	var dir: Vector2 = (target - player_pos).normalized()
	bullets.append({
		"pos": player_pos + dir * (PLAYER_RADIUS + 6.0),
		"vel": dir * 900.0,
		"life": 2.0
	})
	fire_cooldown = 0.35
	for i in 5:
		particles.append({
			"pos": player_pos + dir * (PLAYER_RADIUS + 14.0),
			"vel": dir.rotated(randf_range(-0.6, 0.6)) * randf_range(120, 250),
			"life": 0.15, "max_life": 0.15,
			"color": Color(1.0, 0.85, 0.3), "radius": randf_range(2.0, 4.0)
		})

func update_bullets(delta: float) -> void:
	var to_remove := []
	for i in range(bullets.size()):
		var b: Dictionary = bullets[i]
		b.pos += b.vel * delta
		b.life -= delta
		if b.life <= 0.0 or b.pos.x < -50 or b.pos.x > screen_size.x + 50 or b.pos.y < -50 or b.pos.y > screen_size.y + 50:
			to_remove.append(i)
			continue
		for j in range(zombies.size()):
			var z: Dictionary = zombies[j]
			if b.pos.distance_to(z.pos) < z.radius + 5.0:
				damage_zombie(z, 22.0, b.pos)
				to_remove.append(i)
				break
	for i in range(to_remove.size() - 1, -1, -1):
		bullets.remove_at(to_remove[i])

func damage_zombie(z: Dictionary, dmg: float, hit_pos: Vector2) -> void:
	z.hp -= dmg
	z.hit_flash = 0.15
	emit_particles(hit_pos, Color(0.9, 0.15, 0.15), 5, 150.0)
	damage_texts.append({
		"pos": hit_pos, "text": str(int(dmg)),
		"life": 0.6, "max_life": 0.6, "color": Color(1, 0.9, 0.3)
	})
	if z.hp <= 0.0:
		emit_particles(z.pos, Color(0.9, 0.15, 0.15), 18, 280.0)
		emit_particles(z.pos, Color(0.4, 0.05, 0.05), 10, 200.0)
		zombies.erase(z)
		kills += 1
		screen_shake = maxf(screen_shake, 3.0)

func update_zombies(delta: float) -> void:
	for i in range(zombies.size() - 1, -1, -1):
		var z: Dictionary = zombies[i]
		z.wobble += delta * 6.0
		if z.hit_flash > 0.0:
			z.hit_flash -= delta
		var dir: Vector2 = (player_pos - z.pos).normalized()
		z.pos += dir * z.speed * delta
		z.angle = dir.angle()
		if z.pos.distance_to(player_pos) < z.radius + PLAYER_RADIUS:
			if damage_cooldown <= 0.0:
				player_hp -= 10.0
				damage_cooldown = 0.7
				screen_shake = 12.0
				emit_particles(player_pos, Color(0.9, 0.15, 0.15), 8, 200.0)
				if player_hp <= 0.0:
					player_hp = 0.0
					gameover = true
					joy_active = false
					fire_active = false

func spawn_zombie() -> void:
	var side := randi() % 4
	var pos: Vector2
	match side:
		0: pos = Vector2(randf() * screen_size.x, -30.0)
		1: pos = Vector2(screen_size.x + 30.0, randf() * screen_size.y)
		2: pos = Vector2(randf() * screen_size.x, screen_size.y + 30.0)
		3: pos = Vector2(-30.0, randf() * screen_size.y)
	zombie_uid_counter += 1
	zombies.append({
		"uid": zombie_uid_counter,
		"pos": pos, "speed": 80.0, "radius": 14.0,
		"hp": 30.0, "max_hp": 30.0,
		"hit_flash": 0.0, "wobble": randf() * TAU,
		"angle": 0.0
	})

func emit_particles(pos: Vector2, color: Color, count: int, max_speed: float) -> void:
	for i in count:
		particles.append({
			"pos": pos,
			"vel": Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized() * randf_range(60.0, max_speed),
			"life": 0.5, "max_life": 0.5,
			"color": color, "radius": randf_range(2.0, 5.0)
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

func _input(event: InputEvent) -> void:
	if not _started:
		return
	if gameover:
		if event is InputEventScreenTouch and event.pressed:
			level = 1
			kills = 0
			start_game()
		return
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

func _draw() -> void:
	var s: Vector2 = get_viewport_rect().size
	if s.x < 10.0 or s.y < 10.0:
		return
	if not _started:
		screen_size = s
		_started = true
		start_game()
		return

	draw_set_transform(shake_offset)
	draw_world()
	draw_set_transform(Vector2.ZERO)
	draw_ui()

	if gameover:
		draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0, 0, 0, 0.75))
		if font != null:
			draw_string(font, Vector2(0, screen_size.y * 0.4), "YOU DIED", HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 54, Color(0.95, 0.2, 0.2))
			draw_string(font, Vector2(0, screen_size.y * 0.5), "Tap to restart", HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 22, Color.WHITE)
			draw_string(font, Vector2(0, screen_size.y * 0.58), "Level: %d   Kills: %d" % [level, kills], HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 18, Color(0.8, 0.8, 0.9))

func draw_world() -> void:
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.06, 0.05, 0.08))
	for tx in range(0, int(screen_size.x / 80) + 1):
		for ty in range(0, int(screen_size.y / 80) + 1):
			var col := Color(0.08, 0.07, 0.11) if (tx + ty) % 2 == 0 else Color(0.05, 0.04, 0.07)
			draw_rect(Rect2(tx * 80, ty * 80, 78, 78), col)
	draw_rect(Rect2(0, 0, 40, screen_size.y), Color(0.15, 0.12, 0.18))
	draw_rect(Rect2(screen_size.x - 40, 0, 40, screen_size.y), Color(0.15, 0.12, 0.18))
	draw_line(Vector2(40, 0), Vector2(40, screen_size.y), Color(0.3, 0.25, 0.35), 3.0)
	draw_line(Vector2(screen_size.x - 40, 0), Vector2(screen_size.x - 40, screen_size.y), Color(0.3, 0.25, 0.35), 3.0)

	var door_rect := Rect2(door_pos, Vector2(100, 30))
	if door_open:
		draw_rect(door_rect, Color(0.15, 0.5, 0.2))
		draw_rect(door_rect, Color(0.3, 1.0, 0.4), false, 4.0)
	else:
		draw_rect(door_rect, Color(0.3, 0.3, 0.38))
		draw_rect(door_rect, Color(0.5, 0.5, 0.6), false, 3.0)
	if font != null:
		draw_string(font, door_pos + Vector2(22, 22), "EXIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)

	for sw in switches:
		var col := Color(0.2, 1.0, 0.4) if sw.on else Color(1.0, 0.5, 0.05)
		var pulse_size: float = 22.0 + sin(switch_pulse + sw.pos.x) * 2.0
		draw_circle(sw.pos, pulse_size, col.darkened(0.5))
		draw_circle(sw.pos, pulse_size * 0.7, col)
		draw_circle(sw.pos, 8.0, Color(1, 1, 1, 0.7))

	for p in particles:
		var c: Color = p.color
		c.a = p.life / p.max_life
		draw_circle(p.pos, p.radius, c)

	for b in bullets:
		var dir: Vector2 = b.vel.normalized()
		var tail: Vector2 = b.pos - dir * 18.0
		draw_line(tail, b.pos, Color(1.0, 0.85, 0.3), 4.0)
		draw_circle(b.pos, 4.0, Color(1.0, 1.0, 0.9))

	for z in zombies:
		draw_zombie(z)

	draw_player()

	if font != null:
		for t in damage_texts:
			var c: Color = t.color
			c.a = t.life / t.max_life
			draw_string(font, t.pos - Vector2(20, 0), t.text, HORIZONTAL_ALIGNMENT_CENTER, 40, 16, c)

func draw_zombie(z: Dictionary) -> void:
	var r: float = z.radius
	var pos: Vector2 = z.pos
	var wobble_y: float = sin(z.wobble) * 2.0
	var body_col := Color(0.55, 0.13, 0.13)
	var head_col := Color(0.6, 0.25, 0.25)
	if z.hit_flash > 0.0:
		body_col = Color.WHITE
		head_col = Color.WHITE
	draw_circle(pos + Vector2(2, 4), r * 0.9, Color(0, 0, 0, 0.4))
	draw_set_transform(pos, z.angle, Vector2.ONE)
	draw_line(Vector2(-6, 8), Vector2(-8, 18 + wobble_y), Color(0.2, 0.1, 0.15), 4.0)
	draw_line(Vector2(6, 8), Vector2(8, 18 - wobble_y), Color(0.2, 0.1, 0.15), 4.0)
	draw_rect(Rect2(-10, -10, 20, 20), body_col)
	draw_line(Vector2(10, -4), Vector2(22, -4 + wobble_y), body_col, 5.0)
	draw_line(Vector2(10, 6), Vector2(22, 6 - wobble_y), body_col, 5.0)
	draw_circle(Vector2(0, -16), 8.0, head_col)
	draw_circle(Vector2(-3, -18), 2.0, Color(1.0, 0.15, 0.1))
	draw_circle(Vector2(3, -18), 2.0, Color(1.0, 0.15, 0.1))
	draw_circle(Vector2(-3, -18), 0.8, Color(1.0, 0.9, 0.3))
	draw_circle(Vector2(3, -18), 0.8, Color(1.0, 0.9, 0.3))
	draw_line(Vector2(-3, -11), Vector2(3, -11), Color(0.1, 0, 0), 2.0)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if z.hp < z.max_hp:
		var hp_pct: float = clampf(z.hp / z.max_hp, 0.0, 1.0)
		var bar_pos := pos + Vector2(-r, -r - 18.0)
		draw_rect(Rect2(bar_pos, Vector2(r * 2.0, 4.0)), Color(0.2, 0.0, 0.0))
		draw_rect(Rect2(bar_pos, Vector2(r * 2.0 * hp_pct, 4.0)), Color(0.9, 0.2, 0.2))

func draw_player() -> void:
	draw_circle(player_pos + Vector2(2, 4), PLAYER_RADIUS * 0.9, Color(0, 0, 0, 0.4))
	var col := Color(0.3, 0.6, 1.0)
	if damage_cooldown > 0.5:
		col = Color(1.0, 0.4, 0.4)
	draw_set_transform(player_pos, player_angle, Vector2.ONE)
	draw_line(Vector2(-4, 8), Vector2(-6, 20), Color(0.15, 0.25, 0.4), 5.0)
	draw_line(Vector2(4, 8), Vector2(6, 20), Color(0.15, 0.25, 0.4), 5.0)
	draw_rect(Rect2(-10, -10, 20, 20), col)
	draw_circle(Vector2(0, -16), 9.0, Color(0.9, 0.75, 0.6))
	draw_arc(Vector2(0, -16), 9.0, PI, TAU, 16, Color(0.2, 0.15, 0.1), 5.0)
	draw_line(Vector2(8, 0), Vector2(20, 0), Color(0.9, 0.75, 0.6), 5.0)
	draw_line(Vector2(8, 4), Vector2(20, 4), Color(0.9, 0.75, 0.6), 5.0)
	draw_rect(Rect2(20, -3, 12, 6), Color(0.15, 0.15, 0.2))
	draw_rect(Rect2(30, -2, 6, 4), Color(0.3, 0.3, 0.35))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func draw_ui() -> void:
	if font == null:
		return
	var hp_pct: float = player_hp / player_max_hp
	var hp_col := Color(0.3, 1.0, 0.3) if hp_pct > 0.5 else (Color(1.0, 0.8, 0.2) if hp_pct > 0.25 else Color(1.0, 0.3, 0.3))
	var bar_w: float = screen_size.x * 0.45
	var bar_h: float = 22.0
	draw_rect(Rect2(20, 60, bar_w, bar_h), Color(0.15, 0, 0))
	draw_rect(Rect2(20, 60, bar_w * hp_pct, bar_h), hp_col)
	draw_rect(Rect2(20, 60, bar_w, bar_h), Color.WHITE, false, 2.0)
	draw_string(font, Vector2(28, 77), "HP %d/%d" % [int(player_hp), int(player_max_hp)], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	draw_string(font, Vector2(22, 112), "LEVEL %d" % level, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.9, 0.9, 1.0))
	draw_string(font, Vector2(22, 134), "Kills: %d" % kills, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.9, 0.9, 0.4))

	var on_count := 0
	for sw in switches:
		if sw.on:
			on_count += 1
	draw_string(font, Vector2(screen_size.x - 200, 40), "Switches %d/3" % on_count, HORIZONTAL_ALIGNMENT_RIGHT, 180, 16, Color.WHITE)
	draw_string(font, Vector2(screen_size.x - 200, 62), "Zombies: %d" % zombies.size(), HORIZONTAL_ALIGNMENT_RIGHT, 180, 14, Color(0.9, 0.5, 0.5))

	var obj := "Hold RIGHT to shoot. Activate switches. Reach EXIT"
	if door_open:
		obj = "EXIT is open! Run to the top"
	draw_string(font, Vector2(0, screen_size.y - 40), obj, HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 14, Color(0.85, 0.85, 0.9))

	if joy_active:
		draw_circle(joy_base, JOY_MAX_DIST, Color(1, 1, 1, 0.1))
		draw_circle(joy_base, JOY_MAX_DIST, Color(1, 1, 1, 0.4), false, 2.0)
		draw_circle(joy_base + joy_dir * JOY_MAX_DIST, 24.0, Color(1, 1, 1, 0.6))
	else:
		draw_arc(Vector2(130, screen_size.y - 200), 72.0, 0, TAU, 32, Color(1, 1, 1, 0.15), 2.0)

	var fire_center := Vector2(screen_size.x - 130, screen_size.y - 200)
	var fire_col := Color(1, 0.35, 0.35, 0.75) if fire_active else Color(1, 0.35, 0.35, 0.28)
	draw_circle(fire_center, 72.0, fire_col)
	draw_circle(fire_center, 72.0, Color(1, 0.5, 0.5, 0.5), false, 2.0)
	draw_string(font, fire_center + Vector2(-26, 8), "FIRE", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)

	draw_string(font, Vector2(screen_size.x - 90, screen_size.y - 15), "v6.0", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 0, 0.7))
