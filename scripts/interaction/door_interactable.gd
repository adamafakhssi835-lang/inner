class_name DoorInteractable
extends Interactable
## The locked study door. Locked until GameState's "door_unlocked" flag is set.
## Opening plays a hinge animation on `Pivot` and disables the blocker collision.

signal door_opened()

@export var pivot_path: NodePath = ^"Pivot"
@export var locked_prompt: String = "Try the study door"
@export var open_prompt: String = "Open the study door"
@export var leave_prompt: String = "Step out into the corridor"
@export_multiline var locked_text: String = "Locked. There is no keyhole on this side — only a brass plate, screwed shut from the outside."
@export var open_angle_deg: float = 102.0
@export var open_duration: float = 1.35

var is_open: bool = false
var _animating: bool = false
var _pivot: Node3D
var _blocker: StaticBody3D


func _ready() -> void:
	super._ready()
	_pivot = get_node_or_null(pivot_path) as Node3D
	_blocker = get_node_or_null(String(pivot_path) + "/Blocker") as StaticBody3D
	GameState.flag_changed.connect(_on_flag_changed)
	GameState.door_unlocked.connect(_on_door_unlocked)
	add_to_group("study_door")


func _on_flag_changed(flag: String, _value: bool) -> void:
	if flag == "door_unlocked":
		_refresh_state()


func _on_door_unlocked() -> void:
	_refresh_state()


func _refresh_state() -> void:
	if is_open:
		return
	if GameState.get_flag("door_unlocked"):
		action_label = "Open"
		prompt_text = open_prompt
		enabled = true
	else:
		action_label = "Try"
		prompt_text = locked_prompt


func get_prompt_text() -> String:
	if is_open:
		return leave_prompt
	if GameState.get_flag("door_unlocked"):
		return open_prompt
	return locked_prompt


func get_action_label() -> String:
	if is_open:
		return "Leave"
	if GameState.get_flag("door_unlocked"):
		return "Open"
	return "Try"


func can_interact() -> bool:
	# While open, the door no longer needs interaction (walk through to leave).
	return enabled and not is_open and not _animating


func _on_interact(_by: Node) -> void:
	if not GameState.get_flag("door_unlocked"):
		AudioManager.play("ui_click.wav", -10.0)
		return
	if is_open or _animating:
		return
	open_door()


func open_door() -> void:
	if is_open or _animating or _pivot == null:
		return
	_animating = true
	AudioManager.play("door_open.wav", -2.0)
	var tween := create_tween()
	tween.tween_property(_pivot, "rotation:y", deg_to_rad(open_angle_deg), open_duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_on_open_finished)


## Short, restrained rattle of the door in its frame (plays when the lock turns).
func shudder() -> void:
	if _pivot == null or is_open:
		return
	if _animating:
		return
	var tween := create_tween()
	for i in 3:
		var amp := deg_to_rad(2.2 - i * 0.6)
		tween.tween_property(_pivot, "rotation:y", amp, 0.05)
		tween.tween_property(_pivot, "rotation:y", -amp * 0.7, 0.06)
	tween.tween_property(_pivot, "rotation:y", 0.0, 0.08)


## Puts the door in its open state without animation (restoring a save).
func open_instantly() -> void:
	if is_open or _pivot == null:
		return
	_pivot.rotation.y = deg_to_rad(open_angle_deg)
	_on_open_finished()


func _on_open_finished() -> void:
	_animating = false
	is_open = true
	if _blocker != null:
		_blocker.process_mode = Node.PROCESS_MODE_DISABLED
		_blocker.collision_layer = 0
		_blocker.collision_mask = 0
		for c in _blocker.get_children():
			if c is CollisionShape3D:
				(c as CollisionShape3D).set_deferred("disabled", true)
	enabled = false
	door_opened.emit()
