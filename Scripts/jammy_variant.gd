extends Node2D

const NORMAL := 0
const ANGRY := 1
const STRONG := 2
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
const BASE_CUDDLE_DAMAGE := 25
const CUDDLE_DAMAGE_PER_GAME_LEVEL := 3
const ANGRY_DAMAGE_MULTIPLIER := 0.6
const BASE_EXPERIENCE_REWARD := 25
const EXPERIENCE_PER_LEVEL := 1
const SPAWN_DURATION := 0.65

var variant_type := NORMAL
var health := BASE_HEALTH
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


func configure(look: int, player_level: int = 1, game_level: int = 1) -> void:
	variant_type = clampi(look, NORMAL, STRONG)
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
	queue_redraw()


func begin_spawn(style: int) -> void:
	spawn_style = style
	is_spawning = style != SPAWN_EDGE
	spawn_progress = 0.0 if is_spawning else 1.0
	queue_redraw()


func _process(delta: float) -> void:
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


func move_towards(target: Vector2, delta: float, crowd_separation: Vector2 = Vector2.ZERO) -> void:
	if is_dissolving or is_spawning:
		return
	var direction := position.direction_to(target)
	if is_going_home:
		direction = -direction
	elif crowd_separation.length_squared() > 0.001:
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

	var visual_scale := 1.15 if variant_type == STRONG else 1.0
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

	var stride := sin(walk_phase) * 7.0 if is_walking else 0.0
	var trousers := Color(0.18, 0.21, 0.29)
	var skin := Color(0.79, 0.58, 0.45)
	var foot_color := Color(0.12, 0.13, 0.18)

	if hit_flash > 0.0:
		draw_arc(Vector2(0.0, -25.0), 24.0, 0.0, TAU, 32, Color(0.83, 0.95, 1.0, hit_flash / 0.14), 3.0, true)

	# Adults walk with their arms open in a welcoming cuddle pose.
	draw_circle(Vector2(0.0, 2.0), 15.0, Color(0.02, 0.03, 0.06, 0.28))
	draw_line(Vector2(-6.0, -16.0), Vector2(-7.0 - stride, -8.0), trousers, 7.0, true)
	draw_line(Vector2(-7.0 - stride, -8.0), Vector2(-7.0 - stride, 1.0), trousers, 6.0, true)
	draw_line(Vector2(-7.0 - stride, 1.0), Vector2(-10.0 - stride, 2.0), foot_color, 6.0, true)
	draw_line(Vector2(6.0, -16.0), Vector2(7.0 + stride, -8.0), trousers, 7.0, true)
	draw_line(Vector2(7.0 + stride, -8.0), Vector2(7.0 + stride, 1.0), trousers, 6.0, true)
	draw_line(Vector2(7.0 + stride, 1.0), Vector2(10.0 + stride, 2.0), foot_color, 6.0, true)

	var arm_swing := stride * 0.25 if not is_going_home else -stride * 0.25
	draw_line(Vector2(-9.0, -34.0), Vector2(-19.0, -40.0 - arm_swing), skin, 6.0, true)
	draw_line(Vector2(-19.0, -40.0 - arm_swing), Vector2(-29.0, -35.0 - arm_swing), skin, 5.0, true)
	draw_circle(Vector2(-29.0, -35.0 - arm_swing), 3.0, skin)
	draw_line(Vector2(9.0, -34.0), Vector2(19.0, -40.0 + arm_swing), skin, 6.0, true)
	draw_line(Vector2(19.0, -40.0 + arm_swing), Vector2(29.0, -35.0 + arm_swing), skin, 5.0, true)
	draw_circle(Vector2(29.0, -35.0 + arm_swing), 3.0, skin)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-10.0, -36.0), Vector2(10.0, -36.0),
		Vector2(11.0, -15.0), Vector2(-11.0, -15.0)
	]), body_color)
	draw_line(Vector2(-10.0, -16.0), Vector2(10.0, -16.0), Color(0.12, 0.13, 0.18), 2.0, true)

	var face_center := Vector2(0.0, -46.0)
	draw_circle(face_center, 10.0, skin)
	draw_arc(face_center + Vector2(0.0, -1.0), 10.0, PI, TAU, 20, hair_color, 5.0, true)
	var face_forward := facing * 3.5
	var eye_side := facing.orthogonal() * 3.2
	draw_circle(face_center + face_forward + eye_side, 1.3, Color(0.12, 0.12, 0.16))
	draw_circle(face_center + face_forward - eye_side, 1.3, Color(0.12, 0.12, 0.16))
	if variant_type == ANGRY:
		draw_line(face_center + face_forward + eye_side + Vector2(-3.0, -3.0),
			face_center + face_forward + eye_side + Vector2(2.0, -1.0), hair_color, 2.0, true)
		draw_line(face_center + face_forward - eye_side + Vector2(-2.0, -1.0),
			face_center + face_forward - eye_side + Vector2(3.0, -3.0), hair_color, 2.0, true)
	if variant_type == ANGRY:
		draw_string(ThemeDB.fallback_font, Vector2(-23.0, -62.0), "ANGRY",
			HORIZONTAL_ALIGNMENT_CENTER, 46.0, 10, Color(1.0, 0.36, 0.26))
	elif variant_type == STRONG:
		draw_string(ThemeDB.fallback_font, Vector2(-23.0, -62.0), "STRONG",
			HORIZONTAL_ALIGNMENT_CENTER, 46.0, 10, Color(0.48, 0.77, 1.0))
	draw_set_transform(Vector2.ZERO, 0.0)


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
