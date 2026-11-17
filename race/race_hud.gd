class_name RaceHud
extends CanvasLayer
## Race screen, all pictures and numbers: Pip's place (big "1st"), lap dots, the 3-2-1-GO
## countdown, and the results board with any balls and trophy won.

const PLACE_COLORS: Array[Color] = [Color(1.0, 0.8, 0.2), Color(0.82, 0.86, 0.92), Color(0.9, 0.58, 0.32), Color(1, 1, 1)]
const COUNT_COLORS := {3: Color(1.0, 0.3, 0.25), 2: Color(1.0, 0.6, 0.2), 1: Color(1.0, 0.9, 0.25), 0: Color(0.35, 0.95, 0.4)}
const OUTLINE := Color(0.1, 0.12, 0.2)

var _root: Control
var _place_number: Label
var _place_suffix: Label
var _lap_dots: Array[Icon] = []
var _count: Label
var _results: Control
var _current_lap := 0
var _current_place := 0
var _count_tween: Tween


func setup(laps: int, _racer_count: int) -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# Place, top left.
	var place_row := HBoxContainer.new()
	place_row.position = Vector2(36, 12)
	place_row.add_theme_constant_override("separation", 2)
	_root.add_child(place_row)
	_place_number = _label(120, Color.WHITE)
	_place_suffix = _label(52, Color.WHITE)
	_place_suffix.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_place_suffix.position.y = 20
	place_row.add_child(_place_number)
	place_row.add_child(_place_suffix)

	# Lap dots, top right: one per lap.
	var dots := HBoxContainer.new()
	dots.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	dots.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	dots.position = Vector2(-40, 40)
	dots.add_theme_constant_override("separation", 14)
	_root.add_child(dots)
	var flag := Icon.new(Icon.Kind.FLAG, Color.WHITE, 64)
	dots.add_child(flag)
	for i in laps:
		var dot := Icon.new(Icon.Kind.DOT, Color.WHITE, 50)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dots.add_child(dot)
		_lap_dots.append(dot)

	# Countdown, centre.
	_count = _label(240, Color.WHITE)
	_count.set_anchors_preset(Control.PRESET_CENTER)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_count.custom_minimum_size = Vector2(700, 320)
	_count.position = -_count.custom_minimum_size / 2.0 - Vector2(0, 120)
	_count.pivot_offset = _count.custom_minimum_size / 2.0
	_count.visible = false
	_root.add_child(_count)


func set_place(place: int) -> void:
	if place == _current_place:
		return
	_current_place = place
	_place_number.text = str(place)
	_place_suffix.text = _suffix(place)
	var color := PLACE_COLORS[clampi(place - 1, 0, PLACE_COLORS.size() - 1)]
	_place_number.label_settings.font_color = color
	_place_suffix.label_settings.font_color = color
	_bump(_place_number)


func set_lap(lap: int) -> void:
	if lap == _current_lap:
		return
	_current_lap = lap
	for i in _lap_dots.size():
		var dot := _lap_dots[i]
		if i < lap - 1:
			dot.color = Color(0.35, 0.9, 0.4)  # done
		elif i == lap - 1:
			dot.color = Color.WHITE  # this lap
		else:
			dot.color = Color(1, 1, 1, 0.25)  # still to come
		dot.queue_redraw()
	if lap - 1 < _lap_dots.size():
		_bump(_lap_dots[lap - 1])


## Show 3, 2 or 1, or GO for 0.
func show_count(n: int) -> void:
	Sfx.play("go" if n == 0 else "beep")
	_count.visible = true
	_count.text = "GO!" if n == 0 else str(n)
	_count.label_settings.font_color = COUNT_COLORS[n]
	if _count_tween:
		_count_tween.kill()
	_count.scale = Vector2.ONE * 1.6
	_count.modulate.a = 1.0
	_count_tween = create_tween()
	_count_tween.tween_property(_count, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if n == 0:
		_count_tween.tween_interval(0.5)
		_count_tween.tween_property(_count, "modulate:a", 0.0, 0.3)
		_count_tween.tween_callback(func() -> void: _count.visible = false)


## The last lap's dot flashes orange.
func flash_last_lap() -> void:
	var dot := _lap_dots[-1]
	var tween := create_tween().set_loops(4)
	tween.tween_property(dot, "modulate", Color(1.0, 0.6, 0.2), 0.15)
	tween.tween_property(dot, "modulate", Color.WHITE, 0.15)


## The big chequered flag when Pip crosses the line.
func show_finish(place: int) -> void:
	Sfx.play("win" if place == 1 else "finish")
	_count.visible = true
	_count.text = "%d%s" % [place, _suffix(place)]
	_count.label_settings.font_color = PLACE_COLORS[clampi(place - 1, 0, PLACE_COLORS.size() - 1)]
	if _count_tween:
		_count_tween.kill()
	_count.modulate.a = 1.0
	_count.scale = Vector2.ONE * 0.3
	_count_tween = create_tween()
	_count_tween.tween_property(_count, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## The results board. `standings` is in finishing order: [{"name", "color", "is_pip"}].
## `rewards` is {"balls": int, "rainbow": int, "trophy": bool}, only what was newly won.
func show_results(standings: Array[Dictionary], rewards: Dictionary) -> void:
	_count.visible = false
	_results = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.12, 0.2, 0.85)
	style.set_corner_radius_all(32)
	style.set_content_margin_all(36)
	_results.add_theme_stylebox_override("panel", style)
	_results.set_anchors_preset(Control.PRESET_CENTER)
	_root.add_child(_results)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	_results.add_child(column)

	for i in standings.size():
		var entry := standings[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 24)
		var place_label := _label(72 if entry.is_pip else 56, PLACE_COLORS[mini(i, PLACE_COLORS.size() - 1)])
		place_label.text = "%d%s" % [i + 1, _suffix(i + 1)]
		place_label.custom_minimum_size.x = 150
		row.add_child(place_label)
		var badge := Icon.new(Icon.Kind.BADGE, entry.color, 88 if entry.is_pip else 68)
		badge.letter = String(entry.name).left(1)
		badge.highlight = entry.is_pip
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(badge)
		if i == 0:
			var cup := Icon.new(Icon.Kind.TROPHY, Color(1.0, 0.8, 0.2), 72)
			cup.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(cup)
		column.add_child(row)

	var prizes := HBoxContainer.new()
	prizes.add_theme_constant_override("separation", 18)
	if rewards.get("balls", 0) > 0:
		_add_prize(prizes, Icon.Kind.BALL, rewards.balls)
	if rewards.get("rainbow", 0) > 0:
		_add_prize(prizes, Icon.Kind.RAINBOW, rewards.rainbow)
	if rewards.get("trophy", false):
		prizes.add_child(Icon.new(Icon.Kind.TROPHY, Color(1.0, 0.8, 0.2), 84))
	if prizes.get_child_count() > 0:
		column.add_child(HSeparator.new())
		column.add_child(prizes)

	var press := HBoxContainer.new()
	press.alignment = BoxContainer.ALIGNMENT_END
	var button := Icon.new(Icon.Kind.BUTTON_A, Color(0.3, 0.8, 0.35), 64)
	press.add_child(button)
	column.add_child(press)
	var pulse := create_tween().set_loops()
	pulse.tween_property(button, "modulate:a", 0.4, 0.5)
	pulse.tween_property(button, "modulate:a", 1.0, 0.5)

	# Centre it once it knows its size, then pop it in.
	await get_tree().process_frame
	_results.position = (_root.size - _results.size) / 2.0
	_results.pivot_offset = _results.size / 2.0
	_results.scale = Vector2.ONE * 0.5
	create_tween().tween_property(_results, "scale", Vector2.ONE, 0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func is_showing_results() -> bool:
	return _results != null


func _add_prize(parent: Container, kind: Icon.Kind, amount: int) -> void:
	parent.add_child(Icon.new(kind, Color(0.3, 0.85, 0.35), 72))
	var label := _label(72, Color.WHITE)
	label.text = "+%d" % amount
	parent.add_child(label)


func _label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	var settings := LabelSettings.new()
	settings.font_size = font_size
	settings.font_color = color
	settings.outline_size = maxi(font_size / 5, 8)
	settings.outline_color = OUTLINE
	label.label_settings = settings
	return label


func _bump(node: Control) -> void:
	node.pivot_offset = node.size / 2.0
	node.scale = Vector2.ONE * 1.35
	create_tween().tween_property(node, "scale", Vector2.ONE, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _suffix(place: int) -> String:
	match place:
		1: return "st"
		2: return "nd"
		3: return "rd"
	return "th"


## Small drawn pictures, so the race screen needs no words.
class Icon extends Control:
	enum Kind { DOT, FLAG, BALL, RAINBOW, TROPHY, BUTTON_A, BADGE }

	var kind := Kind.DOT
	var color := Color.WHITE
	var letter := ""
	var highlight := false

	func _init(icon_kind: Kind, icon_color: Color, icon_size: float) -> void:
		kind = icon_kind
		color = icon_color
		custom_minimum_size = Vector2.ONE * icon_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var s := size.x
		var c := size / 2.0
		var r := s / 2.0
		var outline := Color(0.1, 0.12, 0.2)
		match kind:
			Kind.DOT:
				draw_circle(c, r, outline)
				draw_circle(c, r - 5.0, color)
			Kind.FLAG:
				var cells := 4
				var cell := s * 0.7 / cells
				var top_left := Vector2(s * 0.22, s * 0.1)
				draw_rect(Rect2(top_left - Vector2(3, 3), Vector2(cell * cells, cell * 3) + Vector2(6, 6)), outline)
				for x in cells:
					for y in 3:
						var square := Color.WHITE if (x + y) % 2 == 0 else Color(0.1, 0.1, 0.1)
						draw_rect(Rect2(top_left + Vector2(x, y) * cell, Vector2(cell, cell)), square)
				draw_line(Vector2(s * 0.2, s * 0.06), Vector2(s * 0.2, s * 0.95), outline, 6.0)
			Kind.BALL:
				draw_circle(c, r, outline)
				draw_circle(c, r - 5.0, color)
				draw_circle(c - Vector2(r, r) * 0.35, r * 0.2, Color(1, 1, 1, 0.6))
			Kind.RAINBOW:
				draw_circle(c, r, outline)
				var bands: Array[Color] = [Color.RED, Color.ORANGE, Color.YELLOW, Color.GREEN, Color.DODGER_BLUE, Color.MEDIUM_PURPLE]
				for i in bands.size():
					var from := TAU * i / bands.size()
					var to := TAU * (i + 1) / bands.size()
					var points := PackedVector2Array([c])
					for step in 9:
						var a := lerpf(from, to, step / 8.0)
						points.append(c + Vector2(cos(a), sin(a)) * (r - 5.0))
					draw_colored_polygon(points, bands[i])
				draw_circle(c - Vector2(r, r) * 0.35, r * 0.2, Color(1, 1, 1, 0.6))
			Kind.TROPHY:
				var cup := PackedVector2Array([
					Vector2(0.18, 0.12), Vector2(0.82, 0.12), Vector2(0.74, 0.45), Vector2(0.58, 0.58),
					Vector2(0.58, 0.72), Vector2(0.72, 0.82), Vector2(0.72, 0.92), Vector2(0.28, 0.92),
					Vector2(0.28, 0.82), Vector2(0.42, 0.72), Vector2(0.42, 0.58), Vector2(0.26, 0.45)])
				for i in cup.size():
					cup[i] *= s
				draw_arc(Vector2(s * 0.2, s * 0.3), s * 0.13, PI * 0.5, PI * 1.5, 12, outline, s * 0.09)
				draw_arc(Vector2(s * 0.8, s * 0.3), s * 0.13, -PI * 0.5, PI * 0.5, 12, outline, s * 0.09)
				draw_arc(Vector2(s * 0.2, s * 0.3), s * 0.13, PI * 0.5, PI * 1.5, 12, color, s * 0.05)
				draw_arc(Vector2(s * 0.8, s * 0.3), s * 0.13, -PI * 0.5, PI * 0.5, 12, color, s * 0.05)
				draw_colored_polygon(cup, color)
				draw_polyline(cup + PackedVector2Array([cup[0]]), outline, 4.0)
				draw_circle(Vector2(s * 0.38, s * 0.25), s * 0.05, Color(1, 1, 1, 0.7))
			Kind.BUTTON_A:
				draw_circle(c, r, outline)
				draw_circle(c, r - 5.0, color)
				_draw_letter("A", c, r)
			Kind.BADGE:
				if highlight:
					draw_circle(c, r, Color(1.0, 0.85, 0.3))
				draw_circle(c, r - (6.0 if highlight else 0.0), outline)
				draw_circle(c, r - (11.0 if highlight else 5.0), color)
				_draw_letter(letter, c, r)

	func _draw_letter(text: String, c: Vector2, r: float) -> void:
		var font := get_theme_default_font()
		var font_size := int(r * 1.1)
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var baseline := c + Vector2(-width / 2.0, font_size * 0.36)
		draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 8, Color(0.1, 0.12, 0.2))
		draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
