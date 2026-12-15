class_name FocusMessage
extends Control
## A quiet, bottom-of-screen text window used for observational narration
## when the player inspects scenery ("A heavy oak desk..."). A pure view:
## main.gd feeds it lines; it plays a short fade and dismisses itself.

var _panel: PanelContainer
var _title: Label
var _body: Label
var _hint: Label
var _tween: Tween
var _lines: Array[String] = []
var _line_index: int = 0
var _open: bool = false
var _evidence_id_waiting: String = ""

signal closed()
signal advance_requested()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = UiTheme.panel(Color(0.055, 0.055, 0.063, 0.95), GameSettings.COL_BORDER_SOFT, 1, 24)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_bottom = -72
	_panel.offset_left = -420
	_panel.offset_right = 420
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(v)
	_title = UiTheme.title_label("", 20, GameSettings.COL_ACCENT)
	v.add_child(_title)
	_body = UiTheme.body_label("", 16, GameSettings.COL_TEXT)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_body)
	_hint = UiTheme.body_label("", 13, GameSettings.COL_TEXT_FAINT)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_hint)
	_panel.modulate.a = 0.0
	visible = false


func is_open() -> bool:
	return _open


func show_lines(title: String, lines: Array[String]) -> void:
	_title.text = title.to_upper()
	_lines = lines
	if _lines.is_empty():
		_lines = [""]
	_line_index = 0
	_apply_line()
	visible = true
	_open = true
	_modulate_in()


func _apply_line() -> void:
	_body.text = _lines[_line_index]
	var multi := _lines.size() > 1
	var more := _line_index < _lines.size() - 1
	_hint.text = "[E] continue" if more else "[E] close"
	if not multi:
		_hint.text = "[E] close"
	_panel.reset_size()
	_panel.offset_left = -420
	_panel.offset_right = 420


func advance() -> void:
	if not _open:
		return
	if _line_index < _lines.size() - 1:
		_line_index += 1
		_apply_line()
		advance_requested.emit()
	else:
		close()


func close() -> void:
	if not _open:
		return
	_open = false
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_panel, "modulate:a", 0.0, 0.16)
	_tween.tween_callback(func() -> void:
		if not _open:
			visible = false
	)
	closed.emit()


func _modulate_in() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_panel, "modulate:a", 1.0, 0.18)
