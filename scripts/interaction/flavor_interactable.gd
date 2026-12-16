class_name FlavorInteractable
extends Interactable
## A purely observational object: the player looks at it and reads a line of
## environmental storytelling. Supports an alternate text once a world flag is set.

## Line shown the first time / normally.
@export_multiline var text: String = ""
## Optional line shown once `alt_flag` is true (e.g. "environment_changed").
@export_multiline var alt_text: String = ""
@export var alt_flag: String = ""
## Evidence to surface (as pending) the first time the player inspects this object.
@export var evidence_id: String = ""
## Evidence to surface once `alt_flag` is true (the changed observation).
@export var alt_evidence_id: String = ""
## Optional sound file played on interaction.
@export var sound_file: String = ""
## If true, the text can be read again; repeated reads of the same text are allowed.
@export var repeatable: bool = true
## Optional photograph added to the gallery when this object is inspected (e.g. a framed portrait).
@export var photo_id: String = ""
## Optional: after inspecting, set this world flag (e.g. to reveal something nearby).
@export var on_inspect_flag: String = ""

var _times_inspected: int = 0


func _on_interact(_by: Node) -> void:
	_times_inspected += 1
	if sound_file != "":
		AudioManager.play(sound_file, -6.0)


func get_current_text() -> String:
	if alt_text != "" and alt_flag != "" and GameState.get_flag(alt_flag):
		return alt_text
	return text


func has_changed_state() -> bool:
	return alt_text != "" and alt_flag != "" and GameState.get_flag(alt_flag)


func times_inspected() -> int:
	return _times_inspected
