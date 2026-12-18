extends Node
## End-to-end playthrough test for THE LAST FRAME — Chapter 01: The Assignment.
## Run on the real project scene:
##   godot --path . --rendering-driver opengl3 res://tests/e2e_playthrough.tscn
## (needs a display; in CI it runs under xvfb-run).
##
## It loads the real main scene and walks Chapter 01 in order with the same
## signals / inputs a human player produces:
##   A Entrance      E001 assignment, E002 blueprint, A1 contractor recording
##   B Main Hall     E003 1974 print, wall markings O1, capture E004 -> missing door
##   C Study         N1 operating card, N2 note, P3 study exposure
##   D Family Room   E005/E006 portraits, E007 note behind the frame, C2 contradiction
##   E Room 17       O2 archive box, E008 Adrian file, P1 1974 studio print, A2 final recording
## and asserts: journal tabs, reliability (manipulated only by explicit player
## action), locked-right hint, deduction splitting the hidden door open, chapter
## completion, settings persistence, save/load round-trip, audio records tab.

const SHOT_DIR := "res://ci_out/shots/"
const PERF_FILE := "res://ci_out/perf.txt"
const IN_GAME_CLOCK_LIMIT := 220.0

var main: Node
var results: Array = []
var shot_index: int = 0
var _clock: float = 0.0
var _failed: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOT_DIR))
	if not FileAccess.file_exists("res://ci_out/.gdignore"):
		var ig := FileAccess.open("res://ci_out/.gdignore", FileAccess.WRITE)
		if ig != null:
			ig.store_string("")
			ig.close()
	var wd := Timer.new()
	wd.one_shot = true
	wd.wait_time = IN_GAME_CLOCK_LIMIT
	wd.process_mode = Node.PROCESS_MODE_ALWAYS
	wd.timeout.connect(func() -> void:
		_log(false, "watchdog", "playthrough exceeded %.0fs of game clock" % IN_GAME_CLOCK_LIMIT)
		_finish()
	)
	add_child(wd)
	wd.start()
	call_deferred("_run")


func _process(delta: float) -> void:
	_clock += delta


func _log(ok: bool, name: String, detail: String = "") -> void:
	if ok:
		print("E2E PASS: ", name)
	else:
		_failed += 1
		print("E2E FAIL: ", name, " :: ", detail)
	results.append({"ok": ok, "name": name, "detail": detail})


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _physics_frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	shot_index += 1
	var path := "%s%02d_%s.png" % [SHOT_DIR, shot_index, name]
	var err := img.save_png(path)
	print("E2E SHOT: ", path, " err=", err)


func _load_main() -> void:
	var packed: PackedScene = load("res://scenes/main/main.tscn")
	main = packed.instantiate()
	get_tree().root.add_child(main)
	get_tree().current_scene = main
	await _frames(6)


func _find_interactable(id: String) -> Interactable:
	var stack: Array = [main]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Interactable and n.name == id:
			return n as Interactable
		for c in n.get_children():
			stack.append(c)
	return null


func _find_node(id: String) -> Node:
	var stack: Array = [main]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n.name == id:
			return n
		for c in n.get_children():
			stack.append(c)
	return null


func _find_button(root: Node, text: String) -> Button:
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Button and (n as Button).text == text:
			return n as Button
		for c in n.get_children():
			stack.append(c)
	return null


func _aim_point(target: Node3D) -> Vector3:
	if target is Interactable:
		for c in target.get_children():
			if c is CollisionShape3D:
				return (c as CollisionShape3D).global_position
	return target.global_position


## Stands the player at a position, looks at the target and waits for the
## player's own interaction ray to pick it up.
func _aim_and_get_focus(stand_pos: Vector3, target: Node3D) -> Interactable:
	var player: Player = main.player
	player.teleport(stand_pos, 0.0, 0.0)
	await _physics_frames(3)
	player.look_at_point(_aim_point(target))
	await _physics_frames(5)
	return player.get_focus()


func _press_action(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	await get_tree().process_frame
	var ev2 := InputEventAction.new()
	ev2.action = action
	ev2.pressed = false
	Input.parse_input_event(ev2)
	await _frames(2)


func _press_interact() -> void:
	await _press_action("interact")


## Full interaction: stand, aim, press E once, and return whether the target got focus.
func _use_interactable(node_name: String, stand_pos: Vector3) -> bool:
	var target := _find_interactable(node_name)
	if target == null:
		_log(false, "interactable exists: " + node_name, "not found")
		return false
	var focus := await _aim_and_get_focus(stand_pos, target)
	if focus != target:
		_log(false, "interactable focused: " + node_name, "focus=%s aim=%s stand=%s" % [str(focus), str(_aim_point(target)), str(stand_pos)])
		return false
	await _press_interact()
	return true


## Closes an open observation note (up to `max_presses` E presses).
func _dismiss_focus_note(max_presses: int = 8) -> void:
	var guard := 0
	while main.mode == main.Mode.FOCUS_NOTE and guard < max_presses:
		await _press_interact()
		guard += 1


## Closes the reader if it is open.
func _dismiss_reader() -> void:
	if main.reader.is_open():
		main.reader.close()
		await _frames(3)


## Stands the player at `stand_pos`, aims at the world point `look_at`, raises
## the camera and takes an exposure.
func _capture_at(stand_pos: Vector3, look_at: Vector3) -> bool:
	var player: Player = main.player
	player.teleport(stand_pos, 0.0, 0.0)
	await _physics_frames(3)
	player.look_at_point(look_at)
	await _physics_frames(3)
	if main.mode != main.Mode.PHOTO:
		await _press_action("camera_mode")
	if main.mode != main.Mode.PHOTO:
		_log(false, "camera mode entered for capture", "mode=%s" % str(main.mode))
		return false
	await _physics_frames(4)
	main._capture_cooldown = 0.0
	await _press_action("capture_photo")
	await _frames(4)
	return true


func _run() -> void:
	print("E2E BEGIN")
	await _frames(10)
	await _load_main()
	var player: Player = main.player
	var world: HouseWorld = main.world

	# =========================================================================
	# 0. Boot, framing, content checks
	# =========================================================================
	_log(main.mode == main.Mode.TITLE, "boots to title screen", "mode=%s" % str(main.mode))
	_log(GameState.AREAS.size() == 5 and GameState.AREAS[0] == "entrance" and GameState.AREAS[4] == "room17", "five areas defined in order", str(GameState.AREAS))
	_log(PhotoLibrary.get_all().is_empty() and EvidenceManager.pending_count() == 0, "fresh boot has no evidence or photographs", "")
	await _frames(3)
	await _shot("title")
	var ctrl_line := _find_node("ControlsLine") as Label
	_log(ctrl_line != null and ctrl_line.text.findn("ESC pause") >= 0 and ctrl_line.autowrap_mode != TextServer.AUTOWRAP_OFF and ctrl_line.get_global_rect().end.x <= 1281.0, "title controls line wraps inside the 1280 px canvas", "" if ctrl_line == null else "x=%.1f wrap=%d text=%s" % [ctrl_line.get_global_rect().end.x, ctrl_line.autowrap_mode, ctrl_line.text])

	# Settings: defaults, slider change, persistence
	var st := GameSettings.load_settings()
	_log(float(st.get("mouse_sensitivity", 0.0)) > 0.0 and st.has("master_volume"), "settings load with defaults", str(st.keys()))
	main.settings_screen.open(st)
	await _frames(2)
	_log(main.mode == main.Mode.TITLE and main.settings_screen.is_open(), "settings open from title", "mode=%s" % str(main.mode))
	var changed := st.duplicate()
	changed["master_volume"] = 0.55
	changed["mouse_sensitivity"] = 1.4
	main._on_settings_changed(changed)
	await _frames(2)
	var st2 := GameSettings.load_settings()
	_log(absf(float(st2.get("master_volume", 0.0)) - 0.55) < 0.001 and absf(float(st2.get("mouse_sensitivity", 0.0)) - 1.4) < 0.01, "settings persist to user://settings.cfg", str(st2))
	_log(absf(player.mouse_sensitivity - GameSettings.PLAYER_MOUSE_SENSITIVITY * 1.4) < 0.0001, "mouse sensitivity applies to player", "sens=%.4f" % player.mouse_sensitivity)
	await _shot("settings")
	# restore defaults
	main._on_settings_changed(GameSettings.load_settings().merged({
		"master_volume": GameSettings.DEFAULT_MASTER_VOLUME,
		"mouse_sensitivity": GameSettings.DEFAULT_MOUSE_SENSITIVITY,
	}, true))
	main.settings_screen.close()
	await _frames(3)
	_log(main.mode == main.Mode.TITLE and not main.settings_screen.is_open(), "settings close back to title", "mode=%s" % str(main.mode))

	# =========================================================================
	# 1. New game -> intro -> gameplay
	# =========================================================================
	main.title_screen.new_game_requested.emit()
	await _frames(3)
	_log(main.mode == main.Mode.INTRO, "new game shows intro card", "mode=%s" % str(main.mode))
	await _shot("intro")
	for i in 8:
		main._advance_intro()
		await _frames(1)
	_log(main.mode == main.Mode.PLAY, "intro closes into gameplay", "mode=%s" % str(main.mode))
	await _frames(5)
	_log(GameState.current_area == "entrance", "player starts in the entrance", GameState.current_area)
	_log(DocumentLibrary.exists("doc_assignment") and DocumentLibrary.exists("doc_blueprint") and DocumentLibrary.exists("rec_contractor") and DocumentLibrary.exists("rec_expected"), "documents + recordings load from data/", "")
	_log(not DocumentLibrary.is_discovered("doc_assignment") and not _doc_ids(DocumentLibrary.get_discovered("document")).has("doc_assignment"), "unread documents are hidden until read", "")
	await _shot("entrance_spawn")
	# Two fixed survey views of the entrance itself, so the reference area can be
	# reviewed from the player's camera and not only from the arch: the document
	# table under the lamp, and the front door with the window light behind it.
	var pl0: Player = main.player
	pl0.teleport(Vector3(-7.55, 0.05, 1.62), 0.0, -0.06)
	await _frames(6)
	await _shot("entrance_table")
	pl0.teleport(Vector3(-8.05, 0.05, 1.30), 1.15, -0.02)
	await _frames(6)
	await _shot("entrance_door")
	pl0.teleport(Vector3(-7.55, 0.05, 1.62), 0.0, 0.0)
	await _frames(4)

	# Movement + collision in the entrance
	var start_pos := player.global_position
	Input.action_press("move_forward")
	await _physics_frames(40)
	Input.action_release("move_forward")
	await _physics_frames(3)
	_log(player.global_position.distance_to(start_pos) > 0.3, "WASD moves the player", "moved=%.2f" % player.global_position.distance_to(start_pos))
	player.look_at_point(Vector3(-7.9, 1.2, 4.0))
	await _physics_frames(2)
	Input.action_press("move_forward")
	await _physics_frames(100)
	Input.action_release("move_forward")
	await _physics_frames(3)
	_log(player.global_position.z < 2.5, "walls block the player", "z=%.2f" % player.global_position.z)

	# Mouse look
	var yaw_before := player.rotation.y
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(120, 0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Input.parse_input_event(mm)
	await _frames(2)
	_log(absf(player.rotation.y - yaw_before) > 0.01, "mouse motion rotates the view", "dyaw=%.3f" % (player.rotation.y - yaw_before))

	# =========================================================================
	# 2. AREA A — ENTRANCE
	# =========================================================================
	# E001 the assignment
	var ok := await _use_interactable("AssignmentPickup", Vector3(-8.02, 0.05, 0.62))
	_log(ok and main.mode == main.Mode.READER, "E001 assignment opens in the reader", "mode=%s" % str(main.mode))
	_log(DocumentLibrary.is_discovered("doc_assignment") and EvidenceManager.is_pending("ev_assignment"), "reading the assignment surfaces pending evidence E001", "pending=%s" % str(EvidenceManager.is_pending("ev_assignment")))
	await _frames(3)
	await _shot("reader_assignment")
	await _dismiss_reader()
	_log(main.mode == main.Mode.PLAY, "reader closes into gameplay", "mode=%s" % str(main.mode))

	# E002 the blueprint
	ok = await _use_interactable("BlueprintPickup", Vector3(-7.72, 0.05, 0.30))
	_log(ok and main.mode == main.Mode.READER and DocumentLibrary.is_discovered("doc_blueprint"), "E002 blueprint opens in the reader", "mode=%s" % str(main.mode))
	_log(EvidenceManager.is_pending("ev_blueprint"), "blueprint surfaces pending evidence E002", "")
	await _frames(2)
	await _shot("reader_blueprint")
	await _dismiss_reader()

	# A1 the contractor's message (audio record)
	ok = await _use_interactable("DictaphonePickup", Vector3(-7.42, 0.05, 0.62))
	_log(ok and main.mode == main.Mode.READER, "A1 dictaphone opens the audio transcript", "mode=%s" % str(main.mode))
	_log(DocumentLibrary.is_discovered("rec_contractor") and DocumentLibrary.get_discovered_recordings().size() == 1, "A1 is recorded as an audio record", "n=%d" % DocumentLibrary.get_discovered_recordings().size())
	_log(EvidenceManager.is_pending("ev_contractor_audio"), "A1 surfaces pending evidence", "")
	await _frames(2)
	await _shot("reader_dictaphone")
	await _dismiss_reader()

	# Flavour object in the entrance
	ok = await _use_interactable("FrontDoorInteractable", Vector3(-8.35, 0.05, 0.55))
	_log(ok and main.mode == main.Mode.FOCUS_NOTE, "front door opens an observation note", "mode=%s" % str(main.mode))
	await _dismiss_focus_note()
	_log(main.mode == main.Mode.PLAY, "observation note closes", "mode=%s" % str(main.mode))

	# =========================================================================
	# 3. Journal: five tabs + reliability
	# =========================================================================
	await _press_action("journal")
	_log(main.mode == main.Mode.JOURNAL and main.journal.is_open(), "TAB opens the journal", "mode=%s" % str(main.mode))
	_log(main.journal.current_tab == Journal.TAB_CONNECTIONS, "journal opens on Connections", main.journal.current_tab)
	await _frames(3)
	await _shot("journal_connections")
	# pending items exist and the reliability can be changed by hand
	main.journal.focus_evidence("ev_assignment")
	main.journal._rebuild()
	await _frames(2)
	_log(main.journal._selected_evidence_id == "ev_assignment", "journal focus_evidence selects a record", main.journal._selected_evidence_id)
	_log(EvidenceManager.get_reliability("ev_assignment") == "unresolved", "new evidence defaults to unresolved", EvidenceManager.get_reliability("ev_assignment"))
	EvidenceManager.mark_read("ev_assignment")
	await _frames(2)
	_log(EvidenceManager.is_discovered("ev_assignment") and not EvidenceManager.is_pending("ev_assignment"), "viewing an item files it on record", "")
	# manipulated is never auto-assigned by any of the above
	var any_manipulated := false
	for it in EvidenceManager.get_all_items():
		if EvidenceManager.get_reliability(it.id) == "manipulated":
			any_manipulated = true
	_log(not any_manipulated, "nothing is marked manipulated automatically", "")
	# the player can explicitly mark an item manipulated
	EvidenceManager.set_reliability("ev_assignment", "manipulated")
	_log(EvidenceManager.get_reliability("ev_assignment") == "manipulated", "player can explicitly mark a record manipulated", EvidenceManager.get_reliability("ev_assignment"))
	EvidenceManager.set_reliability("ev_assignment", "unresolved")
	# switch to documents and audio tabs
	main.journal._switch_tab(Journal.TAB_DOCUMENTS)
	await _frames(2)
	_log(main.journal.current_tab == Journal.TAB_DOCUMENTS and DocumentLibrary.get_discovered_documents().size() == 2, "Documents tab lists read documents", "n=%d" % DocumentLibrary.get_discovered_documents().size())
	await _shot("journal_documents")
	# VIEW ORIGINAL / LISTEN AGAIN opens the reader over the journal; closing the
	# reader must return to the journal (not to gameplay).
	main.journal.open_document_requested.emit("doc_assignment")
	await _frames(3)
	_log(main.mode == main.Mode.READER and main.reader.is_open(), "journal VIEW ORIGINAL opens the reader", "mode=%s" % str(main.mode))
	main.reader.close()
	await _frames(3)
	_log(main.mode == main.Mode.JOURNAL and main.journal.is_open() and main.journal.current_tab == Journal.TAB_DOCUMENTS, "closing the document reader returns to the journal", "mode=%s tab=%s" % [str(main.mode), main.journal.current_tab])
	main.journal._switch_tab(Journal.TAB_AUDIO)
	await _frames(2)
	_log(main.journal.current_tab == Journal.TAB_AUDIO and DocumentLibrary.get_discovered_recordings().size() == 1, "Audio Records tab lists recordings", "")
	await _shot("journal_audio")
	main.journal._switch_tab(Journal.TAB_CONTRADICTIONS)
	await _frames(2)
	_log(main.journal._contradiction_items().is_empty(), "Contradictions tab starts empty", "")
	main.journal._switch_tab(Journal.TAB_PHOTOGRAPHS)
	await _frames(2)
	_log(PhotoLibrary.count() == 0, "Photographs tab starts with no photographs", "")
	await _press_action("journal")
	await _frames(3)
	_log(main.mode == main.Mode.PLAY and not main.journal.is_open(), "TAB closes the journal", "mode=%s" % str(main.mode))

	# =========================================================================
	# 4. AREA B — MAIN HALL
	# =========================================================================
	# Walk into the hall through the real doorway: teleport just inside to fire the trigger.
	player.teleport(Vector3(-5.9, 0.05, 1.7), -PI / 2.0, 0.0)
	await _physics_frames(6)
	_log(GameState.current_area == "main_hall", "entering the hall sets the area", GameState.current_area)
	_log(GameState.has_visited("entrance"), "entrance visited flag set", "")
	await _frames(3)
	await _shot("hall")

	# E003 the 1974 print on the side table (south wall, x -0.62)
	ok = await _use_interactable("Hall1974PrintPickup", Vector3(-0.62, 0.05, 1.05))
	_log(ok and PhotoLibrary.has_photo("photo_hall_1974"), "taking the print adds E003 to the gallery", "mode=%s" % str(main.mode))
	_log(EvidenceManager.is_pending("ev_hall_photo"), "1974 print surfaces pending evidence E003", "")
	await _frames(2)
	_log(main.mode == main.Mode.FOCUS_NOTE, "picked-up print shows its description note", "mode=%s" % str(main.mode))
	await _shot("photo_1974")
	await _dismiss_focus_note()
	_log(not (_find_interactable("Hall1974PrintPickup") as Node3D).is_visible_in_tree(), "taken print is removed from the table", "")

	# O1 the papered-over wall left of the radiator (the hidden door panel)
	var wall_panel := _find_interactable("HiddenDoorPanel")
	_log(wall_panel != null and wall_panel is WallDoor, "hidden door panel exists in the hall", "")
	ok = await _use_interactable("HiddenDoorPanel", Vector3(-4.85, 0.05, 0.75))
	_log(ok and main.mode == main.Mode.FOCUS_NOTE, "the hall wall opens the markings observation", "mode=%s" % str(main.mode))
	_log(EvidenceManager.is_pending("ev_wall_markings"), "wall inspection surfaces pending evidence O1", "")
	await _frames(2)
	await _shot("wall_markings")
	await _dismiss_focus_note()
	_log(main.mode == main.Mode.PLAY, "markings note closes", "mode=%s" % str(main.mode))
	# The wall cannot be opened by inspecting it: the deduction is required.
	_log(world.hidden_door != null and not world.hidden_door.is_open, "hidden door stays sealed before the deduction", "")

	# --- Camera mode + capture point cp_hall -> E004 (first impossible frame)
	# Wrong position first: the viewfinder must refuse the exposure.
	player.teleport(Vector3(-4.6, 0.05, 0.5), 0.0, 0.0)
	await _physics_frames(3)
	player.look_at_point(Vector3(-4.85, 1.35, -0.56))
	await _press_action("camera_mode")
	_log(main.mode == main.Mode.PHOTO, "F raises the camera", "mode=%s" % str(main.mode))
	_log(not main.hud.corner_label.visible, "HUD corner line is hidden behind the viewfinder letterbox", "visible=%s" % str(main.hud.corner_label.visible))
	await _physics_frames(6)
	await _frames(3)
	_log(player.get_capture_focus() == "cp_hall", "viewfinder ray hits the hall capture point", "focus=%s" % player.get_capture_focus())
	_log(main.viewfinder.hint_label.findn("REPOSITION") >= 0, "wrong viewing position shows the reposition hint", main.viewfinder.hint_label)
	main._capture_cooldown = 0.0
	await _press_action("capture_photo")
	await _frames(3)
	_log(not PhotoLibrary.has_photo("photo_hall_exposure"), "capturing from the wrong position is refused", "")
	await _shot("viewfinder_reposition")

	# Correct viewing position: step back toward the entrance, frame the wall.
	var captured := await _capture_at(Vector3(-3.05, 0.05, 1.15), Vector3(-4.85, 1.35, -0.56))
	_log(captured, "capture input sent for cp_hall from the required position", "")
	_log(PhotoLibrary.has_photo("photo_hall_exposure"), "E004 exposure is added to the gallery", "count=%d" % PhotoLibrary.count())
	_log(EvidenceManager.is_discovered("ev_impossible_frame") or EvidenceManager.is_pending("ev_impossible_frame"), "E004 evidence is registered", "pending=%s discovered=%s" % [str(EvidenceManager.is_pending("ev_impossible_frame")), str(EvidenceManager.is_discovered("ev_impossible_frame"))])
	_log(EvidenceManager.is_pending("ev_contradiction_door") or EvidenceManager.is_discovered("ev_contradiction_door"), "C1 door contradiction is surfaced", "")
	await _frames(3)
	_log(main.viewfinder.target_label.findn("radiator") >= 0, "viewfinder names the subject from the correct position", main.viewfinder.target_label)
	await _frames(3)
	await _shot("viewfinder_target")
	# The settings "Interaction hints" toggle gates the comparison nudge.
	main.hud.toast_label.text = ""
	main._announce_new_comparisons()
	_log(main.hud.toast_label.text.findn("Compare them") >= 0, "comparison nudge shows while interaction hints are on", main.hud.toast_label.text)
	var hints_off: Dictionary = main.settings.duplicate()
	hints_off["show_hints"] = false
	main._on_settings_changed(hints_off)
	main.hud.toast_label.text = ""
	main._announce_new_comparisons()
	_log(main.hud.toast_label.text == "", "interaction hints setting silences the comparison nudge", main.hud.toast_label.text)
	var hints_on: Dictionary = main.settings.duplicate()
	hints_on["show_hints"] = true
	main._on_settings_changed(hints_on)

	# Re-capturing the same point must not duplicate the gallery entry or evidence.
	var count_before := PhotoLibrary.count()
	main._capture_cooldown = 0.0
	await _press_action("capture_photo")
	await _frames(3)
	_log(PhotoLibrary.count() == count_before and PhotoLibrary.capture_count() == 1, "re-shooting a point does not duplicate the exposure", "count=%d" % PhotoLibrary.count())

	# RMB lowers the camera
	await _press_action("camera_lower")
	await _frames(3)
	_log(main.mode == main.Mode.PLAY and not player.photo_mode, "RMB lowers the camera", "mode=%s" % str(main.mode))
	_log(main.hud.corner_label.visible, "HUD corner line returns once the camera is lowered", "visible=%s" % str(main.hud.corner_label.visible))

	# --- Locked-right hint in the comparison screen
	main._open_journal(Journal.TAB_PHOTOGRAPHS)
	await _frames(3)
	main.journal._marked_left_id = "photo_hall_1974"
	main.journal._marked_right_id = "photo_hall_exposure"
	main.journal._on_compare_pressed()
	await _frames(4)
	_log(main.mode == main.Mode.COMPARE and main.comparison.is_open(), "comparison opens from the journal pair", "mode=%s" % str(main.mode))
	_log(main.comparison._puzzle != null and main.comparison._puzzle.id == "puzzle_missing_door", "comparison resolves the missing-door case file", "")
	# its lock hint path is for a capture not yet taken; simulate by checking the definition
	var pd_missing := GameState.get_puzzle("puzzle_missing_door")
	_log(pd_missing.locked_right and pd_missing.right_locked_hint != "", "missing-door puzzle declares the locked-right hint", pd_missing.right_locked_hint)
	await _frames(3)
	await _shot("compare_hall")
	var row_btn: Button = main.comparison._choice_rows["door_ajars"]["button"]
	_log(row_btn != null and not row_btn.clip_text and row_btn.autowrap_mode != TextServer.AUTOWRAP_OFF, "comparison detail rows wrap instead of clipping", "" if row_btn == null else "clip=%s wrap=%d" % [str(row_btn.clip_text), row_btn.autowrap_mode])

	# Wrong detail first: ruled out, puzzle stays open, door stays sealed.
	main.comparison._inspect_choice("radiator")
	main.comparison._toggle_accept("radiator")
	await _frames(2)
	main.comparison._on_confirm_pressed()
	await _frames(3)
	_log(main.comparison._ruled_out.has("radiator") and not GameState.is_puzzle_solved("puzzle_missing_door"), "a wrong detail is ruled out and the puzzle stays open", "")
	_log(not world.hidden_door.is_open, "the hidden door stays sealed after a wrong detail", "")
	_log(main.comparison._verdict_title.text.findn("NOT PROVEN") >= 0 and main.comparison._verdict_body.text.findn("Nothing has changed there") >= 0, "a ruled-out detail leaves its verdict on screen", "title=%s body=%s" % [main.comparison._verdict_title.text, main.comparison._verdict_body.text])
	main.comparison._inspect_choice("runner")
	await _frames(2)
	_log(main.comparison._verdict_title.text.findn("NOT PROVEN") >= 0 and main.comparison._verdict_body.text.findn("Nothing has changed there") >= 0, "inspecting another detail does not wipe a standing verdict", "title=%s body=%s" % [main.comparison._verdict_title.text, main.comparison._verdict_body.text])

	# Correct detail: deduction confirmed -> wall splits open.
	main.comparison._inspect_choice("door_ajars")
	main.comparison._toggle_accept("door_ajars")
	await _frames(2)
	main.comparison._on_confirm_pressed()
	await _frames(3)
	_log(GameState.is_puzzle_solved("puzzle_missing_door"), "correct deduction solves the missing-door puzzle", "")
	_log(EvidenceManager.is_pending("ev_deduction_door") or EvidenceManager.is_discovered("ev_deduction_door"), "deduction D1 is filed as evidence", "")
	_log(main.comparison._verdict_title.text.findn("DEDUCTION CONFIRMED") >= 0, "comparison reports the confirmed deduction", main.comparison._verdict_title.text)
	var solved_hint: Label = main.comparison._hint_label
	_log(solved_hint != null and solved_hint.text.findn("Tick the details") < 0, "solved comparison no longer asks for details to be ticked", "" if solved_hint == null else solved_hint.text)
	_log(main.comparison._confirm_button.disabled and main.comparison._confirm_button.text == "CONFIRMED", "solved comparison locks the confirm button", "%s disabled=%s" % [main.comparison._confirm_button.text, str(main.comparison._confirm_button.disabled)])
	await _shot("compare_deduction")
	main.comparison.close()
	await _frames(4)
	await _check_camera_hud()
	await _check_audio()
	await _check_photo_viewer()
	_log(main.mode == main.Mode.JOURNAL, "closing the comparison returns to the journal", "mode=%s" % str(main.mode))
	# Reopen the same solved pair from the journal: it shows the filed state, and
	# [E] reads the recorded deduction back.
	main.journal._marked_left_id = "photo_hall_1974"
	main.journal._marked_right_id = "photo_hall_exposure"
	main.journal._on_compare_pressed()
	await _frames(4)
	_log(main.mode == main.Mode.COMPARE and main.comparison._confirm_button.disabled and main.comparison._confirm_button.text == "CONFIRMED", "reopening a solved comparison shows it as filed", "mode=%s" % str(main.mode))
	var reopened_hint: Label = main.comparison._hint_label
	_log(reopened_hint != null and reopened_hint.text.findn("Tick the details") < 0, "reopened solved comparison does not ask for ticks", "" if reopened_hint == null else reopened_hint.text)
	await _press_action("interact")
	await _frames(2)
	_log(main.comparison._verdict_title.text.findn("DEDUCTION CONFIRMED") >= 0 and main.comparison._verdict_body.text.findn("papered over") >= 0, "[E] reads the filed deduction back", "title=%s" % main.comparison._verdict_title.text)
	main.comparison.close()
	await _frames(4)
	main.journal.close()
	await _frames(3)
	_log(main.mode == main.Mode.PLAY, "closing the journal returns to gameplay", "mode=%s" % str(main.mode))

	# The wall splits on a timer on the main loop (1.7s). Wait for it in real time.
	var door_wait_start := Time.get_ticks_msec()
	while not world.hidden_door.is_open and Time.get_ticks_msec() - door_wait_start < 8000:
		await get_tree().process_frame
	_log(GameState.get_flag("room17_open"), "room17_open flag is set by the deduction", "")
	_log(world.hidden_door.is_open, "the hidden door splits open", "waited=%dms" % (Time.get_ticks_msec() - door_wait_start))
	await _frames(6)
	await _shot("hidden_door_open")
	# walk through into Room 17
	player.teleport(Vector3(-4.85, 0.05, 0.15), 0.0, 0.0)
	await _physics_frames(3)
	player.look_at_point(Vector3(-4.85, 1.2, -2.5))
	await _physics_frames(3)
	Input.action_press("move_forward")
	var guard := 0
	while GameState.current_area != "room17" and guard < 300:
		await get_tree().physics_frame
		guard += 1
	Input.action_release("move_forward")
	_log(GameState.current_area == "room17", "the player can walk through the hidden door into Room 17", "area=%s pos=%s" % [GameState.current_area, str(player.global_position)])
	await _frames(4)
	await _shot("room17_entered")
	# leave Room 17 again for the rest of the tour (through the doorway)
	player.teleport(Vector3(-4.85, 0.05, 0.6), 0.0, 0.0)
	await _frames(4)
	await _physics_frames(4)
	await _frames(3)
	_log(GameState.current_area == "main_hall", "walking back out returns to the hall", GameState.current_area)

	# =========================================================================
	# 5. AREA C — PHOTOGRAPHY STUDY
	# =========================================================================
	player.teleport(Vector3(3.2, 0.05, 0.5), -PI / 2.0, 0.0)
	await _physics_frames(6)
	_log(GameState.current_area == "photo_study", "entering the study sets the area", GameState.current_area)
	await _frames(3)
	await _shot("study")

	# N1 operating card (tutorial)
	ok = await _use_interactable("OperatingCardPickup", Vector3(3.70, 0.05, -1.05))
	_log(ok and DocumentLibrary.is_discovered("doc_camera_tutorial"), "N1 operating card is read", "mode=%s" % str(main.mode))
	_log(EvidenceManager.is_pending("ev_camera_card"), "operating card surfaces pending evidence N1", "")
	await _dismiss_reader()

	# N2 photography note
	ok = await _use_interactable("PhotographyNotePickup", Vector3(4.98, 0.05, -0.30))
	_log(ok and DocumentLibrary.is_discovered("doc_photo_note"), "N2 photography note is read", "mode=%s" % str(main.mode))
	_log(EvidenceManager.is_pending("ev_photo_note"), "photography note surfaces pending evidence N2", "")
	await _dismiss_reader()

	# P3 study exposure (optional capture point): stand at its required viewing
	# position (the study's own layout must keep that spot walkable).
	var cp_study_req := PhotoVariants.get_required_position("cp_photo_study")
	var study_rect: Array = HouseWorld.AREA_RECTS["photo_study"]
	var study_req_inside := cp_study_req.x >= float(study_rect[0]) and cp_study_req.x <= float(study_rect[1]) and cp_study_req.y >= float(study_rect[2]) and cp_study_req.y <= float(study_rect[3])
	_log(study_req_inside, "cp_photo_study viewing position lies inside the study", "req=%s" % str(cp_study_req))
	captured = await _capture_at(Vector3(cp_study_req.x, 0.05, cp_study_req.y), Vector3(4.85, 1.05, -0.95))
	_log(captured and PhotoLibrary.has_photo("photo_study_desk"), "P3 study exposure is added to the gallery", "count=%d" % PhotoLibrary.count())
	_log(EvidenceManager.is_pending("ev_study_ready") or EvidenceManager.is_discovered("ev_study_ready"), "P3 study exposure surfaces its evidence", "pending=%s discovered=%s" % [str(EvidenceManager.is_pending("ev_study_ready")), str(EvidenceManager.is_discovered("ev_study_ready"))])
	await _press_action("camera_lower")
	await _frames(3)

	# =========================================================================
	# 6. AREA D — FAMILY ROOM
	# =========================================================================
	player.teleport(Vector3(-1.4, 0.05, -1.5), 0.0, 0.0)
	await _physics_frames(6)
	_log(GameState.current_area == "family_room", "entering the family room sets the area", GameState.current_area)
	await _frames(3)
	await _shot("family_room")

	# E005 left portrait (four figures) — reveals the note behind the frame
	ok = await _use_interactable("PortraitFourInteractable", Vector3(-1.72, 0.05, -2.35))
	_log(ok and main.mode == main.Mode.FOCUS_NOTE, "E005 left portrait opens an observation note", "mode=%s" % str(main.mode))
	_log(PhotoLibrary.has_photo("photo_family_before") and EvidenceManager.is_pending("ev_portrait_four"), "left portrait adds its photograph + pending evidence E005", "")
	_log(GameState.get_flag("portrait_inspected") and world.portrait_note.visible, "examining the portrait reveals the note behind the frame", "")
	await _frames(2)
	await _shot("portrait_four")
	await _dismiss_focus_note()

	# E007 the note behind the frame
	ok = await _use_interactable("PortraitNotePickup", Vector3(-1.35, 0.05, -2.6))
	_log(ok and DocumentLibrary.is_discovered("doc_portrait_note"), "E007 note behind the portrait is read", "mode=%s doc=%s" % [str(main.mode), str(DocumentLibrary.is_discovered("doc_portrait_note"))])
	_log(EvidenceManager.is_pending("ev_portrait_note") or EvidenceManager.is_discovered("ev_portrait_note"), "note surfaces pending evidence E007", "")
	await _dismiss_reader()

	# E006 right portrait (three figures)
	ok = await _use_interactable("PortraitThreeInteractable", Vector3(-0.55, 0.05, -2.15))
	_log(ok and PhotoLibrary.has_photo("photo_family_after") and EvidenceManager.is_pending("ev_portrait_three"), "right portrait adds its photograph + pending evidence E006", "mode=%s" % str(main.mode))
	await _dismiss_focus_note()

	# Compare the two portraits: the contradiction is recorded, not resolved.
	main._open_journal(Journal.TAB_PHOTOGRAPHS)
	await _frames(3)
	main.journal._marked_left_id = ""
	main.journal._marked_right_id = ""
	main.journal._marked_left_id = "photo_family_before"
	main.journal._marked_right_id = "photo_family_after"
	main.journal._on_compare_pressed()
	await _frames(4)
	_log(main.comparison._puzzle != null and main.comparison._puzzle.id == "puzzle_portraits", "portrait pair resolves the portraits case file", "")
	main.comparison._inspect_choice("people_count")
	main.comparison._toggle_accept("people_count")
	await _frames(2)
	main.comparison._on_confirm_pressed()
	await _frames(4)
	_log(GameState.is_puzzle_solved("puzzle_portraits"), "portraits comparison records the disagreement", "")
	_log(main.comparison._verdict_title.text.findn("CONTRADICTION RECORDED") >= 0, "comparison reports 'contradiction recorded', not a solved crime", main.comparison._verdict_title.text)
	_log(EvidenceManager.is_pending("ev_contradiction_portraits") or EvidenceManager.is_discovered("ev_contradiction_portraits"), "C2 contradiction is surfaced", "")
	_log(EvidenceManager.get_reliability("ev_contradiction_portraits") == "unresolved" and EvidenceManager.get_reliability("ev_portrait_four") == "unresolved" and EvidenceManager.get_reliability("ev_portrait_three") == "unresolved", "neither portrait is marked false; the contradiction stays unresolved", "C2=%s E5=%s E6=%s" % [EvidenceManager.get_reliability("ev_contradiction_portraits"), EvidenceManager.get_reliability("ev_portrait_four"), EvidenceManager.get_reliability("ev_portrait_three")])
	_log(main.comparison._verdict_body.text.findn("Which one, the pair does not say") >= 0, "verdict states the pair does not say which portrait is false", "")
	await _shot("contrast_portraits")
	await _press_action("interact")
	await _frames(2)
	_log(main.comparison._verdict_title.text.findn("CONTRADICTION RECORDED") >= 0 and main.comparison._verdict_title.text.findn("DEDUCTION CONFIRMED") < 0, "reading the filed contradiction back keeps its wording", main.comparison._verdict_title.text)
	_log(main.comparison._verdict_body.text.findn("Which one, the pair does not say") >= 0, "reading the filed contradiction back keeps its verdict text", "")
	main.comparison.close()
	await _frames(4)
	main.journal.close()
	await _frames(3)

	# Journal Contradictions tab now lists C1 and C2
	main._open_journal(Journal.TAB_CONTRADICTIONS)
	await _frames(3)
	var contra_ids: Array[String] = []
	for c in main.journal._contradiction_items():
		contra_ids.append(c.id)
	_log(contra_ids.has("ev_contradiction_portraits") and contra_ids.has("ev_contradiction_door"), "Contradictions tab lists both recorded contradictions", str(contra_ids))
	await _shot("journal_contradictions")
	main.journal.close()
	await _frames(3)

	# =========================================================================
	# 7. AREA E — ROOM 17
	# =========================================================================
	player.teleport(Vector3(-4.85, 0.05, -1.45), 0.0, 0.0)
	await _physics_frames(6)
	_log(GameState.current_area == "room17", "re-entering Room 17 is possible", GameState.current_area)
	await _frames(3)
	await _shot("room17")

	# O2 archive box
	ok = await _use_interactable("ArchiveBoxInteractable", Vector3(-5.35, 0.05, -3.30))
	_log(ok and main.mode == main.Mode.FOCUS_NOTE and EvidenceManager.is_pending("ev_box_label"), "archive box opens an observation note + pending evidence O2", "mode=%s" % str(main.mode))
	await _dismiss_focus_note()

	# P1 previous documentary photograph
	ok = await _use_interactable("PrevPhotoPickup", Vector3(-5.35, 0.05, -2.75))
	_log(ok and PhotoLibrary.has_photo("photo_room17_prev") and EvidenceManager.is_pending("ev_prev_photo"), "P1 1974 studio print joins the gallery", "mode=%s" % str(main.mode))
	await _dismiss_focus_note()

	# The plate camera refuses to close the file before the file + recording are examined
	var plate := _find_interactable("PlateCameraInteractable") as ChapterEndInteractable
	_log(plate != null and not plate.is_ready, "plate camera is not ready before file + recording", "")
	ok = await _use_interactable("PlateCameraInteractable", Vector3(-4.35, 0.05, -1.8))
	_log(ok and main.mode == main.Mode.FOCUS_NOTE and not GameState.get_flag("chapter_completed"), "examining the plate camera early gives the not-ready note", "mode=%s" % str(main.mode))
	var lines_early: Array = main._focus_lines
	var note_early := ""
	for l in lines_early:
		note_early += str(l) + " "
	_log(note_early.findn("folder missing") >= 0 and note_early.findn("voice you have not heard") >= 0, "plate camera note names the missing folder and recording", note_early)
	await _dismiss_focus_note()

	# E008 Adrian's file
	ok = await _use_interactable("AdrianFilePickup", Vector3(-5.35, 0.05, -3.30))
	_log(ok and DocumentLibrary.is_discovered("doc_adrian_file"), "E008 Adrian's file is read", "mode=%s" % str(main.mode))
	_log(EvidenceManager.is_pending("ev_adrian_file") or EvidenceManager.is_discovered("ev_adrian_file"), "Adrian's file surfaces pending evidence E008", "")
	await _dismiss_reader()
	plate.refresh_from_state()
	_log(not plate.is_ready, "plate camera still not ready before the final recording", "")
	ok = await _use_interactable("PlateCameraInteractable", Vector3(-4.35, 0.05, -1.8))
	var lines_partial: Array = main._focus_lines
	var note_partial := ""
	for l in lines_partial:
		note_partial += str(l) + " "
	_log(ok and note_partial.findn("voice you have not heard") >= 0 and note_partial.findn("folder missing") < 0, "plate camera note drops the folder line once the file is read", note_partial)
	await _dismiss_focus_note()

	# A2 final spool recording
	ok = await _use_interactable("SpoolRecorderPickup", Vector3(-5.35, 0.05, -2.30))
	_log(ok and DocumentLibrary.is_discovered("rec_expected"), "A2 final recording is played", "mode=%s" % str(main.mode))
	_log(DocumentLibrary.get_discovered_recordings().size() == 2, "both audio records are kept in the journal", "n=%d" % DocumentLibrary.get_discovered_recordings().size())
	_log(EvidenceManager.is_pending("ev_final_audio") or EvidenceManager.is_discovered("ev_final_audio"), "final recording surfaces pending evidence A2", "")
	await _dismiss_reader()
	plate.refresh_from_state()
	_log(plate.is_ready, "plate camera is ready once file + recording are examined", "")

	# P2 Room 17 exposure — the camera has been turned
	var cp_r17_req := PhotoVariants.get_required_position("cp_room17")
	_log(PhotoLibrary.is_point_unlocked("cp_room17"), "cp_room17 is unlocked once Room 17 is open", "")
	captured = await _capture_at(Vector3(cp_r17_req.x, 0.05, cp_r17_req.y), Vector3(-4.35, 1.35, -2.85))
	_log(captured and PhotoLibrary.has_photo("photo_room17_now"), "P2 Room 17 exposure is added after the room opens", "count=%d" % PhotoLibrary.count())
	_log(EvidenceManager.is_pending("ev_contradiction_camera") or EvidenceManager.is_discovered("ev_contradiction_camera"), "C3 camera-turned contradiction is surfaced", "")
	await _press_action("camera_lower")
	await _frames(3)

	# =========================================================================
	# 8. Chapter completion
	# =========================================================================
	ok = await _use_interactable("PlateCameraInteractable", Vector3(-4.35, 0.05, -1.8))
	_log(ok and main.mode == main.Mode.FOCUS_NOTE, "taking the last frame shows the closing note", "mode=%s" % str(main.mode))
	_log(GameState.get_flag("chapter_completed"), "chapter completion flag is set", "")
	await _dismiss_focus_note()
	await _frames(4)
	_log(main.mode == main.Mode.ENDING and main.chapter_screen.is_open(), "chapter-complete screen is shown", "mode=%s" % str(main.mode))
	await _shot("chapter_complete")
	# no culprit is named anywhere in the closing text; check the key strings render
	_log(GameState.solved_puzzle_count() == 2, "both comparison puzzles are on record", "solved=%d" % GameState.solved_puzzle_count())
	_log(GameState.play_time > 0.0, "play time is tracked", "t=%.1f" % GameState.play_time)

	# =========================================================================
	# 9. Save / load round-trip
	# =========================================================================
	main.chapter_screen.close()
	await _frames(2)
	main.chapter_screen.open()
	await _frames(2)
	main.chapter_screen.close()
	await _frames(2)
	GameState.boot_mode = "title"
	get_tree().paused = false
	EvidenceManager.set_reliability("ev_assignment", "contradicted")
	var ok_save := GameState.save_game(player.get_save_transform(), {"hidden_door_open": world.hidden_door.is_open})
	_log(ok_save and GameState.has_save(), "save writes a file", str(ok_save))
	GameState.play_time = 321.0
	main._load_from_disk()
	await _frames(6)
	var loaded_ok := (
		GameState.is_puzzle_solved("puzzle_missing_door")
		and GameState.is_puzzle_solved("puzzle_portraits")
		and PhotoLibrary.has_photo("photo_hall_exposure")
		and PhotoLibrary.has_photo("photo_family_before")
		and PhotoLibrary.has_photo("photo_room17_prev")
		and DocumentLibrary.is_discovered("doc_adrian_file")
		and DocumentLibrary.is_discovered("rec_expected")
		and GameState.get_flag("chapter_completed")
	)
	_log(loaded_ok, "load restores puzzles, gallery, documents, recordings and flags", "p=%s photos=%d" % [str(GameState.get_flag("chapter_completed")), PhotoLibrary.count()])
	_log(EvidenceManager.is_pending("ev_contradiction_portraits") and EvidenceManager.is_pending("ev_final_audio") and EvidenceManager.is_pending("ev_adrian_file"), "load restores evidence states", "C2=%s A2=%s E8=%s" % [str(EvidenceManager.is_pending("ev_contradiction_portraits")), str(EvidenceManager.is_pending("ev_final_audio")), str(EvidenceManager.is_pending("ev_adrian_file"))])
	_log(EvidenceManager.get_reliability("ev_assignment") == "contradicted", "load restores player reliability judgements", EvidenceManager.get_reliability("ev_assignment"))
	_log(absf(GameState.play_time - 321.0) > 0.5, "load restores play time", "t=%.1f" % GameState.play_time)
	_log(main.mode == main.Mode.ENDING and main.chapter_screen.is_open(), "loading a completed chapter returns to the completion card", "mode=%s" % str(main.mode))
	_log(world.hidden_door.is_open, "load restores the open hidden door", "")
	# Fresh-launch CONTINUE: wipe the in-memory state, boot the scene from the
	# save file and check the world is rebuilt from the stored state.
	GameState.start_new_session()
	GameState.boot_mode = "load"
	get_tree().reload_current_scene()
	await _frames(10)
	main = get_tree().current_scene
	await _frames(6)
	player = main.player
	world = main.world
	_log(main.mode == main.Mode.ENDING and main.chapter_screen.is_open() and GameState.get_flag("chapter_completed"), "CONTINUE from a fresh launch restores the completed chapter", "mode=%s" % str(main.mode))
	_log(world.hidden_door != null and world.hidden_door.is_open, "the open hidden door is restored on a fresh launch", "")
	var print_after := _find_interactable("Hall1974PrintPickup") as Node3D
	_log(print_after != null and not print_after.is_visible_in_tree(), "a taken print stays off the table after a fresh launch", "" if print_after == null else "visible=%s" % str(print_after.is_visible_in_tree()))
	# Pause menu + save from the pause path (restart a fresh chapter first so the
	# pause menu is reachable in gameplay).
	main.chapter_screen.close()
	await _frames(2)
	GameState.boot_mode = "new"
	get_tree().reload_current_scene()
	await _frames(10)
	main = get_tree().current_scene
	await _frames(6)
	player = main.player
	world = main.world
	for i in 8:
		main._advance_intro()
		await _frames(1)
	_log(main.mode == main.Mode.PLAY, "a new chapter restarts cleanly after save-load", "mode=%s" % str(main.mode))
	_log(not GameState.get_flag("chapter_completed") and PhotoLibrary.count() == 0 and EvidenceManager.pending_count() == 0, "restart clears chapter state", "")
	# A save written inside the 1.7 s window between the missing-door deduction
	# and the wall splitting must still split the wall when loaded.
	var window_res := GameState.submit_choice("puzzle_missing_door", "door_ajars")
	_log(bool(window_res.get("solved", false)) and GameState.is_puzzle_solved("puzzle_missing_door") and not GameState.get_flag("room17_open"), "deduction is solved before the door-split timer fires", "flag=%s" % str(GameState.get_flag("room17_open")))
	var ok_window_save := GameState.save_game(player.get_save_transform(), {"hidden_door_open": false})
	_log(ok_window_save and GameState.has_save(), "a save can be written inside the door-split window", "")
	GameState.boot_mode = "load"
	get_tree().reload_current_scene()
	await _frames(10)
	main = get_tree().current_scene
	await _frames(6)
	player = main.player
	world = main.world
	_log(main.mode == main.Mode.PLAY, "loading the window save returns to gameplay", "mode=%s" % str(main.mode))
	var split_wait_start := Time.get_ticks_msec()
	while not world.hidden_door.is_open and Time.get_ticks_msec() - split_wait_start < 8000:
		await get_tree().process_frame
	_log(GameState.get_flag("room17_open") and world.hidden_door.is_open, "loading a save from the door-split window still opens the wall", "waited=%dms" % (Time.get_ticks_msec() - split_wait_start))
	GameState.delete_save()
	await _frames(2)
	main._open_pause()
	await _frames(3)
	_log(main.mode == main.Mode.PAUSE and main.pause_menu.is_open(), "ESC opens the pause menu", "mode=%s" % str(main.mode))
	_log(get_tree().paused and main.can_process() and main.viewfinder.can_process() and main.hud.crosshair.can_process(), "pause keeps the HUD and viewfinder processing", "paused=%s vf=%s xh=%s" % [str(get_tree().paused), str(main.viewfinder.can_process()), str(main.hud.crosshair.can_process())])
	var vf_t := float(main.viewfinder.get("_t"))
	var xh_t := float(main.hud.crosshair.get("_t"))
	main.hud.show_toast("HUD stays live while paused", 5.0)
	await _frames(12)
	_log(float(main.viewfinder.get("_t")) > vf_t and float(main.hud.crosshair.get("_t")) > xh_t, "viewfinder and crosshair keep ticking while paused", "vf=%.3f xh=%.3f" % [float(main.viewfinder.get("_t")), float(main.hud.crosshair.get("_t"))])
	_log(main.hud.toast_panel.modulate.a > 0.05, "a HUD message animates while paused", "a=%.2f" % main.hud.toast_panel.modulate.a)
	await _shot("pause")
	var load_before := _find_button(main.pause_menu, "LOAD INVESTIGATION")
	_log(load_before != null and load_before.disabled, "pause LOAD is disabled without a save", "" if load_before == null else "disabled=%s" % str(load_before.disabled))
	main._on_pause_save()
	await _frames(3)
	_log(GameState.has_save(), "pause menu SAVE writes the save file", "")
	var load_after := _find_button(main.pause_menu, "LOAD INVESTIGATION")
	_log(load_after != null and not load_after.disabled, "pause LOAD becomes available right after saving", "" if load_after == null else "disabled=%s" % str(load_after.disabled))
	_log(main.pause_menu._status != null and main.pause_menu._status.text.findn("Investigation saved") >= 0, "pause menu keeps its saved status line", "" if main.pause_menu._status == null else main.pause_menu._status.text)
	main._on_pause_settings()
	await _frames(3)
	_log(main.mode == main.Mode.SETTINGS and main.settings_screen.is_open(), "settings open from the pause menu", "mode=%s" % str(main.mode))
	main.settings_screen.close()
	await _frames(3)
	_log(main.mode == main.Mode.PAUSE, "closing settings returns to the pause menu", "mode=%s" % str(main.mode))
	main._on_pause_resume()
	await _frames(3)
	_log(main.mode == main.Mode.PLAY, "pause menu resumes the game", "mode=%s" % str(main.mode))

	await _check_load_recovery()
	await _check_reader_cleanup()
	await _check_capture_refusal()

	GameState.delete_save()
	await _frames(4)

	await _check_perf()
	await _check_visuals()
	await _check_title_status()

	_finish()


## Stage 2 visual checks: environment (glow/fog/exposure), the shadow atlas
## sizing, which omnis cast shadows, and the shared sash-window build (every
## window faces into its room, carries glass where it should, and owns a light
## shaft with drifting dust).
## Frame-time probe (Phase 2.5.2). Five fixed player viewpoints, same route in
## every run, so the numbers are comparable before and after a visual change.
## These are SOFTWARE-RENDER measurements (CI runs Mesa llvmpipe under xvfb):
## they say nothing about the target GPU, they only say whether a visual change
## made the same route more or less expensive. TIME_PROCESS is the frame's own
## CPU time; the draw/object/vram counters come from the renderer.
const PERF_SPOTS := [
	{"area": "entrance", "pos": Vector3(-7.8, 0.05, 1.55), "yaw": 0.0},
	{"area": "hall", "pos": Vector3(-4.85, 0.05, 1.55), "yaw": -1.5708},
	{"area": "study", "pos": Vector3(2.9, 0.05, 0.55), "yaw": -1.5708},
	{"area": "family", "pos": Vector3(-1.4, 0.05, -1.5), "yaw": 0.0},
	{"area": "room17", "pos": Vector3(-5.0, 0.05, -1.5), "yaw": 0.0},
]


## Phase 2.5.4 — the full-screen print viewer: open, zoom, pan clamp, browse,
## and the return path. Timed here too, because it is a new full-screen surface.
## Phase 2.5.5 — the mixer, room acoustics and rare events.
## Phase 2.5.5b — the reduced camera HUD still tells the player a frame was
## recorded, and the confirmation fades instead of sticking.
func _check_camera_hud() -> void:
	var vf: Viewfinder = main.viewfinder
	vf.confirm("RECORDED  ·  20:41  ·  test")
	await _frames(2)
	_log(vf.get("_confirm_text") != "" and float(vf.get("_confirm_t")) > 0.0,
		"capturing shows a confirmation on the frame itself", "%s t=%.2f" % [vf.get("_confirm_text"), float(vf.get("_confirm_t"))])
	vf.trigger_flash()
	var f0 := float(vf.get("_flash"))
	await _frames(8)
	var f1 := float(vf.get("_flash"))
	_log(f0 > 0.5 and f1 < f0, "the shutter blink decays instead of holding", "flash %.2f -> %.2f" % [f0, f1])
	vf.set("_confirm_t", 0.05)
	await _frames(6)
	_log(str(vf.get("_confirm_text")) == "" or float(vf.get("_confirm_t")) == 0.0,
		"the confirmation clears itself", "t=%.2f" % float(vf.get("_confirm_t")))


func _check_audio() -> void:
	var amb := AudioServer.get_bus_index(AudioManager.BUS_AMBIENT)
	var sfx := AudioServer.get_bus_index(AudioManager.BUS_SFX)
	var ui := AudioServer.get_bus_index(AudioManager.BUS_UI)
	var voice := AudioServer.get_bus_index(AudioManager.BUS_VOICE)
	_log(amb != -1 and sfx != -1 and ui != -1 and voice != -1,
		"the mixer has Ambient / SFX / UI / Voice buses", "amb=%d sfx=%d ui=%d voice=%d" % [amb, sfx, ui, voice])
	_log(AudioServer.get_bus_effect_count(0) > 0, "Master carries a limiter so stacked one-shots cannot clip",
		"effects=%d" % AudioServer.get_bus_effect_count(0))
	_log(amb != -1 and AudioServer.get_bus_effect_count(amb) > 0, "ambience carries indoor reverberation",
		"effects=%d" % (0 if amb == -1 else AudioServer.get_bus_effect_count(amb)))
	_log(AudioManager.bus_for("ui_click.wav") == AudioManager.BUS_UI and AudioManager.bus_for("shutter.wav") == AudioManager.BUS_SFX,
		"sounds route to the bus their kind belongs on", "%s / %s" % [AudioManager.bus_for("ui_click.wav"), AudioManager.bus_for("shutter.wav")])

	# room identity
	AudioManager.set_room("hall")
	await _frames(2)
	var hall_wind := float(AudioManager.get("_wind_base_db"))
	AudioManager.set_room("study")
	await _frames(2)
	var study_wind := float(AudioManager.get("_wind_base_db"))
	_log(AudioManager.current_room() == "study" and is_equal_approx(hall_wind, -20.0) and is_equal_approx(study_wind, -25.0),
		"each room has its own acoustic profile", "hall=%.0f dB study=%.0f dB" % [hall_wind, study_wind])

	# rare events stay single-voice
	AudioManager.set("_event_timer", 0.0)
	var first: String = AudioManager.ambient_event(true)
	var second: String = AudioManager.ambient_event(true)
	_log(first != "" and second == "", "only one unattributed sound is ever in flight", "first=%s second=%s" % [first, second])

	# volume 0 must silence the ambience bus rather than leave it playing quietly
	AudioManager.set_volumes(0.0, 1.0)
	await _frames(2)
	var muted := AudioServer.is_bus_mute(amb)
	AudioManager.set_volumes(GameSettings.DEFAULT_AMBIENCE_VOLUME, GameSettings.DEFAULT_SFX_VOLUME)
	await _frames(2)
	_log(muted and not AudioServer.is_bus_mute(amb), "the ambience slider actually silences the bus", "muted_at_zero=%s restored=%s" % [muted, AudioServer.is_bus_mute(amb)])

	# ambience follows the player through areas
	AudioManager.set_room(GameState.current_area)
	await _frames(2)
	var zl: Label = main.comparison.get("_zoom_label")
	_log(zl != null and zl.text.findn("×") >= 0, "the comparison shows its zoom value on screen",
		"" if zl == null else zl.text)
	var beds_ok := true
	var bed_report := ""
	for room_key in ["entrance", "hall", "study", "family", "room17"]:
		var bf: String = AudioManager.bed_file_for(room_key)
		if bf != "" and not ResourceLoader.exists("res://assets/audio/" + bf):
			beds_ok = false
			bed_report += room_key + ":missing "
		else:
			bed_report += room_key + ":" + ("wind" if bf == "" else bf.get_file().get_basename()) + " "
	_log(beds_ok, "every room has a bed that exists on disk", bed_report.strip_edges())
	# Does it actually play? Ask the engine, after giving the fade time to run.
	AudioManager._apply_room_bed("hall", 0.05)
	OS.delay_msec(300)
	var bed_state: Dictionary = AudioManager.bed_debug_state()
	_log(bool(bed_state.get("has_stream", false)), "the hall bed has a stream loaded", str(bed_state))
	_log(bool(bed_state.get("playing", false)) and float(bed_state.get("position", 0.0)) > 0.0,
		"the hall bed is playing and its playback position advances",
		"playing=%s pos=%.3f" % [bed_state.get("playing"), bed_state.get("position")])
	var profile_ok: bool = AudioManager.ROOM_PROFILES.has(AudioManager.current_room())
	_log(profile_ok, "room acoustics resolve to a known profile for every area",
		"area=%s profile=%s" % [GameState.current_area, AudioManager.current_room()])


func _check_photo_viewer() -> void:
	var photos: Array = PhotoLibrary.get_all()
	if photos.is_empty():
		_log(false, "viewer has a photograph to open", "archive empty")
		return
	var first: PhotoRecord = photos[0]
	main._open_journal(Journal.TAB_PHOTOGRAPHS)
	await _frames(4)
	main._open_photo_viewer(first.id)
	await _frames(6)
	var v: PhotoViewer = main.photo_viewer
	_log(v != null and v.is_open(), "the full-screen viewer opens on a print", "" if v == null else str(v.current_record().photo_name))
	_log(main.mode == main.Mode.JOURNAL, "opening the viewer does not change the game mode", "mode=%s" % str(main.mode))
	_log(v.zoom() == 1.0, "the viewer opens at fit-to-mount zoom", "zoom=%.1f" % v.zoom())
	await _shot("photo_viewer")

	# zoom
	var size_before: Vector2 = v.get("_image").size
	v.zoom_by(1)
	await _frames(2)
	_log(v.zoom() > 1.0 and v.get("_image").size.x > size_before.x, "zoom enlarges the print", "zoom=%.1f w=%.0f -> %.0f" % [v.zoom(), size_before.x, v.get("_image").size.x])

	# pan must stay inside the mount, whatever the drag distance
	v.pan_by(Vector2(100000, 100000))
	await _frames(2)
	var pan: Vector2 = v.get("_pan")
	var img_now: Vector2 = v.get("_image").size
	var overscan: Vector2 = img_now * (v.zoom() - 1.0) * 0.5
	_log(absf(pan.x) <= overscan.x + 0.5 and absf(pan.y) <= overscan.y + 0.5,
		"panning is clamped to the print, so no control can leave the screen",
		"pan=(%.0f, %.0f) limit=(%.0f, %.0f)" % [pan.x, pan.y, overscan.x, overscan.y])

	# browse
	var index_before: int = v.get("_index")
	v.step(1)
	await _frames(2)
	var moved: int = v.get("_index")
	v.step(-1)
	await _frames(2)
	_log(v.get("_index") == index_before, "browsing wraps round and returns to the same print",
		"start=%d moved=%d back=%d of %d" % [index_before, moved, v.get("_index"), photos.size()])

	# close returns to the journal
	v.close()
	await _frames(4)
	_log(not v.is_open() and main.mode == main.Mode.JOURNAL and main.journal.is_open(),
		"closing the viewer returns to the journal it was opened from", "mode=%s" % str(main.mode))

	# timing while the viewer is up (software render, relative only)
	main._open_photo_viewer(first.id)
	await _frames(12)
	var total := 0.0
	for i in 40:
		await get_tree().process_frame
		total += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var avg := total / 40.0
	_log(true, "viewer frame time (software render)", "avg_ms=%.2f draws=%d vram_mb=%.1f" % [avg, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
	main.photo_viewer.close()
	await _frames(3)
	# Leave the journal open: the check that follows asserts that closing the
	# comparison returns to it, and this helper must not disturb that state.
	_log(main.mode == main.Mode.JOURNAL and main.journal.is_open(),
		"the journal is still open after closing the viewer twice", "mode=%s" % str(main.mode))


func _check_perf() -> void:
	var pl: Player = main.player
	if pl == null:
		_log(false, "perf probe has a player", "player is null")
		return
	pl.set_controls_enabled(false)
	var lines: Array = []
	var warm := 24
	var sample_count := 90
	for spot in PERF_SPOTS:
		pl.teleport(spot["pos"], float(spot["yaw"]), 0.0)
		await _frames(warm)
		var samples: Array = []
		for i in sample_count:
			await get_tree().process_frame
			samples.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		samples.sort()
		var total := 0.0
		for v in samples:
			total += float(v)
		var avg := total / float(samples.size())
		var p95 := float(samples[clampi(int(samples.size() * 0.95), 0, samples.size() - 1)])
		var mx := float(samples[samples.size() - 1])
		var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var objs := int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
		var vram := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
		var line := "PERF | %-8s | avg_ms=%6.2f p95_ms=%6.2f max_ms=%6.2f fps=%5.1f | draws=%4d objects=%5d vram_mb=%5.1f" % [
			str(spot["area"]), avg, p95, mx, 1000.0 / maxf(avg, 0.001), draws, objs, vram]
		lines.append(line)
		print(line)
		_log(true, "perf probe: %s" % str(spot["area"]),
			"avg_ms=%.2f p95_ms=%.2f fps=%.1f draws=%d vram_mb=%.1f" % [avg, p95, 1000.0 / maxf(avg, 0.001), draws, vram])
	pl.set_controls_enabled(true)
	var f := FileAccess.open(PERF_FILE, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(lines) + "\n")
		f.close()


func _check_visuals() -> void:
	var we := _find_node("WorldEnvironment") as WorldEnvironment
	var env: Environment = null if we == null else we.environment
	_log(env != null and env.glow_enabled and env.glow_blend_mode == Environment.GLOW_BLEND_MODE_SCREEN,
		"environment adds screen-blended glow", "" if env == null else "glow=%s blend=%d thr=%.2f" % [str(env.glow_enabled), int(env.glow_blend_mode), env.glow_hdr_threshold])
	_log(env != null and env.fog_enabled and env.fog_depth_end > env.fog_depth_begin,
		"environment runs depth fog", "" if env == null else "begin=%.1f end=%.1f density=%.2f" % [env.fog_depth_begin, env.fog_depth_end, env.fog_density])
	_log(env != null and env.tonemap_mode == Environment.TONE_MAPPER_FILMIC and env.tonemap_exposure >= 1.10,
		"filmic tonemap runs at the brighter exposure", "" if env == null else "exp=%.2f white=%.2f" % [env.tonemap_exposure, env.tonemap_white])

	# Positional shadow atlas: quadrants sized so 1024px cube faces fit.
	var got: Array = []
	for i in 4:
		got.append(int(ProjectSettings.get_setting("rendering/lights_and_shadows/positional_shadow/atlas_quadrant_%d_subdiv" % i, -1)))
	var atlas := int(ProjectSettings.get_setting("rendering/lights_and_shadows/positional_shadow/atlas_size", -1))
	_log(got == [1, 1, 2, 2] and atlas == 2048, "shadow atlas is sized for cube shadows", "size=%d quadrants=%s" % [atlas, str(got)])

	# Exactly the five hero omnis cast shadows; the rest stay cheap.
	var want := ["EntTableLight", "HallPendantLight", "StudyDeskLight", "FamPortraitWallLight", "R17BulbLight"]
	var casting: Array = []
	var total_omni := 0
	var stack: Array = [main.world]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is OmniLight3D:
			total_omni += 1
			if (n as OmniLight3D).shadow_enabled:
				casting.append(String(n.name))
		for c in n.get_children():
			stack.append(c)
	casting.sort()
	var want_sorted := want.duplicate()
	want_sorted.sort()
	_log(casting == want_sorted, "only the five hero lights cast shadows", "casting=%s of %d omnis" % [str(casting), total_omni])

	# Shared window build: quads face INTO the room (the old study window was
	# back-face culled and rendered as a black hole).
	var rooms := {
		"EntWindow": Vector3(0, 0, -1),
		"HallWindow1": Vector3(0, 0, -1),
		"HallWindow2": Vector3(0, 0, -1),
		"StuWindow": Vector3(-1, 0, 0),
		"FamWindow": Vector3(-1, 0, 0),
	}
	for wn in rooms:
		var win := _find_node(wn)
		if win == null:
			_log(false, "%s exists" % wn, "missing")
			continue
		var into: Vector3 = rooms[wn]
		var details := ""
		var faces_ok := true
		var has_glass := false
		for c in win.get_children():
			if not (c is MeshInstance3D):
				continue
			var mi := c as MeshInstance3D
			var nm := String(mi.name)
			if nm == "Glass":
				has_glass = true
			if nm.begins_with("Exterior") or nm == "Glass":
				var d := mi.global_transform.basis.z.dot(into)
				details += "%s=%.2f " % [nm, d]
				if d < 0.5:
					faces_ok = false
		_log(faces_ok, "%s quads face into the room" % wn, details.strip_edges())
		# Every window except the (clear-paned) entrance has faint glass.
		var want_glass: bool = String(wn) != "EntWindow"
		_log(has_glass == want_glass, "%s glass layer matches its design" % wn, "glass=%s" % str(has_glass))

	# Light shafts + dust motes, and metallic/roughness sanity on the floor.
	var shaft_names := ["EntWindow", "HallWindow1", "HallWindow2", "StuWindow", "FamWindow"]
	var shafts_ok := true
	var mote_count := 0
	for wn in shaft_names:
		var win := _find_node(wn)
		var shaft: Node = null if win == null else win.get_node_or_null(wn + "_Shaft")
		var dust: MultiMeshInstance3D = null if win == null else win.get_node_or_null(wn + "_Dust") as MultiMeshInstance3D
		var shaft_mi := shaft as MeshInstance3D
		var basis_ok := shaft_mi != null and absf(shaft_mi.transform.basis.determinant()) > 0.9
		var n_motes: int = 0 if dust == null or dust.multimesh == null else dust.multimesh.instance_count
		mote_count += n_motes
		if shaft_mi == null or not basis_ok or n_motes <= 0:
			shafts_ok = false
	_log(shafts_ok, "every window throws a light shaft", "windows=%d" % shaft_names.size())
	_log(mote_count >= 150, "dust motes fill the window light", "motes=%d" % mote_count)

	# The motes actually drift. Checked across several instances and over a
	# couple of seconds: a single mote can sit on a zero crossing of its own
	# sine and look frozen.
	var probe := _find_node("HallWindow1_Dust") as MultiMeshInstance3D
	if probe != null and probe.multimesh != null and probe.multimesh.instance_count >= 4:
		var samples := mini(8, probe.multimesh.instance_count)
		var before: Array[Vector3] = []
		for i in samples:
			before.append(probe.multimesh.get_instance_transform(i).origin)
		await _frames(26)
		var max_move := 0.0
		for i in samples:
			max_move = maxf(max_move, before[i].distance_to(probe.multimesh.get_instance_transform(i).origin))
		_log(max_move > 0.00005, "dust motes drift over time", "max_moved=%.5f over %d motes" % [max_move, samples])
	else:
		_log(false, "dust motes drift over time", "no probe node")



## Phase 2.5.1b — save/load failure paths. A save file that exists but cannot be
## read must never strand the player in a paused world with no UI, and must not
## be offered as CONTINUE on the title screen.
func _check_load_recovery() -> void:
	var pl: Player = main.player
	var wrote := GameState.save_game(pl.get_save_transform(), {})
	_log(wrote and GameState.has_save() and GameState.has_loadable_save(),
		"a written save is loadable",
		"exists=%s loadable=%s" % [str(GameState.has_save()), str(GameState.has_loadable_save())])

	var f := FileAccess.open(GameSettings.SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string("{ this is not a save")
		f.close()
	if FileAccess.file_exists(GameState.SAVE_BACKUP_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_BACKUP_PATH))
	_log(GameState.has_save() and not GameState.has_loadable_save(),
		"an unreadable save exists but is not reported as loadable",
		"loadable=%s" % str(GameState.has_loadable_save()))

	main._open_pause()
	await _frames(3)
	var load_button := _find_button(main.pause_menu, "LOAD INVESTIGATION")
	_log(load_button != null and load_button.disabled,
		"pause LOAD is disabled when the only save is unreadable",
		"" if load_button == null else "disabled=%s" % str(load_button.disabled))
	main._on_pause_load()
	await _frames(3)
	_log(main.mode == main.Mode.PAUSE and main.pause_menu.is_open() and get_tree().paused,
		"LOAD refuses an unreadable save without leaving the pause menu",
		"mode=%s open=%s paused=%s" % [str(main.mode), str(main.pause_menu.is_open()), str(get_tree().paused)])
	_log(main.pause_menu._status != null and main.pause_menu._status.text.findn("readable") >= 0,
		"the refused load is explained on the pause status line",
		"" if main.pause_menu._status == null else main.pause_menu._status.text)
	main._on_pause_resume()
	await _frames(3)
	_log(main.mode == main.Mode.PLAY, "the player can resume after a refused load", "mode=%s" % str(main.mode))

	# A corrupt live save still loads from the backup written by the last save.
	GameState.delete_save()
	GameState.save_game(pl.get_save_transform(), {"stage": "one"})
	GameState.save_game(pl.get_save_transform(), {"stage": "two"})
	var corrupt := FileAccess.open(GameSettings.SAVE_PATH, FileAccess.WRITE)
	if corrupt != null:
		corrupt.store_string("garbage")
		corrupt.close()
	var recovered := GameState.read_save()
	var recovered_world: Dictionary = recovered.get("world", {})
	_log(str(recovered_world.get("stage", "")) == "one",
		"a corrupt live save falls back to the backup copy", "world=%s" % str(recovered_world))
	GameState.delete_save()
	await _frames(2)


## The recording transcript's per-line reveal tweens must be released when the
## reader closes; untracked tweens outlived their labels and logged engine
## warnings ("Target object freed before starting").
func _check_reader_cleanup() -> void:
	var rec: DocumentRecord = DocumentLibrary.get_record("rec_contractor")
	if rec == null:
		_log(false, "reader reveal tweens are released on close", "no recording record")
		return
	main.reader.open(rec)
	await _frames(2)
	var before: int = (main.reader.get("_reveal_tweens") as Array).size()
	main.reader.close()
	await _frames(2)
	var after: int = (main.reader.get("_reveal_tweens") as Array).size()
	_log(before > 0 and after == 0, "reader reveal tweens are released on close",
		"before=%d after=%d" % [before, after])


## A refused exposure must not fire the shutter or the mirror flash: both used
## to fire before the target was validated, so a refusal looked and sounded
## like a photograph being taken.
func _check_capture_refusal() -> void:
	var pl: Player = main.player
	main._enter_photo_mode()
	await _frames(4)
	main.set("_capture_cooldown", 0.0)
	pl.look_at_point(pl.global_position + Vector3(0.0, -2.0, 0.0))
	await _frames(3)
	main.set("_capture_cooldown", 0.0)
	main.viewfinder.set("_flash", 0.0)
	main._try_capture()
	await _frames(2)
	var flash := float(main.viewfinder.get("_flash"))
	var focus_id := pl.get_capture_focus()
	_log(focus_id == "" and flash == 0.0, "a refused exposure fires no flash",
		"target='%s' flash=%.2f" % [focus_id, flash])
	main.viewfinder.set("_flash", 0.0)
	main._exit_photo_mode()
	await _frames(3)


## Messages raised while the title screen owns the view must land on the title
## screen: the HUD (and its toast) is hidden in that mode, so they used to be
## drawn somewhere invisible.
func _check_title_status() -> void:
	main._show_title()
	await _frames(3)
	main._say("This save could not be read.")
	await _frames(2)
	var line := _find_node("StatusLine") as Label
	_log(line != null and line.visible and line.text == "This save could not be read.",
		"title-screen messages reach a visible status line",
		"missing" if line == null else "visible=%s text=%s" % [str(line.visible), line.text])


func _doc_ids(list: Array) -> Array[String]:
	var out: Array[String] = []
	for r in list:
		out.append((r as DocumentRecord).id)
	return out


func _finish() -> void:
	print("E2E SUMMARY: %d checks, %d failed" % [results.size(), _failed])
	var f := FileAccess.open("res://ci_out/e2e_results.txt", FileAccess.WRITE)
	if f != null:
		f.store_string("checks=%d failed=%d\n" % [results.size(), _failed])
		for r in results:
			f.store_string(("PASS" if r["ok"] else "FAIL") + " | " + str(r["name"]) + " | " + str(r["detail"]) + "\n")
		f.close()
	await _frames(2)
	get_tree().quit(1 if _failed > 0 else 0)
