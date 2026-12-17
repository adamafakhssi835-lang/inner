class_name Reader
extends Control
## Full-screen document / recording reader. Draws a paper sheet for documents
## and a transcript for audio reels. Pauses the world while open (main.gd owns
## the pause decision); emits `closed` when the player dismisses it.

signal closed(record: DocumentRecord)

var _record: DocumentRecord = null
var _root: Control
var _open: bool = false
## Per-line reveal tweens, kept so they can be killed when the reader closes.
## Untracked tweens outlived the labels they animated and produced a stream of
## "Target object freed before starting" warnings in the log.
var _reveal_tweens: Array[Tween] = []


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
	if event.is_action_pressed("interact") or event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("journal") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		close()


func open(record: DocumentRecord) -> void:
	_record = record
	_open = true
	visible = true
	_build()
	AudioManager.play("paper_rattle.wav", -4.0)


func close() -> void:
	if not _open:
		return
	_open = false
	_kill_reveal_tweens()
	visible = false
	for c in _root.get_children():
		c.queue_free()
	AudioManager.play("ui_click.wav", -6.0)
	closed.emit(_record)


func _kill_reveal_tweens() -> void:
	for t in _reveal_tweens:
		if t != null and t.is_valid():
			t.kill()
	_reveal_tweens.clear()


func _build() -> void:
	_kill_reveal_tweens()
	for c in _root.get_children():
		c.queue_free()
	_root.add_child(UiTheme.scrim(0.90))
	if _record == null:
		return
	if _record.kind == "recording":
		_build_recording()
	else:
		_build_document()


func _paper_colors(kind: String) -> Array:
	# [background, ink, faded ink, edge]
	match kind:
		"notice":
			return [Color(0.80, 0.76, 0.65), Color(0.16, 0.14, 0.11), Color(0.36, 0.33, 0.27), Color(0.62, 0.58, 0.48)]
		"ledger", "card":
			return [Color(0.74, 0.70, 0.58), Color(0.17, 0.15, 0.12), Color(0.40, 0.36, 0.29), Color(0.58, 0.54, 0.43)]
		"file":
			return [Color(0.70, 0.62, 0.44), Color(0.15, 0.13, 0.10), Color(0.36, 0.32, 0.24), Color(0.52, 0.45, 0.30)]
		"blueprint":
			return [Color(0.12, 0.20, 0.32), Color(0.84, 0.90, 0.94), Color(0.60, 0.72, 0.82), Color(0.30, 0.42, 0.56)]
		_:
			return [Color(0.76, 0.74, 0.68), Color(0.17, 0.15, 0.13), Color(0.38, 0.36, 0.31), Color(0.60, 0.58, 0.52)]


func _build_document() -> void:
	var cols := _paper_colors(_record.doc_type)
	var sheet_holder := CenterContainer.new()
	sheet_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(sheet_holder)
	var sheet := PanelContainer.new()
	var sb := GameSettings.make_panel_style(cols[0], cols[3], 2, 1, 44)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 18
	sb.shadow_offset = Vector2(0, 8)
	sheet.add_theme_stylebox_override("panel", sb)
	sheet.custom_minimum_size = Vector2(660, 0)
	sheet_holder.add_child(sheet)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	sheet.add_child(v)
	# header row
	var head := HBoxContainer.new()
	v.add_child(head)
	var t := UiTheme.label(_record.title, GameSettings.FONT_TYPEWRITER, 21, cols[1])
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var close_hint := UiTheme.tracked_label("[E]  PUT AWAY", GameSettings.FS_MICRO, cols[2], 2)
	close_hint.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	head.add_child(close_hint)
	if _record.subtitle != "":
		v.add_child(UiTheme.label(_record.subtitle, GameSettings.FONT_UI_MEDIUM, GameSettings.FS_MICRO, cols[2]))
	var sep := ColorRect.new()
	sep.color = cols[2]
	sep.custom_minimum_size = Vector2(0, 1)
	v.add_child(sep)
	# optional illustration (e.g. the survey blueprint)
	if _record.image_path != "":
		var tex_path := _record.image_path
		if ResourceLoader.exists(tex_path):
			var img_frame := PanelContainer.new()
			img_frame.add_theme_stylebox_override("panel", GameSettings.make_panel_style(Color(0.03, 0.03, 0.04, 1.0), cols[2], 1, 4))
			v.add_child(img_frame)
			var tr := TextureRect.new()
			tr.texture = load(tex_path) as Texture2D
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.custom_minimum_size = Vector2(520, 330)
			img_frame.add_child(tr)
	# body lines
	for i in _record.body.size():
		var line := _record.body[i]
		if line == "":
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(0, 10)
			v.add_child(gap)
			continue
		var lbl := UiTheme.label(line, GameSettings.FONT_TYPEWRITER, GameSettings.FS_LEAD, cols[1])
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.custom_minimum_size = Vector2(552, 0)
		v.add_child(lbl)
	if _record.signature != "":
		var sig := UiTheme.label(_record.signature, GameSettings.FONT_BODY_ITALIC, 14, cols[2])
		sig.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.add_child(sig)
	if _record.handwritten != "":
		var gap2 := Control.new()
		gap2.custom_minimum_size = Vector2(0, 8)
		v.add_child(gap2)
		var hw := UiTheme.label(_record.handwritten, GameSettings.FONT_BODY_ITALIC, 15, Color(0.28, 0.20, 0.30))
		hw.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hw.custom_minimum_size = Vector2(552, 0)
		v.add_child(hw)


func _build_recording() -> void:
	var wrap := MarginContainer.new()
	wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	wrap.add_theme_constant_override("margin_left", 160)
	wrap.add_theme_constant_override("margin_right", 160)
	wrap.add_theme_constant_override("margin_top", 64)
	wrap.add_theme_constant_override("margin_bottom", 64)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(wrap)
	var panel := UiTheme.panel(Color(0.07, 0.07, 0.08, 0.97), GameSettings.COL_BORDER, 1, 30)
	wrap.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var t := UiTheme.title_label(_record.title, 26, GameSettings.COL_ACCENT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(UiTheme.body_label("[E] stop playback", 12, GameSettings.COL_TEXT_FAINT))
	v.add_child(UiTheme.typewriter_label(_record.subtitle, 14, GameSettings.COL_TEXT_DIM))
	v.add_child(UiTheme.hsep(GameSettings.COL_BORDER_SOFT))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var lines_box := VBoxContainer.new()
	lines_box.add_theme_constant_override("separation", 12)
	lines_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(lines_box)
	for i in _record.lines.size():
		var line := _record.lines[i]
		var is_stage := line.begins_with("…") or line.begins_with("...")
		var lbl := UiTheme.body_label(line, 18, GameSettings.COL_TEXT_FAINT if is_stage else GameSettings.COL_TEXT)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.modulate.a = 0.0
		lines_box.add_child(lbl)
		var tw := create_tween()
		tw.tween_interval(0.25 + i * 0.55)
		tw.tween_property(lbl, "modulate:a", 1.0, 0.4)
		_reveal_tweens.append(tw)
	var foot := UiTheme.body_label("Transcribed from the wire recording. The spool is cold.", 13, GameSettings.COL_TEXT_FAINT)
	v.add_child(foot)
