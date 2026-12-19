extends Node2D

var foam_hits_left := 2
var body_color := Color(0.96, 0.55, 0.34)
var hair_color := Color(0.25, 0.16, 0.12)
var walk_phase := 0.0
var is_walking := false
var is_going_home := false
var facing := Vector2.DOWN


func configure(look: int) -> void:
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


func move_towards(target: Vector2, delta: float) -> void:
	var direction := position.direction_to(target)
	if is_going_home:
		direction = -direction
	is_walking = direction.length_squared() > 0.001
	if is_walking:
		facing = direction
		position += direction * (110.0 if is_going_home else 85.0) * delta
		walk_phase += delta * 8.5
	queue_redraw()


func take_foam_tag() -> void:
	foam_hits_left -= 1
	queue_redraw()


func send_home() -> void:
	is_going_home = true
	queue_redraw()


func bounce_away_from(origin: Vector2) -> void:
	var direction := position - origin
	if direction.length_squared() < 0.001:
		direction = Vector2.RIGHT
	position += direction.normalized() * 36.0


func is_offscreen(screen_size: Vector2) -> bool:
	return (position.x < -70.0 or position.y < -70.0
		or position.x > screen_size.x + 70.0 or position.y > screen_size.y + 70.0)


func _draw() -> void:
	var stride := sin(walk_phase) * 7.0 if is_walking else 0.0
	var trousers := Color(0.18, 0.21, 0.29)
	var skin := Color(0.79, 0.58, 0.45)
	var foot_color := Color(0.12, 0.13, 0.18)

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
	if is_going_home:
		draw_circle(Vector2(0.0, -34.0), 4.0, Color(0.75, 0.95, 1.0, 0.9))
