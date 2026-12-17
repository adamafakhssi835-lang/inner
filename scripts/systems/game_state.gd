extends Node
## Autoload: the investigation's state machine.
## Owns world flags, visited areas, puzzle progress, play time and save/load.
## World objects and UI listen to its signals instead of polling. Nothing here
## is tied to a scene.

signal flag_changed(flag: String, value: bool)
signal puzzle_solved(puzzle_id: String)
signal puzzle_progress_changed(puzzle_id: String)
signal area_changed(area_id: String)
signal room17_opened()
signal save_completed(ok: bool)
signal load_completed(ok: bool)
signal toast(message: String)
signal chapter_completed()

const PUZZLE_DIR := "res://data/puzzles/"

## Oldest save schema this build can still read. Saves are migrated forward
## additively (missing keys get their defaults); a *newer* save is refused
## rather than half-loaded.
const MIN_SUPPORTED_SAVE_VERSION := 1
## Previous save kept next to the live one, so one bad write cannot end a run.
const SAVE_BACKUP_PATH := "user://last_frame_save.bak.json"

## Ordered area ids of Chapter 01 (Entrance → Main Hall → Photography Study → Family Room → Room 17).
const AREAS: Array[String] = ["entrance", "main_hall", "photo_study", "family_room", "room17"]
const AREA_NAMES := {
	"entrance": "THE ENTRANCE",
	"main_hall": "THE MAIN HALL",
	"photo_study": "THE PHOTOGRAPHY STUDY",
	"family_room": "THE FAMILY ROOM",
	"room17": "ROOM 17",
}

# --- World flags -------------------------------------------------------------
var flags: Dictionary = {}

# --- Puzzles -----------------------------------------------------------------
var puzzles: Dictionary = {}   # id -> PuzzleDefinition

# --- Session -----------------------------------------------------------------
var play_time: float = 0.0
var session_active: bool = false
var intro_pending: bool = true
## Area the player is currently standing in (one of AREAS).
var current_area: String = "entrance"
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
	if flag == "room17_open" and value:
		room17_opened.emit()
	if flag == "chapter_completed" and value:
		session_active = false
		chapter_completed.emit()


func clear_flags() -> void:
	flags.clear()


# --- Areas -------------------------------------------------------------------

## Records that the player has entered an area. Emits area_changed when the
## area actually changes and sets the visited_<area> flag.
func set_area(area_id: String) -> void:
	if area_id == "":
		return
	if AREAS.has(area_id):
		flags["visited_" + area_id] = true
	if area_id == current_area:
		return
	current_area = area_id
	area_changed.emit(area_id)


func has_visited(area_id: String) -> bool:
	return get_flag("visited_" + area_id)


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


## A comparison puzzle is available when both of its photographs exist in the
## gallery (the right side of a capture-based puzzle only exists once the
## player has taken that exposure).
func is_puzzle_available(puzzle: PuzzleDefinition) -> bool:
	if puzzle == null:
		return false
	if not PhotoLibrary.has_photo(puzzle.left_id):
		return false
	if puzzle.locked_right:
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


func solved_puzzle_count() -> int:
	var n := 0
	for p in puzzles.values():
		if (p as PuzzleDefinition).solved:
			n += 1
	return n


func get_puzzle_for_choice(choice_id: String) -> String:
	for p in puzzles.values():
		if not p.get_choice(choice_id).is_empty():
			return p.id
	return ""


## Records an attempt against a choice. Returns a result dictionary:
## { correct, verdict, evidence_id, reaction, solved, already_solved, choice, attempts }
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
	current_area = "entrance"
	EvidenceManager.reset()
	PhotoLibrary.reset()
	DocumentLibrary.reset()
	load_puzzles()
	session_active = true


func reset_all() -> void:
	start_new_session()


## Chapter 01 ends when the player closes the file at the end of Room 17.
func complete_chapter() -> void:
	if get_flag("chapter_completed"):
		return
	set_flag("chapter_completed", true)


## Kept for compatibility with the Phase 1 API.
func complete_game() -> void:
	complete_chapter()


# --- Save / load -------------------------------------------------------------

## True when a save file exists. Says nothing about whether it can be read —
## use has_loadable_save() before offering LOAD / CONTINUE to the player.
func has_save() -> bool:
	return FileAccess.file_exists(GameSettings.SAVE_PATH)


## True when a save file exists *and* this build can read it. Offering a save
## the build cannot read is what used to leave the pause menu closed over a
## paused game (load failed after the menu had already gone away).
func has_loadable_save() -> bool:
	return not read_save().is_empty()


func get_save_summary() -> Dictionary:
	if not has_save():
		return {}
	var f := FileAccess.open(GameSettings.SAVE_PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary and _save_version_ok(parsed as Dictionary):
		return parsed as Dictionary
	return {}


## A save is usable when its schema is at least the oldest we support and no
## newer than this build (a save written by a later build may hold fields we
## would silently drop on the next write).
func _save_version_ok(data: Dictionary) -> bool:
	var v := int(data.get("version", 0))
	return v >= MIN_SUPPORTED_SAVE_VERSION and v <= GameSettings.SAVE_VERSION


## Fills in keys added after the save was written. Additive migrations only:
## a renamed or removed field needs an explicit branch here.
func _migrate_save(data: Dictionary) -> Dictionary:
	var out := data.duplicate(true)
	var from := int(out.get("version", MIN_SUPPORTED_SAVE_VERSION))
	if from < 2:
		# v1 predates the world block (door state + area snapshot).
		if not out.has("world"):
			out["world"] = {}
		out["version"] = 2
	if from < GameSettings.SAVE_VERSION:
		out["migrated_from"] = from
	return out


## Writes the whole investigation to disk. `player_transform` and `world_state`
## are scene facts supplied by main.gd (where the player stood, which area they
## were in, what the room looks like).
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
		"area": current_area,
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
	# Keep the previous save as a fallback for the one write that goes wrong.
	if FileAccess.file_exists(GameSettings.SAVE_PATH):
		var prev := FileAccess.get_file_as_string(GameSettings.SAVE_PATH)
		if prev != "":
			var bak := FileAccess.open(SAVE_BACKUP_PATH, FileAccess.WRITE)
			if bak != null:
				bak.store_string(prev)
				bak.close()
	var f := FileAccess.open(GameSettings.SAVE_PATH, FileAccess.WRITE)
	if f == null:
		save_completed.emit(false)
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	last_saved_at = str(data.get("saved_at", ""))
	save_completed.emit(true)
	return true


## Reads a save file. Returns the (migrated) dictionary, or {} when there is
## no usable save. Falls back to the backup written by the last save.
func read_save() -> Dictionary:
	var data := _read_save_file(GameSettings.SAVE_PATH)
	if not data.is_empty():
		return data
	return _read_save_file(SAVE_BACKUP_PATH)


func _read_save_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var text := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return {}
	var data := parsed as Dictionary
	if not _save_version_ok(data):
		return {}
	return _migrate_save(data)


## Applies a save dictionary to the global systems. Returns the player
## transform + world state for main.gd, or {} when the save is invalid.
func apply_save(data: Dictionary) -> Dictionary:
	if data.is_empty():
		load_completed.emit(false)
		return {}
	var saved_evidence: Variant = data.get("evidence", {})
	start_new_session()
	intro_pending = false
	session_active = true
	play_time = float(data.get("play_time", 0.0))
	for k in (data.get("flags", {}) as Dictionary).keys():
		flags[str(k)] = bool(data["flags"][k])
	current_area = str(data.get("area", "entrance"))
	if not AREAS.has(current_area):
		current_area = "entrance"
	var pz: Dictionary = data.get("puzzles", {})
	for id in pz.keys():
		var p: PuzzleDefinition = puzzles.get(str(id), null)
		if p != null:
			p.solved = bool(pz[id].get("solved", false))
			p.attempts = int(pz[id].get("attempts", 0))
	EvidenceManager.import_state(saved_evidence)
	PhotoLibrary.import_state(data.get("photos", {}))
	DocumentLibrary.import_state(data.get("documents", {}))
	last_saved_at = str(data.get("saved_at", ""))
	load_completed.emit(true)
	return {"player": data.get("player", {}), "world": data.get("world", {})}


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameSettings.SAVE_PATH))
	if FileAccess.file_exists(SAVE_BACKUP_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP_PATH))
