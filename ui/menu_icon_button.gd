@tool
class_name MenuIconButton
extends Button
## A big, chunky menu button that shows a drawn icon instead of words, so a young player can
## read it. The focused button gets a white ring and a gentle pulse (for controller players).

enum Icon { PLAY, HOME, POWER }

@export var icon_shape: Icon = Icon.PLAY:
	set(value):
		icon_shape = value
		queue_redraw()
## The button's fill colour. Hover and press shades are made from it.
@export var color := Color(0.3, 0.78, 0.35):
	set(value):
		color = value
		_apply_styles()

const OUTLINE := Color(0.1, 0.12, 0.2)

var _pulse: Tween


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	_apply_styles()
	resized.connect(_center_pivot)
	_center_pivot()
	focus_entered.connect(_on_focus_changed.bind(true))
	focus_exited.connect(_on_focus_changed.bind(false))
	mouse_entered.connect(grab_focus)


func _center_pivot() -> void:
	pivot_offset = size / 2.0


func _on_focus_changed(focused: bool) -> void:
	if _pulse:
		_pulse.kill()
	_pulse = create_tween()
	if focused:
		_pulse.set_loops()
		_pulse.tween_property(self, "scale", Vector2.ONE * 1.1, 0.45) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_pulse.tween_property(self, "scale", Vector2.ONE * 1.03, 0.45) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		_pulse.tween_property(self, "scale", Vector2.ONE, 0.15)


func _apply_styles() -> void:
	add_theme_stylebox_override("normal", _box(color))
	add_theme_stylebox_override("hover", _box(color.lightened(0.15)))
	add_theme_stylebox_override("pressed", _box(color.darkened(0.2)))
	add_theme_stylebox_override("hover_pressed", _box(color.darkened(0.2)))
	add_theme_stylebox_override("disabled", _box(color.darkened(0.5)))
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.set_border_width_all(10)
	ring.border_color = Color.WHITE
	ring.set_corner_radius_all(44)
	ring.set_expand_margin_all(10)
	add_theme_stylebox_override("focus", ring)


func _box(fill: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_border_width_all(6)
	box.border_color = OUTLINE
	box.set_corner_radius_all(36)
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_size = 8
	box.shadow_offset = Vector2(3, 6)
	return box


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) * 0.3
	match icon_shape:
		Icon.PLAY:
			var tri := PackedVector2Array([
				c + Vector2(-0.7, -1.0) * r,
				c + Vector2(1.05, 0.0) * r,
				c + Vector2(-0.7, 1.0) * r,
			])
			draw_colored_polygon(tri, Color.WHITE)
			tri.append(tri[0])
			draw_polyline(tri, OUTLINE, 5.0, true)
		Icon.HOME:
			var house := PackedVector2Array([
				c + Vector2(0.0, -1.05) * r,
				c + Vector2(1.1, -0.05) * r,
				c + Vector2(0.75, -0.05) * r,
				c + Vector2(0.75, 0.95) * r,
				c + Vector2(-0.75, 0.95) * r,
				c + Vector2(-0.75, -0.05) * r,
				c + Vector2(-1.1, -0.05) * r,
			])
			draw_colored_polygon(house, Color.WHITE)
			house.append(house[0])
			draw_polyline(house, OUTLINE, 5.0, true)
			draw_rect(Rect2(c + Vector2(-0.22, 0.3) * r, Vector2(0.44, 0.65) * r), color)
		Icon.POWER:
			var width := r * 0.28
			draw_arc(c + Vector2(0, 0.1 * r), r, -PI / 2.0 + 0.75, PI * 1.5 - 0.75, 40, Color.WHITE, width, true)
			draw_line(c + Vector2(0, -1.15 * r), c + Vector2(0, -0.1 * r), Color.WHITE, width, true)
