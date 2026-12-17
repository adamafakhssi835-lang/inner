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
var _confirm_text: String = ""
var _confirm_t: float = 0.0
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
	if _confirm_t > 0.0:
		_confirm_t = maxf(0.0, _confirm_t - delta)
		if _confirm_t == 0.0:
			_confirm_text = ""
		queue_redraw()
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


## Short confirmation that a photograph was recorded. The player should never
## have to open the journal to know whether the shutter counted.
func confirm(text: String) -> void:
	_confirm_text = text
	_confirm_t = 2.0
	visible = true
	queue_redraw()


func trigger_flash() -> void:
	_flash = 1.0
	_pulse = 1.0
	visible = true
	queue_redraw()


func _draw() -> void:
	# Phase 2.5.5b — the camera HUD, reduced. The old viewfinder drew two opaque
	# letterbox bars, rule-of-thirds guides, an exposure counter and a film-strip
	# dot per capture point: six technical readouts over the room the player is
	# trying to look at. What a photographer actually needs is the frame edge, a
	# focus lock and one instruction. Everything else is gone.
	var w := size.x
	var h := size.y
	if w < 10.0 or h < 10.0:
		return
	var f_ui: Font = GameSettings.load_ttf(GameSettings.FONT_UI)
	if f_ui == null:
		f_ui = ThemeDB.fallback_font
	var inset := 44.0
	var frame := Rect2(inset, inset, w - inset * 2.0, h - inset * 2.0)
	if active:
		# Frame edge: four corners, one pixel and a half, low alpha.
		_draw_bracket_corners(frame, 30.0, Color(0.92, 0.90, 0.85, 0.30), 1.5)
		var c := Vector2(w * 0.5, h * 0.5)
		var lock_col := Color(0.86, 0.72, 0.46, 0.95) if has_target else Color(0.95, 0.93, 0.88, 0.45)
		var bs := 30.0
		if has_target:
			bs = 28.0 + sin(_t * 3.0) * 1.5
			_draw_bracket_corners(Rect2(c - Vector2(bs, bs), Vector2(bs * 2.0, bs * 2.0)), 9.0, lock_col, 1.5)
		else:
			draw_line(c - Vector2(7, 0), c + Vector2(7, 0), lock_col, 1.0)
			draw_line(c - Vector2(0, 7), c + Vector2(0, 7), lock_col, 1.0)
		# One line of text: what is in the frame, or what to do about it.
		if has_target:
			draw_string(f_ui, Vector2(c.x - 150.0, c.y + bs + 22.0), target_label.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 300.0, 13, lock_col)
		elif hint_label != "":
			draw_string(f_ui, Vector2(c.x - 200.0, c.y + 46.0), hint_label, HORIZONTAL_ALIGNMENT_CENTER, 400.0, 12, Color(0.86, 0.72, 0.46, 0.70))
		else:
			draw_string(f_ui, Vector2(c.x - 200.0, c.y + 46.0), "no subject in frame", HORIZONTAL_ALIGNMENT_CENTER, 400.0, 12, Color(0.9, 0.88, 0.84, 0.42))
		# Bottom edge: two instructions and nothing else.
		var by := h - inset + 20.0
		draw_string(f_ui, Vector2(inset, by), "LMB   EXPOSE", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.9, 0.88, 0.84, 0.66))
		draw_string(f_ui, Vector2(w - inset - 150.0, by), "RMB / F   LOWER", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.9, 0.88, 0.84, 0.66))
	if _confirm_text != "":
		# A recorded frame is confirmed on the frame itself, in brass, and fades.
		var a := clampf(_confirm_t / 0.6, 0.0, 1.0)
		# Sits one line above the instruction it used to collide with.
		draw_string(f_ui, Vector2(inset, h - inset - 6.0), _confirm_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.86, 0.72, 0.46, 0.95 * a))
	if _flash > 0.0:
		# Softer than before: a shutter blink, not a white-out of the room.
		draw_rect(Rect2(0, 0, w, h), Color(1, 0.98, 0.94, _flash * 0.55))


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
