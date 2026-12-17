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
signal main_menu_requested()
signal journal_requested()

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
	var panel := UiTheme.panel(Color(0.062, 0.062, 0.070, 0.985), GameSettings.COL_BORDER, 1, GameSettings.SP_XL)
	panel.custom_minimum_size = Vector2(560, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	# Header: an eyebrow, the screen's name in the serif, and a hairline. Same
	# structure as the title screen and the journal, so the three read as one
	# archive rather than three menus.
	v.add_child(UiTheme.tracked_label("BLACKWOOD HOUSE  ·  CHAPTER 01", GameSettings.FS_MICRO, GameSettings.COL_ACCENT_DIM, 3))
	var title := UiTheme.title_label("PAUSED", GameSettings.FS_HEAD, GameSettings.COL_TEXT)
	v.add_child(title)
	var sub := UiTheme.body_label("%s  ·  %s" % [GameState.current_area.capitalize(), GameSettings.format_time_seconds(GameState.play_time)], GameSettings.FS_SMALL, GameSettings.COL_TEXT_FAINT)
	v.add_child(sub)
	v.add_child(UiTheme.hsep(GameSettings.COL_BORDER_SOFT))
	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", GameSettings.SP_S)
	buttons.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(buttons)
	var b_resume := UiTheme.menu_button("RESUME", true)
	b_resume.pressed.connect(func() -> void: resume_requested.emit())
	buttons.add_child(b_resume)
	buttons.add_child(UiTheme.rule(GameSettings.COL_BORDER_SOFT))
	# Journal is a first-class pause action: it is where the player checks what
	# they have before deciding to save.
	var b_journal := UiTheme.button("JOURNAL", Vector2(320, 40), GameSettings.FS_SMALL)
	b_journal.pressed.connect(func() -> void: journal_requested.emit())
	buttons.add_child(b_journal)
	var b_save := UiTheme.button("SAVE INVESTIGATION", Vector2(320, 40), GameSettings.FS_SMALL)
	b_save.pressed.connect(func() -> void: save_requested.emit())
	buttons.add_child(b_save)
	var b_load := UiTheme.button("LOAD INVESTIGATION", Vector2(320, 40), GameSettings.FS_SMALL)
	b_load.disabled = not _has_save
	b_load.pressed.connect(func() -> void: load_requested.emit())
	buttons.add_child(b_load)
	var b_new := UiTheme.button("NEW INVESTIGATION", Vector2(320, 40), GameSettings.FS_SMALL)
	b_new.pressed.connect(func() -> void: new_game_requested.emit())
	buttons.add_child(b_new)
	buttons.add_child(UiTheme.rule(GameSettings.COL_BORDER_SOFT))
	# Navigation leaves the game: lowest weight on the screen, all four on one
	# line so they cannot be mistaken for the primary actions.
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", GameSettings.SP_M)
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	var b_controls := UiTheme.text_button("CONTROLS", GameSettings.FS_SMALL, GameSettings.COL_TEXT_DIM)
	b_controls.pressed.connect(func() -> void:
		_show_controls = not _show_controls
		_controls_box.visible = _show_controls
		panel.reset_size())
	nav.add_child(b_controls)
	var b_settings := UiTheme.text_button("SETTINGS", GameSettings.FS_SMALL, GameSettings.COL_TEXT_DIM)
	b_settings.pressed.connect(func() -> void: settings_requested.emit())
	nav.add_child(b_settings)
	var b_main := UiTheme.text_button("MAIN MENU", GameSettings.FS_SMALL, GameSettings.COL_TEXT_DIM)
	b_main.pressed.connect(func() -> void: main_menu_requested.emit())
	nav.add_child(b_main)
	var b_quit := UiTheme.text_button("QUIT", GameSettings.FS_SMALL, GameSettings.COL_TEXT_FAINT)
	b_quit.pressed.connect(func() -> void: quit_requested.emit())
	nav.add_child(b_quit)
	buttons.add_child(nav)
	_controls_box = VBoxContainer.new()
	_controls_box.add_theme_constant_override("separation", GameSettings.SP_XS)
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
