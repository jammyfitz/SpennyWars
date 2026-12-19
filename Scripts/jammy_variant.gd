extends Node2D

const BASE_FOAM_HEALTH := 2.0
const FOAM_HEALTH_PER_PLAYER_LEVEL := 0.1
const FOAM_HEALTH_PER_GAME_LEVEL := 0.1
const BASE_MOVE_SPEED := 85.0
const MOVE_SPEED_PER_GAME_LEVEL := 2.0
const BASE_EXPERIENCE_REWARD := 25
const EXPERIENCE_PER_LEVEL := 1

var foam_health := BASE_FOAM_HEALTH
var experience_reward := BASE_EXPERIENCE_REWARD
var move_speed := BASE_MOVE_SPEED
var body_color := Color(0.96, 0.55, 0.34)
var hair_color := Color(0.25, 0.16, 0.12)
var walk_phase := 0.0
var is_walking := false
var is_going_home := false
var is_dissolving := false
var dissolve_progress := 0.0
var hit_flash := 0.0
var facing := Vector2.DOWN


func configure(look: int, player_level: int = 1, game_level: int = 1) -> void:
	var player_levels_above_start := maxi(0, player_level - 1)
	var game_levels_above_start := maxi(0, game_level - 1)
	foam_health = (BASE_FOAM_HEALTH
		+ player_levels_above_start * FOAM_HEALTH_PER_PLAYER_LEVEL
		+ game_levels_above_start * FOAM_HEALTH_PER_GAME_LEVEL)
	move_speed = BASE_MOVE_SPEED + game_levels_above_start * MOVE_SPEED_PER_GAME_LEVEL
	experience_reward = BASE_EXPERIENCE_REWARD + player_levels_above_start * EXPERIENCE_PER_LEVEL
	match look:
		0:
			body_color = Color(0.82, 0.35, 0.27)
			hair_color = Color(0.22, 0.13, 0.09)
		1:
			body_color = Color(0.36, 0.48, 0.78)
			hair_color = Color(0.30, 0.20, 0.14)
		_:
			body_color = Color(0.29, 0.59, 0.44)
			hair_color = Color(0.70, 0.49, 0.28)
	queue_redraw()


func _process(delta: float) -> void:
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta)
		queue_redraw()
	if is_dissolving:
		dissolve_progress = minf(1.0, dissolve_progress + delta / 0.55)
		modulate.a = 1.0 - dissolve_progress
		queue_redraw()


func move_towards(target: Vector2, delta: float) -> void:
	if is_dissolving:
		return
	var direction := position.direction_to(target)
	if is_going_home:
		direction = -direction
	is_walking = direction.length_squared() > 0.001
	if is_walking:
		facing = direction
		var speed := 110.0 if is_going_home else move_speed
		position += direction * speed * delta
		walk_phase += delta * 8.5
	queue_redraw()


func take_foam_tag(damage: float = 1.0) -> void:
	foam_health = maxf(0.0, foam_health - damage)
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
