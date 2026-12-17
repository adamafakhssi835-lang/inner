class_name ChapterEndInteractable
extends Interactable
## The plate camera in Room 17 — the "last frame".
##
## Always examinable. Once the player has inspected BOTH required records
## (Adrian's file and the final recording) its prompt changes to "Take the
## last frame" and interacting completes Chapter 01.

@export var required_evidence: Array[String] = ["ev_adrian_file", "ev_final_audio"]
@export var ready_prompt: String = "Take the last frame"
@export var ready_action: String = "Shoot"
@export var not_ready_prompt: String = "Examine the plate camera"
@export var not_ready_action: String = "Examine"
@export_multiline var not_ready_text: String = "A wooden plate camera on a tripod, aimed at the door you came in by. The dark slide is drawn and one unexposed plate sits in the back. The counter on the side is set to its last notch: 1."
@export_multiline var ready_text: String = "The holder is empty now, and the last frame is in it. The file is complete."
@export var sound_file: String = "shutter.wav"

## True once both required records have been examined (safe to close the file).
var is_ready: bool = false


func _ready() -> void:
	super._ready()
	_refresh()


func is_ready_to_close() -> bool:
	for id in required_evidence:
		var ok: bool = EvidenceManager.is_discovered(id) or EvidenceManager.is_pending(id)
		if not ok:
			return false
	return true


func refresh_from_state() -> void:
	_refresh()


func _refresh() -> void:
	is_ready = is_ready_to_close()
	if is_ready:
		action_label = ready_action
		prompt_text = ready_prompt
	else:
		action_label = not_ready_action
		prompt_text = not_ready_prompt


func get_action_label() -> String:
	return ready_action if is_ready else not_ready_action


func get_prompt_text() -> String:
	return ready_prompt if is_ready else not_ready_prompt


func get_current_text() -> String:
	return ready_text if is_ready else not_ready_text


## The records still missing before the file can be closed, one sentence each,
## in a stable order. Empty when the camera is ready.
func missing_lines() -> Array[String]:
	var out: Array[String] = []
	if is_ready_to_close():
		return out
	var lacks_file := not (EvidenceManager.is_discovered("ev_adrian_file") or EvidenceManager.is_pending("ev_adrian_file"))
	var lacks_recording := not (EvidenceManager.is_discovered("ev_final_audio") or EvidenceManager.is_pending("ev_final_audio"))
	if lacks_file and lacks_recording:
		out.append("There is a folder missing from your file, and a voice you have not heard to the end. Room 17 keeps its records on the workbench.")
	elif lacks_file:
		out.append("There is a folder missing from your file — a buff folder from the archive box. Room 17 keeps it on the workbench.")
	elif lacks_recording:
		out.append("There is a voice you have not heard to the end — the spool recorder on the workbench in Room 17.")
	return out


func _on_interact(_by: Node) -> void:
	if sound_file != "":
		AudioManager.play(sound_file, -4.0)
