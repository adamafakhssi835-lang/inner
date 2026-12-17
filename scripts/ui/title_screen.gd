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
var _scrim: ColorRect = null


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
	# A long, slow breath on the scrim: the room behind stays the picture, the
	# interface never moves. 12 s cycle, sine, no fade of any text.
	_scrim = UiTheme.scrim(0.70)
	_root.add_child(_scrim)
	var breath := create_tween().set_loops()
	breath.tween_property(_scrim, "color:a", 0.80, 6.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	breath.tween_property(_scrim, "color:a", 0.66, 6.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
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
	outer.add_child(UiTheme.tracked_label("BLACKWOOD HOUSE  ·  CHAPTER 01  ·  THE ASSIGNMENT", GameSettings.FS_MICRO, GameSettings.COL_ACCENT_DIM, 4))
	var t := UiTheme.title_label("THE LAST FRAME", 72, GameSettings.COL_TEXT)
	# Brass rule under the title: the one piece of ornament on the screen.
	var rule := ColorRect.new()
	rule.color = GameSettings.COL_ACCENT_DIM
	rule.custom_minimum_size = Vector2(148, 2)
	# A VBox stretches children by default: without this the brass underline ran
	# the full width of the screen and read as a divider between sections.
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(t)
	outer.add_child(rule)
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
	var b_new := UiTheme.menu_button("NEW GAME", true, 320, GameSettings.FS_BODY)
	b_new.pressed.connect(func() -> void: new_game_requested.emit())
	buttons.add_child(b_new)
	if _has_save:
		var b_cont := UiTheme.menu_button("CONTINUE", false, 320, GameSettings.FS_BODY)
		b_cont.pressed.connect(func() -> void: continue_requested.emit())
		buttons.add_child(b_cont)
		var s2 := GameState.get_save_summary()
		var saved_at := str(s2.get("saved_at", ""))
		var play_time := float(s2.get("play_time", 0.0))
		var area_name := str(s2.get("area", "")).capitalize()
		buttons.add_child(UiTheme.tracked_label("%s  ·  %s  ·  %s" % [saved_at, GameSettings.format_time_seconds(play_time), area_name], GameSettings.FS_MICRO - 1, GameSettings.COL_TEXT_FAINT, 1))
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", GameSettings.SP_L)
	nav.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var b_settings := UiTheme.text_button("SETTINGS", GameSettings.FS_SMALL, GameSettings.COL_TEXT_DIM)
	b_settings.pressed.connect(func() -> void: settings_requested.emit())
	nav.add_child(b_settings)
	var b_quit := UiTheme.text_button("QUIT", GameSettings.FS_SMALL, GameSettings.COL_TEXT_FAINT)
	b_quit.pressed.connect(func() -> void: quit_requested.emit())
	nav.add_child(b_quit)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, GameSettings.SP_M)
	buttons.add_child(gap)
	buttons.add_child(nav)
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
