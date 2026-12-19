extends Node2D

var velocity := Vector2.ZERO
var lifetime := 1.5
var damage := 1.0
var weapon_gear := 1
var is_flame := false
var is_laser := false
var is_enemy_shot := false
var hit_jammies: Array[Node2D] = []
var animation_phase := 0.0


func advance(delta: float) -> void:
	position += velocity * delta
	lifetime -= delta
	animation_phase += delta * 20.0
	if is_flame or is_laser:
		queue_redraw()


func _draw() -> void:
	if is_enemy_shot:
		_draw_enemy_shot()
	elif is_laser:
		_draw_laser_beam()
	elif is_flame:
		_draw_flame_stream()
	elif weapon_gear == 5:
		_draw_spoon_projectile()
	elif weapon_gear == 2:
		_draw_bullet(1.5)
	else:
		_draw_bullet(1.15)


func _draw_enemy_shot() -> void:
	draw_circle(Vector2.ZERO, 9.0, Color(0.86, 0.34, 1.0, 0.35))
	draw_circle(Vector2.ZERO, 5.0, Color(0.7, 0.24, 0.95))
	draw_circle(Vector2.ZERO, 2.5, Color(0.97, 0.87, 1.0))


func _draw_bullet(scale: float = 1.0) -> void:
	draw_set_transform(Vector2.ZERO, velocity.angle(), Vector2.ONE * scale)
	draw_line(Vector2(-7.0, 0.0), Vector2(-3.0, 0.0), Color(1.0, 0.32, 0.08, 0.7), 2.0, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-3.0, -1.5), Vector2(3.0, -1.5),
		Vector2(6.0, 0.0), Vector2(3.0, 1.5), Vector2(-3.0, 1.5)
	]), Color(0.94, 0.66, 0.25))
	draw_line(Vector2(-2.0, -0.5), Vector2(2.5, -0.5), Color(1.0, 0.93, 0.68), 0.8, true)
	draw_set_transform(Vector2.ZERO, 0.0)


func _draw_spoon_projectile() -> void:
	draw_circle(Vector2.ZERO, 13.0, Color(0.94, 0.62, 0.18, 0.28))
	draw_colored_polygon(PackedVector2Array([
		Vector2(12.0, 0.0), Vector2(4.0, -4.0), Vector2(-5.0, -3.0),
		Vector2(-10.0, 0.0), Vector2(-5.0, 3.0), Vector2(4.0, 4.0)
	]), Color(0.79, 0.88, 0.92))
	draw_line(Vector2(-4.0, 0.0), Vector2(8.0, 0.0), Color(1.0, 1.0, 1.0), 1.5, true)


func _draw_laser_beam() -> void:
	var pulse := sin(animation_phase) * 3.0
	draw_set_transform(Vector2.ZERO, velocity.angle())
	draw_colored_polygon(PackedVector2Array([
		Vector2(-38.0, -22.0), Vector2(8.0, -28.0),
		Vector2(280.0, -19.0 - pulse), Vector2(280.0, 19.0 + pulse),
		Vector2(8.0, 28.0), Vector2(-38.0, 22.0)
	]), Color(0.24, 0.55, 1.0, 0.38))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-30.0, -12.0), Vector2(8.0, -16.0),
		Vector2(268.0, -9.0 - pulse * 0.6), Vector2(268.0, 9.0 + pulse * 0.6),
		Vector2(8.0, 16.0), Vector2(-30.0, 12.0)
	]), Color(0.38, 0.35, 1.0, 0.8))
	draw_line(Vector2(-25.0, 0.0), Vector2(265.0, 0.0), Color(0.82, 0.96, 1.0, 0.95), 7.0 + pulse * 0.4, true)
	draw_line(Vector2(5.0, 0.0), Vector2(270.0, 0.0), Color.WHITE, 2.0, true)
	draw_set_transform(Vector2.ZERO, 0.0)


func _draw_flame_stream() -> void:
	var flame_length := 46.0 + 12.0 * sin(animation_phase)
	draw_set_transform(Vector2.ZERO, velocity.angle())
	draw_colored_polygon(PackedVector2Array([
		Vector2(-18.0, 0.0), Vector2(-7.0, -16.0), Vector2(7.0, -14.0),
		Vector2(flame_length, 0.0), Vector2(7.0, 14.0), Vector2(-7.0, 16.0)
	]), Color(0.92, 0.19, 0.035, 0.88))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-12.0, 0.0), Vector2(-3.0, -8.5), Vector2(8.0, -7.5),
		Vector2(flame_length * 0.78, 0.0), Vector2(8.0, 7.5), Vector2(-3.0, 8.5)
	]), Color(1.0, 0.52, 0.045, 0.96))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-5.0, 0.0), Vector2(3.0, -4.5),
		Vector2(flame_length * 0.52, 0.0), Vector2(3.0, 4.5)
	]), Color(1.0, 0.91, 0.39))
	draw_set_transform(Vector2.ZERO, 0.0)
