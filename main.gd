extends Node2D

enum State { TITLE, DUNGEON, BATTLE_CMD, BATTLE_MAGIC, BATTLE_ITEM, BATTLE_TARGET, BATTLE_ANIM, LEVELUP, GAMEOVER, VICTORY }

var state: State = State.TITLE
var font: Font
var screen_size: Vector2 = Vector2.ZERO
var _started: bool = false

# Dungeon
const MAZE_COLS := 7
const MAZE_ROWS := 5
const WALL_THICK := 14.0
var maze_cells: Array = []
var wall_rects: Array = []
var cell_w: float = 0.0
var cell_h: float = 0.0
var player_pos: Vector2 = Vector2.ZERO
var player_angle: float = 0.0
const PLAYER_RADIUS: float = 22.0
var exit_pos: Vector2 = Vector2.ZERO
var current_floor: int = 1
const TOTAL_FLOORS: int = 4
var steps_since_battle: float = 0.0
const STEPS_PER_ENCOUNTER := 4.0
var dungeon_tex_knight: Array = []
var dungeon_tex_mage: Array = []
var dungeon_tex_white_mage: Array = []

# Party
var party: Array = []

# Enemies
var enemies: Array = []
var is_boss_battle: bool = false

# Battle
var turn_queue: Array = []
var current_turn: int = 0
var current_actor_party: bool = true
var current_actor_idx: int = 0
var pending_action: Dictionary = {}
var pending_target_mode: String = "enemy"
var battle_message: String = ""
var message_timer: float = 0.0
var menu_sel: int = 0
var target_sel: int = 0
var levelup_messages: Array = []

# Gold and items
var gold: int = 0
var items: Dictionary = {}

# Sprites
var tex_knight: Array = []
var tex_mage: Array = []
var tex_white_mage: Array = []
var tex_goblin: Array = []
var tex_slime: Array = []
var tex_bat: Array = []
var tex_dragon: Array = []

# Joystick
var joy_active := false
var joy_id := -1
var joy_base := Vector2.ZERO
var joy_dir := Vector2.ZERO
const JOY_MAX_DIST := 60.0

const MAGIC_DATA := {
	"Fire": {"mp": 3, "type": "attack", "power": 20},
	"Bolt": {"mp": 5, "type": "attack", "power": 30},
	"Cure": {"mp": 4, "type": "heal", "power": 30},
	"Holy": {"mp": 5, "type": "attack", "power": 25},
}

func _ready() -> void:
	font = ThemeDB.fallback_font
	set_process(true)
	create_sprites()
	init_party()

func make_sprite(matrix: Array, palette: Dictionary) -> ImageTexture:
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

func create_sprites() -> void:
	var knight_pal := {
		"H": Color(0.6, 0.6, 0.7),
		"S": Color(0.9, 0.75, 0.6),
		"E": Color(0.1, 0.1, 0.15),
		"B": Color(0.5, 0.5, 0.7),
		"G": Color(0.8, 0.7, 0.3),
		"L": Color(0.2, 0.15, 0.1),
	}
	var knight_m := [
		"................",
		"......HHHH......",
		".....HHHHHH.....",
		".....HSSSSH.....",
		".....HSESSH.....",
		"......SSSS......",
		".....BBBBBB.....",
		"....SBBBBBBS....",
		"....SBBBBBBS....",
		".....BBBBBB.....",
		".....BBBBBB.....",
		".....GGGGGG.....",
		".....BB..BB.....",
		".....LL..LL.....",
		"....LLL..LLL....",
	]
	tex_knight = [make_sprite(knight_m, knight_pal)]
	dungeon_tex_knight = [make_sprite(knight_m, knight_pal)]
	
	var mage_pal := {
		"H": Color(0.15, 0.15, 0.25),
		"S": Color(0.9, 0.75, 0.6),
		"E": Color(0.1, 0.1, 0.15),
		"B": Color(0.2, 0.2, 0.5),
		"L": Color(0.1, 0.1, 0.15),
	}
	var mage_m := [
		"................",
		".......HH.......",
		"......HHHH......",
		".....HHHHHH.....",
		".....HSSSSH.....",
		".....HSESSH.....",
		"......SSSS......",
		".....BBBBBB.....",
		"....BBBBBBBB....",
		"....BBBBBBBB....",
		"....BBBBBBBB....",
		"....BBBBBBBB....",
		"....BBBBBBBB....",
		"....LLLLLLLL....",
		"....LLLLLLLL....",
	]
	tex_mage = [make_sprite(mage_m, mage_pal)]
	dungeon_tex_mage = [make_sprite(mage_m, mage_pal)]
	
	var wm_pal := {
		"H": Color(0.9, 0.9, 0.95),
		"S": Color(0.95, 0.85, 0.7),
		"E": Color(0.1, 0.1, 0.15),
		"B": Color(0.95, 0.95, 1.0),
		"L": Color(0.7, 0.7, 0.8),
	}
	var wm_m := [
		"................",
		"......HHHH......",
		".....HHHHHH.....",
		".....HSSSSH.....",
		".....HSESSH.....",
		"......SSSS......",
		".....BBBBBB.....",
		"....BBBBBBBB....",
		"....BBBBBBBB....",
		"....BBBBBBBB....",
		"....BBBBBBBB....",
		"....BBBBBBBB....",
		"....BBBBBBBB....",
		"....LLLLLLLL....",
		"....LLLLLLLL....",
	]
	tex_white_mage = [make_sprite(wm_m, wm_pal)]
	dungeon_tex_white_mage = [make_sprite(wm_m, wm_pal)]
	
	var gob_pal := {
		"H": Color(0.4, 0.5, 0.2),
		"S": Color(0.5, 0.6, 0.3),
		"E": Color(1.0, 0.85, 0.1),
		"B": Color(0.4, 0.3, 0.2),
		"L": Color(0.15, 0.1, 0.05),
	}
	var gob_m := [
		"............",
		"...HHHH.....",
		"..HHHHHH....",
		"..HSSSSH....",
		"..HSESSH....",
		"...SSSS.....",
		"..BBBBBB....",
		".SBBBBBBS...",
		".SBBBBBBS...",
		"..BB..BB....",
		"..LL..LL....",
	]
	tex_goblin = [make_sprite(gob_m, gob_pal)]
	
	var slim_pal := {
		"H": Color(0.3, 0.85, 0.3),
		"B": Color(0.4, 0.9, 0.4),
		"S": Color(0.5, 0.95, 0.5),
		"L": Color(0.2, 0.5, 0.2),
	}
	var slim_m := [
		"............",
		"............",
		"....HHHH....",
		"...HBBBBH...",
		"..HBSSSSBH..",
		"..HBBBBBBH..",
		"..HBBBBBBH..",
		"..SSSSSSSS..",
		"...LLLLLL...",
	]
	tex_slime = [make_sprite(slim_m, slim_pal)]
	
	var bat_pal := {
		"H": Color(0.3, 0.15, 0.4),
		"B": Color(0.4, 0.2, 0.5),
		"S": Color(0.5, 0.3, 0.6),
		"E": Color(1.0, 0.3, 0.1),
	}
	var bat_m := [
		"............",
		".BB.........",
		"BBB..HHHH..B",
		"BBBBHSSSSHB.",
		".BBBHSESSH..",
		".BBBHSESSH..",
		"..BBBSSSS...",
		"...BBBBBB...",
		"............",
	]
	tex_bat = [make_sprite(bat_m, bat_pal)]
	
	var drg_pal := {
		"H": Color(0.5, 0.1, 0.1),
		"S": Color(0.7, 0.2, 0.15),
		"E": Color(1.0, 0.9, 0.1),
		"B": Color(0.5, 0.05, 0.05),
		"M": Color(1.0, 0.5, 0.1),
		"G": Color(0.9, 0.7, 0.2),
		"L": Color(0.15, 0.05, 0.05),
	}
	var drg_m := [
		"..................",
		"....HHHHHHHH......",
		"...HHHHHHHHHH.....",
		"..HHSSSSSSSSHH....",
		"..HSSESSSSESSH....",
		"..HSSSSSSSSSSH....",
		"..SSSMMMMMMSSS....",
		"...SSSSSSSSSS.....",
		"..BBBBBBBBBBBB....",
		".BBBBBBBBBBBBBB...",
		".BBBGGGGGGGGGBB...",
		".BBBBBBBBBBBBBB...",
		"..BBBBBBBBBBBB....",
		"..BB........BB....",
		"..LL........LL....",
	]
	tex_dragon = [make_sprite(drg_m, drg_pal)]

func init_party() -> void:
	party = [
		{"name": "Knight", "hp": 80, "max_hp": 80, "mp": 10, "max_mp": 10, "atk": 15, "def": 10, "level": 1, "xp": 0, "xp_next": 30, "sprite": 0, "defending": false, "magic": []},
		{"name": "Mage", "hp": 50, "max_hp": 50, "mp": 30, "max_mp": 30, "atk": 8, "def": 5, "level": 1, "xp": 0, "xp_next": 30, "sprite": 1, "defending": false, "magic": ["Fire", "Bolt"]},
		{"name": "White Mage", "hp": 60, "max_hp": 60, "mp": 25, "max_mp": 25, "atk": 10, "def": 8, "level": 1, "xp": 0, "xp_next": 30, "sprite": 2, "defending": false, "magic": ["Cure", "Holy"]},
	]
	gold = 0
	items = {"Potion": 3, "Ether": 2, "Elixir": 1}

func make_enemy(type_name: String) -> Dictionary:
	match type_name:
		"Goblin":
			return {"name": "Goblin", "hp": 30, "max_hp": 30, "atk": 8, "def": 5, "xp": 10, "gold": 5, "sprite": 0}
		"Slime":
			return {"name": "Slime", "hp": 45, "max_hp": 45, "atk": 6, "def": 8, "xp": 15, "gold": 8, "sprite": 1}
		"Bat":
			return {"name": "Bat", "hp": 20, "max_hp": 20, "atk": 10, "def": 3, "xp": 8, "gold": 5, "sprite": 2}
		"Dragon":
			return {"name": "Dragon", "hp": 200, "max_hp": 200, "atk": 25, "def": 10, "xp": 200, "gold": 100, "sprite": 3}
	return {"name": "Unknown", "hp": 10, "max_hp": 10, "atk": 5, "def": 0, "xp": 5, "gold": 2, "sprite": 0}

func sprite_for_enemy(e: Dictionary) -> Array:
	match e.sprite:
		0: return tex_goblin
		1: return tex_slime
		2: return tex_bat
		3: return tex_dragon
	return tex_goblin

func sprite_for_party(p: Dictionary) -> Array:
	match p.sprite:
		0: return tex_knight
		1: return tex_mage
		2: return tex_white_mage
	return tex_knight

func start_dungeon() -> void:
	current_floor = 1
	steps_since_battle = 0.0
	setup_dungeon_floor()
	state = State.DUNGEON

func setup_dungeon_floor() -> void:
	generate_maze()
	var start_cx: int = MAZE_COLS / 2
	var start_cy: int = MAZE_ROWS - 1
	player_pos = cell_center(start_cx, start_cy)
	exit_pos = cell_center(MAZE_COLS / 2, 0)
	player_angle = 0.0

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
	var current: int = 0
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
	wall_rects.clear()
	wall_rects.append(Rect2(0, 0, screen_size.x, WALL_THICK))
	wall_rects.append(Rect2(0, screen_size.y - WALL_THICK, screen_size.x, WALL_THICK))
	wall_rects.append(Rect2(0, 0, WALL_THICK, screen_size.y))
	wall_rects.append(Rect2(screen_size.x - WALL_THICK, 0, WALL_THICK, screen_size.y))
	for cy in range(1, MAZE_ROWS):
		for cx in range(MAZE_COLS):
			var idx: int = cy * MAZE_COLS + cx
			if maze_cells[idx].n:
				var x: float = cx * cell_w
				var y: float = cy * cell_h
				wall_rects.append(Rect2(x, y - WALL_THICK / 2.0, cell_w, WALL_THICK))
	for cy in range(MAZE_ROWS):
		for cx in range(1, MAZE_COLS):
			var idx: int = cy * MAZE_COLS + cx
			if maze_cells[idx].w:
				var x: float = cx * cell_w
				var y: float = cy * cell_h
				wall_rects.append(Rect2(x - WALL_THICK / 2.0, y, WALL_THICK, cell_h))

func cell_center(cx: int, cy: int) -> Vector2:
	return Vector2((cx + 0.5) * cell_w, (cy + 0.5) * cell_h)

func point_in_wall(pos: Vector2) -> bool:
	for w in wall_rects:
		if w.has_point(pos):
			return true
	return false

func player_can_move(pos: Vector2) -> bool:
	var r: float = PLAYER_RADIUS
	var points: Array = [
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

func update_dungeon(delta: float) -> void:
	if joy_dir.length() > 0.1:
		var v: Vector2 = joy_dir * 300.0 * delta
		var new_pos: Vector2 = player_pos + v
		if player_can_move(new_pos):
			player_pos = new_pos
			steps_since_battle += delta * 3.0
			if steps_since_battle >= STEPS_PER_ENCOUNTER:
				steps_since_battle = 0.0
				trigger_random_encounter()
				return
		else:
			if player_can_move(Vector2(new_pos.x, player_pos.y)):
				player_pos.x = new_pos.x
			if player_can_move(Vector2(player_pos.x, new_pos.y)):
				player_pos.y = new_pos.y
	if player_pos.distance_to(exit_pos) < 40.0:
		next_floor()

func next_floor() -> void:
	if current_floor >= TOTAL_FLOORS:
		start_battle("boss", true)
	else:
		current_floor += 1
		setup_dungeon_floor()
		steps_since_battle = 0.0

func trigger_random_encounter() -> void:
	var group: String = "weak"
	match current_floor:
		1: group = "weak"
		2: group = "medium"
		3: group = "hard"
		4: group = "hard"
	start_battle(group, false)

func start_battle(group: String, is_boss: bool) -> void:
	enemies.clear()
	is_boss_battle = is_boss
	match group:
		"weak":
			enemies.append(make_enemy("Goblin"))
		"medium":
			enemies.append(make_enemy("Goblin"))
			enemies.append(make_enemy("Slime"))
		"hard":
			enemies.append(make_enemy("Slime"))
			enemies.append(make_enemy("Bat"))
			enemies.append(make_enemy("Bat"))
		"boss":
			enemies.append(make_enemy("Dragon"))
	for p in party:
		p.defending = false
	build_turn_queue()
	current_turn = 0
	process_turn()

func build_turn_queue() -> void:
	turn_queue.clear()
	for i in party.size():
		if party[i].hp > 0:
			turn_queue.append({"side": "party", "idx": i})
	for i in enemies.size():
		if enemies[i].hp > 0:
			turn_queue.append({"side": "enemy", "idx": i})

func process_turn() -> void:
	if check_battle_over():
		return
	if current_turn >= turn_queue.size():
		build_turn_queue()
		current_turn = 0
		if turn_queue.is_empty():
			return
		for p in party:
			p.defending = false
	var actor: Dictionary = turn_queue[current_turn]
	if actor.side == "party":
		current_actor_party = true
		current_actor_idx = actor.idx
		if party[current_actor_idx].hp <= 0:
			current_turn += 1
			process_turn()
			return
		state = State.BATTLE_CMD
		menu_sel = 0
	else:
		current_actor_party = false
		current_actor_idx = actor.idx
		if enemies[current_actor_idx].hp <= 0:
			current_turn += 1
			process_turn()
			return
		execute_enemy_turn()

func execute_enemy_turn() -> void:
	var e: Dictionary = enemies[current_actor_idx]
	var targets: Array = []
	for i in party.size():
		if party[i].hp > 0:
			targets.append(i)
	if targets.is_empty():
		check_battle_over()
		return
	var t_idx: int = targets[randi() % targets.size()]
	var p: Dictionary = party[t_idx]
	var dmg: int = calc_damage(e.atk, p.def, p.defending)
	p.hp = max(0, p.hp - dmg)
	battle_message = "%s attacks %s for %d dmg!" % [e.name, p.name, dmg]
	message_timer = 0.9
	state = State.BATTLE_ANIM

func calc_damage(atk: int, def: int, defending: bool) -> int:
	var base: int = max(1, atk - def / 2)
	base += randi() % 5 - 2
	if defending:
		base = int(base / 2)
	return max(1, base)

func check_battle_over() -> bool:
	var enemies_alive: int = 0
	for e in enemies:
		if e.hp > 0:
			enemies_alive += 1
	if enemies_alive == 0:
		handle_victory()
		return true
	var party_alive: int = 0
	for p in party:
		if p.hp > 0:
			party_alive += 1
	if party_alive == 0:
		state = State.GAMEOVER
		return true
	return false

func handle_victory() -> void:
	var total_xp: int = 0
	var total_gold: int = 0
	for e in enemies:
		total_xp += e.xp
		total_gold += e.gold
	gold += total_gold
	levelup_messages.clear()
	levelup_messages.append("VICTORY! +%d XP  +%d Gold" % [total_xp, total_gold])
	for p in party:
		if p.hp <= 0:
			p.hp = 1
		p.xp += total_xp
		while p.xp >= p.xp_next:
			p.xp -= p.xp_next
			p.level += 1
			p.max_hp += 10
			p.hp = p.max_hp
			p.max_mp += 3
			p.mp = p.max_mp
			p.atk += 2
			p.def += 1
			p.xp_next = p.level * 30
			levelup_messages.append("%s reached Lv %d!" % [p.name, p.level])
	if randf() < 0.3:
		items["Potion"] = items.get("Potion", 0) + 1
		levelup_messages.append("Found Potion!")
	state = State.LEVELUP
	message_timer = 2.5

func first_alive_enemy() -> int:
	for i in enemies.size():
		if enemies[i].hp > 0:
			return i
	return 0

func first_alive_ally() -> int:
	for i in party.size():
		if party[i].hp > 0:
			return i
	return 0

func execute_party_action() -> void:
	var actor: Dictionary = party[current_actor_idx]
	match pending_action.type:
		"attack":
			var e: Dictionary = enemies[target_sel]
			var dmg: int = calc_damage(actor.atk, e.def, false)
			e.hp = max(0, e.hp - dmg)
			battle_message = "%s attacks %s for %d!" % [actor.name, e.name, dmg]
		"magic":
			var spell: String = pending_action.spell
			var sp: Dictionary = MAGIC_DATA[spell]
			actor.mp -= sp.mp
			if sp.type == "attack":
				var e: Dictionary = enemies[target_sel]
				var dmg: int = sp.power + randi() % 5 - 2
				e.hp = max(0, e.hp - dmg)
				battle_message = "%s casts %s! %d dmg!" % [actor.name, spell, dmg]
			elif sp.type == "heal":
				var p: Dictionary = party[target_sel]
				var heal: int = min(sp.power, p.max_hp - p.hp)
				p.hp += heal
				battle_message = "%s casts Cure! +%d HP" % [actor.name, heal]
		"item":
			use_item(pending_action.item, target_sel)
	message_timer = 0.9
	state = State.BATTLE_ANIM

func use_item(item_name: String, target_idx: int) -> void:
	var p: Dictionary = party[target_idx]
	match item_name:
		"Potion":
			var heal: int = min(30, p.max_hp - p.hp)
			p.hp += heal
			battle_message = "Potion -> %s +%d HP!" % [p.name, heal]
		"Ether":
			var heal: int = min(10, p.max_mp - p.mp)
			p.mp += heal
			battle_message = "Ether -> %s +%d MP!" % [p.name, heal]
		"Elixir":
			p.hp = p.max_hp
			p.mp = p.max_mp
			battle_message = "Elixir -> %s full heal!" % p.name
	items[item_name] -= 1

func _process(delta: float) -> void:
	if not _started:
		queue_redraw()
		return
	match state:
		State.DUNGEON:
			update_dungeon(delta)
		State.BATTLE_ANIM:
			message_timer -= delta
			if message_timer <= 0.0:
				if check_battle_over():
					pass
				else:
					current_turn += 1
					process_turn()
		State.LEVELUP:
			message_timer -= delta
			if message_timer <= 0.0:
				if is_boss_battle:
					state = State.VICTORY
				else:
					state = State.DUNGEON
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not _started:
		return
	if state == State.TITLE:
		if event is InputEventScreenTouch and event.pressed:
			init_party()
			start_dungeon()
	elif state == State.DUNGEON:
		if event is InputEventScreenTouch:
			if event.pressed:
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
	elif state == State.BATTLE_CMD:
		if event is InputEventScreenTouch and event.pressed:
			handle_battle_cmd_tap(event.position)
	elif state == State.BATTLE_MAGIC:
		if event is InputEventScreenTouch and event.pressed:
			handle_magic_tap(event.position)
	elif state == State.BATTLE_ITEM:
		if event is InputEventScreenTouch and event.pressed:
			handle_item_tap(event.position)
	elif state == State.BATTLE_TARGET:
		if event is InputEventScreenTouch and event.pressed:
			handle_target_tap(event.position)
	elif state == State.LEVELUP:
		if event is InputEventScreenTouch and event.pressed:
			if is_boss_battle:
				state = State.VICTORY
			else:
				state = State.DUNGEON
	elif state == State.GAMEOVER or state == State.VICTORY:
		if event is InputEventScreenTouch and event.pressed:
			init_party()
			state = State.TITLE

func handle_battle_cmd_tap(pos: Vector2) -> void:
	var btn_w: float = 220.0
	var btn_h: float = 90.0
	var gap: float = 15.0
	var total_w: float = btn_w * 4 + gap * 3
	var start_x: float = (screen_size.x - total_w) / 2.0
	var by: float = screen_size.y * 0.85
	for i in 4:
		var bx: float = start_x + i * (btn_w + gap)
		if Rect2(bx, by, btn_w, btn_h).has_point(pos):
			match i:
				0:
					pending_action = {"type": "attack"}
					pending_target_mode = "enemy"
					target_sel = first_alive_enemy()
					state = State.BATTLE_TARGET
				1:
					if party[current_actor_idx].magic.size() > 0:
						state = State.BATTLE_MAGIC
				2:
					state = State.BATTLE_ITEM
				3:
					party[current_actor_idx].defending = true
					battle_message = "%s defends!" % party[current_actor_idx].name
					message_timer = 0.7
					state = State.BATTLE_ANIM
			return

func handle_magic_tap(pos: Vector2) -> void:
	if Rect2(40, 40, 200, 70).has_point(pos):
		state = State.BATTLE_CMD
		return
	var caster: Dictionary = party[current_actor_idx]
	var spells: Array = caster.magic
	var btn_w: float = 500.0
	var btn_h: float = 80.0
	var gap: float = 15.0
	var total_h: float = btn_h * spells.size() + gap * (spells.size() - 1)
	var start_x: float = (screen_size.x - btn_w) / 2.0
	var start_y: float = screen_size.y * 0.5 - total_h / 2.0
	for i in spells.size():
		var by: float = start_y + i * (btn_h + gap)
		if Rect2(start_x, by, btn_w, btn_h).has_point(pos):
			var spell_name: String = spells[i]
			var sp: Dictionary = MAGIC_DATA[spell_name]
			if caster.mp >= sp.mp:
				pending_action = {"type": "magic", "spell": spell_name}
				if sp.type == "attack":
					pending_target_mode = "enemy"
					target_sel = first_alive_enemy()
				elif sp.type == "heal":
					pending_target_mode = "ally"
					target_sel = first_alive_ally()
				state = State.BATTLE_TARGET
			return

func handle_item_tap(pos: Vector2) -> void:
	if Rect2(40, 40, 200, 70).has_point(pos):
		state = State.BATTLE_CMD
		return
	var item_list: Array = []
	for k in items.keys():
		if items[k] > 0:
			item_list.append(k)
	if item_list.is_empty():
		state = State.BATTLE_CMD
		return
	var btn_w: float = 500.0
	var btn_h: float = 80.0
	var gap: float = 15.0
	var total_h: float = btn_h * item_list.size() + gap * (item_list.size() - 1)
	var start_x: float = (screen_size.x - btn_w) / 2.0
	var start_y: float = screen_size.y * 0.5 - total_h / 2.0
	for i in item_list.size():
		var by: float = start_y + i * (btn_h + gap)
		if Rect2(start_x, by, btn_w, btn_h).has_point(pos):
			pending_action = {"type": "item", "item": item_list[i]}
			pending_target_mode = "ally"
			target_sel = first_alive_ally()
			state = State.BATTLE_TARGET
			return

func handle_target_tap(pos: Vector2) -> void:
	if Rect2(40, 40, 200, 70).has_point(pos):
		state = State.BATTLE_CMD
		return
	if pending_target_mode == "enemy":
		var n: int = enemies.size()
		var area_x: float = screen_size.x * 0.1
		var area_w: float = screen_size.x * 0.8
		var slot_w: float = area_w / max(n, 1)
		for i in n:
			if enemies[i].hp <= 0:
				continue
			var cx: float = area_x + slot_w * (i + 0.5)
			var cy: float = screen_size.y * 0.22
			if pos.distance_to(Vector2(cx, cy)) < 150.0:
				target_sel = i
				execute_party_action()
				return
	elif pending_target_mode == "ally":
		var n: int = party.size()
		var area_x: float = screen_size.x * 0.1
		var area_w: float = screen_size.x * 0.8
		var slot_w: float = area_w / n
		for i in n:
			var cx: float = area_x + slot_w * (i + 0.5)
			var cy: float = screen_size.y * 0.62
			if pos.distance_to(Vector2(cx, cy)) < 150.0:
				if party[i].hp <= 0:
					continue
				target_sel = i
				execute_party_action()
				return

func _draw() -> void:
	var s: Vector2 = get_viewport_rect().size
	if s.x < 10.0 or s.y < 10.0:
		return
	if not _started:
		screen_size = s
		_started = true
		state = State.TITLE
		return
	match state:
		State.TITLE:
			draw_title()
		State.DUNGEON:
			draw_dungeon()
		State.BATTLE_CMD, State.BATTLE_MAGIC, State.BATTLE_ITEM, State.BATTLE_TARGET, State.BATTLE_ANIM:
			draw_battle()
			if state == State.BATTLE_CMD:
				draw_battle_menu()
			elif state == State.BATTLE_MAGIC:
				draw_magic_menu()
			elif state == State.BATTLE_ITEM:
				draw_item_menu()
			elif state == State.BATTLE_TARGET:
				draw_target_hint()
			elif state == State.BATTLE_ANIM:
				draw_message()
		State.LEVELUP:
			draw_levelup()
		State.GAMEOVER:
			draw_end("GAME OVER", Color(0.9, 0.2, 0.2), "Tap to return to title")
		State.VICTORY:
			draw_end("VICTORY!", Color(0.3, 1.0, 0.4), "You saved the realm!\nTap to return to title")

func draw_title() -> void:
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.05, 0.04, 0.15))
	for y in range(0, int(screen_size.y), 40):
		draw_line(Vector2(0, y), Vector2(screen_size.x, y), Color(0.08, 0.06, 0.18), 1.0)
	draw_string(font, Vector2(0, screen_size.y * 0.25), "FINAL FANTASY", HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 72, Color(0.9, 0.85, 0.5))
	draw_string(font, Vector2(0, screen_size.y * 0.33), "~ ZOMBIE METRO EDITION ~", HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 20, Color(0.7, 0.7, 0.8))
	draw_string(font, Vector2(0, screen_size.y * 0.48), "Press to start", HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 32, Color(1.0, 0.9, 0.3))
	draw_string(font, Vector2(0, screen_size.y * 0.85), "v13.0", HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 14, Color(0.5, 0.5, 0.6))

func draw_dungeon() -> void:
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.08, 0.06, 0.12))
	var tile: float = 80.0
	for tx in range(0, int(screen_size.x / tile) + 1):
		for ty in range(0, int(screen_size.y / tile) + 1):
			var alt: bool = (tx + ty) % 2 == 0
			var col: Color = Color(0.12, 0.11, 0.16) if alt else Color(0.09, 0.08, 0.13)
			draw_rect(Rect2(tx * tile, ty * tile, tile - 2, tile - 2), col)
	for w in wall_rects:
		draw_rect(w, Color(0.28, 0.25, 0.34))
		draw_rect(w, Color(0.45, 0.4, 0.55), false, 2.0)
		draw_rect(Rect2(w.position.x, w.position.y, w.size.x, 3), Color(0.5, 0.45, 0.6))
	# Exit
	draw_circle(exit_pos, 36.0, Color(0.3, 1.0, 0.4, 0.4))
	draw_circle(exit_pos, 24.0, Color(0.3, 1.0, 0.4))
	draw_circle(exit_pos, 12.0, Color(0.6, 1.0, 0.7))
	draw_string(font, exit_pos - Vector2(20, -45), "EXIT", HORIZONTAL_ALIGNMENT_CENTER, 40, 16, Color.WHITE)
	# Player
	draw_circle(player_pos + Vector2(2, 4), PLAYER_RADIUS * 0.9, Color(0, 0, 0, 0.4))
	if dungeon_tex_knight.size() > 0 and dungeon_tex_knight[0] != null:
		var size: float = PLAYER_RADIUS * 3.5
		draw_texture_rect(dungeon_tex_knight[0], Rect2(player_pos.x - size / 2.0, player_pos.y - size / 2.0, size, size), false)
	# HUD
	draw_string(font, Vector2(20, 40), "FLOOR %d / %d" % [current_floor, TOTAL_FLOORS], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.9, 0.9, 1.0))
	draw_string(font, Vector2(20, 68), "Gold: %d" % gold, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.85, 0.3))
	draw_string(font, Vector2(screen_size.x - 240, 40), "Party:", HORIZONTAL_ALIGNMENT_RIGHT, 220, 18, Color(0.9, 0.9, 1.0))
	var y: float = 66.0
	for p in party:
		draw_string(font, Vector2(screen_size.x - 240, y), "%s Lv%d  HP %d/%d" % [p.name, p.level, p.hp, p.max_hp], HORIZONTAL_ALIGNMENT_RIGHT, 220, 14, Color.WHITE)
		y += 20.0
	# Joystick
	if joy_active:
		draw_circle(joy_base, JOY_MAX_DIST, Color(1, 1, 1, 0.1))
		draw_circle(joy_base, JOY_MAX_DIST, Color(1, 1, 1, 0.4), false, 2.0)
		draw_circle(joy_base + joy_dir * JOY_MAX_DIST, 24.0, Color(1, 1, 1, 0.6))
	else:
		draw_arc(Vector2(140, screen_size.y - 140), 80.0, 0, TAU, 32, Color(1, 1, 1, 0.15), 2.0)

func draw_battle() -> void:
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.04, 0.03, 0.1))
	# Enemy area
	var n: int = enemies.size()
	var area_x: float = screen_size.x * 0.1
	var area_w: float = screen_size.x * 0.8
	var slot_w: float = area_w / max(n, 1)
	for i in n:
		var e: Dictionary = enemies[i]
		if e.hp <= 0:
			continue
		var cx: float = area_x + slot_w * (i + 0.5)
		var cy: float = screen_size.y * 0.22
		var tex: Array = sprite_for_enemy(e)
		if tex.size() > 0 and tex[0] != null:
			var sprite_size: float = 180.0
			draw_texture_rect(tex[0], Rect2(cx - sprite_size / 2.0, cy - sprite_size / 2.0, sprite_size, sprite_size), false)
		draw_string(font, Vector2(cx - 100, cy + 110), e.name, HORIZONTAL_ALIGNMENT_CENTER, 200, 20, Color.WHITE)
		var bar_w: float = 160.0
		var bar_h: float = 14.0
		var bar_x: float = cx - bar_w / 2.0
		var bar_y: float = cy + 120.0
		draw_rect(Rect2(bar_x, bar_y, bar_w, bar_h), Color(0.2, 0.0, 0.0))
		var hp_pct: float = float(e.hp) / e.max_hp
		draw_rect(Rect2(bar_x, bar_y, bar_w * hp_pct, bar_h), Color(0.9, 0.2, 0.2))
		draw_rect(Rect2(bar_x, bar_y, bar_w, bar_h), Color.WHITE, false, 1.0)
	# Party area
	var pn: int = party.size()
	var pslot_w: float = area_w / pn
	for i in pn:
		var p: Dictionary = party[i]
		var cx: float = area_x + pslot_w * (i + 0.5)
		var cy: float = screen_size.y * 0.62
		var tex: Array = sprite_for_party(p)
		if tex.size() > 0 and tex[0] != null:
			var sprite_size: float = 160.0
			var mod: Color = Color(1, 1, 1, 1)
			if p.hp <= 0:
				mod = Color(0.4, 0.4, 0.4, 0.7)
			draw_texture_rect(tex[0], Rect2(cx - sprite_size / 2.0, cy - sprite_size / 2.0, sprite_size, sprite_size), false, mod)
		draw_string(font, Vector2(cx - 100, cy + 90), "%s Lv%d" % [p.name, p.level], HORIZONTAL_ALIGNMENT_CENTER, 200, 16, Color.WHITE)
		var bar_w: float = 160.0
		var bar_h: float = 14.0
		var bar_x: float = cx - bar_w / 2.0
		var bar_y: float = cy + 100.0
		draw_rect(Rect2(bar_x, bar_y, bar_w, bar_h), Color(0.2, 0.0, 0.0))
		var hp_pct: float = float(p.hp) / p.max_hp
		if p.hp <= 0:
			hp_pct = 0.0
		draw_rect(Rect2(bar_x, bar_y, bar_w * hp_pct, bar_h), Color(0.3, 1.0, 0.3))
		draw_string(font, Vector2(bar_x + 2, bar_y + 12), "HP %d/%d" % [p.hp, p.max_hp], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
		draw_rect(Rect2(bar_x, bar_y + 20, bar_w, bar_h), Color(0.0, 0.0, 0.15))
		var mp_pct: float = float(p.mp) / p.max_mp
		draw_rect(Rect2(bar_x, bar_y + 20, bar_w * mp_pct, bar_h), Color(0.3, 0.6, 1.0))
		draw_string(font, Vector2(bar_x + 2, bar_y + 32), "MP %d/%d" % [p.mp, p.max_mp], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
		if (state == State.BATTLE_CMD or state == State.BATTLE_MAGIC or state == State.BATTLE_ITEM) and current_actor_party and i == current_actor_idx:
			draw_rect(Rect2(cx - 100, cy - 100, 200, 230), Color(0.4, 0.9, 1.0), false, 3.0)
		if p.defending and p.hp > 0:
			draw_string(font, Vector2(cx - 40, cy - 100), "DEF", HORIZONTAL_ALIGNMENT_CENTER, 80, 16, Color(0.5, 0.9, 1.0))

func draw_battle_menu() -> void:
	var btn_w: float = 220.0
	var btn_h: float = 90.0
	var gap: float = 15.0
	var total_w: float = btn_w * 4 + gap * 3
	var start_x: float = (screen_size.x - total_w) / 2.0
	var by: float = screen_size.y * 0.85
	var titles: Array = ["ATTACK", "MAGIC", "ITEM", "DEFEND"]
	for i in 4:
		var bx: float = start_x + i * (btn_w + gap)
		var rect: Rect2 = Rect2(bx, by, btn_w, btn_h)
		var col: Color = Color(0.2, 0.15, 0.25)
		var border: Color = Color(0.6, 0.4, 1.0)
		draw_rect(rect, col)
		draw_rect(rect, border, false, 3.0)
		draw_string(font, Vector2(bx, by + 55), titles[i], HORIZONTAL_ALIGNMENT_CENTER, btn_w, 24, Color.WHITE)
		if i == 1 and party[current_actor_idx].magic.size() == 0:
			draw_rect(rect, Color(0, 0, 0, 0.6))
	var actor: Dictionary = party[current_actor_idx]
	draw_string(font, Vector2(0, screen_size.y * 0.82), "%s's turn  |  HP %d/%d  MP %d/%d" % [actor.name, actor.hp, actor.max_hp, actor.mp, actor.max_mp], HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 18, Color(0.9, 0.9, 1.0))

func draw_magic_menu() -> void:
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0, 0, 0, 0.75))
	draw_string(font, Vector2(0, screen_size.y * 0.15), "MAGIC", HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 40, Color(1.0, 0.9, 0.3))
	var caster: Dictionary = party[current_actor_idx]
	var spells: Array = caster.magic
	var btn_w: float = 500.0
	var btn_h: float = 80.0
	var gap: float = 15.0
	var total_h: float = btn_h * spells.size() + gap * (spells.size() - 1)
	var start_x: float = (screen_size.x - btn_w) / 2.0
	var start_y: float = screen_size.y * 0.5 - total_h / 2.0
	for i in spells.size():
		var spell_name: String = spells[i]
		var sp: Dictionary = MAGIC_DATA[spell_name]
		var by: float = start_y + i * (btn_h + gap)
		var rect: Rect2 = Rect2(start_x, by, btn_w, btn_h)
		var col: Color = Color(0.2, 0.15, 0.35)
		var border: Color = Color(0.6, 0.4, 1.0)
		var enabled: bool = caster.mp >= sp.mp
		if not enabled:
			col = Color(0.15, 0.1, 0.15)
			border = Color(0.4, 0.3, 0.5)
		draw_rect(rect, col)
		draw_rect(rect, border, false, 3.0)
		draw_string(font, Vector2(start_x + 20, by + 45), spell_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE if enabled else Color(0.5, 0.5, 0.6))
		draw_string(font, Vector2(start_x + btn_w - 130, by + 45), "MP " + str(sp.mp), HORIZONTAL_ALIGNMENT_RIGHT, 110, 20, Color(0.3, 0.6, 1.0))
		var desc: String = "Power " + str(sp.power)
		if sp.type == "heal":
			desc = "Heal " + str(sp.power)
		draw_string(font, Vector2(start_x + 20, by + 70), desc, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.8, 0.8, 0.9))
	var back_rect: Rect2 = Rect2(40, 40, 200, 70)
	draw_rect(back_rect, Color(0.3, 0.1, 0.1))
	draw_rect(back_rect, Color(1.0, 0.4, 0.4), false, 3.0)
	draw_string(font, Vector2(40, 85), "< BACK", HORIZONTAL_ALIGNMENT_CENTER, 200, 22, Color.WHITE)

func draw_item_menu() -> void:
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0, 0, 0, 0.75))
	draw_string(font, Vector2(0, screen_size.y * 0.15), "ITEMS", HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 40, Color(1.0, 0.85, 0.3))
	var item_list: Array = []
	for k in items.keys():
		if items[k] > 0:
			item_list.append(k)
	var btn_w: float = 500.0
	var btn_h: float = 80.0
	var gap: float = 15.0
	var total_h: float = btn_h * item_list.size() + gap * (item_list.size() - 1)
	var start_x: float = (screen_size.x - btn_w) / 2.0
	var start_y: float = screen_size.y * 0.5 - total_h / 2.0
	var descs := {"Potion": "Restore 30 HP", "Ether": "Restore 10 MP", "Elixir": "Full HP + MP"}
	for i in item_list.size():
		var item_name: String = item_list[i]
		var count: int = items[item_name]
		var by: float = start_y + i * (btn_h + gap)
		var rect: Rect2 = Rect2(start_x, by, btn_w, btn_h)
		draw_rect(rect, Color(0.2, 0.15, 0.2))
		draw_rect(rect, Color(1.0, 0.85, 0.3), false, 3.0)
		draw_string(font, Vector2(start_x + 20, by + 45), "%s x%d" % [item_name, count], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
		draw_string(font, Vector2(start_x + 20, by + 70), descs.get(item_name, ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.8, 0.8, 0.9))
	var back_rect: Rect2 = Rect2(40, 40, 200, 70)
	draw_rect(back_rect, Color(0.3, 0.1, 0.1))
	draw_rect(back_rect, Color(1.0, 0.4, 0.4), false, 3.0)
	draw_string(font, Vector2(40, 85), "< BACK", HORIZONTAL_ALIGNMENT_CENTER, 200, 22, Color.WHITE)

func draw_target_hint() -> void:
	draw_string(font, Vector2(0, screen_size.y * 0.05), "SELECT TARGET", HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 28, Color(1.0, 0.9, 0.3))
	var back_rect: Rect2 = Rect2(40, 40, 200, 70)
	draw_rect(back_rect, Color(0.3, 0.1, 0.1))
	draw_rect(back_rect, Color(1.0, 0.4, 0.4), false, 3.0)
	draw_string(font, Vector2(40, 85), "< BACK", HORIZONTAL_ALIGNMENT_CENTER, 200, 22, Color.WHITE)
	if pending_target_mode == "enemy":
		var n: int = enemies.size()
		var area_x: float = screen_size.x * 0.1
		var area_w: float = screen_size.x * 0.8
		var slot_w: float = area_w / max(n, 1)
		for i in n:
			if enemies[i].hp <= 0:
				continue
			var cx: float = area_x + slot_w * (i + 0.5)
			var cy: float = screen_size.y * 0.22
			draw_arc(Vector2(cx, cy), 120.0, 0, TAU, 32, Color(1, 0.9, 0.3), 4.0)
	elif pending_target_mode == "ally":
		var n: int = party.size()
		var area_x: float = screen_size.x * 0.1
		var area_w: float = screen_size.x * 0.8
		var slot_w: float = area_w / n
		for i in n:
			if party[i].hp <= 0:
				continue
			var cx: float = area_x + slot_w * (i + 0.5)
			var cy: float = screen_size.y * 0.62
			draw_arc(Vector2(cx, cy), 120.0, 0, TAU, 32, Color(0.3, 1.0, 0.4), 4.0)

func draw_message() -> void:
	var box_w: float = screen_size.x * 0.85
	var box_h: float = 120.0
	var box_x: float = (screen_size.x - box_w) / 2.0
	var box_y: float = screen_size.y * 0.85
	draw_rect(Rect2(box_x, box_y, box_w, box_h), Color(0.05, 0.05, 0.15))
	draw_rect(Rect2(box_x, box_y, box_w, box_h), Color(0.5, 0.4, 0.8), false, 3.0)
	draw_string(font, Vector2(box_x, box_y + 70), battle_message, HORIZONTAL_ALIGNMENT_CENTER, box_w, 26, Color.WHITE)

func draw_levelup() -> void:
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.05, 0.03, 0.15))
	draw_string(font, Vector2(0, screen_size.y * 0.15), "VICTORY!", HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 56, Color(1.0, 0.9, 0.3))
	var y: float = screen_size.y * 0.3
	for msg in levelup_messages:
		draw_string(font, Vector2(0, y), msg, HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 26, Color.WHITE)
		y += 40.0
	draw_string(font, Vector2(0, screen_size.y * 0.85), "Tap to continue", HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 22, Color(0.7, 0.7, 0.8))

func draw_end(title: String, title_col: Color, sub: String) -> void:
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0, 0, 0, 0.85))
	draw_string(font, Vector2(0, screen_size.y * 0.4), title, HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 64, title_col)
	draw_multiline_string(font, Vector2(0, screen_size.y * 0.55), sub, HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 24, -1, Color.WHITE)
	draw_string(font, Vector2(0, screen_size.y * 0.75), "Kills: %d  Gold: %d" % [0, gold], HORIZONTAL_ALIGNMENT_CENTER, screen_size.x, 20, Color(0.85, 0.85, 0.9))
