extends CanvasLayer
## On-screen ball counter: a ball icon and a big number, no words, so it's readable by a young player.

@onready var _count: Label = $Margin/Row/Count
@onready var _icon: Control = $Margin/Row/Icon

var _bump_tween: Tween


func _ready() -> void:
	_count.text = str(GameState.total_balls)
	GameState.balls_changed.connect(_on_balls_changed)


func _on_balls_changed(total: int) -> void:
	_count.text = str(total)
	if _bump_tween:
		_bump_tween.kill()
	_count.pivot_offset = _count.size / 2.0
	_icon.pivot_offset = _icon.size / 2.0
	_bump_tween = create_tween().set_parallel()
	for node: Control in [_count, _icon]:
		node.scale = Vector2.ONE * 1.35
		_bump_tween.tween_property(node, "scale", Vector2.ONE, 0.25) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
