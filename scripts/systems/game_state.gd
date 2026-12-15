extends Node
## Autoload: the investigation's state machine.
## Owns world flags, puzzle progress, play time and save/load. World objects and
## UI listen to its signals instead of polling. Nothing here is tied to a scene.

signal flag_changed(flag: String, value: bool)
signal puzzle_solved(puzzle_id: String)
signal puzzle_progress_changed(puzzle_id: String)
signal environment_changed()
signal door_unlocked()
signal game_completed()
signal save_completed(ok: bool)
signal load_completed(ok: bool)
signal toast(message: String)

const PUZZLE_DIR := "res://data/puzzles/"

# --- World flags -------------------------------------------------------------
var flags: Dictionary = {}

# --- Puzzles -----------------------------------------------------------------
var puzzles: Dictionary = {}   # id -> PuzzleDefinition

# --- Session -----------------------------------------------------------------
var play_time: float = 0.0
var session_active: bool = false
var intro_pending: bool = true
## Set by main.gd when a game (new or loaded) starts; used for save metadata.
var last_saved_at: String = ""
## Survives a scene reload: "title" | "new" | "load" | "continue".
var boot_mode: String = "title"


func _ready() -> void:
	load_puzzles()


func _process(delta: float) -> void:
	if session_active and not get_tree().paused:
		play_time += delta


# --- Flags -------------------------------------------------------------------

func get_flag(flag: String) -> bool:
	return bool(flags.get(flag, false))


func set_flag(flag: String, value: bool = true) -> void:
	var prev: bool = get_flag(flag)
	if prev == value:
		return
	flags[flag] = value
	flag_changed.emit(flag, value)
	if flag == "environment_changed" and value:
		environment_changed.emit()
	if flag == "door_unlocked" and value:
		door_unlocked.emit()
	if flag == "game_completed" and value:
		session_active = false
		game_completed.emit()


func clear_flags() -> void:
	flags.clear()


# --- Puzzles -----------------------------------------------------------------

func load_puzzles() -> void:
	puzzles.clear()
	var d := DirAccess.open(PUZZLE_DIR)
	if d == null:
		push_error("GameState: cannot open %s" % PUZZLE_DIR)
		return
	var names: Array[String] = []
	d.list_dir_begin()
	var n := d.get_next()
	while n != "":
		if not d.current_is_dir() and n.ends_with(".json"):
			names.append(n)
		n = d.get_next()
	d.list_dir_end()
	names.sort()
	for fname in names:
		var f := FileAccess.open(PUZZLE_DIR + fname, FileAccess.READ)
		if f == null:
			continue
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		f.close()
		if parsed is Dictionary:
			var p := PuzzleDefinition.from_dict(parsed as Dictionary)
			if p.id != "":
				puzzles[p.id] = p


func get_puzzle(id: String) -> PuzzleDefinition:
	return puzzles.get(id, null)


func is_puzzle_solved(id: String) -> bool:
	var p: PuzzleDefinition = puzzles.get(id, null)
	return p != null and p.solved


## A comparison puzzle is available when its left photograph exists in the
## gallery and (if unlocked by capture) the player has an exposure for the right slot.
func is_puzzle_available(puzzle: PuzzleDefinition) -> bool:
	if puzzle == null:
		return false
	if not PhotoLibrary.has_photo(puzzle.left_id):
		return false
	if puzzle.locked_right:
		# The right photograph is a capture point: unlocked when the player has shot it.
		return _has_capture_for_photo(puzzle.right_id)
	return PhotoLibrary.has_photo(puzzle.right_id)


func _has_capture_for_photo(photo_id: String) -> bool:
	for rec in PhotoLibrary.get_all():
		if rec.id == photo_id:
			return true
	return false


## Returns the list of puzzles currently worth showing in the comparison screen.
func get_available_puzzles(include_solved: bool = true) -> Array[PuzzleDefinition]:
	var out: Array[PuzzleDefinition] = []
	for p in puzzles.values():
		if not include_solved and p.solved:
			continue
		if is_puzzle_available(p):
			out.append(p)
	return out


func get_puzzle_for_choice(choice_id: String) -> String:
	for p in puzzles.values():
		if not p.get_choice(choice_id).is_empty():
			return p.id
	return ""


## Records an attempt against a choice. Returns a result dictionary:
## { correct, verdict, evidence_id, reaction, solved, already_solved, choice }
func submit_choice(puzzle_id: String, choice_id: String) -> Dictionary:
	var p: PuzzleDefinition = puzzles.get(puzzle_id, null)
	if p == null:
		return {"correct": false, "verdict": "Unknown comparison.", "solved": false}
	var choice := p.get_choice(choice_id)
	if choice.is_empty():
		return {"correct": false, "verdict": "Unknown detail.", "solved": false}
	if p.solved:
		return {"correct": bool(choice.get("correct", false)), "verdict": str(choice.get("verdict", "")), "solved": true, "already_solved": true, "reaction": "", "evidence_id": str(choice.get("evidence_id", ""))}
	p.attempts += 1
	var correct: bool = bool(choice.get("correct", false))
	var result := {
		"correct": correct,
		"verdict": str(choice.get("verdict", "")),
		"reaction": str(choice.get("reaction", "")),
		"evidence_id": str(choice.get("evidence_id", "")),
		"solved": false,
		"already_solved": false,
		"choice": choice_id,
		"attempts": p.attempts,
	}
	if correct:
		p.solved = true
		result["solved"] = true
		puzzle_solved.emit(p.id)
	else:
		puzzle_progress_changed.emit(p.id)
	return result


## Reverts an accepted choice (used when the player changes their mind before
## confirming the deduction in the comparison screen).
func is_choice_correct(puzzle_id: String, choice_id: String) -> bool:
	var p: PuzzleDefinition = puzzles.get(puzzle_id, null)
	if p == null:
		return false
	return bool(p.get_choice(choice_id).get("correct", false))


## Marks the whole puzzle as solved without a submission (save restore).
func _set_puzzle_solved(puzzle_id: String, solved: bool) -> void:
	var p: PuzzleDefinition = puzzles.get(puzzle_id, null)
	if p != null:
		p.solved = solved


# --- Session lifecycle -------------------------------------------------------

## Resets every system for a fresh investigation.
func start_new_session() -> void:
	clear_flags()
	play_time = 0.0
	intro_pending = true
	last_saved_at = ""
	EvidenceManager.reset()
	PhotoLibrary.reset()
	DocumentLibrary.reset()
	load_puzzles()
	session_active = true


func reset_all() -> void:
	start_new_session()


## Player left through the study door: prototype complete.
func complete_game() -> void:
	if get_flag("game_completed"):
		return
	set_flag("game_completed", true)


# --- Save / load -------------------------------------------------------------

func has_save() -> bool:
	return FileAccess.file_exists(GameSettings.SAVE_PATH)


func get_save_summary() -> Dictionary:
	if not has_save():
		return {}
	var f := FileAccess.open(GameSettings.SAVE_PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		return parsed as Dictionary
	return {}


## Writes the whole investigation to disk. `player_transform` and `world_state`
## are scene facts supplied by main.gd (where the player stood, what the room looks like).
func save_game(player_transform: Transform3D, world_state: Dictionary = {}) -> bool:
	var puzzle_state: Dictionary = {}
	for id in puzzles.keys():
		var p: PuzzleDefinition = puzzles[id]
		puzzle_state[id] = {"solved": p.solved, "attempts": p.attempts}
	var data := {
		"version": GameSettings.SAVE_VERSION,
		"saved_at": Time.get_datetime_string_from_system(false, true),
		"play_time": play_time,
		"flags": flags.duplicate(),
		"puzzles": puzzle_state,
		"evidence": EvidenceManager.export_state(),
		"photos": PhotoLibrary.export_state(),
		"documents": DocumentLibrary.export_state(),
		"player": {
			"x": player_transform.origin.x, "y": player_transform.origin.y, "z": player_transform.origin.z,
			"yaw": player_transform.basis.get_euler().y,
			"pitch": player_transform.basis.get_euler().x,
		},
		"world": world_state,
	}
	var f := FileAccess.open(GameSettings.SAVE_PATH, FileAccess.WRITE)
	if f == null:
		save_completed.emit(false)
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	last_saved_at = str(data.get("saved_at", ""))
	save_completed.emit(true)
	return true


## Reads a save file. Returns the raw dictionary, or {} on failure.
func read_save() -> Dictionary:
	if not has_save():
		return {}
	var f := FileAccess.open(GameSettings.SAVE_PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary and int((parsed as Dictionary).get("version", 0)) == GameSettings.SAVE_VERSION:
		return parsed as Dictionary
	return {}


## Applies a save dictionary to the global systems. Returns the player
## transform + world state for main.gd, or {} when the save is invalid.
func apply_save(data: Dictionary) -> Dictionary:
	if data.is_empty():
		load_completed.emit(false)
		return {}
	start_new_session()
	intro_pending = false
	session_active = true
	play_time = float(data.get("play_time", 0.0))
	for k in (data.get("flags", {}) as Dictionary).keys():
		flags[str(k)] = bool(data["flags"][k])
	var pz: Dictionary = data.get("puzzles", {})
	for id in pz.keys():
		var p: PuzzleDefinition = puzzles.get(str(id), null)
		if p != null:
			p.solved = bool(pz[id].get("solved", false))
			p.attempts = int(pz[id].get("attempts", 0))
	EvidenceManager.import_state(data.get("evidence", {}))
	PhotoLibrary.import_state(data.get("photos", {}))
	DocumentLibrary.import_state(data.get("documents", {}))
	last_saved_at = str(data.get("saved_at", ""))
	load_completed.emit(true)
	return {"player": data.get("player", {}), "world": data.get("world", {})}


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameSettings.SAVE_PATH))
