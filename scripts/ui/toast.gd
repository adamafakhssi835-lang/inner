class_name Toast
extends Control
## Floating bottom-centre notification used by main.gd for short narrative lines
## ("The study door is locked.", "You have no film left for that.").

var _label: Label
var _panel: PanelContainer
var _tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = UiTheme.panel(Color(0.06, 0.06, 0.07, 0.92), GameSettings.COL_BORDER_SOFT, 1, 14)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_bottom = -64
	_panel.offset_left = -360
	_panel.offset_right = 360
	_label = UiTheme.body_label("", 15, GameSettings.COL_TEXT)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(_label)
	add_child(_panel)
	_panel.modulate.a = 0.0


func show_message(message: String, seconds: float = 3.0) -> void:
	_label.text = message
	_panel.reset_size()
	_panel.offset_left = -360
	_panel.offset_right = 360
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_panel.modulate.a = 0.0
	_tween.tween_property(_panel, "modulate:a", 1.0, 0.18)
	_tween.tween_interval(seconds)
	_tween.tween_property(_panel, "modulate:a", 0.0, 0.5)
