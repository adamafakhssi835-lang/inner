class_name Hud
extends CanvasLayer
## Minimal in-game HUD: crosshair, interaction prompt, location/time line,
## and short toasts ("NEW EVIDENCE — open the journal [TAB]").

@onready var root: Control = $Root
@onready var crosshair: Control = $Root/Crosshair
@onready var prompt_panel: PanelContainer = $Root/PromptPanel
@onready var prompt_key: Label = $Root/PromptPanel/PromptRow/KeyLabel
@onready var prompt_action: Label = $Root/PromptPanel/PromptRow/ActionLabel
@onready var prompt_text: Label = $Root/PromptPanel/PromptRow/TextLabel
@onready var corner_label: Label = $Root/CornerLabel
@onready var toast_panel: PanelContainer = $Root/ToastPanel
@onready var toast_label: Label = $Root/ToastPanel/ToastLabel
@onready var blocked_label: Label = $Root/BlockedLabel

var _toast_tween: Tween
var _prompt_visible_target: bool = false
var _blocked_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Dark outline so HUD text stays legible over bright or light surfaces.
	for path in ["Root/CornerLabel", "Root/PromptPanel/PromptRow/KeyLabel", "Root/PromptPanel/PromptRow/ActionLabel", "Root/PromptPanel/PromptRow/TextLabel", "Root/ToastPanel/ToastLabel", "Root/BlockedLabel"]:
		var l := get_node_or_null(path) as Label
		if l != null and l.label_settings != null:
			l.label_settings.outline_size = 4
			l.label_settings.outline_color = Color(0.02, 0.02, 0.025, 0.85)
	visible = false
	prompt_panel.visible = false
	toast_panel.modulate.a = 0.0
	blocked_label.modulate.a = 0.0
	crosshair.visible = false
	corner_label.text = ""


func set_hud_visible(v: bool) -> void:
	visible = v


func set_companion_hidden(v: bool) -> void:
	# In viewfinder / overlays, the plain crosshair is replaced by the viewfinder.
	crosshair.visible = not v
	if v:
		hide_prompt()


func set_corner_text(text: String) -> void:
	corner_label.text = text


## Hides the corner line without stopping main.gd from updating it (the camera
## viewfinder covers that strip with its letterbox bar).
func set_corner_visible(v: bool) -> void:
	corner_label.visible = v


func show_prompt(action_label: String, text: String, key_label: String = "E") -> void:
	prompt_key.text = key_label
	prompt_action.text = action_label.to_upper()
	prompt_text.text = text
	prompt_panel.visible = true
	prompt_panel.reset_size()
	crosshair.set("active", true)


func hide_prompt() -> void:
	prompt_panel.visible = false
	crosshair.set("active", false)


func show_toast(message: String, seconds: float = 3.2) -> void:
	toast_label.text = message
	toast_panel.visible = true
	# NOTE: the panel keeps its fixed wide rect (anchors 0..1 with 280px insets)
	# so the autowrapped label flows across the screen; calling reset_size() here
	# would shrink it to one character wide.
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	toast_panel.modulate.a = 0.0
	_toast_tween = create_tween()
	_toast_tween.tween_property(toast_panel, "modulate:a", 1.0, 0.25)
	_toast_tween.tween_interval(seconds)
	_toast_tween.tween_property(toast_panel, "modulate:a", 0.0, 0.6)


func flash_blocked(message: String) -> void:
	blocked_label.text = message
	if _blocked_tween != null and _blocked_tween.is_valid():
		_blocked_tween.kill()
	blocked_label.modulate.a = 1.0
	_blocked_tween = create_tween()
	_blocked_tween.tween_interval(1.4)
	_blocked_tween.tween_property(blocked_label, "modulate:a", 0.0, 0.5)
