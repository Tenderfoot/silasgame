extends CanvasLayer
## Autoload (ScreenFader): full-screen fade to black and back, used for respawns and resets.

var _rect: ColorRect


func _ready() -> void:
	layer = 100
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.color = Color(0, 0, 0, 0)
	add_child(_rect)


## Fade to black, call `midpoint` while the screen is hidden, then fade back in.
## Returns a signal that fires when the fade-in finishes.
func fade_through(midpoint: Callable, out_time := 0.25, hold_time := 0.1, in_time := 0.3) -> Signal:
	var tween := create_tween()
	tween.tween_property(_rect, "color:a", 1.0, out_time)
	tween.tween_callback(midpoint)
	tween.tween_interval(hold_time)
	tween.tween_property(_rect, "color:a", 0.0, in_time)
	return tween.finished
