extends Node2D

# === Настройки ===
const PLAYER_SPEED := 260.0
const PLAYER_RADIUS := 18.0
const PLAYER_MAX_HP := 100.0
const PLAYER_DAMAGE_COOLDOWN := 0.6

const BULLET_SPEED := 850.0
const BULLET_DAMAGE := 15.0
const BULLET_RADIUS := 4.0
const FIRE_COOLDOWN := 0.18

const ZOMBIE_RADIUS := 14.0
const ZOMBIE_HP := 30.0
const ZOMBIE_SPEED_MIN := 70.0
const ZOMBIE_SPEED_MAX := 140.0
const ZOMBIE_DAMAGE := 12.0
const SPAWN_INTERVAL := 1.6

const SWITCH_RADIUS := 22.0
const DOOR_WIDTH := 100.0
const DOOR_HEIGHT := 30.0
const DOOR_TRIGGER_RADIUS := 55.0

const JOY_MAX_DIST := 60.0

# === Состояние ===
var _started := false
var player_pos := Vector2.ZERO
var player_hp := PLAYER_MAX_HP
var damage_cooldown := 0.0
var fire_cooldown := 0.0

var bullets: Array = []
var zombies: Array = []
var switches: Array = []
var door_pos := Vector2.ZERO
var door_open := false
var win := false
var lose := false
var spawn_timer := 0.0
var game_time := 0.0

var joy_active := false
var joy_id := -1
var joy_base := Vector2.ZERO
var joy_dir := Vector2.ZERO
var fire_active := false
var fire_id := -1

# === Запуск ===
func _ready() -> void:
	randomize()
	await get_tree().process_frame
	setup_level()

func setup_level() -> void:
	var screen := get_viewport_rect().size
	player_pos = screen / 2.0
	player_hp = PLAYER_MAX_HP
	door_pos = Vector2(screen.x / 2.0 - DOOR_WIDTH / 2.0, 60.0)
	switches.clear()
	var margin := 80.0
	for i in 3:
		var pos := Vector2.ZERO
		for attempt in 30:
			pos = Vector2(
				randf_range(margin + SWITCH_RADIUS, screen.x - margin - SWITCH_RADIUS),
				randf_range(DOOR_HEIGHT + 130.0, screen.y - margin - SWITCH_RADIUS)
			)
			if pos.distance_to(player_pos) > 220.0:
				break
		switches.append({"pos": pos, "on": false})
	_started = true

# === Игровой цикл ===
func _process(delta: float) -> void:
	if not _started:
		return
	if win or lose:
		queue_redraw()
		return
	game_time += delta
	update_player(delta)
	update_shooting(delta)
	update_bullets(delta)
	update_zombies(delta)
	update_spawning(delta)
	update_puzzle()
	queue_redraw()

func update_player(delta: float) -> void:
	var screen := get_viewport_rect().size
	player_pos += joy_dir * PLAYER_SPEED * delta
	player_pos.x = clampf(player_pos.x, PLAYER_RADIUS, screen.x - PLAYER_RADIUS)
	player_pos.y = clampf(player_pos.y, PLAYER_RADIUS, screen.y - PLAYER_RADIUS)
	if damage_cooldown > 0.0:
		damage_cooldown -= delta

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
	if nearest_idx >= 0:
		var target: Vector2 = zombies[nearest_idx].pos
		var dir := (target - player_pos).normalized()
		bullets.append({
			"pos": player_pos + dir * (PLAYER_RADIUS + 4.0),
			"vel": dir * BULLET_SPEED
		})
		fire_cooldown = FIRE_COOLDOWN

func update_bullets(delta: float) -> void:
	var screen := get_viewport_rect().size
	for i in range(bullets.size() - 1, -1, -1):
		var b: Dictionary = bullets[i]
		b.pos += b.vel * delta
		if b.pos.x < -20.0 or b.pos.x > screen.x + 20.0 or b.pos.y < -20.0 or b.pos.y > screen.y + 20.0:
			bullets.remove_at(i)
			continue
		var hit := false
		for j in range(zombies.size() - 1, -1, -1):
			var z: Dictionary = zombies[j]
			if b.pos.distance_to(z.pos) < ZOMBIE_RADIUS + BULLET_RADIUS:
				z.hp -= BULLET_DAMAGE
				if z.hp <= 0.0:
					zombies.remove_at(j)
				hit = true
				break
		if hit:
			bullets.remove_at(i)

func update_zombies(delta: float) -> void:
	for z in zombies:
		var dir: Vector2 = (player_pos - z.pos).normalized()
		z.pos += dir * z.speed * delta
		if z.pos.distance_to(player_pos) < PLAYER_RADIUS + ZOMBIE_RADIUS:
			if damage_cooldown <= 0.0:
				player_hp -= ZOMBIE_DAMAGE
				damage_cooldown = PLAYER_DAMAGE_COOLDOWN
				if player_hp <= 0.0:
					player_hp = 0.0
					lose = true

func update_spawning(delta: float) -> void:
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_timer = SPAWN_INTERVAL
		spawn_zombie()

func spawn_zombie() -> void:
	var screen := get_viewport_rect().size
	var side := randi() % 4
	var pos := Vector2.ZERO
	match side:
		0: pos = Vector2(randf() * screen.x, -30.0)
		1: pos = Vector2(screen.x + 30.0, randf() * screen.y)
		2: pos = Vector2(randf() * screen.x, screen.y + 30.0)
		3: pos = Vector2(-30.0, randf() * screen.y)
	zombies.append({
		"pos": pos,
		"hp": ZOMBIE_HP,
		"speed": randf_range(ZOMBIE_SPEED_MIN, ZOMBIE_SPEED_MAX)
	})

func update_puzzle() -> void:
	for s in switches:
		if not s.on and player_pos.distance_to(s.pos) < SWITCH_RADIUS + PLAYER_RADIUS:
			s.on = true
	if not door_open:
		var all_on := true
		for s in switches:
			if not s.on:
				all_on = false
				break
		if all_on:
			door_open = true
	elif player_pos.distance_to(door_pos + Vector2(DOOR_WIDTH, DOOR_HEIGHT) / 2.0) < DOOR_TRIGGER_RADIUS:
		win = true

# === Ввод ===
func _input(event: InputEvent) -> void:
	if not _started:
		return
	if win or lose:
		if event is InputEventScreenTouch and event.pressed:
			restart_game()
		return
	if event is InputEventScreenTouch:
		handle_touch(event)
	elif event is InputEventScreenDrag:
		handle_drag(event)

func handle_touch(event: InputEventScreenTouch) -> void:
	var screen := get_viewport_rect().size
	if event.pressed:
		if event.position.x < screen.x / 2.0:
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

func handle_drag(event: InputEventScreenDrag) -> void:
	if event.index == joy_id:
		var offset := event.position - joy_base
		if offset.length() > JOY_MAX_DIST:
			joy_base = event.position - offset.normalized() * JOY_MAX_DIST
			offset = offset.normalized() * JOY_MAX_DIST
		if offset.length() < 10.0:
			joy_dir = Vector2.ZERO
		else:
			joy_dir = offset / JOY_MAX_DIST

func restart_game() -> void:
	win = false
	lose = false
	bullets.clear()
	zombies.clear()
	spawn_timer = 0.0
	game_time = 0.0
	joy_active = false
	joy_id = -1
	joy_dir = Vector2.ZERO
	fire_active = false
	fire_id = -1
	damage_cooldown = 0.0
	fire_cooldown = 0.0
	setup_level()

# === Отрисовка ===
func _draw() -> void:
	if not _started:
		return
	var screen := get_viewport_rect().size
	var font := ThemeDB.fallback_font

	draw_rect(Rect2(Vector2.ZERO, screen), Color(0.08, 0.08, 0.1))

	# Рельсы (атмосфера метро)
	var rail := Color(0.18, 0.18, 0.22)
	draw_line(Vector2(40, 0), Vector2(40, screen.y), rail, 3.0)
	draw_line(Vector2(screen.x - 40, 0), Vector2(screen.x - 40, screen.y), rail, 3.0)

	# Дверь
	var door_col := Color(0.2, 0.85, 0.3) if door_open else Color(0.5, 0.5, 0.55)
	draw_rect(Rect2(door_pos, Vector2(DOOR_WIDTH, DOOR_HEIGHT)), door_col)
	draw_string(font, door_pos + Vector2(8, DOOR_HEIGHT - 9), "EXIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)

	# Переключатели
	for s in switches:
		var col := Color(0.2, 0.9, 0.35) if s.on else Color(0.95, 0.6, 0.1)
		draw_circle(s.pos, SWITCH_RADIUS, col)
		draw_circle(s.pos, SWITCH_RADIUS - 6, Color(1, 1, 1, 0.4))

	# Пули
	for b in bullets:
		draw_circle(b.pos, BULLET_RADIUS, Color(1.0, 0.9, 0.3))

	# Зомби
	for z in zombies:
		draw_circle(z.pos, ZOMBIE_RADIUS, Color(0.85, 0.2, 0.2))
		draw_circle(z.pos, ZOMBIE_RADIUS - 4, Color(0.55, 0.13, 0.13))

	# Игрок
	draw_circle(player_pos, PLAYER_RADIUS, Color(0.3, 0.6, 1.0))
	draw_circle(player_pos, PLAYER_RADIUS - 5, Color(0.65, 0.85, 1.0))

	# HUD
	var hp_col := Color(0.4, 1.0, 0.4) if player_hp > 50.0 else (Color(1.0, 0.8, 0.2) if player_hp > 25.0 else Color(1.0, 0.3, 0.3))
	draw_string(font, Vector2(16, 30), "HP: " + str(int(player_hp)), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, hp_col)

	var on_count := 0
	for s in switches:
		if s.on:
			on_count += 1
	draw_string(font, Vector2(16, 56), "Switches: %d/%d" % [on_count, switches.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)

	var status_text := "Activate all switches, then reach EXIT"
	var status_col := Color(0.8, 0.8, 0.8)
	if door_open:
		status_text = "Door open! Head to EXIT at top"
		status_col = Color(0.3, 1.0, 0.4)
	draw_string(font, Vector2(16, 84), status_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, status_col)

	# Джойстик
	if joy_active:
		draw_circle(joy_base, JOY_MAX_DIST, Color(1, 1, 1, 0.1))
		draw_circle(joy_base, JOY_MAX_DIST, Color(1, 1, 1, 0.4), false, 2.0)
		draw_circle(joy_base + joy_dir * JOY_MAX_DIST, 24.0, Color(1, 1, 1, 0.5))
	else:
		draw_arc(Vector2(120, screen.y - 120), 70.0, 0, TAU, 32, Color(1, 1, 1, 0.18), 2.0)

	# Кнопка огня
	var fire_center := Vector2(screen.x - 120, screen.y - 120)
	var fire_col := Color(1, 0.3, 0.3, 0.55) if fire_active else Color(1, 0.3, 0.3, 0.22)
	draw_circle(fire_center, 70.0, fire_col)
	draw_string(font, fire_center + Vector2(-22, 8), "FIRE", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.85))

	# Финальные экраны
	if win:
		draw_rect(Rect2(Vector2.ZERO, screen), Color(0, 0, 0, 0.7))
		draw_string(font, screen / 2.0 - Vector2(90, 20), "YOU WIN!", HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color(0.3, 1.0, 0.4))
		draw_string(font, screen / 2.0 - Vector2(100, -30), "Tap to restart", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	elif lose:
		draw_rect(Rect2(Vector2.ZERO, screen), Color(0, 0, 0, 0.7))
		draw_string(font, screen / 2.0 - Vector2(100, 20), "YOU DIED", HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color(1.0, 0.3, 0.3))
		draw_string(font, screen / 2.0 - Vector2(100, -30), "Tap to restart", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
