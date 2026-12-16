class_name Viewfinder
extends Control
## Camera viewfinder overlay: letterbox bars, rule-of-thirds frame, focus
## brackets, target label, exposure info and a capture flash. Pure _draw() so
## it costs nothing and scales with the 1280x720 logical canvas.

var active: bool = false:
	set(v):
		active = v
		queue_redraw()

var has_target: bool = false:
	set(v):
		has_target = v
		queue_redraw()

var target_label: String = ""
var hint_label: String = ""

var _flash: float = 0.0
var _t: float = 0.0
var _pulse: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _process(delta: float) -> void:
	_t += delta
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 3.2)
		queue_redraw()
	if _pulse > 0.0:
		_pulse = maxf(0.0, _pulse - delta * 1.8)
	elif active:
		queue_redraw()


func set_active(v: bool) -> void:
	active = v
	visible = v or _flash > 0.0
	if v:
		AudioManager.play("ui_open.wav", -8.0)
	queue_redraw()


func set_target(label: String) -> void:
	has_target = label != ""
	target_label = label
	queue_redraw()


func set_hint(text: String) -> void:
	if hint_label == text:
		return
	hint_label = text
	queue_redraw()


func trigger_flash() -> void:
	_flash = 1.0
	_pulse = 1.0
	visible = true
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 10.0 or h < 10.0:
		return
	var white := Color(0.95, 0.93, 0.88, 1.0)
	if active:
		var bar := h * 0.085
		draw_rect(Rect2(0, 0, w, bar), Color(0, 0, 0, 0.93))
		draw_rect(Rect2(0, h - bar, w, bar), Color(0, 0, 0, 0.93))
		# thin inner frame
		var inset := 56.0
		var frame := Rect2(inset, bar + 22.0, w - inset * 2.0, h - bar * 2.0 - 44.0)
		var frame_col := Color(0.92, 0.90, 0.85, 0.20)
		_draw_bracket_corners(frame, 26.0, frame_col, 1.5)
		# rule-of-thirds guides, very faint
		var gc := Color(0.92, 0.90, 0.85, 0.07)
		for i in [1, 2]:
			var x := frame.position.x + frame.size.x * (float(i) / 3.0)
			var y := frame.position.y + frame.size.y * (float(i) / 3.0)
			draw_line(Vector2(x, frame.position.y + 10), Vector2(x, frame.end.y - 10), gc, 1.0)
			draw_line(Vector2(frame.position.x + 10, y), Vector2(frame.end.x - 10, y), gc, 1.0)
		# centre focus brackets
		var c := Vector2(w * 0.5, h * 0.5)
		var bcol := Color(0.86, 0.72, 0.46, 0.95) if has_target else Color(0.95, 0.93, 0.88, 0.55)
		var bs := 34.0
		if has_target:
			# gentle breathing so the lock feels alive
			bs = 32.0 + sin(_t * 3.0) * 2.0
		_draw_bracket_corners(Rect2(c - Vector2(bs, bs), Vector2(bs * 2.0, bs * 2.0)), 10.0, bcol, 2.0)
		_draw_centre_mark(c, bcol)
		# text, top bar
		var font := ThemeDB.fallback_font
		var f_body: Font = GameSettings.load_ttf(GameSettings.FONT_BODY)
		if f_body == null:
			f_body = font
		var f_title: Font = GameSettings.load_ttf(GameSettings.FONT_TITLE)
		if f_title == null:
			f_title = font
		# target label near the focus point
		if has_target:
			draw_string(f_body, Vector2(c.x + bs + 12.0, c.y - bs + 12.0), "SUBJECT: " + target_label.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.90, 0.78, 0.52, 0.95))
		# top-left exposure counter
		draw_string(f_body, Vector2(inset + 6.0, bar * 0.5 + 6.0), "LAST FRAME  ·  EXP %d" % PhotoLibrary.count(), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.9, 0.88, 0.84, 0.85))
		# top-right: film strip dots show how many subjects exist
		var cp_total := 0
		for cp in PhotoVariants.load_catalog().get("capture_points", []):
			cp_total += 1
		var dot_x := w - inset - 6.0
		for i in range(cp_total - 1, -1, -1):
			var pid := str(PhotoVariants.load_catalog().get("capture_points", [])[i].get("id", ""))
			var taken := PhotoLibrary.has_point_capture(pid)
			draw_circle(Vector2(dot_x - (cp_total - 1 - i) * 18.0, bar * 0.5), 4.0, Color(0.86, 0.72, 0.46, 0.95) if taken else Color(0.9, 0.88, 0.84, 0.28))
		# bottom bar: controls
		var by := h - bar * 0.5 + 5.0
		draw_string(f_body, Vector2(inset + 6.0, by), "[LMB]  CAPTURE", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.9, 0.88, 0.84, 0.8))
		draw_string(f_body, Vector2(w - inset - 330.0, by), "[RMB / F]  LOWER CAMERA", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.9, 0.88, 0.84, 0.8))
		# small framing hint when nothing is in frame
		if hint_label != "":
			draw_string(f_body, Vector2(inset, h - bar - 14.0), hint_label, HORIZONTAL_ALIGNMENT_LEFT, w - inset * 2.0 - 12.0, 14, Color(0.86, 0.72, 0.46, 0.9))
		elif not has_target:
			draw_string(f_body, Vector2(inset, h - bar - 14.0), "No photographic subject in frame — aim at something the viewfinder names.", HORIZONTAL_ALIGNMENT_LEFT, w - inset * 2.0 - 12.0, 14, Color(0.86, 0.72, 0.46, 0.72))
	if _flash > 0.0:
		draw_rect(Rect2(0, 0, w, h), Color(1, 0.98, 0.94, _flash * 0.85))
		# aperture shutter wedge
		var a := _flash
		draw_arc(Vector2(w * 0.5, h * 0.5), h * 0.42 * (1.0 - a * 0.6), 0, TAU, 64, Color(1, 1, 1, a * 0.5), 3.0, true)


func _draw_bracket_corners(rect: Rect2, arm: float, col: Color, width: float) -> void:
	var p0 := rect.position
	var p1 := rect.end
	var l := minf(arm, minf(rect.size.x, rect.size.y) * 0.5)
	# top-left
	draw_line(p0, p0 + Vector2(l, 0), col, width)
	draw_line(p0, p0 + Vector2(0, l), col, width)
	# top-right
	draw_line(Vector2(p1.x, p0.y), Vector2(p1.x - l, p0.y), col, width)
	draw_line(Vector2(p1.x, p0.y), Vector2(p1.x, p0.y + l), col, width)
	# bottom-left
	draw_line(Vector2(p0.x, p1.y), Vector2(p0.x + l, p1.y), col, width)
	draw_line(Vector2(p0.x, p1.y), Vector2(p0.x, p1.y - l), col, width)
	# bottom-right
	draw_line(p1, p1 - Vector2(l, 0), col, width)
	draw_line(p1, p1 - Vector2(0, l), col, width)


func _draw_centre_mark(c: Vector2, col: Color) -> void:
	draw_line(c - Vector2(5, 0), c + Vector2(5, 0), col, 1.5)
	draw_line(c - Vector2(0, 5), c + Vector2(0, 5), col, 1.5)
