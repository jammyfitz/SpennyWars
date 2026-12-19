extends Node2D

const MOVE_SPEED := 260.0

var aim_direction := Vector2.RIGHT
var walk_phase := 0.0
var is_walking := false
var gear_level := 1


func move_player(direction: Vector2, delta: float, speed_multiplier: float = 1.0) -> void:
	is_walking = direction.length_squared() > 0.001
	if is_walking:
		if direction.length_squared() > 1.0:
			direction = direction.normalized()
		position += direction * MOVE_SPEED * speed_multiplier * delta
		walk_phase += delta * 11.0
	queue_redraw()


func aim_at(target: Vector2) -> void:
	var offset := target - global_position
	if offset.length_squared() > 0.001:
		aim_direction = offset.normalized()
		queue_redraw()


func set_gear_level(level: int) -> void:
	var new_gear_level := clampi(level, 1, 5)
	if gear_level == new_gear_level:
		return
	gear_level = new_gear_level
	queue_redraw()


func _draw() -> void:
	var stride := sin(walk_phase) * 6.0 if is_walking else 0.0
	var forward := aim_direction
	if gear_level >= 5:
		draw_circle(Vector2(0.0, 1.0), 15.0, Color(0.02, 0.03, 0.06, 0.3))
		_draw_full_spoon()
		_draw_laser_cannon(forward, Vector2(11.0, -20.0) + forward * 9.0)
		draw_string(ThemeDB.fallback_font, Vector2(-22.0, -66.0), "Spenny",
			HORIZONTAL_ALIGNMENT_CENTER, -1.0, 13, Color(0.9, 0.95, 1.0))
		return

	var transformation := float(gear_level - 1) / 3.0
	var metal := Color(0.72, 0.82, 0.86)
	var shoe_color := Color(0.18, 0.16, 0.21).lerp(metal, transformation)
	var trousers := Color(0.20, 0.31, 0.56).lerp(metal, transformation)
	var skin := Color(0.91, 0.68, 0.53).lerp(metal, transformation * 0.75)
	var shirt := Color(0.20, 0.65, 0.94).lerp(Color(0.48, 0.66, 0.78), transformation)

	# The player position is at Spenny's feet; draw legs, arms, and body above it.
	draw_circle(Vector2(0.0, 1.0), 13.0, Color(0.02, 0.03, 0.06, 0.3))
	draw_line(Vector2(-5.0, -13.0), Vector2(-6.0 - stride, -5.0), trousers, 6.0, true)
	draw_line(Vector2(-6.0 - stride, -5.0), Vector2(-6.0 - stride, 1.0), trousers, 5.0, true)
	draw_line(Vector2(-6.0 - stride, 1.0), Vector2(-9.0 - stride, 2.0), shoe_color, 5.0, true)
	draw_line(Vector2(5.0, -13.0), Vector2(6.0 + stride, -5.0), trousers, 6.0, true)
	draw_line(Vector2(6.0 + stride, -5.0), Vector2(6.0 + stride, 1.0), trousers, 5.0, true)
	draw_line(Vector2(6.0 + stride, 1.0), Vector2(9.0 + stride, 2.0), shoe_color, 5.0, true)

	# The armor and spoon crest grow with each gear tier.
	draw_line(Vector2(-7.0, -27.0), Vector2(-14.0, -18.0 + stride * 0.35), skin, 5.0, true)
	draw_line(Vector2(-14.0, -18.0 + stride * 0.35), Vector2(-12.0, -12.0 + stride * 0.35), skin, 4.0, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-8.0, -29.0), Vector2(8.0, -29.0),
		Vector2(9.0, -12.0), Vector2(-9.0, -12.0)
	]), shirt)
	if gear_level >= 2:
		var spoon_size := 4.0 + transformation * 5.0
		_draw_spoon_badge(Vector2(0.0, -22.0), spoon_size)

	var grip := Vector2(0.0, -23.0) + forward * 9.0
	draw_line(Vector2(7.0, -26.0), grip, skin, 5.0, true)
	match gear_level:
		2:
			_draw_heavy_blaster(forward, grip)
		3:
			_draw_twin_launcher(forward, grip)
		4:
			_draw_flamethrower(forward, grip)
		_:
			_draw_starter_blaster(forward, grip)

	var head_color := Color(0.91, 0.68, 0.53).lerp(metal, transformation)
	draw_circle(Vector2(0.0, -37.0), 9.0, head_color)
	if gear_level < 4:
		draw_arc(Vector2(0.0, -38.0), 9.0, PI, TAU, 20, Color(0.30, 0.18, 0.12), 4.0, true)
	else:
		draw_arc(Vector2(0.0, -37.0), 11.0, 0.0, TAU, 24, Color(0.88, 0.94, 0.96), 3.0, true)
	var face_forward := forward * 3.5
	var eye_side := forward.orthogonal() * 3.2
	draw_circle(Vector2(0.0, -37.0) + face_forward + eye_side, 1.2, Color(0.12, 0.12, 0.16))
	draw_circle(Vector2(0.0, -37.0) + face_forward - eye_side, 1.2, Color(0.12, 0.12, 0.16))
	draw_string(ThemeDB.fallback_font, Vector2(-22.0, -50.0), "Spenny",
		HORIZONTAL_ALIGNMENT_CENTER, -1.0, 13, Color(0.9, 0.95, 1.0))


func _draw_starter_blaster(forward: Vector2, grip: Vector2) -> void:
	var side := forward.orthogonal()
	var muzzle := grip + forward * 19.0
	draw_colored_polygon(PackedVector2Array([
		grip - side * 4.0, muzzle - side * 4.0,
		muzzle + side * 4.0, grip + side * 4.0
	]), Color(1.0, 0.68, 0.16))
	draw_line(muzzle - side * 2.4, muzzle + side * 2.4, Color(0.26, 0.82, 0.91), 3.0, true)
	draw_circle(grip + forward * 5.0, 3.0, Color(0.93, 0.36, 0.38))


func _draw_heavy_blaster(forward: Vector2, grip: Vector2) -> void:
	var side := forward.orthogonal()
	var muzzle := grip + forward * 28.0
	draw_colored_polygon(PackedVector2Array([
		grip - side * 7.0, grip + forward * 5.0 - side * 5.0,
		muzzle - side * 5.0, muzzle + side * 5.0,
		grip + forward * 5.0 + side * 5.0, grip + side * 7.0
	]), Color(0.20, 0.31, 0.58))
	draw_line(grip - side * 3.0, muzzle - side * 3.0, Color(0.36, 0.94, 1.0), 2.0, true)
	draw_line(grip + side * 3.0, muzzle + side * 3.0, Color(0.36, 0.94, 1.0), 2.0, true)
	draw_line(muzzle - side * 5.5, muzzle + side * 5.5, Color(1.0, 0.58, 0.18), 4.0, true)
	draw_circle(grip + forward * 5.0, 4.0, Color(0.58, 0.36, 0.91))


func _draw_twin_launcher(forward: Vector2, grip: Vector2) -> void:
	var side := forward.orthogonal()
	var muzzle := grip + forward * 30.0
	for offset in [-5.0, 5.0]:
		var barrel: Vector2 = side * float(offset)
		draw_line(grip + barrel, muzzle + barrel, Color(0.14, 0.39, 0.66), 7.0, true)
		draw_line(grip + barrel - side * 1.5, muzzle + barrel - side * 1.5, Color(0.37, 0.88, 1.0), 1.5, true)
		draw_circle(muzzle + barrel, 3.0, Color(0.91, 0.96, 1.0))
	draw_line(grip - side * 9.0, grip + side * 9.0, Color(0.58, 0.36, 0.91), 5.0, true)
	draw_line(grip - side * 4.0, grip + forward * 7.0 - side * 4.0, Color(0.15, 0.25, 0.4), 4.0, true)


func _draw_flamethrower(forward: Vector2, grip: Vector2) -> void:
	var side := forward.orthogonal()
	var muzzle := grip + forward * 24.0
	draw_colored_polygon(PackedVector2Array([
		grip - side * 8.0, grip + forward * 5.0 - side * 7.0,
		muzzle - side * 6.0, muzzle + side * 6.0,
		grip + forward * 5.0 + side * 7.0, grip + side * 8.0
	]), Color(0.34, 0.24, 0.22))
	draw_line(grip - side * 3.0, muzzle - side * 3.0, Color(0.64, 0.68, 0.7), 3.0, true)
	draw_line(grip + side * 3.0, muzzle + side * 3.0, Color(0.64, 0.68, 0.7), 3.0, true)
	draw_line(muzzle - side * 7.0, muzzle + side * 7.0, Color(0.94, 0.23, 0.035), 5.0, true)
	draw_circle(grip + forward * 5.0, 5.0, Color(0.95, 0.48, 0.06))
	draw_circle(grip - forward * 2.0, 4.0, Color(0.24, 0.52, 0.85))


func _draw_laser_cannon(forward: Vector2, grip: Vector2) -> void:
	var side := forward.orthogonal()
	var muzzle := grip + forward * 46.0
	draw_colored_polygon(PackedVector2Array([
		grip - side * 11.0, grip + forward * 9.0 - side * 9.0,
		muzzle - side * 12.0, muzzle + side * 12.0,
		grip + forward * 9.0 + side * 9.0, grip + side * 11.0
	]), Color(0.20, 0.27, 0.48))
	draw_colored_polygon(PackedVector2Array([
		grip + forward * 13.0 - side * 5.0, muzzle - side * 7.0,
		muzzle + side * 7.0, grip + forward * 13.0 + side * 5.0
	]), Color(0.13, 0.18, 0.32))
	draw_line(grip + forward * 13.0 - side * 3.0, muzzle - side * 3.0, Color(0.35, 0.78, 1.0), 2.5, true)
	draw_line(grip + forward * 13.0 + side * 3.0, muzzle + side * 3.0, Color(0.35, 0.78, 1.0), 2.5, true)
	draw_arc(muzzle, 11.0, 0.0, TAU, 24, Color(0.36, 0.87, 1.0), 5.0, true)
	draw_arc(muzzle, 6.0, 0.0, TAU, 20, Color(0.94, 0.97, 1.0), 3.0, true)
	draw_line(grip + forward * 8.0, grip + forward * 8.0 + side * 18.0, Color(0.55, 0.39, 0.96), 4.0, true)


func _draw_spoon_badge(center: Vector2, size: float) -> void:
	var bowl := PackedVector2Array()
	for index in range(16):
		var angle := TAU * float(index) / 16.0
		bowl.append(center + Vector2(cos(angle) * size, sin(angle) * size * 0.72))
	draw_colored_polygon(bowl, Color(0.82, 0.91, 0.95))
	draw_line(center, center + Vector2(0.0, size * 1.7), Color(0.82, 0.91, 0.95), maxf(1.5, size * 0.28), true)
	draw_line(center + Vector2(-size * 0.35, -size * 0.25), center + Vector2(size * 0.25, -size * 0.45), Color(1.0, 1.0, 1.0, 0.9), 1.2, true)


func _draw_full_spoon() -> void:
	var metal := Color(0.76, 0.85, 0.89)
	var shadow := Color(0.20, 0.29, 0.35)
	var bowl_center := Vector2(0.0, -43.0)
	var bowl := PackedVector2Array()
	var inner_bowl := PackedVector2Array()
	for index in range(32):
		var angle := TAU * float(index) / 32.0
		bowl.append(bowl_center + Vector2(cos(angle) * 17.0, sin(angle) * 14.0))
		inner_bowl.append(bowl_center + Vector2(cos(angle) * 12.5, sin(angle) * 9.5))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-5.0, -33.0), Vector2(-7.0, -5.0), Vector2(-5.0, 5.0),
		Vector2(5.0, 5.0), Vector2(7.0, -5.0), Vector2(5.0, -33.0)
	]), shadow)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-3.5, -34.0), Vector2(-5.0, -6.0), Vector2(-3.5, 2.0),
		Vector2(3.5, 2.0), Vector2(5.0, -6.0), Vector2(3.5, -34.0)
	]), metal)
	draw_colored_polygon(bowl, shadow)
	draw_colored_polygon(inner_bowl, metal)
	draw_arc(bowl_center + Vector2(-2.0, -2.0), 8.0, PI * 1.1, PI * 1.8, 16, Color(1.0, 1.0, 1.0, 0.9), 2.0, true)
	draw_circle(Vector2(-4.2, -44.0), 1.5, Color(0.12, 0.19, 0.23))
	draw_circle(Vector2(4.2, -44.0), 1.5, Color(0.12, 0.19, 0.23))
	draw_line(Vector2(-3.0, -37.0), Vector2(3.0, -37.0), Color(0.28, 0.39, 0.43), 1.5, true)
	draw_circle(Vector2(0.0, 4.0), 2.0, Color(0.36, 0.94, 1.0))
