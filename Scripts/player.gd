extends Node2D

const MOVE_SPEED := 260.0

var aim_direction := Vector2.RIGHT
var walk_phase := 0.0
var is_walking := false


func move_player(direction: Vector2, delta: float) -> void:
	is_walking = direction.length_squared() > 0.001
	if is_walking:
		if direction.length_squared() > 1.0:
			direction = direction.normalized()
		position += direction * MOVE_SPEED * delta
		walk_phase += delta * 11.0
	queue_redraw()


func aim_at(target: Vector2) -> void:
	var offset := target - global_position
	if offset.length_squared() > 0.001:
		aim_direction = offset.normalized()
		queue_redraw()


func _draw() -> void:
	var stride := sin(walk_phase) * 6.0 if is_walking else 0.0
	var shoe_color := Color(0.18, 0.16, 0.21)
	var trousers := Color(0.20, 0.31, 0.56)
	var skin := Color(0.91, 0.68, 0.53)

	# The player position is at Spenny's feet; draw legs, arms, and body above it.
	draw_circle(Vector2(0.0, 1.0), 13.0, Color(0.02, 0.03, 0.06, 0.3))
	draw_line(Vector2(-5.0, -13.0), Vector2(-6.0 - stride, -5.0), trousers, 6.0, true)
	draw_line(Vector2(-6.0 - stride, -5.0), Vector2(-6.0 - stride, 1.0), trousers, 5.0, true)
	draw_line(Vector2(-6.0 - stride, 1.0), Vector2(-9.0 - stride, 2.0), shoe_color, 5.0, true)
	draw_line(Vector2(5.0, -13.0), Vector2(6.0 + stride, -5.0), trousers, 6.0, true)
	draw_line(Vector2(6.0 + stride, -5.0), Vector2(6.0 + stride, 1.0), trousers, 5.0, true)
	draw_line(Vector2(6.0 + stride, 1.0), Vector2(9.0 + stride, 2.0), shoe_color, 5.0, true)

	# Draw the free arm before the shirt so it sits naturally behind the body.
	draw_line(Vector2(-7.0, -27.0), Vector2(-14.0, -18.0 + stride * 0.35), skin, 5.0, true)
	draw_line(Vector2(-14.0, -18.0 + stride * 0.35), Vector2(-12.0, -12.0 + stride * 0.35), skin, 4.0, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-8.0, -29.0), Vector2(8.0, -29.0),
		Vector2(9.0, -12.0), Vector2(-9.0, -12.0)
	]), Color(0.20, 0.65, 0.94))

	# The bright colors and chunky shape make the foam blaster look like a toy.
	var forward := aim_direction
	var side := forward.orthogonal()
	var grip := Vector2(0.0, -23.0) + forward * 9.0
	var muzzle := grip + forward * 19.0
	draw_line(Vector2(7.0, -26.0), grip, skin, 5.0, true)
	draw_colored_polygon(PackedVector2Array([
		grip - side * 4.0, muzzle - side * 4.0,
		muzzle + side * 4.0, grip + side * 4.0
	]), Color(1.0, 0.68, 0.16))
	draw_line(muzzle - side * 2.4, muzzle + side * 2.4, Color(0.26, 0.82, 0.91), 3.0, true)
	draw_circle(grip + forward * 5.0, 3.0, Color(0.93, 0.36, 0.38))

	draw_circle(Vector2(0.0, -37.0), 9.0, skin)
	draw_arc(Vector2(0.0, -38.0), 9.0, PI, TAU, 20, Color(0.30, 0.18, 0.12), 4.0, true)
	var face_forward := forward * 3.5
	var eye_side := forward.orthogonal() * 3.2
	draw_circle(Vector2(0.0, -37.0) + face_forward + eye_side, 1.2, Color(0.12, 0.12, 0.16))
	draw_circle(Vector2(0.0, -37.0) + face_forward - eye_side, 1.2, Color(0.12, 0.12, 0.16))
	draw_string(ThemeDB.fallback_font, Vector2(-22.0, -50.0), "Spenny",
		HORIZONTAL_ALIGNMENT_CENTER, -1.0, 13, Color(0.9, 0.95, 1.0))
