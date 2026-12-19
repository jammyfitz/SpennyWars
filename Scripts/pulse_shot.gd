extends Node2D

var velocity := Vector2.ZERO
var lifetime := 1.5
var damage := 1.0
var weapon_gear := 1
var is_flame := false
var animation_phase := 0.0


func advance(delta: float) -> void:
	position += velocity * delta
	lifetime -= delta
	animation_phase += delta * 20.0
	if is_flame:
		queue_redraw()


func _draw() -> void:
	if is_flame:
		_draw_flame_stream()
	elif weapon_gear == 5:
		_draw_spoon_pellet()
	elif weapon_gear == 3:
		_draw_twin_foam_pellet()
	elif weapon_gear == 2:
		draw_circle(Vector2.ZERO, 10.0, Color(0.40, 0.25, 0.91, 0.42))
		draw_circle(Vector2.ZERO, 7.0, Color(0.23, 0.86, 1.0, 0.92))
		draw_arc(Vector2.ZERO, 9.0, 0.0, TAU, 20, Color(0.88, 0.97, 1.0), 2.0, true)
		draw_circle(Vector2(-2.0, -2.0), 2.5, Color.WHITE)
	else:
		# A soft foam pellet, deliberately distinct from a bullet.
		draw_circle(Vector2.ZERO, 7.0, Color(0.48, 0.86, 1.0, 0.65))
		draw_arc(Vector2.ZERO, 7.0, 0.0, TAU, 20, Color(0.88, 0.97, 1.0), 2.0, true)
		draw_circle(Vector2(-2.0, -2.0), 2.0, Color.WHITE)


func _draw_twin_foam_pellet() -> void:
	draw_circle(Vector2.ZERO, 8.0, Color(0.12, 0.68, 0.94, 0.82))
	draw_circle(Vector2.ZERO, 4.5, Color(0.73, 0.96, 1.0))
	draw_arc(Vector2.ZERO, 8.0, 0.0, TAU, 20, Color.WHITE, 1.5, true)


func _draw_spoon_pellet() -> void:
	draw_circle(Vector2.ZERO, 13.0, Color(0.94, 0.62, 0.18, 0.28))
	draw_colored_polygon(PackedVector2Array([
		Vector2(12.0, 0.0), Vector2(4.0, -4.0), Vector2(-5.0, -3.0),
		Vector2(-10.0, 0.0), Vector2(-5.0, 3.0), Vector2(4.0, 4.0)
	]), Color(0.79, 0.88, 0.92))
	draw_line(Vector2(-4.0, 0.0), Vector2(8.0, 0.0), Color(1.0, 1.0, 1.0), 1.5, true)


func _draw_flame_stream() -> void:
	var flame_length := 46.0 + 12.0 * sin(animation_phase)
	draw_set_transform(Vector2.ZERO, velocity.angle())
	draw_colored_polygon(PackedVector2Array([
		Vector2(-18.0, 0.0), Vector2(-7.0, -13.0), Vector2(7.0, -11.0),
		Vector2(flame_length, 0.0), Vector2(7.0, 11.0), Vector2(-7.0, 13.0)
	]), Color(0.92, 0.19, 0.035, 0.88))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-12.0, 0.0), Vector2(-3.0, -7.0), Vector2(8.0, -6.0),
		Vector2(flame_length * 0.78, 0.0), Vector2(8.0, 6.0), Vector2(-3.0, 7.0)
	]), Color(1.0, 0.52, 0.045, 0.96))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-5.0, 0.0), Vector2(3.0, -3.5),
		Vector2(flame_length * 0.52, 0.0), Vector2(3.0, 3.5)
	]), Color(1.0, 0.91, 0.39))
	draw_set_transform(Vector2.ZERO, 0.0)
