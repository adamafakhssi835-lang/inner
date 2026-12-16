extends Control
## Tiny crosshair: a dot that opens into a faint ring when something can be
## interacted with. Draws itself; no textures required.

var active: bool = false:
	set(v):
		active = v
		queue_redraw()

var _t: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	if active or visible:
		queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	if active:
		draw_arc(c, 9.0, 0.0, TAU, 28, Color(0.88, 0.80, 0.62, 0.85), 1.5, true)
		draw_circle(c, 2.0, Color(1, 1, 1, 0.92))
	else:
		draw_circle(c, 1.6, Color(0.95, 0.93, 0.88, 0.55))
