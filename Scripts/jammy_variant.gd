extends Node2D

const NORMAL := 0
const ANGRY := 1
const STRONG := 2
const CLEVER := 3
const JAMMYTRON := 4
const FORK := 5
const SPAWN_EDGE := 0
const SPAWN_GROUND := 1
const SPAWN_SKY := 2
const BASE_HEALTH := 2.0
const HEALTH_PER_PLAYER_LEVEL := 0.1
const HEALTH_PER_GAME_LEVEL := 0.1
const STRONG_HEALTH_MULTIPLIER := 3.0
const BASE_MOVE_SPEED := 105.0
const MOVE_SPEED_PER_GAME_LEVEL := 5.0
const ANGRY_SPEED_MULTIPLIER := 1.5
const CLEVER_RANGE := 240.0
const CLEVER_STEER_INTERVAL := 0.32
const CLEVER_STRAFE_STRENGTH := 1.35
const JAMMYTRON_HEALTH_MULTIPLIER := 8.0
const JAMMYTRON_SPEED_MULTIPLIER := 0.65
const JAMMYTRON_SHOT_INTERVAL := 2.4
const JAMMYTRON_SHOT_DAMAGE := 45
const JAMMYTRON_SHOT_SPEED := 190.0
const JAMMYTRON_SHOT_RADIUS := 13.0
const FORK_BASE_HEALTH := 6000.0
const FORK_HEALTH_PER_GAME_LEVEL := 300.0
const FORK_BASE_SPEED := 155.0
const FORK_BASE_CONTACT_DAMAGE := 70
const BASE_CUDDLE_DAMAGE := 35
const CUDDLE_DAMAGE_PER_GAME_LEVEL := 5
const ANGRY_DAMAGE_MULTIPLIER := 0.6
const BASE_EXPERIENCE_REWARD := 25
const EXPERIENCE_PER_LEVEL := 1
const SPAWN_DURATION := 0.65
const CUDDLE_ANIMATION_DURATION := 0.48

var variant_type := NORMAL
var health := BASE_HEALTH
var max_health := BASE_HEALTH
var contact_damage := BASE_CUDDLE_DAMAGE
var experience_reward := BASE_EXPERIENCE_REWARD
var move_speed := BASE_MOVE_SPEED
var body_color := Color(0.96, 0.55, 0.34)
var hair_color := Color(0.25, 0.16, 0.12)
var walk_phase := 0.0
var is_walking := false
var is_going_home := false
var is_dissolving := false
var is_spawning := false
var spawn_style := SPAWN_EDGE
var spawn_progress := 1.0
var dissolve_progress := 0.0
var hit_flash := 0.0
var facing := Vector2.DOWN
var clever_steer_timer := 0.0
var clever_strafe := 0.0
var jammytron_shot_timer := 1.0
var cuddle_timer := 0.0
var cuddle_facing := Vector2.LEFT


func configure(look: int, player_level: int = 1, game_level: int = 1) -> void:
	variant_type = clampi(look, NORMAL, FORK)
	var player_levels_above_start := maxi(0, player_level - 1)
	var game_levels_above_start := maxi(0, game_level - 1)
	health = (BASE_HEALTH
		+ player_levels_above_start * HEALTH_PER_PLAYER_LEVEL
		+ game_levels_above_start * HEALTH_PER_GAME_LEVEL)
	move_speed = BASE_MOVE_SPEED + game_levels_above_start * MOVE_SPEED_PER_GAME_LEVEL
	contact_damage = BASE_CUDDLE_DAMAGE + game_levels_above_start * CUDDLE_DAMAGE_PER_GAME_LEVEL
	experience_reward = BASE_EXPERIENCE_REWARD + player_levels_above_start * EXPERIENCE_PER_LEVEL
	match variant_type:
		NORMAL:
			body_color = Color(0.82, 0.35, 0.27)
			hair_color = Color(0.22, 0.13, 0.09)
		ANGRY:
			body_color = Color(0.89, 0.20, 0.18)
			hair_color = Color(0.24, 0.055, 0.045)
			move_speed *= ANGRY_SPEED_MULTIPLIER
			contact_damage = maxi(1, floori(float(contact_damage) * ANGRY_DAMAGE_MULTIPLIER))
		STRONG:
			body_color = Color(0.29, 0.42, 0.82)
			hair_color = Color(0.16, 0.20, 0.43)
			health *= STRONG_HEALTH_MULTIPLIER
		CLEVER:
			body_color = Color(0.17, 0.62, 0.52)
			hair_color = Color(0.08, 0.31, 0.29)
		JAMMYTRON:
			body_color = Color(0.45, 0.24, 0.68)
			hair_color = Color(0.19, 0.12, 0.32)
			health *= JAMMYTRON_HEALTH_MULTIPLIER
			move_speed *= JAMMYTRON_SPEED_MULTIPLIER
		FORK:
			body_color = Color(0.82, 0.055, 0.12)
			hair_color = Color(0.34, 0.025, 0.07)
			health = FORK_BASE_HEALTH + game_levels_above_start * FORK_HEALTH_PER_GAME_LEVEL
			move_speed = FORK_BASE_SPEED + game_levels_above_start * 3.0
			contact_damage = FORK_BASE_CONTACT_DAMAGE + game_levels_above_start * 5
	max_health = health
	queue_redraw()


func begin_spawn(style: int) -> void:
	spawn_style = style
	is_spawning = style != SPAWN_EDGE
	spawn_progress = 0.0 if is_spawning else 1.0
	queue_redraw()


func _process(delta: float) -> void:
	if cuddle_timer > 0.0:
		cuddle_timer = maxf(0.0, cuddle_timer - delta)
		queue_redraw()
	if is_spawning:
		spawn_progress = minf(1.0, spawn_progress + delta / SPAWN_DURATION)
		if spawn_progress >= 1.0:
			is_spawning = false
		queue_redraw()
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta)
		queue_redraw()
	if is_dissolving:
		dissolve_progress = minf(1.0, dissolve_progress + delta / 0.55)
		modulate.a = 1.0 - dissolve_progress
		queue_redraw()


func start_cuddle(target: Vector2) -> void:
	cuddle_facing = position.direction_to(target)
	if cuddle_facing.length_squared() <= 0.001:
		cuddle_facing = Vector2.LEFT
	facing = cuddle_facing
	cuddle_timer = CUDDLE_ANIMATION_DURATION
	queue_redraw()


func advance_jammytron_shot_timer(delta: float) -> bool:
	if variant_type != JAMMYTRON or is_dissolving or is_spawning or is_going_home:
		return false
	jammytron_shot_timer -= delta
	if jammytron_shot_timer > 0.0:
		return false
	jammytron_shot_timer = JAMMYTRON_SHOT_INTERVAL
	return true


func move_towards(target: Vector2, delta: float, crowd_separation: Vector2 = Vector2.ZERO) -> void:
	if is_dissolving or is_spawning:
		return
	var direction := position.direction_to(target)
	if is_going_home:
		direction = -direction
	else:
		if variant_type == CLEVER and position.distance_squared_to(target) <= CLEVER_RANGE * CLEVER_RANGE:
			clever_steer_timer -= delta
			if clever_steer_timer <= 0.0:
				clever_steer_timer = CLEVER_STEER_INTERVAL * randf_range(0.75, 1.25)
				clever_strafe = randf_range(-CLEVER_STRAFE_STRENGTH, CLEVER_STRAFE_STRENGTH)
			direction = (direction + direction.orthogonal() * clever_strafe).normalized()
		else:
			clever_steer_timer = 0.0
		if crowd_separation.length_squared() > 0.001:
			direction = (direction + crowd_separation * 1.6).normalized()
	is_walking = direction.length_squared() > 0.001
	if is_walking:
		facing = direction
		var speed := 110.0 if is_going_home else move_speed
		position += direction * speed * delta
		walk_phase += delta * 8.5
	queue_redraw()


func take_hit(damage: float = 1.0) -> void:
	health = maxf(0.0, health - damage)
	hit_flash = 0.14
	queue_redraw()


func send_home() -> void:
	is_going_home = true
	is_dissolving = true
	dissolve_progress = 0.0
	queue_redraw()


func bounce_away_from(origin: Vector2) -> void:
	var direction := position - origin
	if direction.length_squared() < 0.001:
		direction = Vector2.RIGHT
	position += direction.normalized() * 36.0


func _draw() -> void:
	if is_dissolving:
		_draw_dissolve_sparks()

	var visual_scale := 1.65 if variant_type == FORK else (1.15 if variant_type == STRONG else 1.0)
	if is_spawning:
		var progress := spawn_progress * spawn_progress * (3.0 - 2.0 * spawn_progress)
		visual_scale *= lerpf(0.55, 1.0, progress)
		var arrival_offset := (1.0 - progress) * 38.0 if spawn_style == SPAWN_GROUND else -(1.0 - progress) * 110.0
		if spawn_style == SPAWN_GROUND:
			draw_circle(Vector2.ZERO, 30.0, Color(0.015, 0.02, 0.035, 0.72 * (1.0 - progress)))
			draw_arc(Vector2.ZERO, 31.0 - progress * 5.0, 0.0, TAU, 28,
				Color(0.32, 0.82, 1.0, 0.8 * (1.0 - progress)), 2.0, true)
		else:
			draw_circle(Vector2(0.0, 5.0), 26.0 * (1.0 - progress * 0.45),
				Color(0.015, 0.02, 0.035, 0.48 * (1.0 - progress)))
			draw_line(Vector2(-12.0, -48.0), Vector2(-12.0, -30.0), Color(0.42, 0.76, 1.0, 0.6 * (1.0 - progress)), 2.0)
			draw_line(Vector2(0.0, -54.0), Vector2(0.0, -34.0), Color(0.42, 0.76, 1.0, 0.6 * (1.0 - progress)), 2.0)
			draw_line(Vector2(12.0, -48.0), Vector2(12.0, -30.0), Color(0.42, 0.76, 1.0, 0.6 * (1.0 - progress)), 2.0)
		draw_set_transform(Vector2(0.0, arrival_offset), 0.0, Vector2.ONE * visual_scale)
	else:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * visual_scale)

	if variant_type == FORK:
		_draw_fork_boss()
		draw_string(ThemeDB.fallback_font, Vector2(-30.0, -72.0), "FORK",
			HORIZONTAL_ALIGNMENT_CENTER, 60.0, 16, Color(1.0, 0.35, 0.42))
		draw_set_transform(Vector2.ZERO, 0.0)
		return

	var stride := sin(walk_phase) * 7.0 if is_walking else 0.0
	var trousers := _flash_color(Color(0.18, 0.21, 0.29))
	var skin := _flash_color(Color(0.79, 0.58, 0.45))
	var foot_color := _flash_color(Color(0.12, 0.13, 0.18))
	var rendered_body_color := _flash_color(body_color)
	var rendered_hair_color := _flash_color(hair_color)
	var eye_color := _flash_color(Color(0.12, 0.12, 0.16))

	draw_circle(Vector2(0.0, 2.0), 16.0, _flash_color(Color(0.02, 0.03, 0.06, 0.28)))
	_draw_limb(Vector2(-6.0, -17.0), Vector2(-7.0 - stride, -8.0), 7.0, trousers)
	_draw_limb(Vector2(-7.0 - stride, -8.0), Vector2(-7.0 - stride, -1.0), 6.0, trousers)
	_draw_ellipse(Vector2(-10.0 - stride, 1.0), Vector2(6.5, 3.5), foot_color)
	_draw_limb(Vector2(6.0, -17.0), Vector2(7.0 + stride, -8.0), 7.0, trousers)
	_draw_limb(Vector2(7.0 + stride, -8.0), Vector2(7.0 + stride, -1.0), 6.0, trousers)
	_draw_ellipse(Vector2(10.0 + stride, 1.0), Vector2(6.5, 3.5), foot_color)

	var arm_swing := stride * 0.25 if not is_going_home else -stride * 0.25
	_draw_limb(Vector2(-9.0, -33.0), Vector2(-19.0, -39.0 - arm_swing), 7.0, skin)
	_draw_limb(Vector2(-19.0, -39.0 - arm_swing), Vector2(-29.0, -35.0 - arm_swing), 6.0, skin)
	_draw_ellipse(Vector2(-30.0, -35.0 - arm_swing), Vector2(4.0, 4.0), skin)
	_draw_limb(Vector2(9.0, -33.0), Vector2(19.0, -39.0 + arm_swing), 7.0, skin)
	_draw_limb(Vector2(19.0, -39.0 + arm_swing), Vector2(29.0, -35.0 + arm_swing), 6.0, skin)
	_draw_ellipse(Vector2(30.0, -35.0 + arm_swing), Vector2(4.0, 4.0), skin)
	_draw_ellipse(Vector2(0.0, -25.0), Vector2(12.0, 13.0), _flash_color(Color(0.02, 0.03, 0.06, 0.3)))
	_draw_ellipse(Vector2(0.0, -27.0), Vector2(11.0, 12.0), rendered_body_color)
	_draw_ellipse(Vector2(-3.0, -32.0), Vector2(5.5, 3.0), _flash_color(body_color.lightened(0.2)))
	_draw_limb(Vector2(-9.0, -15.0), Vector2(9.0, -15.0), 2.0, _flash_color(Color(0.12, 0.13, 0.18)))
	_draw_limb(Vector2(-5.0, -18.0), Vector2(5.0, -18.0), 2.0, _flash_color(Color(0.92, 0.77, 0.43)))
	if cuddle_timer > 0.0:
		_draw_cuddle_arms(skin)

	var face_center := Vector2(0.0, -46.0)
	_draw_ellipse(face_center, Vector2(10.0, 11.0), skin)
	_draw_ellipse(face_center + Vector2(-3.0, -3.0), Vector2(3.2, 2.0), _flash_color(Color(0.92, 0.72, 0.62)))
	_draw_ellipse(face_center + Vector2(0.0, -7.0), Vector2(10.0, 5.0), rendered_hair_color)
	var face_forward := facing * 3.5
	var eye_side := facing.orthogonal() * 3.2
	draw_circle(face_center + face_forward + eye_side, 1.3, eye_color)
	draw_circle(face_center + face_forward - eye_side, 1.3, eye_color)
	draw_line(face_center + face_forward + eye_side + Vector2(-2.0, 4.0),
		face_center + face_forward - eye_side + Vector2(2.0, 4.0), _flash_color(Color(0.52, 0.25, 0.22)), 1.2, true)
	if variant_type == ANGRY:
		draw_line(face_center + face_forward + eye_side + Vector2(-3.0, -3.0),
			face_center + face_forward + eye_side + Vector2(2.0, -1.0), rendered_hair_color, 2.0, true)
		draw_line(face_center + face_forward - eye_side + Vector2(-2.0, -1.0),
			face_center + face_forward - eye_side + Vector2(3.0, -3.0), rendered_hair_color, 2.0, true)
	if variant_type == ANGRY:
		draw_string(ThemeDB.fallback_font, Vector2(-23.0, -62.0), "ANGRY",
			HORIZONTAL_ALIGNMENT_CENTER, 46.0, 10, Color(1.0, 0.36, 0.26))
	elif variant_type == STRONG:
		draw_string(ThemeDB.fallback_font, Vector2(-23.0, -62.0), "STRONG",
			HORIZONTAL_ALIGNMENT_CENTER, 46.0, 10, Color(0.48, 0.77, 1.0))
	elif variant_type == CLEVER:
		draw_string(ThemeDB.fallback_font, Vector2(-23.0, -62.0), "CLEVER",
			HORIZONTAL_ALIGNMENT_CENTER, 46.0, 10, Color(0.36, 1.0, 0.76))
	elif variant_type == JAMMYTRON:
		draw_string(ThemeDB.fallback_font, Vector2(-28.0, -62.0), "JAMMYTRON",
			HORIZONTAL_ALIGNMENT_CENTER, 56.0, 9, Color(0.84, 0.55, 1.0))
	draw_set_transform(Vector2.ZERO, 0.0)


func _draw_fork_boss() -> void:
	var red := _flash_color(Color(0.86, 0.035, 0.1))
	var dark_red := _flash_color(Color(0.38, 0.012, 0.045))
	_draw_limb(Vector2(0.0, -57.0), Vector2(0.0, -5.0), 13.0, dark_red)
	_draw_limb(Vector2(0.0, -60.0), Vector2(0.0, -5.0), 8.0, red)
	_draw_limb(Vector2(-15.0, -61.0), Vector2(15.0, -61.0), 10.0, dark_red)
	_draw_limb(Vector2(-14.0, -61.0), Vector2(14.0, -61.0), 6.0, red)
	for tine_x in [-12.0, -4.0, 4.0, 12.0]:
		var tine_base := Vector2(tine_x, -61.0)
		var tine_tip := Vector2(tine_x * 0.8, -94.0)
		_draw_limb(tine_base, tine_tip, 6.0, dark_red)
		_draw_limb(tine_base, tine_tip, 3.5, red)
		draw_colored_polygon(PackedVector2Array([
			tine_tip + Vector2(-2.0, 1.0), tine_tip + Vector2(0.0, -8.0), tine_tip + Vector2(2.0, 1.0)
		]), red)
	_draw_ellipse(Vector2(-3.0, -30.0), Vector2(2.0, 2.8), Color(1.0, 0.82, 0.24))
	_draw_ellipse(Vector2(3.0, -30.0), Vector2(2.0, 2.8), Color(1.0, 0.82, 0.24))


func _draw_cuddle_arms(skin: Color) -> void:
	var progress := 1.0 - cuddle_timer / CUDDLE_ANIMATION_DURATION
	var embrace := sin(progress * PI)
	var side := cuddle_facing.orthogonal()
	for sign in [-1.0, 1.0]:
		var shoulder: Vector2 = Vector2(0.0, -33.0) + side * 9.0 * sign
		var elbow: Vector2 = Vector2(0.0, -39.0) + side * lerpf(21.0, 14.0, embrace) * sign + cuddle_facing * 6.0
		var hand: Vector2 = Vector2(0.0, -27.0) + side * lerpf(25.0, 8.0, embrace) * sign + cuddle_facing * 12.0
		_draw_limb(shoulder, elbow, 6.0, skin)
		_draw_limb(elbow, hand, 5.0, skin)
		_draw_ellipse(hand, Vector2(3.8, 3.8), skin.lightened(0.1))


func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(24):
		var angle := TAU * float(index) / 24.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)


func _draw_limb(start: Vector2, finish: Vector2, width: float, color: Color) -> void:
	draw_line(start, finish, color, width, true)
	draw_circle(start, width * 0.5, color)
	draw_circle(finish, width * 0.5, color)


func _flash_color(color: Color) -> Color:
	if hit_flash > 0.0 and int(hit_flash * 32.0) % 2 == 0:
		return Color.WHITE
	return color


func _draw_dissolve_sparks() -> void:
	var fade := sin(dissolve_progress * PI)
	var radius := 8.0 + dissolve_progress * 32.0
	for index in range(10):
		var angle := TAU * index / 10.0 + dissolve_progress * 0.8
		var center := Vector2(cos(angle), sin(angle)) * radius
		var spark_size := 2.0 + (index % 3)
		var spark_color := Color(0.62, 0.88, 1.0, fade)
		draw_colored_polygon(PackedVector2Array([
			center + Vector2(0.0, -spark_size * 1.8),
			center + Vector2(spark_size * 0.65, 0.0),
			center + Vector2(0.0, spark_size * 1.8),
			center + Vector2(-spark_size * 0.65, 0.0)
		]), spark_color)
