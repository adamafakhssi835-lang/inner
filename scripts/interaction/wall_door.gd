class_name WallDoor
extends Interactable
## The papered-over doorway in the main hall (the missing door).
##
## Until Room 17 is discovered the opening is filled by a papered panel that
## reads as plain wall: interacting with it gives the observation text and
## surfaces the wall markings. When `split_open()` is called (after the missing
## door deduction) the paper seam breaks and the panelled door swings inward
## into Room 17. The blocker on the pivot stops the player until it opens.

signal opened()

@export var pivot_path: NodePath = ^"Pivot"
@export var open_angle_deg: float = -106.0
@export var open_duration: float = 1.9
@export_multiline var closed_text: String = "Plain papered wall — or so it looks. Up close the paper is a lighter dye lot and it stops short of the skirting. A seam runs down to the floor on both sides. Someone has scratched through it with a nail: four strokes and a cross-stroke, five counted in days, and beneath them, cut into the board: 17."
@export var paper_flap_path: NodePath = ^"PaperFlap"
@export var evidence_id: String = "ev_wall_markings"

var is_open: bool = false
var _busy: bool = false
var _pivot: Node3D
var _blocker: StaticBody3D
var _flap: Node3D


func _ready() -> void:
	super._ready()
	_pivot = get_node_or_null(pivot_path) as Node3D
	_blocker = get_node_or_null(String(pivot_path) + "/Blocker") as StaticBody3D
	_flap = get_node_or_null(paper_flap_path) as Node3D
	action_label = "Inspect"


func can_interact() -> bool:
	return enabled and not is_open and is_visible_in_tree()


func get_text() -> String:
	return closed_text


func get_action_label() -> String:
	return "Inspect"


func get_prompt_text() -> String:
	return "Examine the wall left of the radiator"


func _on_interact(_by: Node) -> void:
	if is_open or _busy:
		return
	AudioManager.play("paper_rattle.wav", -10.0)


## Breaks the paper seam and swings the door open into Room 17.
func split_open() -> void:
	if is_open or _busy:
		return
	if _pivot == null:
		push_error("WallDoor %s: pivot not found at %s" % [name, String(pivot_path)])
		return
	_busy = true
	AudioManager.play("latch.wav", -3.0)
	AudioManager.play("door_open.wav", -6.0, 0.86)
	if _flap != null:
		_flap.visible = false
	var tween := create_tween()
	tween.tween_interval(0.35)
	tween.tween_property(_pivot, "rotation:y", deg_to_rad(open_angle_deg), open_duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_on_open_finished)


## Puts the door straight into its open state (restoring a save, loading).
func open_instantly() -> void:
	if is_open:
		return
	if _pivot == null:
		# Nothing to animate; still mark the doorway open so the world state matches.
		_on_open_finished()
		return
	_pivot.rotation.y = deg_to_rad(open_angle_deg)
	_busy = false
	_on_open_finished()


func _on_open_finished() -> void:
	_busy = false
	is_open = true
	if _flap != null:
		_flap.visible = false
	if _blocker != null:
		_blocker.process_mode = Node.PROCESS_MODE_DISABLED
		_blocker.collision_layer = 0
		_blocker.collision_mask = 0
		for c in _blocker.get_children():
			if c is CollisionShape3D:
				(c as CollisionShape3D).set_deferred("disabled", true)
	enabled = false
	opened.emit()
