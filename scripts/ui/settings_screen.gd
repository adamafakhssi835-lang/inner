class_name SettingsScreen
extends Control
## Settings overlay (reachable from the title screen and the pause menu).
## Mouse sensitivity, master / ambience / effect volumes, fullscreen, hint display.
## Emits `settings_changed(new_settings)` on every change so main.gd can persist
## and apply it; `closed` when dismissed.

signal closed()
signal settings_changed(settings: Dictionary)

var _root: Control
var _open: bool = false
var _settings: Dictionary = {}
var _values: Dictionary = {}      # key -> Label showing the value
var _sliders: Dictionary = {}     # key -> HSlider
var _toggle_buttons: Dictionary = {}  # key -> Button
var _from_mode: int = 0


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
		close()


func open(settings: Dictionary) -> void:
	_settings = settings.duplicate()
	_open = true
	visible = true
	AudioManager.play("ui_open.wav", -8.0)
	_rebuild()


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	AudioManager.play("ui_click.wav", -6.0)
	closed.emit()


func _emit_change(key: String, value: Variant) -> void:
	_settings[key] = value
	_update_value_label(key)
	settings_changed.emit(_settings.duplicate())


func _update_value_label(key: String) -> void:
	if not _values.has(key):
		return
	var lbl: Label = _values[key]
	match key:
		"mouse_sensitivity":
			lbl.text = "%.2f×" % float(_settings.get(key, 1.0))
		"master_volume", "ambience_volume", "sfx_volume":
			lbl.text = "%d%%" % int(round(float(_settings.get(key, 1.0)) * 100.0))
		_:
			lbl.text = str(_settings.get(key, ""))


func _rebuild() -> void:
	for c in _root.get_children():
		c.queue_free()
	_values.clear()
	_sliders.clear()
	_toggle_buttons.clear()
	_root.add_child(UiTheme.scrim(0.92))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel := UiTheme.panel(Color(0.075, 0.075, 0.085, 0.99), GameSettings.COL_BORDER, 1, 34)
	panel.custom_minimum_size = Vector2(660, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	var title := UiTheme.title_label("SETTINGS", 30, GameSettings.COL_TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var sub := UiTheme.body_label("Changes apply immediately and are saved to your user folder.", 12, GameSettings.COL_TEXT_FAINT)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	v.add_child(UiTheme.hsep(GameSettings.COL_BORDER_SOFT))

	_add_slider_row(v, "mouse_sensitivity", "Mouse sensitivity", 0.3, 2.5, 0.05)
	_add_slider_row(v, "master_volume", "Master volume", 0.0, 1.0, 0.05)
	_add_slider_row(v, "ambience_volume", "Ambience volume", 0.0, 1.0, 0.05)
	_add_slider_row(v, "sfx_volume", "Effects volume", 0.0, 1.0, 0.05)
	_add_toggle_row(v, "fullscreen", "Fullscreen")
	_add_toggle_row(v, "show_hints", "Interaction hints (journey prompts)")

	v.add_child(UiTheme.hsep(GameSettings.COL_BORDER_SOFT))
	var controls := UiTheme.body_label("WASD move · MOUSE look · SHIFT walk faster · E interact\nF raise camera · LMB capture · RMB lower camera · TAB journal · ESC pause", 12, GameSettings.COL_TEXT_DIM)
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(controls)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	var defaults := UiTheme.button("RESET TO DEFAULTS", Vector2(220, 42), 14)
	defaults.pressed.connect(_on_reset_defaults)
	row.add_child(defaults)
	var back := UiTheme.button("DONE", Vector2(160, 42), 14)
	back.pressed.connect(close)
	row.add_child(back)


func _add_slider_row(parent: VBoxContainer, key: String, label_text: String, min_v: float, max_v: float, step: float) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)
	var l := UiTheme.body_label(label_text, 15, GameSettings.COL_TEXT)
	l.custom_minimum_size = Vector2(240, 0)
	row.add_child(l)
	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value = clampf(float(_settings.get(key, (min_v + max_v) * 0.5)), min_v, max_v)
	slider.focus_mode = Control.FOCUS_ALL
	row.add_child(slider)
	var val := UiTheme.body_label("", 14, GameSettings.COL_ACCENT)
	val.custom_minimum_size = Vector2(64, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(val)
	_values[key] = val
	_sliders[key] = slider
	_update_value_label(key)
	slider.value_changed.connect(func(v: float) -> void:
		_emit_change(key, v)
		AudioManager.play("ui_click.wav", -14.0)
	)


func _add_toggle_row(parent: VBoxContainer, key: String, label_text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)
	var l := UiTheme.body_label(label_text, 15, GameSettings.COL_TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var on := bool(_settings.get(key, false))
	var b := UiTheme.button("ON" if on else "OFF", Vector2(110, 36), 13)
	b.pressed.connect(func() -> void:
		var cur := bool(_settings.get(key, false))
		_emit_change(key, not cur)
		if _toggle_buttons.has(key):
			(_toggle_buttons[key] as Button).text = "ON" if not cur else "OFF"
		AudioManager.play("ui_click.wav", -8.0)
	)
	row.add_child(b)
	_toggle_buttons[key] = b


func _on_reset_defaults() -> void:
	_settings = {
		"mouse_sensitivity": GameSettings.DEFAULT_MOUSE_SENSITIVITY,
		"master_volume": GameSettings.DEFAULT_MASTER_VOLUME,
		"ambience_volume": GameSettings.DEFAULT_AMBIENCE_VOLUME,
		"sfx_volume": GameSettings.DEFAULT_SFX_VOLUME,
		"fullscreen": GameSettings.DEFAULT_FULLSCREEN,
		"show_hints": GameSettings.DEFAULT_SHOW_HINTS,
	}
	AudioManager.play("ui_click.wav", -6.0)
	_rebuild()
	settings_changed.emit(_settings.duplicate())
