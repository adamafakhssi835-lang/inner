class_name TitleScreen
extends Control
## Title / main menu screen shown at boot. Simple, atmospheric, keyboard or mouse.

signal new_game_requested()
signal continue_requested()
signal quit_requested()

var _root: Control
var _open: bool = false
var _has_save: bool = false
var _save_summary: Dictionary = {}
var _veil: ColorRect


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
	_has_save = GameState.has_save()
	_save_summary = GameState.get_save_summary() if _has_save else {}
	_rebuild()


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
	outer.add_child(UiTheme.body_label("BLACKWOOD HOUSE  ·  CASE 14", 14, GameSettings.COL_ACCENT_DIM))
	var t := UiTheme.title_label("THE LAST FRAME", 74, GameSettings.COL_TEXT)
	outer.add_child(t)
	outer.add_child(UiTheme.body_label("A psychological mystery in one room.", 20, GameSettings.COL_TEXT_DIM))
	var tag := UiTheme.body_label("Photographs are not souvenirs. They are the only witnesses that stay in the room when you look away.", 15, GameSettings.COL_TEXT_FAINT)
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tag.custom_minimum_size = Vector2(560, 0)
	outer.add_child(tag)
	outer.add_child(UiTheme.spacer(false, true))
	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	buttons.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	outer.add_child(buttons)
	var b_new := UiTheme.button("BEGIN INVESTIGATION", Vector2(300, 48), 16)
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
		var info := UiTheme.body_label("Saved %s  ·  %s played" % [saved_at, GameSettings.format_time_seconds(play_time)], 12, GameSettings.COL_TEXT_FAINT)
		buttons.add_child(info)
	var b_quit := UiTheme.button("QUIT", Vector2(300, 48), 16)
	b_quit.pressed.connect(func() -> void: quit_requested.emit())
	buttons.add_child(b_quit)
	outer.add_child(UiTheme.spacer(true, true))
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 20)
	outer.add_child(footer)
	footer.add_child(UiTheme.body_label("Phase 1 prototype  ·  one room, one camera, one contradiction", 12, GameSettings.COL_TEXT_FAINT))
	footer.add_child(UiTheme.spacer())
	footer.add_child(UiTheme.body_label("WASD move  ·  MOUSE look  ·  E interact  ·  F camera  ·  TAB journal  ·  ESC pause", 12, GameSettings.COL_TEXT_FAINT))
