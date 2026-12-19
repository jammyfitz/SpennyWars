extends Node2D

const DISPLAY_DURATION := 0.55
const FLOAT_SPEED := 34.0

var amount := 0
var elapsed := 0.0


func _process(delta: float) -> void:
	elapsed += delta
	position.y -= FLOAT_SPEED * delta
	queue_redraw()
	if elapsed >= DISPLAY_DURATION:
		queue_free()


func _draw() -> void:
	var alpha := 1.0 - clampf(elapsed / DISPLAY_DURATION, 0.0, 1.0)
	draw_string(ThemeDB.fallback_font, Vector2(-30.0, 0.0), "+%d XP" % amount,
		HORIZONTAL_ALIGNMENT_CENTER, 60.0, 11, Color(0.55, 0.9, 1.0, alpha))
