class_name PauseMenu
extends Control
## ESC pause menu: Resume, Save Investigation, Load Investigation, New Investigation,
## Controls reference, Quit to Desktop. Owns no game state — main.gd does the work.

signal resume_requested()
signal save_requested()
signal load_requested()
signal new_game_requested()
signal settings_requested()
signal quit_requested()

var _root: Control
var _open: bool = false
var _has_save: bool = false
var _status: Label
var _controls_box: VBoxContainer
var _show_controls: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)


func is_open() -> bool:
	return _open


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		resume_requested.emit()


func open(status_text: String = "") -> void:
	_open = true
	visible = true
	_has_save = GameState.has_loadable_save()
	AudioManager.play("ui_open.wav", -8.0)
	_rebuild()
	if status_text != "" and _status != null:
		_status.text = status_text


func close() -> void:
	_open = false
	visible = false
	AudioManager.play("ui_click.wav", -8.0)


func set_status(text: String) -> void:
	# The save file may have been written since the menu opened (SAVE button):
	# keep the LOAD button in step with the file on disk.
	var has_save_now := GameState.has_loadable_save()
	if has_save_now != _has_save:
		_has_save = has_save_now
		if _open:
			_rebuild()
	if _status != null:
		_status.text = text


func _rebuild() -> void:
	for c in _root.get_children():
		c.queue_free()
	_root.add_child(UiTheme.scrim(0.90))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel := UiTheme.panel(Color(0.075, 0.075, 0.085, 0.99), GameSettings.COL_BORDER, 1, 34)
	panel.custom_minimum_size = Vector2(620, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var title := UiTheme.title_label("THE LAST FRAME", 30, GameSettings.COL_TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var sub := UiTheme.body_label("Blackwood House — first floor  ·  Chapter 01: The Assignment", 13, GameSettings.COL_TEXT_FAINT)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	v.add_child(UiTheme.hsep(GameSettings.COL_BORDER_SOFT))
	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	buttons.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(buttons)
	var b_resume := UiTheme.button("RESUME", Vector2(280, 42), 15)
	b_resume.pressed.connect(func() -> void: resume_requested.emit())
	buttons.add_child(b_resume)
	var b_save := UiTheme.button("SAVE INVESTIGATION", Vector2(280, 42), 15)
	b_save.pressed.connect(func() -> void: save_requested.emit())
	buttons.add_child(b_save)
	var b_load := UiTheme.button("LOAD INVESTIGATION", Vector2(280, 42), 15)
	b_load.disabled = not _has_save
	b_load.pressed.connect(func() -> void: load_requested.emit())
	buttons.add_child(b_load)
	var b_new := UiTheme.button("NEW INVESTIGATION", Vector2(280, 42), 15)
	b_new.pressed.connect(func() -> void: new_game_requested.emit())
	buttons.add_child(b_new)
	var b_controls := UiTheme.button("CONTROLS", Vector2(280, 42), 15)
	b_controls.pressed.connect(func() -> void:
		_show_controls = not _show_controls
		_controls_box.visible = _show_controls
		panel.reset_size()
	)
	buttons.add_child(b_controls)
	var b_settings := UiTheme.button("SETTINGS", Vector2(280, 42), 15)
	b_settings.pressed.connect(func() -> void:
		AudioManager.play("ui_click.wav", -4.0)
		settings_requested.emit()
	)
	buttons.add_child(b_settings)
	var b_quit := UiTheme.button("QUIT TO DESKTOP", Vector2(280, 42), 15)
	b_quit.pressed.connect(func() -> void: quit_requested.emit())
	buttons.add_child(b_quit)
	# controls reference (toggled)
	_controls_box = VBoxContainer.new()
	_controls_box.add_theme_constant_override("separation", 4)
	_controls_box.visible = _show_controls
	v.add_child(_controls_box)
	_controls_box.add_child(UiTheme.hsep(GameSettings.COL_BORDER_SOFT))
	var lines := [
		["W A S D", "Move"],
		["MOUSE", "Look"],
		["SHIFT", "Walk faster"],
		["E", "Interact / read / advance a note"],
		["F", "Toggle the camera (raise / lower)"],
		["LMB", "Take the photograph (camera raised)"],
		["RMB", "Lower the camera (leave photography)"],
		["TAB", "Investigation journal"],
		["ESC", "Pause / close"],
	]
	for pair in lines:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var k := UiTheme.body_label(str(pair[0]), 14, GameSettings.COL_ACCENT)
		k.custom_minimum_size = Vector2(130, 0)
		row.add_child(k)
		row.add_child(UiTheme.body_label(str(pair[1]), 14, GameSettings.COL_TEXT_DIM))
		_controls_box.add_child(row)
	# status footer
	_status = UiTheme.body_label("", 13, GameSettings.COL_TEXT_DIM)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_status)
	var tip := UiTheme.body_label("Progress is saved to disk in your Godot user folder. Saving is always manual (SAVE INVESTIGATION).", 12, GameSettings.COL_TEXT_FAINT)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(tip)
