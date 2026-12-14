extends Node2D

var font: Font
var screen_size: Vector2 = Vector2.ZERO
var _started: bool = false

var player_pos: Vector2 = Vector2.ZERO
var player_speed: float = 260.0
const PLAYER_RADIUS: float = 18.0

var switches: Array = []
var door_pos: Vector2
var door_open: bool = false
var level: int = 1

var zombies: Array = []

var joy_active: bool = false
var joy_id: int = -1
var joy_base: Vector2 = Vector2.ZERO
var joy_dir: Vector2 = Vector2.ZERO
const JOY_MAX_DIST: float = 60.0

var switch_pulse: float = 0.0
var spawn_timer: float = 1.0

func _ready() -> void:
	font = ThemeDB.fallback_font
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	if not _started:
		queue_redraw()
		return
	switch_pulse += delta * 4.0
	update_player(delta)
	update_zombies(delta)
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_timer = 2.5
		spawn_zombie()
	queue_redraw()

func start_game() -> void:
	player_pos = screen_size / 2.0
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
	spawn_timer = 1.0

func update_player(delta: float) -> void:
	player_pos += joy_dir * player_speed * delta
	player_pos.x = clampf(player_pos.x, PLAYER_RADIUS, screen_size.x - PLAYER_RADIUS)
	player_pos.y = clampf(player_pos.y, PLAYER_RADIUS, screen_size.y - PLAYER_RADIUS)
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

func update_zombies(delta: float) -> void:
	for i in range(zombies.size() - 1, -1, -1):
		var z: Dictionary = zombies[i]
		var dir: Vector2 = (player_pos - z.pos).normalized()
		z.pos += dir * z.speed * delta

func spawn_zombie() -> void:
	var side := randi() % 4
	var pos: Vector2
	match side:
		0: pos = Vector2(randf() * screen_size.x, -30.0)
		1: pos = Vector2(screen_size.x + 30.0, randf() * screen_size.y)
		2: pos = Vector2(randf() * screen_size.x, screen_size.y + 30.0)
		3: pos = Vector2(-30.0, randf() * screen_size.y)
	zombies.append({"pos": pos, "speed": 80.0, "radius": 14.0})

func _input(event: InputEvent) -> void:
	if not _started:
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
			if event.index == joy_id:
				joy_active = false
				joy_id = -1
				joy_dir = Vector2.ZERO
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

	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.04, 0.03, 0.06))
	draw_line(Vector2(55, 0), Vector2(55, screen_size.y), Color(0.15, 0.12, 0.18), 5.0)
	draw_line(Vector2(screen_size.x - 55, 0), Vector2(screen_size.x - 55, screen_size.y), Color(0.15, 0.12, 0.18), 5.0)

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
		draw_circle(sw.pos, pulse_size, col)
		draw_circle(sw.pos, 16.0, col.lightened(0.3))
		draw_circle(sw.pos, 8.0, Color(1, 1, 1, 0.6))

	for z in zombies:
		var r: float = z.radius
		draw_circle(z.pos + Vector2(2, 4), r * 0.9, Color(0, 0, 0, 0.4))
		draw_circle(z.pos, r, Color(0.55, 0.13, 0.13))
		draw_circle(z.pos, r * 0.75, Color(0.35, 0.08, 0.08))
		var eye_r: float = r * 0.22
		var eye_offset: float = r * 0.38
		draw_circle(z.pos + Vector2(-eye_offset, -r * 0.15), eye_r, Color(1.0, 0.15, 0.1))
		draw_circle(z.pos + Vector2(eye_offset, -r * 0.15), eye_r, Color(1.0, 0.15, 0.1))

	draw_circle(player_pos + Vector2(2, 4), PLAYER_RADIUS * 0.9, Color(0, 0, 0, 0.5))
	draw_circle(player_pos, PLAYER_RADIUS, Color(0.3, 0.6, 1.0))
	draw_circle(player_pos, PLAYER_RADIUS * 0.75, Color(0.55, 0.8, 1.0))
	draw_circle(player_pos, PLAYER_RADIUS * 0.4, Color(1, 1, 1, 0.7))

	if joy_active:
		draw_circle(joy_base, JOY_MAX_DIST, Color(1, 1, 1, 0.1))
		draw_circle(joy_base, JOY_MAX_DIST, Color(1, 1, 1, 0.4), false, 2.0)
		draw_circle(joy_base + joy_dir * JOY_MAX_DIST, 24.0, Color(1, 1, 1, 0.6))
	else:
		draw_arc(Vector2(130, screen_size.y - 200), 72.0, 0, TAU, 32, Color(1, 1, 1, 0.15), 2.0)

	if font != null:
		var on_count := 0
		for sw in switches:
			if sw.on:
				on_count += 1
		draw_string(font, Vector2(22, 40), "LEVEL %d" % level, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
		draw_string(font, Vector2(22, 68), "Switches %d/3" % on_count, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.85, 0.85, 0.9))
		draw_string(font, Vector2(screen_size.x - 200, 40), "Zombies: %d" % zombies.size(), HORIZONTAL_ALIGNMENT_RIGHT, 180, 16, Color(0.9, 0.5, 0.5))
		draw_string(font, Vector2(screen_size.x - 90, screen_size.y - 15), "v5.1", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 0, 0.7))
