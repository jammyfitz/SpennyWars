extends Node2D

var velocity := Vector2.ZERO
var lifetime := 1.5


func advance(delta: float) -> void:
	position += velocity * delta
	lifetime -= delta


func _draw() -> void:
	# A soft foam pellet, deliberately distinct from a bullet.
	draw_circle(Vector2.ZERO, 7.0, Color(0.48, 0.86, 1.0, 0.65))
	draw_arc(Vector2.ZERO, 7.0, 0.0, TAU, 20, Color(0.88, 0.97, 1.0), 2.0, true)
	draw_circle(Vector2(-2.0, -2.0), 2.0, Color.WHITE)
