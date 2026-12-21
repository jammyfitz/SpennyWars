extends Node2D

const PLAYER_SCRIPT = preload("res://Scripts/player.gd")
const JAMMY_SCRIPT = preload("res://Scripts/jammy_variant.gd")
const PULSE_SCRIPT = preload("res://Scripts/pulse_shot.gd")
const XP_POPUP_SCRIPT = preload("res://Scripts/xp_popup.gd")
const BACKGROUND_MUSIC = preload("res://Audio/SpennyWarsTheme.wav")
const SOUND_BULLET_SHOT = preload("res://Audio/SfxBulletShot.wav")
const SOUND_JAMMY_HIT = preload("res://Audio/SfxJammyHit.wav")
const SOUND_JAMMY_DISSOLVE = preload("res://Audio/SfxJammyDissolve.wav")
const SOUND_CASH_PICKUP = preload("res://Audio/SfxCashPickup.wav")
const SOUND_SPENNY_DAMAGE = preload("res://Audio/SfxSpennyDamage.wav")
const SOUND_LEVEL_UP = preload("res://Audio/SfxLevelUp.wav")
const SOUND_GAME_OVER = preload("res://Audio/SfxGameOver.wav")
const WORLD_SIZE := Vector2(3200.0, 2200.0)
const PLAYER_START_POSITION := WORLD_SIZE / 2.0
const OBJECTIVE_MIN_START_DISTANCE := 800.0
const OBJECTIVE_MIN_SEPARATION := 1200.0
const CASH_AMOUNT := 1000
const JAMMYTRON_INTERVAL := 20
const CASH_BAG_VALUES: Array[int] = [333, 333, 334]
const BANK_BAG_PICKUP_RADIUS := 34.0
const BANK_BAG_OFFSETS: Array[Vector2] = [Vector2(-92.0, 154.0), Vector2(0.0, 154.0), Vector2(92.0, 154.0)]
const BANK_SECURITY_PANEL_OFFSET := Vector2(230.0, 110.0)
const BANK_SECURITY_PANEL_RADIUS := 52.0
const BANK_ENTRY_BOUNDS := Rect2(Vector2(-190.0, -215.0), Vector2(380.0, 430.0))
const COMPLETION_JINGLE_SAMPLE_RATE := 22050
const COMPLETION_JINGLE_DURATION := 0.78
const MAX_GEAR_LEVEL := 5
const PLAYER_LEVELS_PER_GEAR := 10
const MAX_PLAYER_LEVEL := MAX_GEAR_LEVEL * PLAYER_LEVELS_PER_GEAR
const MAX_PLAYER_LEVEL_UPS_PER_GAME_LEVEL := 5
const BASE_MAX_HEALTH := 100
const MAX_HEALTH_PER_LEVEL := 10
const SPIKE_DAMAGE := 25
const JAMMY_SEPARATION_DISTANCE := 48.0
const PUDDLE_SPEED_MULTIPLIER := 0.55
const BASE_PUDDLE_ZONES := [
	Vector4(650.0, 1075.0, 70.0, 38.0), Vector4(1030.0, 1140.0, 70.0, 38.0),
	Vector4(1480.0, 1070.0, 70.0, 38.0), Vector4(1980.0, 1140.0, 70.0, 38.0),
	Vector4(2430.0, 1060.0, 70.0, 38.0), Vector4(760.0, 700.0, 70.0, 38.0),
	Vector4(2250.0, 1500.0, 70.0, 38.0)
]
const BASE_SPIKE_POSITIONS := [
	Vector2(460.0, 1000.0), Vector2(870.0, 1180.0), Vector2(1260.0, 1000.0),
	Vector2(1840.0, 1185.0), Vector2(2240.0, 1000.0), Vector2(2650.0, 1170.0)
]
const MAX_ADDITIONAL_HAZARDS := 24
const JAMMY_SPAWN_EDGE := 0
const JAMMY_SPAWN_GROUND := 1
const JAMMY_SPAWN_SKY := 2
const PLANTER_POSITIONS := [
	Vector2(520.0, 620.0), Vector2(840.0, 1560.0), Vector2(1100.0, 520.0),
	Vector2(1420.0, 1640.0), Vector2(1740.0, 600.0), Vector2(2050.0, 1580.0),
	Vector2(2380.0, 520.0), Vector2(2670.0, 1580.0)
]

var jammies: Array[Node2D] = []
var pulse_shots: Array[Node2D] = []
var player: Node2D
var world_camera: Camera2D
var background_music: AudioStreamPlayer
var bank_position := Vector2.ZERO
var extraction_position := Vector2.ZERO
var bank_bags_collected: Array[int] = []
var bank_lasers_disabled := false
var fork_spawned := false
var level_puddle_zones: Array[Vector4] = []
var level_spike_positions: Array[Vector2] = []
var score_label: Label
var progress_label: Label
var objective_label: Label
var health_bar: ProgressBar
var gear_label: Label
var overlay: ColorRect
var overlay_title: Label
var overlay_message: Label
var overlay_button: Button
var is_playing := false
var level_complete := false
var game_completed := false
var game_level := 1
var score := 0
var jammies_spawned_total := 0
var max_health := BASE_MAX_HEALTH
var health := BASE_MAX_HEALTH
var cash_collected := 0
var cash_balance := 0
var experience := 0
var player_level := 1
var player_level_ups_this_game_level := 0
var level_experience := 0
var experience_to_next_level := 100
var spawn_timer := 0.0
var shot_timer := 0.0
var hit_cooldown := 0.0
var spike_cooldown := 0.0


func _ready() -> void:
	player = PLAYER_SCRIPT.new()
	player.position = PLAYER_START_POSITION
	add_child(player)
	world_camera = Camera2D.new()
	world_camera.limit_left = 0
	world_camera.limit_top = 0
	world_camera.limit_right = int(WORLD_SIZE.x)
	world_camera.limit_bottom = int(WORLD_SIZE.y)
	world_camera.position_smoothing_enabled = true
	world_camera.position_smoothing_speed = 5.0
	player.add_child(world_camera)
	if not _randomize_objective_positions():
		return
	_build_interface()
	_start_background_music()
	_show_overlay(
		"SpennyWars",
		"Find the bank, disable its entrance lasers at the outside control panel, collect £1,000, then locate the helicopter to extract. Puddles slow you down; floor spikes and Jammy cuddles reduce your health.",
		"Start"
	)
	queue_redraw()


func _start_background_music() -> void:
	background_music = AudioStreamPlayer.new()
	background_music.name = "BackgroundMusic"
	background_music.stream = BACKGROUND_MUSIC
	background_music.volume_db = -12.0
	background_music.finished.connect(_restart_background_music)
	add_child(background_music)
	background_music.play()


func _restart_background_music() -> void:
	background_music.play()


func _play_sound_effect(stream: AudioStream, volume_db: float = -10.0) -> void:
	var effect_player := AudioStreamPlayer.new()
	effect_player.stream = stream
	effect_player.volume_db = volume_db
	effect_player.finished.connect(effect_player.queue_free)
	add_child(effect_player)
	effect_player.play()


func _process(delta: float) -> void:
	if not is_playing:
		return

	hit_cooldown = maxf(0.0, hit_cooldown - delta)
	spike_cooldown = maxf(0.0, spike_cooldown - delta)
	var movement := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		movement.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		movement.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		movement.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		movement.x += 1.0

	player.aim_at(get_global_mouse_position())
	var previous_player_position: Vector2 = player.position
	player.move_player(movement, delta, _movement_speed_multiplier())
	_constrain_player_to_bank(previous_player_position)

	var screen_size := get_viewport_rect().size
	player.position = Vector2(
		clampf(player.position.x, 24.0, WORLD_SIZE.x - 24.0),
		clampf(player.position.y, 24.0, WORLD_SIZE.y - 24.0)
	)

	shot_timer -= delta
	if shot_timer <= 0.0 and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_key_pressed(KEY_SPACE)):
		_fire_weapon()
		shot_timer = _fire_interval_for_gear()

	spawn_timer -= delta
	if spawn_timer <= 0.0:
		_spawn_jammy(screen_size)
		spawn_timer = maxf(0.55, 1.3 - score * 0.015)

	_move_jammies(delta)
	_move_pulse_shots(delta, WORLD_SIZE)
	_try_objective_interaction()
	if not is_playing:
		return
	_check_collisions()
	if not is_playing:
		return
	_check_spike_hazards()
	_update_score_label()
	_update_objective_label()


func _draw() -> void:
	_draw_floor(WORLD_SIZE)
	_draw_bank()
	_draw_fork_health_bar()
	_draw_extraction()
	for planter in PLANTER_POSITIONS:
		_draw_planter(planter)


func _draw_floor(size: Vector2) -> void:
	const TILE_SIZE := 96
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.105, 0.13, 0.15))
	for row in range(int(ceil(size.y / TILE_SIZE))):
		for column in range(int(ceil(size.x / TILE_SIZE))):
			var tile := Rect2(column * TILE_SIZE, row * TILE_SIZE, TILE_SIZE, TILE_SIZE)
			var shade := 0.018 if (row + column) % 2 == 0 else 0.0
			draw_rect(tile, Color(0.15 + shade, 0.18 + shade, 0.19 + shade))
			draw_line(tile.position, Vector2(tile.end.x, tile.position.y), Color(0.22, 0.25, 0.24), 1.0)
			draw_line(tile.position, Vector2(tile.position.x, tile.end.y), Color(0.22, 0.25, 0.24), 1.0)

	for puddle in level_puddle_zones:
		_draw_puddle(Vector2(puddle.x, puddle.y), Vector2(puddle.z, puddle.w))
	for spike in level_spike_positions:
		_draw_spike_trap(spike)

	# Scuffs and floor fixtures break up long stretches of tile.
	for mark in [
		Vector2(390.0, 840.0), Vector2(680.0, 1320.0), Vector2(960.0, 770.0),
		Vector2(1210.0, 1370.0), Vector2(1510.0, 830.0), Vector2(1810.0, 1325.0),
		Vector2(2130.0, 770.0), Vector2(2440.0, 1370.0), Vector2(2730.0, 820.0)
	]:
		draw_line(mark, mark + Vector2(18.0, 5.0), Color(0.29, 0.31, 0.28, 0.8), 2.0)
		draw_line(mark + Vector2(5.0, 9.0), mark + Vector2(25.0, 12.0), Color(0.29, 0.31, 0.28, 0.65), 1.5)


func _draw_puddle(center: Vector2, radii: Vector2) -> void:
	var points := PackedVector2Array()
	for index in range(24):
		var angle := TAU * float(index) / 24.0
		var wobble := 1.0 + 0.08 * sin(angle * 3.0)
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y) * wobble)
	draw_colored_polygon(points, Color(0.015, 0.055, 0.19, 0.97))
	draw_arc(center, 29.0, PI + 0.25, TAU - 0.35, 24, Color(0.12, 0.27, 0.55, 0.82), 2.0, true)
	draw_line(center + Vector2(-30.0, -7.0), center + Vector2(-6.0, -14.0), Color(0.32, 0.45, 0.69, 0.72), 2.0, true)


func _draw_spike_trap(center: Vector2) -> void:
	draw_rect(Rect2(center - Vector2(31.0, 31.0), Vector2(62.0, 62.0)), Color(0.08, 0.1, 0.12, 0.9))
	for row in range(7):
		for column in range(7):
			var spike_center := center + Vector2(-24.0 + column * 8.0, -24.0 + row * 8.0)
			var spike_color := Color(0.78, 0.81, 0.78) if (row + column) % 2 == 0 else Color(0.55, 0.61, 0.62)
			draw_colored_polygon(PackedVector2Array([
				spike_center + Vector2(-2.7, 2.0),
				spike_center + Vector2(0.0, -3.8),
				spike_center + Vector2(2.7, 2.0)
			]), spike_color)
	draw_rect(Rect2(center - Vector2(31.0, 31.0), Vector2(62.0, 62.0)), Color(0.45, 0.19, 0.16), false, 2.0)


func _draw_bank() -> void:
	var building := Rect2(bank_position - Vector2(180.0, 205.0), Vector2(360.0, 410.0))
	draw_rect(building.grow(12.0), Color(0.055, 0.07, 0.08))
	draw_rect(building, Color(0.88, 0.9, 0.89))
	draw_rect(Rect2(building.position + Vector2(14.0, 14.0), Vector2(332.0, 382.0)), Color(0.96, 0.97, 0.94))
	draw_colored_polygon(PackedVector2Array([
		bank_position + Vector2(-198.0, -180.0), bank_position + Vector2(0.0, -258.0),
		bank_position + Vector2(198.0, -180.0)
	]), Color(0.84, 0.87, 0.86))
	draw_rect(Rect2(bank_position + Vector2(-124.0, -140.0), Vector2(248.0, 342.0)), Color(0.25, 0.33, 0.35))
	draw_rect(Rect2(bank_position + Vector2(-108.0, -124.0), Vector2(216.0, 326.0)), Color(0.12, 0.19, 0.21))
	for pillar_x in [-91.0, 66.0]:
		draw_rect(Rect2(bank_position + Vector2(pillar_x, -126.0), Vector2(25.0, 312.0)), Color(1.0, 1.0, 0.98))
		draw_rect(Rect2(bank_position + Vector2(pillar_x - 5.0, -132.0), Vector2(35.0, 10.0)), Color(0.88, 0.9, 0.89))
		draw_rect(Rect2(bank_position + Vector2(pillar_x - 5.0, 182.0), Vector2(35.0, 10.0)), Color(0.88, 0.9, 0.89))
	draw_string(ThemeDB.fallback_font, bank_position + Vector2(-35.0, -166.0), "FIRST NATIONAL BANK", HORIZONTAL_ALIGNMENT_CENTER, 70.0, 18, Color(0.12, 0.19, 0.21))
	_draw_bank_security_panel()
	_draw_bank_laser_gate()
	if bank_lasers_disabled:
		for bag_index in range(BANK_BAG_OFFSETS.size()):
			if bag_index not in bank_bags_collected:
				_draw_money_bag(bank_position + BANK_BAG_OFFSETS[bag_index])


func _draw_bank_security_panel() -> void:
	var panel_position := bank_position + BANK_SECURITY_PANEL_OFFSET
	var panel_color := Color(0.22, 0.9, 0.48) if bank_lasers_disabled else Color(0.95, 0.2, 0.15)
	draw_rect(Rect2(panel_position - Vector2(17.0, 22.0), Vector2(34.0, 44.0)), Color(0.12, 0.15, 0.18))
	draw_rect(Rect2(panel_position - Vector2(12.0, 17.0), Vector2(24.0, 34.0)), panel_color)
	draw_circle(panel_position + Vector2(0.0, -8.0), 4.0, Color(1.0, 0.95, 0.8))
	if player.position.distance_to(panel_position) <= BANK_SECURITY_PANEL_RADIUS * 2.5 and not bank_lasers_disabled:
		draw_arc(panel_position, 29.0, 0.0, TAU, 28, Color(1.0, 0.32, 0.22, 0.82), 2.0, true)


func _draw_bank_laser_gate() -> void:
	if bank_lasers_disabled:
		return
	var gate_y := bank_position.y + 105.0
	var beam_color := Color(1.0, 0.15, 0.12, 0.92)
	for beam_offset in [-16.0, 0.0, 16.0]:
		var beam_y: float = gate_y + float(beam_offset)
		draw_line(Vector2(bank_position.x - 104.0, beam_y), Vector2(bank_position.x + 104.0, beam_y), beam_color, 3.5, true)
		draw_line(Vector2(bank_position.x - 104.0, beam_y), Vector2(bank_position.x + 104.0, beam_y), Color(1.0, 0.72, 0.68, 0.72), 1.0, true)
	for emitter_x in [-110.0, 110.0]:
		draw_circle(Vector2(bank_position.x + emitter_x, gate_y), 8.0, Color(0.36, 0.08, 0.08))
		draw_circle(Vector2(bank_position.x + emitter_x, gate_y), 4.0, beam_color)


func _draw_fork_health_bar() -> void:
	for jammy in jammies:
		if jammy.variant_type != JAMMY_SCRIPT.FORK or jammy.is_going_home:
			continue
		var bar_position: Vector2 = jammy.position + Vector2(-62.0, -174.0)
		draw_rect(Rect2(bar_position, Vector2(124.0, 10.0)), Color(0.12, 0.035, 0.04, 0.9))
		var health_fraction: float = clampf(jammy.health / jammy.max_health, 0.0, 1.0)
		draw_rect(Rect2(bar_position + Vector2(2.0, 2.0), Vector2(120.0 * health_fraction, 6.0)), Color(0.95, 0.12, 0.2))
		draw_string(ThemeDB.fallback_font, bar_position + Vector2(0.0, -6.0), "FORK — BOSS", HORIZONTAL_ALIGNMENT_CENTER, 124.0, 10, Color(1.0, 0.62, 0.68))


func _draw_money_bag(center: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-11.0, -12.0), center + Vector2(11.0, -12.0),
		center + Vector2(15.0, 1.0), center + Vector2(12.0, 13.0),
		center + Vector2(-12.0, 13.0), center + Vector2(-15.0, 1.0)
	]), Color(0.68, 0.48, 0.19))
	draw_rect(Rect2(center + Vector2(-7.0, -16.0), Vector2(14.0, 5.0)), Color(0.78, 0.59, 0.27))
	draw_string(ThemeDB.fallback_font, center + Vector2(-5.0, 7.0), "£", HORIZONTAL_ALIGNMENT_LEFT, 12.0, 13, Color(1.0, 0.91, 0.61))


func _draw_extraction() -> void:
	var pad_color := Color(0.29, 0.78, 0.76, 0.9) if cash_collected > 0 else Color(0.47, 0.52, 0.52, 0.85)
	draw_circle(extraction_position, 68.0, Color(0.08, 0.12, 0.13, 0.8))
	draw_arc(extraction_position, 68.0, 0.0, TAU, 48, pad_color, 4.0, true)
	draw_arc(extraction_position, 57.0, 0.0, TAU, 40, pad_color, 2.0, true)

	var helicopter_body := extraction_position
	draw_colored_polygon(PackedVector2Array([
		helicopter_body + Vector2(-31.0, -3.0), helicopter_body + Vector2(-18.0, -13.0),
		helicopter_body + Vector2(17.0, -13.0), helicopter_body + Vector2(32.0, -4.0),
		helicopter_body + Vector2(17.0, 13.0), helicopter_body + Vector2(-18.0, 13.0)
	]), Color(0.86, 0.65, 0.22))
	draw_circle(helicopter_body + Vector2(-15.0, 0.0), 10.0, Color(0.36, 0.69, 0.78))
	draw_line(helicopter_body + Vector2(19.0, 0.0), helicopter_body + Vector2(47.0, 0.0), Color(0.77, 0.81, 0.76), 4.0, true)
	draw_line(helicopter_body + Vector2(44.0, -8.0), helicopter_body + Vector2(44.0, 8.0), Color(0.77, 0.81, 0.76), 3.0, true)
	draw_line(helicopter_body + Vector2(-2.0, -2.0), helicopter_body + Vector2(-2.0, -31.0), Color(0.76, 0.82, 0.84), 3.0, true)
	draw_line(helicopter_body + Vector2(-32.0, -31.0), helicopter_body + Vector2(28.0, -31.0), Color(0.76, 0.82, 0.84), 3.0, true)
	draw_circle(helicopter_body + Vector2(-2.0, -31.0), 4.0, Color(0.91, 0.83, 0.52))
	draw_line(helicopter_body + Vector2(-19.0, 14.0), helicopter_body + Vector2(19.0, 14.0), Color(0.17, 0.2, 0.22), 3.0, true)
	draw_string(ThemeDB.fallback_font, extraction_position + Vector2(-42.0, 91.0), "HELICOPTER", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, pad_color)


func _draw_planter(center: Vector2) -> void:
	draw_rect(Rect2(center - Vector2(27.0, 13.0), Vector2(54.0, 26.0)), Color(0.24, 0.16, 0.12))
	draw_rect(Rect2(center - Vector2(23.0, 10.0), Vector2(46.0, 20.0)), Color(0.16, 0.25, 0.19))
	for leaf in [Vector2(-12.0, 0.0), Vector2(0.0, -4.0), Vector2(12.0, 1.0)]:
		draw_circle(center + leaf, 7.0, Color(0.28, 0.43, 0.27))


func _build_interface() -> void:
	var canvas_layer := CanvasLayer.new()
	add_child(canvas_layer)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas_layer.add_child(root)

	score_label = Label.new()
	score_label.position = Vector2(20.0, 12.0)
	score_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_label.add_theme_font_size_override("font_size", 16)
	score_label.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0))
	root.add_child(score_label)

	progress_label = Label.new()
	progress_label.position = Vector2(20.0, 36.0)
	progress_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress_label.add_theme_font_size_override("font_size", 15)
	progress_label.add_theme_color_override("font_color", Color(0.47, 0.86, 1.0))
	root.add_child(progress_label)

	objective_label = Label.new()
	objective_label.position = Vector2(20.0, 60.0)
	objective_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_label.add_theme_font_size_override("font_size", 16)
	objective_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.43))
	root.add_child(objective_label)

	health_bar = ProgressBar.new()
	health_bar.position = Vector2(20.0, 88.0)
	health_bar.custom_minimum_size = Vector2(240.0, 20.0)
	health_bar.size = Vector2(240.0, 20.0)
	health_bar.min_value = 0.0
	health_bar.max_value = max_health
	health_bar.value = health
	health_bar.show_percentage = true
	health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var health_fill := StyleBoxFlat.new()
	health_fill.bg_color = Color(0.28, 0.78, 0.42)
	health_bar.add_theme_stylebox_override("fill", health_fill)
	var health_background := StyleBoxFlat.new()
	health_background.bg_color = Color(0.12, 0.16, 0.18)
	health_bar.add_theme_stylebox_override("background", health_background)
	root.add_child(health_bar)

	gear_label = Label.new()
	gear_label.position = Vector2(20.0, 112.0)
	gear_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gear_label.add_theme_font_size_override("font_size", 15)
	root.add_child(gear_label)
	_update_gear_status()

	var help_label := Label.new()
	help_label.anchor_left = 1.0
	help_label.anchor_right = 1.0
	help_label.offset_left = -400.0
	help_label.offset_right = -20.0
	help_label.offset_top = 18.0
	help_label.offset_bottom = 78.0
	help_label.text = "Move: WASD / arrows\nAim: mouse    Fire bullets: click / Space\nInteract: E\nPuddles slow; spikes hurt"
	help_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	help_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	help_label.add_theme_font_size_override("font_size", 14)
	help_label.add_theme_color_override("font_color", Color(0.72, 0.8, 0.9))
	root.add_child(help_label)

	overlay = ColorRect.new()
	overlay.color = Color(0.025, 0.04, 0.08, 0.86)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(480.0, 280.0)
	center.add_child(panel)

	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 18)
	panel.add_child(content)

	overlay_title = Label.new()
	overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_title.add_theme_font_size_override("font_size", 34)
	content.add_child(overlay_title)

	overlay_message = Label.new()
	overlay_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	overlay_message.custom_minimum_size = Vector2(420.0, 70.0)
	overlay_message.add_theme_font_size_override("font_size", 18)
	content.add_child(overlay_message)

	overlay_button = Button.new()
	overlay_button.custom_minimum_size = Vector2(210.0, 52.0)
	overlay_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	overlay_button.add_theme_font_size_override("font_size", 20)
	overlay_button.pressed.connect(_start_game)
	content.add_child(overlay_button)


func _start_game() -> void:
	if level_complete:
		game_level += 1
		level_complete = false
	else:
		for jammy in jammies:
			jammy.queue_free()
		jammies.clear()
		fork_spawned = false
		game_completed = false
		game_level = 1
		score = 0
		jammies_spawned_total = 0
		max_health = BASE_MAX_HEALTH
		health = max_health
		experience = 0
		player_level = 1
		level_experience = 0
		experience_to_next_level = 100
		health_bar.max_value = max_health
		level_complete = false
	_update_gear_status()
	_begin_level()


func _begin_level() -> void:
	if not _generate_level_hazards() or not _randomize_objective_positions():
		return
	if not background_music.finished.is_connected(_restart_background_music):
		background_music.finished.connect(_restart_background_music)
	if not background_music.playing:
		background_music.play()
	bank_bags_collected.clear()
	bank_lasers_disabled = false
	for jammy_index in range(jammies.size() - 1, -1, -1):
		var jammy = jammies[jammy_index]
		if jammy.variant_type == JAMMY_SCRIPT.FORK and not jammy.is_going_home:
			continue
		jammy.queue_free()
		jammies.remove_at(jammy_index)
	for pulse in pulse_shots:
		pulse.queue_free()
	pulse_shots.clear()
	player_level_ups_this_game_level = 0
	player.position = PLAYER_START_POSITION
	cash_collected = 0
	spawn_timer = 0.8
	shot_timer = 0.0
	hit_cooldown = 0.0
	spike_cooldown = 0.0
	is_playing = true
	_spawn_fork_boss_if_ready()
	overlay.visible = false
	_update_score_label()
	_update_objective_label()
	queue_redraw()


func _generate_level_hazards() -> bool:
	level_puddle_zones.clear()
	level_spike_positions.clear()
	for puddle in BASE_PUDDLE_ZONES:
		level_puddle_zones.append(puddle)
	for spike in BASE_SPIKE_POSITIONS:
		level_spike_positions.append(spike)

	var additional_hazards := mini(game_level - 1, MAX_ADDITIONAL_HAZARDS)
	for index in range(additional_hazards):
		var placed_puddle := false
		for attempt in range(500):
			var candidate := Vector2(randf_range(180.0, WORLD_SIZE.x - 180.0), randf_range(180.0, WORLD_SIZE.y - 180.0))
			if _is_hazard_location_clear(candidate, 150.0):
				level_puddle_zones.append(Vector4(candidate.x, candidate.y, 70.0, 38.0))
				placed_puddle = true
				break
		if not placed_puddle:
			push_error("Unable to place the additional puddle for game level %d." % game_level)
			return false

		var placed_spikes := false
		for attempt in range(500):
			var candidate := Vector2(randf_range(180.0, WORLD_SIZE.x - 180.0), randf_range(180.0, WORLD_SIZE.y - 180.0))
			if _is_hazard_location_clear(candidate, 125.0):
				level_spike_positions.append(candidate)
				placed_spikes = true
				break
		if not placed_spikes:
			push_error("Unable to place the additional spike trap for game level %d." % game_level)
			return false
	return true


func _is_hazard_location_clear(candidate: Vector2, separation: float) -> bool:
	if candidate.distance_to(PLAYER_START_POSITION) < 280.0:
		return false
	for planter in PLANTER_POSITIONS:
		if candidate.distance_to(planter) < 115.0:
			return false
	for puddle in level_puddle_zones:
		if candidate.distance_to(Vector2(puddle.x, puddle.y)) < separation:
			return false
	for spike in level_spike_positions:
		if candidate.distance_to(spike) < separation:
			return false
	return true


func _randomize_objective_positions() -> bool:
	var candidates: Array[Vector2] = []
	for x in range(320, int(WORLD_SIZE.x) - 320, 160):
		for y in range(320, int(WORLD_SIZE.y) - 320, 160):
			var candidate := Vector2(x, y)
			if candidate.distance_to(PLAYER_START_POSITION) >= OBJECTIVE_MIN_START_DISTANCE and _is_objective_location_clear(candidate):
				candidates.append(candidate)

	candidates.shuffle()
	for bank_candidate in candidates:
		var extraction_candidates: Array[Vector2] = []
		for candidate in candidates:
			if candidate.distance_to(bank_candidate) >= OBJECTIVE_MIN_SEPARATION:
				extraction_candidates.append(candidate)
		if not extraction_candidates.is_empty():
			bank_position = bank_candidate
			extraction_position = extraction_candidates.pick_random()
			return true

	push_error("Unable to place the bank and helicopter far from Spenny and one another.")
	return false


func _is_objective_location_clear(candidate: Vector2) -> bool:
	for puddle in level_puddle_zones:
		if (candidate - Vector2(puddle.x, puddle.y)).length() < 300.0:
			return false
	for spike in level_spike_positions:
		if candidate.distance_to(spike) < 260.0:
			return false
	for planter in PLANTER_POSITIONS:
		if candidate.distance_to(planter) < 280.0:
			return false
	return true


func _show_overlay(title: String, message: String, button_text: String) -> void:
	overlay_title.text = title
	overlay_message.text = message
	overlay_button.text = button_text
	overlay.visible = true


func _try_objective_interaction() -> void:
	if Input.is_key_pressed(KEY_E):
		_interact_with_objective()


func _interact_with_objective() -> void:
	var security_panel_position := bank_position + BANK_SECURITY_PANEL_OFFSET
	if not bank_lasers_disabled:
		if player.position.distance_to(security_panel_position) <= BANK_SECURITY_PANEL_RADIUS:
			bank_lasers_disabled = true
			_play_sound_effect(SOUND_CASH_PICKUP)
			_update_objective_label()
			queue_redraw()
		return
	if bank_bags_collected.size() < BANK_BAG_OFFSETS.size():
		for bag_index in range(BANK_BAG_OFFSETS.size()):
			if bag_index in bank_bags_collected:
				continue
			var bag_position: Vector2 = bank_position + BANK_BAG_OFFSETS[bag_index]
			if player.position.distance_to(bag_position) <= BANK_BAG_PICKUP_RADIUS:
				bank_bags_collected.append(bag_index)
				cash_collected += CASH_BAG_VALUES[bag_index]
				_play_sound_effect(SOUND_CASH_PICKUP)
				_update_score_label()
				_update_objective_label()
				queue_redraw()
				return
	if bank_bags_collected.size() == BANK_BAG_OFFSETS.size() and cash_collected > 0:
		if player.position.distance_to(extraction_position) <= 78.0:
			_complete_level()


func _update_objective_label() -> void:
	var level_prefix := "Level %d — " % game_level
	if not bank_lasers_disabled:
		var security_panel_position := bank_position + BANK_SECURITY_PANEL_OFFSET
		if player.position.distance_to(security_panel_position) <= BANK_SECURITY_PANEL_RADIUS:
			objective_label.text = level_prefix + "Press E to disable the bank's laser security"
		elif player.position.distance_to(bank_position) <= 360.0:
			objective_label.text = level_prefix + "Bank locked: find the outside control panel and disable its lasers"
		else:
			objective_label.text = level_prefix + "Objective 1/2: Find the bank and disable its laser security"
		return
	if bank_bags_collected.size() < BANK_BAG_OFFSETS.size():
		var nearby_bag := -1
		for bag_index in range(BANK_BAG_OFFSETS.size()):
			if bag_index in bank_bags_collected:
				continue
			var bag_position: Vector2 = bank_position + BANK_BAG_OFFSETS[bag_index]
			if player.position.distance_to(bag_position) <= BANK_BAG_PICKUP_RADIUS:
				nearby_bag = bag_index
				break
		if nearby_bag >= 0:
			objective_label.text = level_prefix + "Press E to collect this money bag (%d/%d) — £%s collected" % [
				bank_bags_collected.size() + 1, BANK_BAG_OFFSETS.size(), _format_money(cash_collected)
			]
		elif player.position.distance_to(bank_position) <= 200.0:
			objective_label.text = level_prefix + "Collect the separate money bags: %d/%d" % [
				bank_bags_collected.size(), BANK_BAG_OFFSETS.size()
			]
		else:
			objective_label.text = level_prefix + "Objective 1/2: Find the bank and collect all three money bags"
	elif player.position.distance_to(extraction_position) <= 78.0:
		objective_label.text = level_prefix + "Cash secured: £%s — press E to extract" % _format_money(cash_collected)
	else:
		objective_label.text = level_prefix + "Objective 2/2: Find the helicopter with £%s" % _format_money(cash_collected)


func _complete_game() -> void:
	is_playing = false
	level_complete = false
	game_completed = true
	if background_music.finished.is_connected(_restart_background_music):
		background_music.finished.disconnect(_restart_background_music)
	background_music.stop()
	_play_completion_jingle()
	var secured_cash := cash_collected
	cash_balance += secured_cash
	cash_collected = 0
	_update_score_label()
	_show_overlay(
		"SpennyWars complete!",
		"Spenny defeated Fork and saved the day! You banked £%s. Wallet: £%s." % [
			_format_money(secured_cash), _format_money(cash_balance)
		],
		"Play again"
	)


func _complete_level() -> void:
	is_playing = false
	level_complete = true
	if background_music.finished.is_connected(_restart_background_music):
		background_music.finished.disconnect(_restart_background_music)
	background_music.stop()
	_play_completion_jingle()
	var extracted_cash := cash_collected
	cash_balance += extracted_cash
	cash_collected = 0
	_update_score_label()
	_show_overlay(
		"Level %d complete!" % game_level,
		"Congratulations you've completed the level! But Jammy just wants to cuddle you even more now!!\nYou banked £%s. Wallet: £%s. The next level will have slightly tougher Jammys." % [
			_format_money(extracted_cash), _format_money(cash_balance)
		],
		"Next level"
	)


func _play_completion_jingle() -> void:
	const NOTE_FREQUENCIES := [523.25, 659.25, 783.99, 1046.5]
	var sample_count := int(COMPLETION_JINGLE_SAMPLE_RATE * COMPLETION_JINGLE_DURATION)
	var samples := PackedByteArray()
	samples.resize(sample_count * 2)
	for sample_index in range(sample_count):
		var elapsed := float(sample_index) / COMPLETION_JINGLE_SAMPLE_RATE
		var note_index := mini(int(elapsed / 0.16), NOTE_FREQUENCIES.size() - 1)
		var note_elapsed := elapsed - note_index * 0.16
		var envelope := minf(1.0, note_elapsed * 55.0) * exp(-note_elapsed * 4.5)
		var frequency: float = NOTE_FREQUENCIES[note_index]
		var tone := sin(TAU * frequency * note_elapsed) + 0.24 * sin(TAU * frequency * 2.0 * note_elapsed)
		var sample := clampi(roundi(tone * envelope * 7500.0), -32768, 32767)
		samples.encode_s16(sample_index * 2, sample)

	var jingle := AudioStreamWAV.new()
	jingle.format = AudioStreamWAV.FORMAT_16_BITS
	jingle.mix_rate = COMPLETION_JINGLE_SAMPLE_RATE
	jingle.data = samples
	var jingle_player := AudioStreamPlayer.new()
	jingle_player.name = "CompletionJingle"
	jingle_player.stream = jingle
	jingle_player.volume_db = -6.0
	jingle_player.finished.connect(jingle_player.queue_free)
	add_child(jingle_player)
	jingle_player.play()


func _format_money(amount: int) -> String:
	var digits := str(amount)
	if digits.length() <= 3:
		return digits
	return digits.substr(0, digits.length() - 3) + "," + digits.substr(digits.length() - 3)


func _fire_interval_for_gear() -> float:
	match player.gear_level:
		2:
			return 0.085
		3:
			return 0.14
		4:
			return 0.075
		5:
			return 0.3
		_:
			return 0.15


func _fire_weapon() -> void:
	var forward: Vector2 = player.aim_direction
	_play_sound_effect(SOUND_BULLET_SHOT, -18.0)
	match player.gear_level:
		3:
			_spawn_gear_projectile(forward.rotated(-0.12), -forward.orthogonal() * 5.0, 1.5, 600.0, 1.0, false)
			_spawn_gear_projectile(forward, Vector2.ZERO, 1.5, 600.0, 1.0, false)
			_spawn_gear_projectile(forward.rotated(0.12), forward.orthogonal() * 5.0, 1.5, 600.0, 1.0, false)
		4:
			_spawn_gear_projectile(forward.rotated(randf_range(-0.07, 0.07)), Vector2.ZERO, 1.5, 470.0, 0.9, true)
		5:
			_spawn_gear_projectile(forward, Vector2.ZERO, 1000.0, 1900.0, 2.4, false, true)
		2:
			_spawn_gear_projectile(forward, Vector2.ZERO, 2.0, 620.0, 1.5, false)
		_:
			_spawn_gear_projectile(forward, Vector2.ZERO, 1.0, 540.0, 1.5, false)


func _spawn_gear_projectile(direction: Vector2, offset: Vector2, damage: float, speed: float, lifetime: float, is_flame: bool, is_laser: bool = false) -> void:
	var pulse = PULSE_SCRIPT.new()
	pulse.position = player.position + Vector2(0.0, -23.0) + player.aim_direction * 28.0 + offset
	pulse.damage = damage
	pulse.velocity = direction * speed
	pulse.lifetime = lifetime
	pulse.weapon_gear = player.gear_level
	pulse.is_flame = is_flame
	pulse.is_laser = is_laser
	add_child(pulse)
	pulse_shots.append(pulse)


func _spawn_jammy(screen_size: Vector2) -> void:
	var spawn_style := randi_range(JAMMY_SPAWN_EDGE, JAMMY_SPAWN_SKY)
	var half_view := screen_size * 0.5 + Vector2(28.0, 28.0)
	var valid_sides: Array[int] = []
	if player.position.x - half_view.x > 24.0:
		valid_sides.append(0)
	if player.position.x + half_view.x < WORLD_SIZE.x - 24.0:
		valid_sides.append(1)
	if player.position.y - half_view.y > 24.0:
		valid_sides.append(2)
	if player.position.y + half_view.y < WORLD_SIZE.y - 24.0:
		valid_sides.append(3)

	if spawn_style == JAMMY_SPAWN_EDGE and valid_sides.is_empty():
		spawn_style = randi_range(JAMMY_SPAWN_GROUND, JAMMY_SPAWN_SKY)

	var position: Vector2
	if spawn_style == JAMMY_SPAWN_EDGE:
		match valid_sides.pick_random():
			0:
				position = Vector2(
					player.position.x - half_view.x,
					randf_range(player.position.y - half_view.y, player.position.y + half_view.y)
				)
			1:
				position = Vector2(
					player.position.x + half_view.x,
					randf_range(player.position.y - half_view.y, player.position.y + half_view.y)
				)
			2:
				position = Vector2(
					randf_range(player.position.x - half_view.x, player.position.x + half_view.x),
					player.position.y - half_view.y
				)
			_:
				position = Vector2(
					randf_range(player.position.x - half_view.x, player.position.x + half_view.x),
					player.position.y + half_view.y
				)
	else:
		var angle := randf_range(0.0, TAU)
		var spawn_offset := Vector2(cos(angle) * randf_range(260.0, 420.0), sin(angle) * randf_range(180.0, 250.0))
		position = player.position + spawn_offset

	position.x = clampf(position.x, 40.0, WORLD_SIZE.x - 40.0)
	position.y = clampf(position.y, 40.0, WORLD_SIZE.y - 40.0)

	var jammy = JAMMY_SCRIPT.new()
	jammy.position = position
	jammies_spawned_total += 1
	var variant := randi_range(JAMMY_SCRIPT.NORMAL, JAMMY_SCRIPT.CLEVER)
	if jammies_spawned_total % JAMMYTRON_INTERVAL == 0:
		variant = JAMMY_SCRIPT.JAMMYTRON
	jammy.configure(variant, player_level, game_level)
	jammy.begin_spawn(spawn_style)
	add_child(jammy)
	jammies.append(jammy)


func _spawn_fork_boss_if_ready() -> void:
	if fork_spawned or player.gear_level < MAX_GEAR_LEVEL:
		return
	var angle := randf_range(0.0, TAU)
	var spawn_position := player.position + Vector2(cos(angle), sin(angle)) * 460.0
	spawn_position.x = clampf(spawn_position.x, 100.0, WORLD_SIZE.x - 100.0)
	spawn_position.y = clampf(spawn_position.y, 100.0, WORLD_SIZE.y - 100.0)
	var fork = JAMMY_SCRIPT.new()
	fork.position = spawn_position
	fork.configure(JAMMY_SCRIPT.FORK, player_level, game_level)
	fork.begin_spawn(JAMMY_SCRIPT.SPAWN_SKY)
	add_child(fork)
	jammies.append(fork)
	fork_spawned = true
	_play_sound_effect(SOUND_LEVEL_UP)


func _constrain_player_to_bank(previous_position: Vector2) -> void:
	if bank_lasers_disabled:
		return
	var bank_bounds := BANK_ENTRY_BOUNDS
	bank_bounds.position += bank_position
	if bank_bounds.has_point(player.position) and not bank_bounds.has_point(previous_position):
		player.position = previous_position


func _move_jammies(delta: float) -> void:
	for index in range(jammies.size() - 1, -1, -1):
		var jammy = jammies[index]
		if jammy.is_dissolving and jammy.dissolve_progress >= 1.0:
			jammy.queue_free()
			jammies.remove_at(index)
			continue

		var crowd_separation := Vector2.ZERO
		if not jammy.is_going_home:
			crowd_separation = _jammy_separation_for(index)
		jammy.move_towards(player.position, delta, crowd_separation)
		if jammy.advance_jammytron_shot_timer(delta):
			_spawn_jammytron_shot(jammy.position)


func _jammy_separation_for(jammy_index: int) -> Vector2:
	var jammy = jammies[jammy_index]
	var separation := Vector2.ZERO
	for other_index in range(jammies.size()):
		var other = jammies[other_index]
		if other_index == jammy_index or other.is_dissolving:
			continue
		var offset: Vector2 = jammy.position - other.position
		var distance := offset.length()
		if distance < JAMMY_SEPARATION_DISTANCE:
			if distance <= 0.001:
				var side := 1.0 if jammy_index > other_index else -1.0
				var pair_angle := TAU * float(mini(jammy_index, other_index) + 1) / float(jammies.size())
				offset = Vector2.RIGHT.rotated(pair_angle) * side
				distance = 0.001
			separation += offset.normalized() * (
				(JAMMY_SEPARATION_DISTANCE - distance) / JAMMY_SEPARATION_DISTANCE
			)
	return separation


func _spawn_jammytron_shot(origin: Vector2) -> void:
	var shot = PULSE_SCRIPT.new()
	shot.position = origin + Vector2(0.0, -23.0)
	shot.velocity = shot.position.direction_to(player.position + Vector2(0.0, -23.0)) * JAMMY_SCRIPT.JAMMYTRON_SHOT_SPEED
	shot.lifetime = 5.0
	shot.damage = float(JAMMY_SCRIPT.JAMMYTRON_SHOT_DAMAGE)
	shot.is_enemy_shot = true
	shot.weapon_gear = 0
	add_child(shot)
	pulse_shots.append(shot)


func _move_pulse_shots(delta: float, screen_size: Vector2) -> void:
	for index in range(pulse_shots.size() - 1, -1, -1):
		var pulse = pulse_shots[index]
		pulse.advance(delta)
		if (pulse.lifetime <= 0.0 or pulse.position.x < -12.0 or pulse.position.y < -12.0
			or pulse.position.x > screen_size.x + 12.0 or pulse.position.y > screen_size.y + 12.0):
			pulse.queue_free()
			pulse_shots.remove_at(index)


func _check_collisions() -> void:
	for pulse_index in range(pulse_shots.size() - 1, -1, -1):
		var pulse = pulse_shots[pulse_index]
		if pulse.is_enemy_shot:
			if player.position.distance_to(pulse.position) <= JAMMY_SCRIPT.JAMMYTRON_SHOT_RADIUS + 14.0:
				pulse.queue_free()
				pulse_shots.remove_at(pulse_index)
				_take_damage(int(pulse.damage))
				if not is_playing:
					return
			continue
		var laser_direction: Vector2 = pulse.velocity.normalized()
		var laser_start: Vector2 = pulse.position - laser_direction * 30.0
		var laser_end: Vector2 = pulse.position + laser_direction * 280.0
		for jammy_index in range(jammies.size() - 1, -1, -1):
			var jammy = jammies[jammy_index]
			if jammy.is_going_home or ((pulse.is_flame or pulse.is_laser) and jammy in pulse.hit_jammies):
				continue

			var target: Vector2 = jammy.position + Vector2(0.0, -23.0)
			var hit := false
			if pulse.is_laser:
				var beam := laser_end - laser_start
				var beam_position := clampf((target - laser_start).dot(beam) / beam.length_squared(), 0.0, 1.0)
				hit = target.distance_to(laser_start + beam * beam_position) <= 58.0
			else:
				var hit_radius := 65.0 if pulse.is_flame else 28.0
				hit = pulse.position.distance_to(target) <= hit_radius
			if not hit:
				continue

			if pulse.is_flame or pulse.is_laser:
				pulse.hit_jammies.append(jammy)
			else:
				pulse.queue_free()
				pulse_shots.remove_at(pulse_index)
			jammy.take_hit(pulse.damage)
			if jammy.health <= 0.0:
				var defeated_fork: bool = jammy.variant_type == JAMMY_SCRIPT.FORK
				_play_sound_effect(SOUND_JAMMY_DISSOLVE, -8.0)
				jammy.send_home()
				_show_experience_popup(jammy.position, jammy.experience_reward)
				score += 1
				_award_kill_experience(jammy.experience_reward)
				if defeated_fork:
					_complete_game()
					return
			else:
				_play_sound_effect(SOUND_JAMMY_HIT, -12.0)
			if not pulse.is_laser and not pulse.is_flame:
				break

	for index in range(jammies.size() - 1, -1, -1):
		var jammy = jammies[index]
		if jammy.is_going_home:
			continue
		if player.position.distance_to(jammy.position) <= 34.0 and hit_cooldown <= 0.0:
			hit_cooldown = 0.65
			jammy.start_cuddle(player.position)
			player.start_cuddle(jammy.position)
			jammy.bounce_away_from(player.position)
			_take_damage(jammy.contact_damage)
			if not is_playing:
				return


func _show_experience_popup(position: Vector2, amount: int) -> void:
	var popup = XP_POPUP_SCRIPT.new()
	popup.position = position + Vector2(0.0, -58.0)
	popup.amount = amount
	add_child(popup)


func _movement_speed_multiplier() -> float:
	for puddle in level_puddle_zones:
		var offset := (player.position - Vector2(puddle.x, puddle.y)) / Vector2(puddle.z, puddle.w)
		if offset.length_squared() <= 1.0:
			return PUDDLE_SPEED_MULTIPLIER
	return 1.0


func _check_spike_hazards() -> void:
	if spike_cooldown > 0.0:
		return
	for spike in level_spike_positions:
		if player.position.distance_to(spike) <= 30.0:
			spike_cooldown = 0.8
			_take_damage(SPIKE_DAMAGE)
			return


func _take_damage(amount: int) -> void:
	_play_sound_effect(SOUND_SPENNY_DAMAGE, -10.0)
	health = maxi(0, health - amount)
	health_bar.value = health
	if health <= 0:
		_end_game()


func _end_game() -> void:
	is_playing = false
	_play_sound_effect(SOUND_GAME_OVER)
	_show_overlay("Out of health", "Spenny sent %d Jammys home before running out of health." % score, "Play again")


func _award_kill_experience(amount: int) -> void:
	experience += amount
	if player_level >= MAX_PLAYER_LEVEL:
		level_experience = 0
		_update_gear_status()
		_update_score_label()
		return

	level_experience += amount
	var leveled_up := false
	while (level_experience >= experience_to_next_level
		and player_level < MAX_PLAYER_LEVEL
		and player_level_ups_this_game_level < MAX_PLAYER_LEVEL_UPS_PER_GAME_LEVEL):
		level_experience -= experience_to_next_level
		player_level_ups_this_game_level += 1
		leveled_up = true
		player_level += 1
		max_health += MAX_HEALTH_PER_LEVEL
		health = max_health
		health_bar.max_value = max_health
		health_bar.value = health
		experience_to_next_level = 100 + (player_level - 1) * 50
	if player_level >= MAX_PLAYER_LEVEL:
		level_experience = 0
	if leveled_up:
		_play_sound_effect(SOUND_LEVEL_UP)
	_update_gear_status()
	_update_score_label()


func _gear_level_for_player() -> int:
	return mini(MAX_GEAR_LEVEL, 1 + floori(float(player_level) / PLAYER_LEVELS_PER_GEAR))


func _update_gear_status() -> void:
	var gear_level := _gear_level_for_player()
	var previous_gear_level: int = player.gear_level
	player.set_gear_level(gear_level)
	if gear_level == MAX_GEAR_LEVEL:
		gear_label.text = "GEAR 5 — FULL SPOON FORM"
	elif gear_level >= 2:
		gear_label.text = "GEAR %d — SPOON TRANSFORMATION" % gear_level
	else:
		gear_label.text = "GEAR 1"
	gear_label.add_theme_color_override(
		"font_color", Color(0.38, 0.94, 1.0) if gear_level >= 2 else Color(0.72, 0.8, 0.9)
	)
	if gear_level >= MAX_GEAR_LEVEL and previous_gear_level < MAX_GEAR_LEVEL and is_playing:
		_spawn_fork_boss_if_ready()


func _update_score_label() -> void:
	score_label.text = "Level: %d | Wallet: £%s | Carried: £%s | Jammys sent home: %d" % [
		game_level, _format_money(cash_balance), _format_money(cash_collected), score
	]
	health_bar.value = health
	if player_level >= MAX_PLAYER_LEVEL:
		progress_label.text = "XP: %d | Player level %d — MAX LEVEL" % [experience, player_level]
	else:
		progress_label.text = "XP: %d | Player level %d (%d/%d XP)" % [
			experience, player_level, level_experience, experience_to_next_level
		]
