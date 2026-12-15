class_name ReadableInteractable
extends Interactable
## A physical item the player can pick up: a document, an audio reel or a
## photograph. The item only declares WHAT it is (kind + data_id); the main
## scene decides how to present it (reader overlay, recording, gallery import).

## "document" | "recording" | "photo"
@export var kind: String = "document"
@export var data_id: String = ""
## For photo pickups: evidence surfaced when the photo enters the gallery.
@export var surface_evidence_id: String = ""
## Hide the physical prop once taken (e.g. a loose print lifted from the desk).
@export var hide_on_take: bool = false
## Text shown in the prompt, e.g. "Pick up the archive print".
@export var sound_file: String = ""


func _on_interact(_by: Node) -> void:
	if sound_file != "":
		AudioManager.play(sound_file, -6.0)


## Hides the physical prop after the player has taken it (e.g. a loose print).
func take_down() -> void:
	enabled = false
	var parent := get_parent()
	if parent is Node3D:
		(parent as Node3D).visible = false
	for c in get_children():
		if c is CollisionShape3D:
			(c as CollisionShape3D).set_deferred("disabled", true)
