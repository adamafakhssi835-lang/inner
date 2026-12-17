class_name PhotoViewer
extends Control
## Full-screen archive viewer for a single photograph (Phase 2.5.4).
##
## The journal's detail pane is small by design; evidence has to be readable at
## full size for the player to actually compare what is in the frame. This screen
## shows one print as printed matter: a border, the frame number and the time
## written on the negative, the print itself untouched, and a vignette that
## darkens the mount rather than the photograph.
##
## Zoom and pan never crop the control surface: the image lives inside a clipped
## viewport, so no button can ever be pushed off screen by zooming in.

signal closed()

const ZOOM_STEPS := [1.0, 1.5, 2.2, 3.0]

var _open: bool = false
var _records: Array = []
var _index: int = 0
var _zoom_step: int = 0
var _pan: Vector2 = Vector2.ZERO
var _drag_from: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _viewport: Control
var _image: TextureRect
var _vignette: TextureRect
var _title: Label
var _meta: Label
var _counter: Label
var _zoom_label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func is_open() -> bool:
	return _open


func current_record() -> PhotoRecord:
	if _records.is_empty():
		return null
	return _records[clampi(_index, 0, _records.size() - 1)] as PhotoRecord


func zoom() -> float:
	return float(ZOOM_STEPS[clampi(_zoom_step, 0, ZOOM_STEPS.size() - 1)])


func open_photo(photo_id: String) -> void:
	_records = PhotoLibrary.get_all()
	if _records.is_empty():
		return
	var found := -1
	for i in _records.size():
		if (_records[i] as PhotoRecord).id == photo_id:
			found = i
			break
	_index = found if found >= 0 else _records.size() - 1
	_zoom_step = 0
	_pan = Vector2.ZERO
	_open = true
	visible = true
	AudioManager.play("ui_open.wav", -10.0)
	_build()
	_apply_zoom()


func close() -> void:
	_open = false
	visible = false
	_dragging = false
	AudioManager.play("ui_click.wav", -10.0)
	closed.emit()


func step(direction: int) -> void:
	if _records.size() < 2:
		return
	_index = wrapi(_index + direction, 0, _records.size())
	_zoom_step = 0
	_pan = Vector2.ZERO
	AudioManager.play("ui_click.wav", -12.0)
	_refresh()


func zoom_by(direction: int) -> void:
	var before := _zoom_step
	_zoom_step = clampi(_zoom_step + direction, 0, ZOOM_STEPS.size() - 1)
	if _zoom_step != before:
		AudioManager.play("ui_click.wav", -14.0)
	if _zoom_step == 0:
		_pan = Vector2.ZERO
	_apply_zoom()


func pan_by(delta: Vector2) -> void:
	_set_pan(_pan + delta)


func _set_pan(value: Vector2) -> void:
	# Keep the print inside its mount: at 1x there is nothing to pan, and at 3x
	# the edges stop exactly where the print's edges are.
	var overscan := _image.size * (zoom() - 1.0) * 0.5
	_pan = Vector2(clampf(value.x, -overscan.x, overscan.x), clampf(value.y, -overscan.y, overscan.y))
	_apply_zoom()


func _build() -> void:
	for c in get_children():
		c.queue_free()
	add_child(UiTheme.scrim(0.975))
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 56)
	margin.add_theme_constant_override("margin_top", 34)
	margin.add_theme_constant_override("margin_bottom", 30)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", GameSettings.SP_M)
	margin.add_child(col)

	# --- header: what this print is, and how to leave it
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", GameSettings.SP_M)
	col.add_child(head)
	var head_box := VBoxContainer.new()
	head_box.add_theme_constant_override("separation", 2)
	head_box.add_child(UiTheme.tracked_label("ARCHIVE PRINT", GameSettings.FS_MICRO, GameSettings.COL_ACCENT_DIM, 3))
	_title = UiTheme.title_label("", GameSettings.FS_SUBHEAD, GameSettings.COL_TEXT)
	head_box.add_child(_title)
	head.add_child(head_box)
	head.add_child(UiTheme.spacer())
	_counter = UiTheme.mono_label("", GameSettings.FS_MICRO, GameSettings.COL_TEXT_FAINT)
	head.add_child(_counter)
	head.add_child(UiTheme.tracked_label("[E]  CLOSE    ← →  BROWSE    +/−  ZOOM    DRAG  PAN", GameSettings.FS_MICRO, GameSettings.COL_TEXT_FAINT, 1))

	# --- the print, mounted
	var mount := PanelContainer.new()
	mount.add_theme_stylebox_override("panel", GameSettings.make_panel_style(Color(0.045, 0.043, 0.041, 1.0), GameSettings.COL_BORDER, 1, 1, 14))
	mount.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(mount)
	_viewport = Control.new()
	_viewport.clip_contents = true
	_viewport.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_viewport.mouse_filter = Control.MOUSE_FILTER_STOP
	mount.add_child(_viewport)

	_image = TextureRect.new()
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport.add_child(_image)
	# Vignette sits on the mount, not on the evidence: it only ever darkens the
	# last 38% of the radius, and the photograph's own pixels are never touched.
	_vignette = TextureRect.new()
	_vignette.texture = load("res://assets/textures/film_vignette.png") if ResourceLoader.exists("res://assets/textures/film_vignette.png") else null
	_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vignette.stretch_mode = TextureRect.STRETCH_SCALE
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport.add_child(_vignette)

	# --- caption: only fields that exist on the record
	var cap := HBoxContainer.new()
	cap.add_theme_constant_override("separation", GameSettings.SP_L)
	col.add_child(cap)
	_meta = UiTheme.body_label("", GameSettings.FS_SMALL, GameSettings.COL_TEXT_DIM)
	_meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap.add_child(_meta)
	_zoom_label = UiTheme.mono_label("", GameSettings.FS_MICRO, GameSettings.COL_TEXT_FAINT)
	cap.add_child(_zoom_label)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", GameSettings.SP_S)
	cap.add_child(nav)
	var b_prev := UiTheme.text_button("‹  PREV", GameSettings.FS_SMALL, GameSettings.COL_TEXT_DIM)
	b_prev.pressed.connect(func() -> void: step(-1))
	nav.add_child(b_prev)
	var b_next := UiTheme.text_button("NEXT  ›", GameSettings.FS_SMALL, GameSettings.COL_TEXT_DIM)
	b_next.pressed.connect(func() -> void: step(1))
	nav.add_child(b_next)
	var b_out := UiTheme.text_button("−", GameSettings.FS_LEAD, GameSettings.COL_TEXT_DIM)
	b_out.pressed.connect(func() -> void: zoom_by(-1))
	nav.add_child(b_out)
	var b_in := UiTheme.text_button("+", GameSettings.FS_LEAD, GameSettings.COL_TEXT_DIM)
	b_in.pressed.connect(func() -> void: zoom_by(1))
	nav.add_child(b_in)
	_refresh()


func _refresh() -> void:
	var rec := current_record()
	if rec == null:
		return
	_title.text = rec.photo_name
	_counter.text = "%02d / %02d" % [_index + 1, _records.size()]
	var tex := _texture_for(rec)
	_image.texture = tex
	var bits: Array[String] = []
	if rec.captured_time != "":
		bits.append("exposed %s" % rec.captured_time)
	if rec.location != "":
		bits.append(rec.location)
	if rec.evidence_id != "":
		bits.append(rec.evidence_id)
	if rec.source == "capture":
		bits.append("your exposure")
	else:
		bits.append("archive print")
	_meta.text = "   ·   ".join(bits)
	_zoom_label.text = "%.1fx" % zoom()


func _texture_for(rec: PhotoRecord) -> Texture2D:
	var path := rec.resolve_image_path(false)
	if path != "" and ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _apply_zoom() -> void:
	if _image == null or _viewport == null or _image.texture == null:
		return
	var avail := _viewport.size
	if avail.x <= 1.0 or avail.y <= 1.0:
		avail = Vector2(1024, 600)
	# Fit the print into the mount, then apply the zoom step as a size multiplier.
	var tex_size := Vector2(_image.texture.get_width(), _image.texture.get_height())
	var fit := 1.0
	if tex_size.x > 0.0 and tex_size.y > 0.0:
		fit = minf(avail.x / tex_size.x, avail.y / tex_size.y)
	var shown := tex_size * fit * zoom()
	_image.size = shown
	_image.position = (avail - shown) * 0.5 + _pan
	_vignette.size = avail
	_vignette.position = Vector2.ZERO
	if _zoom_label != null:
		_zoom_label.text = "%.1fx" % zoom()


func _notification(what: int) -> void:
	# Re-fit when the mount changes size (resolution change, fullscreen toggle).
	if what == NOTIFICATION_RESIZED and _open:
		_set_pan(_pan)


func _gui_input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			zoom_by(1)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			zoom_by(-1)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = mb.pressed
			_drag_from = mb.position
			accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_set_pan(_pan + (mm.position - _drag_from))
		_drag_from = mm.position
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact") or event.is_action_pressed("journal"):
		get_viewport().set_input_as_handled()
		close()
		return
	if event.is_action_pressed("ui_left"):
		get_viewport().set_input_as_handled()
		step(-1)
	elif event.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()
		step(1)
	elif event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if k == KEY_EQUAL or k == KEY_KP_ADD:
			get_viewport().set_input_as_handled()
			zoom_by(1)
		elif k == KEY_MINUS or k == KEY_KP_SUBTRACT:
			get_viewport().set_input_as_handled()
			zoom_by(-1)
