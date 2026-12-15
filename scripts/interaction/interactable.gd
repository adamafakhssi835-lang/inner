class_name Interactable
extends Area3D
## Base class for everything the player can target with the crosshair and press E on.
## Interactables live on physics layer 2 ("interactable"); the player's interaction
## ray (mask world|interactable) finds them, and world geometry on layer 1 occludes.
## Subclasses override _on_interact() and the prompt getters; the player controller
## never needs to know about concrete object types.

@export var prompt_text: String = ""
@export var action_label: String = "Inspect"
@export var enabled: bool = true
@export var hide_after_use: bool = false
@export var disabled_message: String = ""

signal interacted(by: Node)


func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = false
	input_ray_pickable = false
	add_to_group("interactable")


## Override to gate interaction on state (e.g. a door, a taken item).
func can_interact() -> bool:
	return enabled and is_visible_in_tree()


func get_action_label() -> String:
	return action_label


func get_prompt_text() -> String:
	return prompt_text


func interact(by: Node) -> void:
	if not can_interact():
		if disabled_message != "":
			interacted.emit(by)
		return
	_on_interact(by)
	interacted.emit(by)
	if hide_after_use:
		enabled = false
		visible = false


## Override in subclasses.
func _on_interact(_by: Node) -> void:
	pass
