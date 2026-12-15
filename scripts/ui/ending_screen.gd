class_name EndingScreen
extends Control
## Closing card shown when the player steps through the unlocked study door.

signal restart_requested()
signal quit_requested()

var _root: Control
var _open: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)


func is_open() -> bool:
	return _open


func open() -> void:
	_open = true
	visible = true
	_rebuild()


func close() -> void:
	_open = false
	visible = false


func _rebuild() -> void:
	for c in _root.get_children():
		c.queue_free()
	_root.add_child(UiTheme.scrim(0.97))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel := UiTheme.panel(Color(0.06, 0.06, 0.07, 0.99), GameSettings.COL_BORDER_SOFT, 1, 40)
	panel.custom_minimum_size = Vector2(700, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	var t := UiTheme.title_label("END OF THE PROTOTYPE", 34, GameSettings.COL_TEXT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var sub := UiTheme.body_label("“The study let me out. It did not let me go.”", 17, GameSettings.COL_ACCENT)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	v.add_child(UiTheme.hsep(GameSettings.COL_BORDER_SOFT))
	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 4)
	v.add_child(stats)
	stats.add_child(_stat_row("Time in the study", GameSettings.format_time_seconds(GameState.play_time)))
	stats.add_child(_stat_row("Photographs held", str(PhotoLibrary.count())))
	stats.add_child(_stat_row("Evidence filed", str(EvidenceManager.get_discovered_items().size())))
	stats.add_child(_stat_row("Deductions confirmed", str(GameState.get_available_puzzles(true).size())))
	v.add_child(UiTheme.hsep(GameSettings.COL_BORDER_SOFT))
	var body := UiTheme.body_label("The corridor beyond the study is dark, and the study is behind you now. In Blackwood House, the next room is the same room, an hour later — and the chair has moved again.\n\nThank you for playing THE LAST FRAME, Phase 1.", 15, GameSettings.COL_TEXT_DIM)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var b_again := UiTheme.button("INVESTIGATE AGAIN", Vector2(230, 44), 14)
	b_again.pressed.connect(func() -> void: restart_requested.emit())
	row.add_child(b_again)
	var b_quit := UiTheme.button("QUIT TO DESKTOP", Vector2(200, 44), 14)
	b_quit.pressed.connect(func() -> void: quit_requested.emit())
	row.add_child(b_quit)


func _stat_row(name_text: String, value_text: String) -> Control:
	var row := HBoxContainer.new()
	var l := UiTheme.body_label(name_text, 15, GameSettings.COL_TEXT_DIM)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	row.add_child(UiTheme.body_label(value_text, 15, GameSettings.COL_TEXT))
	return row
