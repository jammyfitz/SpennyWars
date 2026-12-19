extends Node2D

const PLAYER_SCRIPT = preload("res://Scripts/player.gd")
const JAMMY_SCRIPT = preload("res://Scripts/jammy_variant.gd")
const PULSE_SCRIPT = preload("res://Scripts/pulse_shot.gd")

var jammies: Array[Node2D] = []
var pulse_shots: Array[Node2D] = []
var player: Node2D
var score_label: Label
var overlay: ColorRect
var overlay_title: Label
var overlay_message: Label
var overlay_button: Button
var is_playing := false
var score := 0
var personal_space := 0
var spawn_timer := 0.0
var shot_timer := 0.0
var hit_cooldown := 0.0


func _ready() -> void:
	player = PLAYER_SCRIPT.new()
	add_child(player)
	_build_interface()
	_show_overlay(
		"Spenny: Keep Your Distance",
		"Jammy variants keep crowding Spenny. Use the foam blaster to make them back off and protect your space.",
		"Start"
	)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_playing:
		return

	hit_cooldown = maxf(0.0, hit_cooldown - delta)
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
	player.move_player(movement, delta)

	var screen_size := get_viewport_rect().size
	player.position = Vector2(
		clampf(player.position.x, 24.0, screen_size.x - 24.0),
		clampf(player.position.y, 24.0, screen_size.y - 24.0)
	)

	shot_timer -= delta
	if shot_timer <= 0.0 and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_key_pressed(KEY_SPACE)):
		_fire_foam()
		shot_timer = 0.15

	spawn_timer -= delta
	if spawn_timer <= 0.0:
		_spawn_jammy(screen_size)
		spawn_timer = maxf(0.55, 1.3 - score * 0.015)

	_move_jammies(delta)
	_move_pulse_shots(delta, screen_size)
	_check_collisions()
	_update_score_label()


func _draw() -> void:
	var size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.055, 0.075, 0.12))
	var grid_color := Color(0.12, 0.16, 0.23)
	var x := 0.0
	while x < size.x:
		draw_line(Vector2(x, 0.0), Vector2(x, size.y), grid_color, 1.0)
		x += 48.0
	var y := 0.0
	while y < size.y:
		draw_line(Vector2(0.0, y), Vector2(size.x, y), grid_color, 1.0)
		y += 48.0


func _build_interface() -> void:
	var canvas_layer := CanvasLayer.new()
	add_child(canvas_layer)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas_layer.add_child(root)

	score_label = Label.new()
	score_label.position = Vector2(20.0, 14.0)
	score_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_label.add_theme_font_size_override("font_size", 20)
	score_label.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0))
	root.add_child(score_label)

	var help_label := Label.new()
	help_label.anchor_left = 1.0
	help_label.anchor_right = 1.0
	help_label.offset_left = -440.0
	help_label.offset_right = -20.0
	help_label.offset_top = 18.0
	help_label.offset_bottom = 42.0
	help_label.text = "Move: WASD / arrows    Aim: mouse    Foam blaster: click / Space"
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
	for jammy in jammies:
		jammy.queue_free()
	for pulse in pulse_shots:
		pulse.queue_free()
	jammies.clear()
	pulse_shots.clear()
	player.position = get_viewport_rect().size / 2.0
	score = 0
	personal_space = 3
	spawn_timer = 0.8
	shot_timer = 0.0
	hit_cooldown = 0.0
	is_playing = true
	overlay.visible = false
	_update_score_label()


func _show_overlay(title: String, message: String, button_text: String) -> void:
	overlay_title.text = title
	overlay_message.text = message
	overlay_button.text = button_text
	overlay.visible = true


func _fire_foam() -> void:
	var pulse = PULSE_SCRIPT.new()
	pulse.position = player.position + Vector2(0.0, -23.0) + player.aim_direction * 28.0
	pulse.velocity = player.aim_direction * 540.0
	add_child(pulse)
	pulse_shots.append(pulse)


func _spawn_jammy(screen_size: Vector2) -> void:
	var position := Vector2.ZERO
	match randi_range(0, 3):
		0:
			position = Vector2(-20.0, randf_range(0.0, screen_size.y))
		1:
			position = Vector2(screen_size.x + 20.0, randf_range(0.0, screen_size.y))
		2:
			position = Vector2(randf_range(0.0, screen_size.x), -20.0)
		_:
			position = Vector2(randf_range(0.0, screen_size.x), screen_size.y + 20.0)

	var jammy = JAMMY_SCRIPT.new()
	jammy.position = position
	jammy.configure(randi_range(0, 2))
	add_child(jammy)
	jammies.append(jammy)


func _move_jammies(delta: float) -> void:
	var screen_size := get_viewport_rect().size
	for index in range(jammies.size() - 1, -1, -1):
		var jammy = jammies[index]
		jammy.move_towards(player.position, delta)
		if jammy.is_going_home and jammy.is_offscreen(screen_size):
			jammy.queue_free()
			jammies.remove_at(index)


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
		for jammy_index in range(jammies.size() - 1, -1, -1):
			var jammy = jammies[jammy_index]
			if jammy.is_going_home or pulse.position.distance_to(jammy.position + Vector2(0.0, -23.0)) > 28.0:
				continue

			pulse.queue_free()
			pulse_shots.remove_at(pulse_index)
			jammy.take_foam_tag()
			if jammy.foam_hits_left <= 0:
				jammy.send_home()
				score += 1
			break

	for index in range(jammies.size() - 1, -1, -1):
		var jammy = jammies[index]
		if jammy.is_going_home:
			continue
		if player.position.distance_to(jammy.position) <= 34.0 and hit_cooldown <= 0.0:
			personal_space -= 1
			hit_cooldown = 1.0
			jammy.bounce_away_from(player.position)
			if personal_space <= 0:
				_end_game()
				return


func _end_game() -> void:
	is_playing = false
	_show_overlay("Overwhelmed", "Spenny sent %d Jammys home. Want to try again?" % score, "Play again")


func _update_score_label() -> void:
	score_label.text = "Spenny    Jammys sent home: %d    Personal space: %d/3" % [score, personal_space]
