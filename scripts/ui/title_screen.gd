class_name TitleScreen
extends Control
## Title / main menu screen shown at boot. Simple, atmospheric, keyboard or mouse.

signal new_game_requested()
signal continue_requested()
signal settings_requested()
signal quit_requested()

var _root: Control
var _open: bool = false
var _has_save: bool = false
var _save_summary: Dictionary = {}
var _veil: ColorRect
var _status_text: String = ""
var _status_label: Label = null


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
	# Only a save this build can actually read gets a CONTINUE button; a file
	# that exists but cannot be parsed is reported instead of offered.
	_has_save = GameState.has_loadable_save()
	_save_summary = GameState.get_save_summary() if _has_save else {}
	if not _has_save and GameState.has_save():
		_status_text = "A save file exists but this build cannot read it. Start a new investigation."
	else:
		_status_text = ""
	_rebuild()


## One-line message shown under the menu buttons (used for load failures, which
## used to be sent to the HUD and were invisible on this screen).
func set_status(text: String) -> void:
	_status_text = text
	if _status_label != null and is_instance_valid(_status_label):
		_status_label.text = text
		_status_label.visible = text != ""


func close() -> void:
	_open = false
	visible = false


func _rebuild() -> void:
	for c in _root.get_children():
		c.queue_free()
	_root.add_child(UiTheme.scrim(0.72))
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 96)
	margin.add_theme_constant_override("margin_right", 96)
	margin.add_theme_constant_override("margin_top", 70)
	margin.add_theme_constant_override("margin_bottom", 54)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(margin)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	margin.add_child(outer)
	outer.add_child(UiTheme.body_label("BLACKWOOD HOUSE  ·  CHAPTER 01  ·  THE ASSIGNMENT", 14, GameSettings.COL_ACCENT_DIM))
	var t := UiTheme.title_label("THE LAST FRAME", 74, GameSettings.COL_TEXT)
	outer.add_child(t)
	outer.add_child(UiTheme.body_label("A first-person psychological mystery. One night, five rooms, one camera.", 20, GameSettings.COL_TEXT_DIM))
	var tag := UiTheme.body_label("Photographs are not souvenirs. They are the only witnesses that stay in the room when you look away.", 15, GameSettings.COL_TEXT_FAINT)
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tag.custom_minimum_size = Vector2(560, 0)
	outer.add_child(tag)
	outer.add_child(UiTheme.spacer(false, true))
	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	buttons.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	outer.add_child(buttons)
	var b_new := UiTheme.button("NEW GAME", Vector2(300, 48), 16)
	b_new.pressed.connect(func() -> void:
		AudioManager.play("ui_click.wav", -4.0)
		new_game_requested.emit()
	)
	buttons.add_child(b_new)
	if _has_save:
		var b_cont := UiTheme.button("CONTINUE", Vector2(300, 48), 16)
		b_cont.pressed.connect(func() -> void:
			AudioManager.play("ui_click.wav", -4.0)
			continue_requested.emit()
		)
		buttons.add_child(b_cont)
		var saved_at := str(_save_summary.get("saved_at", ""))
		var play_time := float(_save_summary.get("play_time", 0.0))
		var area_id := str(_save_summary.get("area", "entrance"))
		var area_name := str(GameState.AREA_NAMES.get(area_id, "BLACKWOOD HOUSE"))
		var info := UiTheme.body_label("Saved %s  ·  %s played  ·  %s" % [saved_at, GameSettings.format_time_seconds(play_time), area_name], 12, GameSettings.COL_TEXT_FAINT)
		buttons.add_child(info)
	var b_settings := UiTheme.button("SETTINGS", Vector2(300, 48), 16)
	b_settings.pressed.connect(func() -> void:
		AudioManager.play("ui_click.wav", -4.0)
		settings_requested.emit()
	)
	buttons.add_child(b_settings)
	var b_quit := UiTheme.button("QUIT", Vector2(300, 48), 16)
	b_quit.pressed.connect(func() -> void: quit_requested.emit())
	buttons.add_child(b_quit)
	_status_label = UiTheme.body_label(_status_text, 13, GameSettings.COL_DANGER)
	_status_label.name = "StatusLine"
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.custom_minimum_size = Vector2(560, 0)
	_status_label.visible = _status_text != ""
	buttons.add_child(_status_label)
	outer.add_child(UiTheme.spacer(true, true))
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 20)
	outer.add_child(footer)
	var build_lbl := UiTheme.body_label("Chapter 01: The Assignment  ·  v0.2  ·  target play time 30–45 min", 12, GameSettings.COL_TEXT_FAINT)
	build_lbl.name = "BuildLine"
	footer.add_child(build_lbl)
	footer.add_child(UiTheme.spacer())
	footer.add_child(UiTheme.body_label("v0.2.0-chapter01  ·  Godot 4.3", 12, GameSettings.COL_TEXT_FAINT))
	# One controls line, wrapped instead of clipped, kept inside the canvas width.
	var ctrl := UiTheme.body_label("WASD move  ·  MOUSE look  ·  E interact  ·  F camera  ·  LMB capture  ·  RMB lower camera  ·  TAB journal  ·  ESC pause", 12, GameSettings.COL_TEXT_FAINT)
	ctrl.name = "ControlsLine"
	ctrl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_child(ctrl)
