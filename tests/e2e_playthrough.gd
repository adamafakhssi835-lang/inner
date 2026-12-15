extends Node
## End-to-end playthrough test for THE LAST FRAME (Phase 1).
## Run on the real project scene:
##   godot --path . --rendering-driver opengl3 res://tests/e2e_playthrough.tscn
## (needs a display; in CI it runs under xvfb-run).
##
## It loads the real main scene, walks the player through the complete puzzle
## sequence using the same signals/inputs a human player produces, asserts the
## state transitions, and saves screenshots to res://ci_out/shots/.

const SHOT_DIR := "res://ci_out/shots/"
const IN_GAME_CLOCK_LIMIT := 150.0

var main: Node
var results: Array = []
var shot_index: int = 0
var _clock: float = 0.0
var _frames_waited: int = 0
var _failed: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOT_DIR))
	if not FileAccess.file_exists("res://ci_out/.gdignore"):
		var ig := FileAccess.open("res://ci_out/.gdignore", FileAccess.WRITE)
		if ig != null:
			ig.store_string("")
			ig.close()
	# Watchdog: the test must never hang a CI job. If it is still running after
	# IN_GAME_CLOCK_LIMIT seconds it writes what it has and quits with an error.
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
	await _frames(4)


func _find_interactable(id: String) -> Interactable:
	var stack: Array = [main]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Interactable and n.name == id:
			return n as Interactable
		for c in n.get_children():
			stack.append(c)
	return null


func _aim_point(target: Node3D) -> Vector3:
	# For interactables, aim at the centre of their collision area (the visual
	# prop root may be offset from the area; the crosshair targets the area).
	if target is Interactable:
		for c in target.get_children():
			if c is CollisionShape3D:
				return (c as CollisionShape3D).global_position
	return target.global_position


## Simulates a real player: stand at `stand_pos`, look at `target`, wait for the
## player's own raycast to pick the target, then press E.
func _aim_and_get_focus(stand_pos: Vector3, target: Node3D) -> Interactable:
	var player: Player = main.player
	player.teleport(stand_pos, 0.0, 0.0)
	await _physics_frames(3)
	player.look_at_point(_aim_point(target))
	await _physics_frames(4)
	return player.get_focus()


func _press_interact() -> void:
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	await get_tree().process_frame
	var ev2 := InputEventAction.new()
	ev2.action = "interact"
	ev2.pressed = false
	Input.parse_input_event(ev2)
	await _frames(2)


func _run() -> void:
	print("E2E BEGIN")
	await _frames(10)
	await _load_main()
	var player: Player = main.player
	_log(main.mode == main.Mode.TITLE, "boots to title screen", "mode=%s" % str(main.mode))
	await _frames(3)
	await _shot("title")

	# ---------- Start a new investigation via the title signal
	main.title_screen.new_game_requested.emit()
	await _frames(3)
	_log(main.mode == main.Mode.INTRO, "new game shows intro card", "mode=%s" % str(main.mode))
	await _shot("intro")
	for i in 6:
		main._advance_intro()
		await _frames(1)
	_log(main.mode == main.Mode.PLAY, "intro closes into gameplay", "mode=%s" % str(main.mode))
	await _frames(5)
	await _shot("spawn_view")

	# ---------- Movement + collision
	var start_pos := player.global_position
	Input.action_press("move_forward")
	await _physics_frames(45)
	Input.action_release("move_forward")
	await _physics_frames(4)
	var moved := player.global_position.distance_to(start_pos)
	_log(moved > 0.4, "WASD movement moves the player", "moved=%.2f" % moved)
	# walk into the north wall / desk: must not pass through z < -2.5
	player.teleport(Vector3(1.6, 0.05, -2.2), 0.0, 0.0)
	await _physics_frames(2)
	player.look_at_point(Vector3(1.6, 1.6, -4.0))
	Input.action_press("move_forward")
	await _physics_frames(90)
	Input.action_release("move_forward")
	await _physics_frames(3)
	_log(player.global_position.z > -3.4, "walls / furniture block movement", "z=%.2f" % player.global_position.z)
	# mouse look changes rotation
	var yaw_before := player.rotation.y
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(120, 0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Input.parse_input_event(mm)
	await _frames(2)
	_log(absf(player.rotation.y - yaw_before) > 0.01, "mouse motion rotates the view", "dyaw=%.3f" % (player.rotation.y - yaw_before))

	# ---------- Interaction prompts + flavor
	var desk := _find_interactable("DeskInteractable") as Interactable
	player.teleport(Vector3(0.75, 0.05, -1.25), 0.0, 0.0)
	await _physics_frames(3)
	player.look_at_point(desk.global_position + Vector3(0.69, 0.0, 0.0))
	await _physics_frames(4)
	var focus := player.get_focus()
	_log(focus == desk, "crosshair targets the desk interactable", "%s (aim %s)" % [str(focus), str(_aim_point(desk))])
	await _frames(2)
	_log(main.hud.prompt_panel.visible, "interaction prompt appears", "")
	await _shot("prompt_desk")
	await _press_interact()
	_log(main.mode == main.Mode.FOCUS_NOTE, "E opens the observation note", "mode=%s" % str(main.mode))
	await _frames(4)
	await _shot("focus_note")
	await _press_interact()
	_log(main.mode == main.Mode.PLAY, "E closes the observation note", "mode=%s" % str(main.mode))

	# target nothing: prompt hides
	player.look_at_point(Vector3(0, 3.0, 0.5))
	await _physics_frames(4)
	_log(not main.hud.prompt_panel.visible, "prompt hides with no target", "")

	# ---------- Door is locked
	var door := _find_interactable("StudyDoor") as DoorInteractable
	var dfocus := await _aim_and_get_focus(Vector3(0.0, 0.05, 2.2), door)
	_log(dfocus == door, "crosshair targets the study door", str(dfocus))
	await _press_interact()
	_log(main.mode == main.Mode.FOCUS_NOTE and not GameState.get_flag("door_unlocked"), "locked door explains itself", "mode=%s" % str(main.mode))
	await _frames(2)
	await _shot("door_locked")
	await _press_interact()

	# ---------- Read the notice on the door
	main._close_focus_note(false)
	await _frames(2)
	var notice := _find_interactable("NoticePickup") as ReadableInteractable
	focus = await _aim_and_get_focus(Vector3(0.36, 0.05, 2.2), notice)
	_log(focus == notice, "crosshair targets the pinned notice", str(focus))
	await _press_interact()
	_log(main.mode == main.Mode.READER and main.reader.is_open(), "reading a document opens the reader", "mode=%s" % str(main.mode))
	await _frames(6)
	await _shot("reader_notice")
	await _input_action("interact")
	await _frames(3)
	_log(main.mode == main.Mode.PLAY, "reader closes back to gameplay", "mode=%s" % str(main.mode))
	_log(EvidenceManager.is_pending("ev_notice"), "notice surfaces evidence as NEW", "pending=%s" % str(EvidenceManager.is_pending("ev_notice")))
	_log(DocumentLibrary.is_discovered("doc_notice"), "notice recorded in documents", "")

	# ---------- Pick up the archive print from the desk
	var archive := _find_interactable("ArchivePrintPickup") as ReadableInteractable
	focus = await _aim_and_get_focus(Vector3(-0.55, 0.05, -1.90), archive)
	_log(focus == archive, "crosshair targets the archive print", str(focus))
	await _press_interact()
	_log(PhotoLibrary.has_photo("photo_study_1974"), "archive print enters the gallery", "")
	_log(main.mode == main.Mode.FOCUS_NOTE, "picking up a print shows its note", "mode=%s" % str(main.mode))
	await _frames(4)
	await _shot("archive_print_note")
	await _press_interact()
	_log(EvidenceManager.is_pending("ev_archive_print"), "archive print surfaces evidence", "")
	_log(not archive.is_visible_in_tree() or not archive.can_interact(), "picked-up print leaves the desk", "")

	# ---------- Read the unsigned letter on the desk
	var letter := _find_interactable("LetterPickup") as ReadableInteractable
	focus = await _aim_and_get_focus(Vector3(0.42, 0.05, -1.95), letter)
	_log(focus == letter, "crosshair targets the letter", str(focus))
	await _press_interact()
	_log(main.mode == main.Mode.READER, "letter opens in the reader", "")
	await _frames(4)
	await _shot("reader_letter")
	await _input_action("interact")
	await _frames(3)

	# ---------- Pick up the corridor photo under the window ledge
	var photo := _find_interactable("CorridorPhotoPickup") as ReadableInteractable
	focus = await _aim_and_get_focus(Vector3(-0.42, 0.05, -2.4), photo)
	_log(focus == photo, "crosshair targets the photo under the ledge", str(focus))
	await _press_interact()
	await _frames(2)
	_log(PhotoLibrary.has_photo("photo_family_before"), "corridor photo enters the gallery", "")
	await _press_interact()
	await _frames(2)

	# ---------- Bookshelf items
	player.teleport(Vector3(-1.45, 0.05, 0.9), 0.0, 0.0)
	await _physics_frames(3)
	for pair in [["LedgerPickup", "doc_ledger"], ["SlipPickup", "doc_missing"]]:
		var item := _find_interactable(str(pair[0])) as ReadableInteractable
		focus = await _aim_and_get_focus(Vector3(-1.45, 0.05, item.get_parent().global_position.z + 0.1), item)
		_log(focus == item, "crosshair targets %s" % pair[0], str(focus))
		await _press_interact()
		_log(main.mode == main.Mode.READER, "%s opens in the reader" % pair[0], "mode=%s" % str(main.mode))
		await _frames(2)
		await _input_action("interact")
		await _frames(2)
	var rec := _find_interactable("RecorderPickup") as ReadableInteractable
	focus = await _aim_and_get_focus(Vector3(-1.45, 0.05, -0.27), rec)
	_log(focus == rec, "crosshair targets the wire recorder", str(focus))
	await _press_interact()
	_log(main.mode == main.Mode.READER and DocumentLibrary.is_discovered("rec_reel4"), "recording opens as a transcript", "mode=%s" % str(main.mode))
	# the transcript lines reveal one by one; let the whole reel "play" before the shot
	await _frames(5)
	await get_tree().create_timer(5.0, true, false, true).timeout
	await _shot("reader_recording")
	await _input_action("interact")
	await _frames(2)

	# ---------- Photography mode
	player.teleport(Vector3(0.0, 0.05, 2.2), 0.0, 0.0)
	await _physics_frames(3)
	player.look_at_point(Vector3(0.0, 1.15, -2.3))
	await _physics_frames(2)
	main._enter_photo_mode()
	await _frames(20)
	_log(main.mode == main.Mode.PHOTO and main.viewfinder.active, "F enters photography mode with viewfinder", "mode=%s" % str(main.mode))
	await _physics_frames(3)
	_log(player.get_capture_focus() == "cp_study", "study corner is in the viewfinder", player.get_capture_focus())
	await _shot("viewfinder")
	main._try_capture()
	await _frames(6)
	await _shot("capture_flash")
	_log(PhotoLibrary.has_photo("photo_study_current"), "capture stores the study exposure", "")
	_log(EvidenceManager.is_pending("ev_chair_contradiction"), "contradiction surfaces after the capture", "")
	await _frames(14)

	# capture the other three subjects
	for spec in [
		{"pid": "cp_portrait", "look": Vector3(2.3, 1.66, 0.42), "stand": Vector3(1.0, 0.05, 0.42), "photo": "photo_portrait_4", "shot": "viewfinder_portrait"},
		{"pid": "cp_clock", "look": Vector3(2.3, 1.95, -0.72), "stand": Vector3(1.0, 0.05, -0.72), "photo": "photo_clock", "shot": "viewfinder_clock"},
		{"pid": "cp_window", "look": Vector3(0.0, 1.8, -3.3), "stand": Vector3(0.0, 0.05, -1.2), "photo": "photo_window", "shot": "viewfinder_window"},
	]:
		player.teleport(spec["stand"], 0.0, 0.0)
		await _physics_frames(2)
		player.look_at_point(spec["look"])
		await _physics_frames(4)
		_log(player.get_capture_focus() == spec["pid"], "viewfinder frames %s" % spec["pid"], player.get_capture_focus())
		main._capture_cooldown = 0.0
		main._try_capture()
		await _frames(4)
		_log(PhotoLibrary.has_photo(spec["photo"]), "capture stores %s" % spec["photo"], "")
		if spec["pid"] == "cp_portrait":
			await _shot(spec["shot"])
		await _frames(14)
	_log(PhotoLibrary.count() == 6, "gallery holds six photographs (2 prints + 4 exposures)", "count=%d" % PhotoLibrary.count())
	main._exit_photo_mode()
	await _frames(4)
	_log(main.mode == main.Mode.PLAY, "F lowers the camera back to exploration", "mode=%s" % str(main.mode))
	await _run_journal_and_puzzle()


func _input_action(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	var ev2 := InputEventAction.new()
	ev2.action = action
	ev2.pressed = false
	Input.parse_input_event(ev2)
	await get_tree().process_frame


## Journal, comparison puzzle, environmental change, unlock, ending, save/load.
func _run_journal_and_puzzle() -> void:
	var player: Player = main.player
	# ---------- Journal (TAB)
	main._open_journal("")
	await _frames(6)
	_log(main.mode == main.Mode.JOURNAL and main.journal.is_open(), "TAB opens the journal", "mode=%s" % str(main.mode))
	await _shot("journal_evidence")
	main.journal._switch_tab(Journal.TAB_PHOTOGRAPHS)
	await _frames(4)
	await _shot("journal_photographs")
	main.journal._select_photo("photo_study_1974")
	await _frames(3)
	_log(main.journal._selected_photo_id == "photo_study_1974", "journal lists photographs", "")
	main.journal._switch_tab(Journal.TAB_DOCUMENTS)
	await _frames(4)
	_log(DocumentLibrary.get_discovered_documents().size() == 4 and DocumentLibrary.get_discovered_recordings().size() == 1, "journal lists four documents and the recording", "docs=%d recs=%d" % [DocumentLibrary.get_discovered_documents().size(), DocumentLibrary.get_discovered_recordings().size()])
	await _shot("journal_documents")
	# file every pending evidence item by opening it in the journal
	main.journal._switch_tab(Journal.TAB_EVIDENCE)
	await _frames(3)
	var pending_before := EvidenceManager.pending_count()
	for it in EvidenceManager.get_pending_items():
		main.journal._select_evidence(it.id)
		main.journal._show_evidence_detail(it)
		EvidenceManager.mark_read(it.id)
		await _frames(1)
	main.journal._build_evidence()
	await _frames(3)
	_log(pending_before > 0 and EvidenceManager.pending_count() == 0, "evidence items can be opened and filed", "before=%d" % pending_before)
	_log(EvidenceManager.get_discovered_items().size() >= 9, "evidence registry holds the discovered evidence", "n=%d" % EvidenceManager.get_discovered_items().size())
	await _shot("journal_evidence_filed")
	main.journal.close()
	await _frames(3)
	_log(main.mode == main.Mode.PLAY, "journal closes back to gameplay", "mode=%s" % str(main.mode))

	# ---------- Comparison: open the chair puzzle through the journal flow
	_log(GameState.is_puzzle_available(GameState.get_puzzle("puzzle_chair")), "chair comparison becomes available once both photos exist", "")
	main._open_journal(Journal.TAB_PHOTOGRAPHS)
	await _frames(3)
	main.journal.mark_photo_pair("photo_study_1974", "photo_study_current")
	main.journal._build_photographs()
	await _frames(2)
	main.journal._on_compare_pressed()
	await _frames(6)
	_log(main.mode == main.Mode.COMPARE and main.comparison.is_open(), "journal opens the comparison screen for a marked pair", "mode=%s" % str(main.mode))
	await _shot("comparison_open")
	_log(main.comparison._puzzle != null and main.comparison._puzzle.id == "puzzle_chair", "comparison resolves the chair case file", "")
	# confirm is blocked until the required number of details is ticked
	_log(main.comparison._confirm_button.disabled, "confirm is locked before enough details are ticked", "")
	_log(main.comparison._approval_threshold() == 2, "puzzle asks for two ticked details at the start", str(main.comparison._approval_threshold()))
	# tick one -> still locked
	main.comparison._inspect_choice("lamp")
	await _frames(2)
	main.comparison._toggle_accept("lamp")
	await _frames(2)
	_log(main.comparison._confirm_button.disabled, "one ticked detail is not enough to confirm", "")
	# tick a second wrong one -> confirm -> both ruled out
	main.comparison._toggle_accept("clock")
	await _frames(2)
	_log(not main.comparison._confirm_button.disabled, "confirm unlocks after ticking the required details", "")
	main.comparison._on_confirm_pressed()
	await _frames(3)
	_log(main.comparison._ruled_out.has("lamp") and main.comparison._ruled_out.has("clock") and not GameState.is_puzzle_solved("puzzle_chair"), "wrong details are ruled out and the puzzle stays open", "")
	await _shot("comparison_wrong")
	# second wrong attempt: chair (right) + window (wrong) -> window ruled out, chair cleared
	main.comparison._inspect_choice("window")
	await _frames(2)
	main.comparison._toggle_accept("chair_facing")
	main.comparison._toggle_accept("window")
	await _frames(2)
	main.comparison._on_confirm_pressed()
	await _frames(3)
	_log(main.comparison._ruled_out.has("window") and not GameState.is_puzzle_solved("puzzle_chair"), "a mixed set is rejected and the wrong detail is ruled out", "")
	# third wrong attempt: chair + portrait -> portrait ruled out; only the chair remains possible
	main.comparison._toggle_accept("chair_facing")
	main.comparison._toggle_accept("portrait")
	await _frames(2)
	main.comparison._on_confirm_pressed()
	await _frames(3)
	_log(main.comparison._ruled_out.has("portrait") and not GameState.is_puzzle_solved("puzzle_chair"), "portrait ruled out; one detail left in play", "")
	_log(main.comparison._approval_threshold() == 1, "threshold shrinks to the details still in play", str(main.comparison._approval_threshold()))
	await _shot("comparison_ruled_out")
	# the only remaining detail is the chair -> tick and confirm
	main.comparison._inspect_choice("chair_facing")
	await _frames(2)
	await _shot("comparison_inspect")
	main.comparison._toggle_accept("chair_facing")
	await _frames(2)
	await _shot("comparison_ticking")
	main.comparison._on_confirm_pressed()
	await _frames(4)
	_log(GameState.is_puzzle_solved("puzzle_chair"), "correct deduction solves the chair puzzle", "")
	_log(EvidenceManager.is_pending("ev_chair_deduction"), "deduction evidence is filed", "")
	await _shot("comparison_solved")
	# reading the filed deduction back in the comparison screen (press E on it)
	main.comparison._inspect_choice("chair_facing")
	await _frames(2)
	await _press_interact()
	await _frames(3)
	_log(main.mode == main.Mode.COMPARE, "comparison stays open after confirming", "mode=%s" % str(main.mode))
	_log(main.comparison._verdict_title.text.begins_with("DEDUCTION CONFIRMED") and main.comparison._verdict_body.text.contains("chair"), "solved deduction can be read back in the comparison screen", "title=%s" % main.comparison._verdict_title.text)
	await _shot("comparison_solved_read")
	# the environmental change is scheduled 1.9s later (always-processing timer)
	var waited := 0.0
	while not GameState.get_flag("environment_changed") and waited < 8.0:
		await get_tree().process_frame
		waited += 0.03
	_log(GameState.get_flag("environment_changed"), "environmental change triggers after the deduction", "waited=%.1fs" % waited)
	_log(GameState.get_flag("door_unlocked"), "door unlocks with the environmental change", "")
	var portrait_check := _find_interactable("FramedPortrait") as PortraitInteractable
	_log(portrait_check.get_picture_texture_path().ends_with("photo_family_after.jpg"), "framed portrait texture actually swapped to three figures", portrait_check.get_picture_texture_path())
	main.comparison.close()
	await _frames(4)
	_log(main.mode == main.Mode.JOURNAL, "comparison returns to the journal", "mode=%s" % str(main.mode))
	main.journal.close()
	await _frames(4)
	_log(main.mode == main.Mode.PLAY, "returns to gameplay after the journal", "mode=%s" % str(main.mode))
	await _frames(20)

	# ---------- The portrait has changed
	player.teleport(Vector3(1.2, 0.05, 0.42), 0.0, 0.0)
	await _physics_frames(3)
	player.look_at_point(Vector3(2.5, 1.66, 0.42))
	await _physics_frames(4)
	await _shot("portrait_changed")
	var portrait := _find_interactable("FramedPortrait") as PortraitInteractable
	player.look_at_point(portrait.global_position + Vector3(0, 0.0, 0.0))
	await _physics_frames(4)
	_log(player.get_focus() == portrait, "changed portrait is targetable", str(player.get_focus()))
	await _press_interact()
	await _frames(3)
	await _shot("portrait_note")
	_log(main.mode == main.Mode.FOCUS_NOTE, "changed portrait describes the change", "mode=%s" % str(main.mode))
	await _press_interact()
	await _frames(2)
	_log(EvidenceManager.is_pending("ev_family_absent") or EvidenceManager.is_discovered("ev_family_absent"), "changed portrait surfaces evidence", "")

	# ---------- Re-shoot the portrait: the exposure slot updates to three figures
	main._enter_photo_mode()
	await _frames(12)
	player.look_at_point(Vector3(2.4, 1.66, 0.42))
	await _physics_frames(4)
	main._capture_cooldown = 0.0
	main._try_capture()
	await _frames(4)
	_log(PhotoLibrary.has_photo("photo_portrait_3") and not PhotoLibrary.has_photo("photo_portrait_4"), "re-shooting the portrait updates the exposure", "")
	main._exit_photo_mode()
	await _frames(2)

	# ---------- Portrait second puzzle (optional depth, driven through the API)
	_log(GameState.is_puzzle_available(GameState.get_puzzle("puzzle_portrait")), "portrait comparison becomes available after the change", "")
	main._overlay_return_mode = main.Mode.PLAY
	main.comparison.open_puzzle(GameState.get_puzzle("puzzle_portrait"))
	main.mode = main.Mode.COMPARE
	main._refresh_input_and_ui()
	await _frames(5)
	_log(main.comparison._puzzle != null and main.comparison._puzzle.id == "puzzle_portrait", "portrait comparison resolves its case file", "")
	_log(main.comparison._approval_threshold() == 1, "portrait puzzle needs one detail", str(main.comparison._approval_threshold()))
	main.comparison._toggle_accept("housekeeper")
	await _frames(2)
	_log(not main.comparison._confirm_button.disabled, "portrait confirm unlocks after one tick", "disabled=%s accepted=%s verdict=%s" % [str(main.comparison._confirm_button.disabled), str(main.comparison._accepted.keys()), main.comparison._verdict_body.text])
	main.comparison._on_confirm_pressed()
	await _frames(4)
	_log(GameState.is_puzzle_solved("puzzle_portrait") and EvidenceManager.is_pending("ev_photo_absence"), "portrait puzzle can be solved too", "solved=%s pending=%s verdict=%s" % [str(GameState.is_puzzle_solved("puzzle_portrait")), str(EvidenceManager.is_pending("ev_photo_absence")), main.comparison._verdict_body.text])
	await _shot("comparison_portrait")
	main.comparison.close()
	await _frames(4)
	_log(main.mode == main.Mode.PLAY, "portrait comparison closes to gameplay", "mode=%s" % str(main.mode))

	# ---------- Open the study door and leave
	var door := _find_interactable("StudyDoor") as DoorInteractable
	player.teleport(Vector3(0.0, 0.05, 2.3), 0.0, 0.0)
	await _physics_frames(3)
	player.look_at_point(Vector3(0.0, 1.05, 3.5))
	await _physics_frames(4)
	_log(player.get_focus() == door, "unlocked door is targetable", str(player.get_focus()))
	await _shot("door_unlocked_prompt")
	await _press_interact()
	# the hinge animation runs 1.35s in game time; wait for it rather than for a
	# fixed frame count (software rendering in CI runs at a variable frame rate)
	var door_wait_start := Time.get_ticks_msec()
	while not door.is_open and Time.get_ticks_msec() - door_wait_start < 6000:
		await get_tree().process_frame
	_log(door.is_open, "E opens the unlocked door", "waited=%dms" % (Time.get_ticks_msec() - door_wait_start))
	await _frames(10)
	await _shot("door_open")
	# walk through into the corridor: the exit trigger must fire
	player.look_at_point(Vector3(0.0, 1.2, 5.0))
	await _physics_frames(3)
	Input.action_press("move_forward")
	var guard := 0
	while main.mode != main.Mode.ENDING and guard < 420:
		await get_tree().physics_frame
		guard += 1
	Input.action_release("move_forward")
	_log(main.mode == main.Mode.ENDING, "walking through the open door reaches the ending", "mode=%s frames=%d pos=%s" % [str(main.mode), guard, str(player.global_position)])
	_log(GameState.get_flag("game_completed"), "game completion flag set", "")
	await _frames(6)
	await _shot("ending")

	# ---------- Save / load round-trip
	ending_screen_close()
	await _frames(3)
	GameState.boot_mode = "title"
	get_tree().paused = false
	var p0 := player.global_position
	var ok := GameState.save_game(player.get_save_transform(), {"door_open": true})
	_log(ok and GameState.has_save(), "save writes a file", str(ok))
	GameState.play_time = 123.0
	main._load_from_disk()
	await _frames(6)
	_log(GameState.is_puzzle_solved("puzzle_chair") and PhotoLibrary.has_photo("photo_study_current"), "load restores puzzles and gallery", "")
	_log((EvidenceManager.is_pending("ev_chair_deduction") or EvidenceManager.is_discovered("ev_chair_deduction")) and DocumentLibrary.is_discovered("doc_letter"), "load restores evidence and documents", "deduction=%s doc=%s" % [str(EvidenceManager.get_item("ev_chair_deduction").journal_state), str(DocumentLibrary.is_discovered("doc_letter"))])
	_log(absf(GameState.play_time - 123.0) > 0.5, "load restores play time", "t=%.1f" % GameState.play_time)
	_log(main.mode == main.Mode.PLAY, "load returns to gameplay", "mode=%s" % str(main.mode))
	GameState.delete_save()
	await _frames(4)

	_finish()


func ending_screen_close() -> void:
	if main.ending_screen.is_open():
		main.ending_screen.close()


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
