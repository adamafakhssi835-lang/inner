extends Node
## Main scene orchestrator for THE LAST FRAME (Phase 1 prototype).
##
## Owns the mode state machine (title / intro / exploration / photography /
## overlays), routes player signals to the world and the systems, and reacts to
## puzzle + evidence events. World geometry lives in StudyRoom; UI lives in the
## Ui CanvasLayer; persistent data lives in the autoloads.

enum Mode { TITLE, INTRO, PLAY, FOCUS_NOTE, PHOTO, JOURNAL, COMPARE, READER, PAUSE, ENDING }

const CLOCK_START_HOUR := 21
const CLOCK_START_MINUTE := 47
const DOOR_UNLOCK_DELAY := 2.1
const INTRO_LINES := [
	"Blackwood House — condemned. The study, first floor.",
	"The Estate wants one photographic record of the room, filed under “The Last Frame”.",
	"Photographs you take are kept in your journal. Two pictures of the same place can be laid side by side — and compared.",
	"Trust the room, or trust the pictures. They will not agree.",
]

var mode: Mode = Mode.TITLE
var previous_mode: Mode = Mode.PLAY
var _overlay_return_mode: Mode = Mode.PLAY

@onready var world: StudyRoom = $World
@onready var player: Player = $Player
@onready var hud: Hud = $UI/Hud
@onready var viewfinder: Viewfinder = $UI/Viewfinder
@onready var focus_message: FocusMessage = $UI/FocusMessage
@onready var toast: Toast = $UI/Toast
@onready var journal: Journal = $UI/Journal
@onready var comparison: ComparisonScreen = $UI/ComparisonScreen
@onready var reader: Reader = $UI/Reader
@onready var pause_menu: PauseMenu = $UI/PauseMenu
@onready var title_screen: TitleScreen = $UI/TitleScreen
@onready var ending_screen: EndingScreen = $UI/EndingScreen

var _intro_card: Control = null
var _intro_line: int = 0
var _capture_cooldown: float = 0.0
var _capture_flash_pending: bool = false
var _door_tween_scheduled: bool = false
var _hint_shown_for: Dictionary = {}


func _ready() -> void:
	# Main must keep processing while the tree is paused so it can route input
	# for overlays (journal, comparison, reader, pause, intro, ending).
	process_mode = Node.PROCESS_MODE_ALWAYS
	# --- wire player
	player.focus_changed.connect(_on_focus_changed)
	player.interact_requested.connect(_on_interact_requested)
	player.capture_focus_changed.connect(_on_capture_focus_changed)
	# --- wire UI
	journal.closed.connect(_on_journal_closed)
	journal.open_document_requested.connect(_on_journal_open_document)
	journal.compare_requested.connect(_on_journal_compare_requested)
	comparison.closed.connect(_on_comparison_closed)
	comparison.deduction_confirmed.connect(_on_deduction_confirmed)
	reader.closed.connect(_on_reader_closed)
	pause_menu.resume_requested.connect(_on_pause_resume)
	pause_menu.save_requested.connect(_on_pause_save)
	pause_menu.load_requested.connect(_on_pause_load)
	pause_menu.new_game_requested.connect(_on_pause_new_game)
	pause_menu.quit_requested.connect(_on_quit)
	title_screen.new_game_requested.connect(_on_title_new_game)
	title_screen.continue_requested.connect(_on_title_continue)
	title_screen.quit_requested.connect(_on_quit)
	ending_screen.restart_requested.connect(_on_ending_restart)
	ending_screen.quit_requested.connect(_on_quit)
	# --- wire world + systems
	if world.exit_area != null:
		world.exit_area.body_entered.connect(_on_exit_area_entered)
	if world.door != null:
		world.door.door_opened.connect(_on_door_opened)
	GameState.puzzle_solved.connect(_on_puzzle_solved)
	GameState.toast.connect(func(msg: String) -> void: _say(msg))
	PhotoLibrary.photo_added.connect(_on_photo_added)
	PhotoLibrary.gallery_changed.connect(_on_gallery_changed)
	EvidenceManager.evidence_discovered.connect(_on_evidence_discovered)
	EvidenceManager.evidence_changed.connect(_on_evidence_changed)
	AudioManager.start_ambience()
	# --- boot mode chosen before a scene reload
	var boot := GameState.boot_mode
	GameState.boot_mode = "title"
	match boot:
		"new":
			_begin_new_investigation(true)
		"load":
			_load_from_disk()
		"continue", "title":
			_show_title()


# =============================================================================
# Mode plumbing
# =============================================================================

func _set_mode(new_mode: Mode) -> void:
	mode = new_mode
	_refresh_input_and_ui()


func _refresh_input_and_ui() -> void:
	var playing := mode == Mode.PLAY
	var in_photo := mode == Mode.PHOTO
	var overlay_open := mode in [Mode.JOURNAL, Mode.COMPARE, Mode.READER, Mode.PAUSE, Mode.TITLE, Mode.ENDING, Mode.INTRO]
	get_tree().paused = overlay_open or mode == Mode.TITLE or mode == Mode.ENDING
	# Player
	var controls := playing or in_photo or mode == Mode.FOCUS_NOTE
	player.controls_enabled = controls
	player.movement_enabled = playing
	player.interaction_enabled = playing
	player.photo_mode = in_photo
	player.look_enabled = controls
	# Mouse
	if playing or in_photo or mode == Mode.FOCUS_NOTE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# HUD
	hud.set_hud_visible(playing or in_photo or mode == Mode.FOCUS_NOTE)
	hud.set_companion_hidden(in_photo or mode == Mode.FOCUS_NOTE)
	viewfinder.set_active(in_photo)
	if not in_photo:
		viewfinder.set_target("")
	if mode != Mode.PLAY and mode != Mode.PHOTO:
		hud.hide_prompt()
	if mode == Mode.FOCUS_NOTE:
		_refresh_focus_visuals()


func _say(message: String, seconds: float = 3.0) -> void:
	if mode == Mode.TITLE:
		return
	hud.show_toast(message, seconds)


# =============================================================================
# Title / intro / new game
# =============================================================================

func _show_title() -> void:
	player.teleport(world.spawn_position, world.spawn_yaw, 0.0)
	GameState.session_active = false
	title_screen.open()
	_set_mode(Mode.TITLE)


func _clear_world_runtime_state() -> void:
	# Called before a fresh session reloads the scene; nothing persistent to do
	# here because the scene reload rebuilds every prop from GameState flags.
	pass


func _on_title_new_game() -> void:
	AudioManager.play("ui_click.wav", -4.0)
	_begin_new_investigation(true)


func _on_title_continue() -> void:
	AudioManager.play("ui_click.wav", -4.0)
	_load_from_disk()


func _begin_new_investigation(from_title: bool) -> void:
	title_screen.close()
	GameState.start_new_session()
	# Reset world props to their starting state (the scene is usually fresh here).
	if world.portrait != null:
		world.portrait.reset_to_before()
	player.teleport(world.spawn_position, world.spawn_yaw, 0.0)
	player.set_controls_enabled(false)
	hud.set_hud_visible(true)
	hud.set_companion_hidden(true)
	_show_intro_card()
	_set_mode(Mode.INTRO)


func _show_intro_card() -> void:
	_intro_line = 0
	_intro_card = Control.new()
	_intro_card.name = "IntroCard"
	_intro_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_intro_card.process_mode = Node.PROCESS_MODE_ALWAYS
	_intro_card.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_intro_card)
	_intro_card.add_child(UiTheme.scrim(0.94))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_intro_card.add_child(center)
	var panel := UiTheme.panel(Color(0.06, 0.06, 0.07, 0.99), GameSettings.COL_BORDER_SOFT, 1, 40)
	panel.custom_minimum_size = Vector2(760, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.name = "VBox"
	panel.add_child(v)
	var head := UiTheme.body_label("BLACKWOOD HOUSE  ·  12 NOVEMBER  ·  21:47", 13, GameSettings.COL_ACCENT_DIM)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)
	var t := UiTheme.title_label("THE LAST FRAME", 46, GameSettings.COL_TEXT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var sep := UiTheme.hsep(GameSettings.COL_BORDER_SOFT)
	v.add_child(sep)
	var body := UiTheme.body_label("", 18, GameSettings.COL_TEXT)
	body.name = "Line"
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(680, 56)
	v.add_child(body)
	var controls := UiTheme.body_label("WASD move  ·  MOUSE look  ·  E interact  ·  F camera  ·  SPACE/LMB capture  ·  TAB journal  ·  ESC pause", 13, GameSettings.COL_TEXT_FAINT)
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.custom_minimum_size = Vector2(680, 0)
	v.add_child(controls)
	var hint := UiTheme.body_label("[E] or [SPACE] to continue", 13, GameSettings.COL_ACCENT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.name = "Hint"
	v.add_child(hint)
	_update_intro_card()


func _update_intro_card() -> void:
	if _intro_card == null:
		return
	var body := _intro_card.find_child("Line", true, false) as Label
	if body != null:
		body.text = INTRO_LINES[clampi(_intro_line, 0, INTRO_LINES.size() - 1)]
	var hint := _intro_card.find_child("Hint", true, false) as Label
	if hint != null:
		if _intro_line >= INTRO_LINES.size() - 1:
			hint.text = "[E] or [SPACE] to begin"
		else:
			hint.text = "[E] or [SPACE] to continue   (%d / %d)" % [_intro_line + 1, INTRO_LINES.size()]


func _advance_intro() -> void:
	if mode != Mode.INTRO:
		return
	AudioManager.play("ui_click.wav", -8.0)
	_intro_line += 1
	if _intro_line >= INTRO_LINES.size():
		_close_intro_card()
		GameState.intro_pending = false
		_set_mode(Mode.PLAY)
		_say("The study. Photograph it as found — [F] raises the camera.", 4.5)
	else:
		_update_intro_card()


func _close_intro_card() -> void:
	if _intro_card != null and is_instance_valid(_intro_card):
		_intro_card.queue_free()
	_intro_card = null


# =============================================================================
# Input routing (gameplay-level actions)
# =============================================================================

func _unhandled_input(event: InputEvent) -> void:
	if mode == Mode.INTRO:
		if event.is_action_pressed("interact") or event.is_action_pressed("capture_photo") or event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			_advance_intro()
		return
	if mode == Mode.FOCUS_NOTE:
		if event.is_action_pressed("interact") or event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
			get_viewport().set_input_as_handled()
			if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
				_close_focus_note(true)
			else:
				_advance_focus_note()
		return
	if mode == Mode.PLAY:
		if event.is_action_pressed("camera_mode"):
			get_viewport().set_input_as_handled()
			_enter_photo_mode()
		elif event.is_action_pressed("journal"):
			get_viewport().set_input_as_handled()
			_open_journal()
		elif event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			_open_pause()
		elif event.is_action_pressed("interact"):
			# Interaction is handled by the player's signal; nothing else to do.
			pass
		return
	if mode == Mode.PHOTO:
		if event.is_action_pressed("camera_mode"):
			get_viewport().set_input_as_handled()
			_exit_photo_mode()
		elif event.is_action_pressed("capture_photo"):
			get_viewport().set_input_as_handled()
			_try_capture()
		elif event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			_exit_photo_mode()
			_open_pause()
		return


func _process(delta: float) -> void:
	if _capture_cooldown > 0.0:
		_capture_cooldown = maxf(0.0, _capture_cooldown - delta)
	if mode == Mode.PLAY or mode == Mode.FOCUS_NOTE:
		hud.set_corner_text("BLACKWOOD HOUSE  ·  THE STUDY  ·  %s" % _clock_string())
	elif mode == Mode.PHOTO:
		# the viewfinder draws its own top bar; keep the corner label out of its way
		hud.set_corner_text("")


func _clock_string() -> String:
	var total_minutes := CLOCK_START_HOUR * 60 + CLOCK_START_MINUTE + int(GameState.play_time / 60.0)
	total_minutes = total_minutes % (24 * 60)
	return "%02d:%02d" % [total_minutes / 60, total_minutes % 60]


# =============================================================================
# Interaction
# =============================================================================

func _on_focus_changed(target: Interactable) -> void:
	if mode != Mode.PLAY:
		hud.hide_prompt()
		return
	if target == null:
		hud.hide_prompt()
	else:
		hud.show_prompt(target.get_action_label(), target.get_prompt_text(), "E")


func _on_interact_requested(target: Interactable) -> void:
	if mode != Mode.PLAY or target == null:
		return
	if target is DoorInteractable:
		_interact_door(target as DoorInteractable)
	elif target is PortraitInteractable:
		_interact_portrait(target as PortraitInteractable)
	elif target is FlavorInteractable:
		_interact_flavor(target as FlavorInteractable)
	elif target is ReadableInteractable:
		_interact_readable(target as ReadableInteractable)
	else:
		target.interact(player)
		_refresh_focus_after_change()


func _refresh_focus_after_change() -> void:
	# After an interaction the target may have been consumed; let the player's
	# ray re-evaluate on the next physics tick.
	call_deferred("_deferred_focus_refresh")


func _deferred_focus_refresh() -> void:
	if mode != Mode.PLAY:
		return
	player.call_deferred("_update_focus")


func _interact_door(door: DoorInteractable) -> void:
	AudioManager.play("ui_click.wav", -8.0)
	if not GameState.get_flag("door_unlocked"):
		_show_focus_note("The Study Door", [door.locked_text])
		return
	door.open_door()
	hud.hide_prompt()


func _interact_portrait(portrait: PortraitInteractable) -> void:
	portrait.interact(player)
	_show_focus_note("The Framed Portrait", [portrait.get_current_text()])


func _interact_flavor(item: FlavorInteractable) -> void:
	item.interact(player)
	var lines: Array[String] = [item.get_current_text()]
	_show_focus_note(item.get_prompt_text(), lines)
	if item.has_changed_state() and item.alt_evidence_id != "":
		EvidenceManager.surface(item.alt_evidence_id)
	elif item.evidence_id != "":
		EvidenceManager.surface(item.evidence_id)


func _interact_readable(item: ReadableInteractable) -> void:
	item.interact(player)
	match item.kind:
		"document", "recording":
			var rec := DocumentLibrary.get_record(item.data_id)
			if rec == null:
				_say("The page is too faded to read.")
				return
			DocumentLibrary.read(item.data_id)
			_open_reader(rec)
		"photo":
			var photo := PhotoLibrary.add_fixed_photo(item.data_id)
			if photo == null:
				_say("Nothing there.")
				return
			if item.surface_evidence_id != "":
				EvidenceManager.surface(item.surface_evidence_id)
			if item.hide_on_take:
				item.take_down()
			AudioManager.play("photo_reveal.wav", -4.0)
			_show_focus_note(photo.name, [photo.description])
			_refresh_focus_after_change()
		_:
			pass


# =============================================================================
# Focus note (observation text for scenery)
# =============================================================================

var _focus_title: String = ""
var _focus_lines: Array[String] = []
var _focus_index: int = 0
var _focus_return_mode: Mode = Mode.PLAY


func _show_focus_note(title: String, lines: Array[String]) -> void:
	_focus_title = title
	_focus_lines = lines
	_focus_index = 0
	_focus_return_mode = mode
	focus_message.show_lines(title, lines)
	if mode == Mode.PLAY:
		_set_mode(Mode.FOCUS_NOTE)
	_refresh_focus_visuals()


func _refresh_focus_visuals() -> void:
	# The observation note carries its own "[E] continue / [E] close" hint; the
	# HUD prompt is hidden while a note is open so the two never overlap.
	if mode == Mode.FOCUS_NOTE:
		hud.hide_prompt()
		hud.set_companion_hidden(true)


func _advance_focus_note() -> void:
	if mode != Mode.FOCUS_NOTE:
		return
	if _focus_index < _focus_lines.size() - 1:
		_focus_index += 1
		focus_message.show_lines(_focus_title, _focus_lines.slice(_focus_index))
		AudioManager.play("ui_click.wav", -12.0)
		_refresh_focus_visuals()
	else:
		_close_focus_note(false)


func _close_focus_note(_cancelled: bool) -> void:
	focus_message.close()
	_set_mode(Mode.PLAY)
	hud.hide_prompt()
	_refresh_focus_after_change()


# =============================================================================
# Photography mode
# =============================================================================

func _enter_photo_mode() -> void:
	if mode != Mode.PLAY:
		return
	AudioManager.play("ui_open.wav", -8.0)
	_set_mode(Mode.PHOTO)
	hud.hide_prompt()
	viewfinder.set_target(PhotoVariants.get_capture_point_label(player.get_capture_focus()) if player.get_capture_focus() != "" else "")


func _exit_photo_mode() -> void:
	if mode != Mode.PHOTO:
		return
	AudioManager.play("ui_click.wav", -10.0)
	viewfinder.set_target("")
	_set_mode(Mode.PLAY)


func _on_capture_focus_changed(point_id: String) -> void:
	if mode != Mode.PHOTO:
		return
	var label := ""
	if point_id != "":
		label = PhotoVariants.get_capture_point_label(point_id)
		if label == "":
			label = point_id
	viewfinder.set_target(label)


func _try_capture() -> void:
	if mode != Mode.PHOTO or _capture_cooldown > 0.0:
		return
	_capture_cooldown = GameSettings.CAMERA_CAPTURE_COOLDOWN
	var point_id := player.get_capture_focus()
	AudioManager.play("shutter.wav", -1.0)
	viewfinder.trigger_flash()
	if point_id == "":
		_say("Nothing worth an exposure in frame. Aim at the study corner, the portrait, the clock or the window.", 3.2)
		return
	var stamp := Time.get_time_string_from_system()
	var rec := PhotoLibrary.capture(point_id, GameState.get_flag("environment_changed"), stamp)
	if rec == null:
		_say("The frame slipped. Try again.")
		return
	AudioManager.play("photo_reveal.wav", -6.0)
	_award_capture_evidence(point_id, rec)
	_say("Exposure taken: %s" % rec.name, 2.6)
	_check_contradictions_after_capture(point_id)


func _award_capture_evidence(point_id: String, rec: PhotoRecord) -> void:
	# Evidence that isn't attached to the photo record is attached to the capture point.
	var extra := ""
	match point_id:
		"cp_study":
			extra = ""
		"cp_portrait":
			extra = "ev_family_absent" if GameState.get_flag("environment_changed") else ""
		"cp_clock":
			extra = "ev_clock"
		"cp_window":
			extra = "ev_window"
	if extra != "" and (rec.evidence_id == "" or rec.evidence_id == extra):
		EvidenceManager.surface(extra)


func _check_contradictions_after_capture(point_id: String) -> void:
	if point_id == "cp_study" and PhotoLibrary.has_photo("photo_study_1974") and PhotoLibrary.has_photo("photo_study_current"):
		if EvidenceManager.surface("ev_chair_contradiction"):
			_say("Two exposures of the same corner — and the chair disagrees. Compare them in the journal [TAB].", 4.5)
	if point_id == "cp_portrait" and GameState.get_flag("environment_changed") and PhotoLibrary.has_photo("photo_family_before"):
		_say("The portrait no longer matches the corridor photograph. Compare them in the journal [TAB].", 4.0)


func _on_photo_added(_rec: PhotoRecord, _is_new: bool) -> void:
	pass


func _on_gallery_changed() -> void:
	pass


# =============================================================================
# Journal / reader / comparison overlays
# =============================================================================

func _open_journal(tab: String = "") -> void:
	if mode == Mode.PHOTO:
		_exit_photo_mode()
	if mode != Mode.PLAY:
		return
	AudioManager.play("paper_rattle.wav", -8.0)
	_overlay_return_mode = Mode.PLAY
	_set_mode(Mode.JOURNAL)
	journal.open(tab)


func _on_journal_closed() -> void:
	if mode != Mode.JOURNAL:
		return
	_set_mode(Mode.PLAY)
	_refresh_focus_after_change()


func _on_journal_open_document(doc_id: String) -> void:
	var rec := DocumentLibrary.get_record(doc_id)
	if rec == null:
		return
	journal.visible = false
	mode = Mode.READER
	reader.open(rec)


func _on_journal_compare_requested(left_id: String, right_id: String) -> void:
	journal.visible = false
	_overlay_return_mode = Mode.JOURNAL
	mode = Mode.COMPARE
	comparison.open_pair(left_id, right_id)


func _open_reader(rec: DocumentRecord) -> void:
	_overlay_return_mode = Mode.PLAY
	_set_mode(Mode.READER)
	reader.open(rec)


func _on_reader_closed(record: DocumentRecord) -> void:
	if mode != Mode.READER:
		return
	if record != null and record.evidence_id != "":
		if EvidenceManager.is_pending(record.evidence_id):
			_say("Evidence surfaced — open the journal [TAB] to read and file it.", 3.6)
	if _overlay_return_mode == Mode.JOURNAL:
		if record != null and DocumentLibrary.is_discovered(record.id):
			journal._selected_doc_id = record.id
		mode = Mode.JOURNAL
		journal.visible = true
		journal.open(Journal.TAB_DOCUMENTS)
		_set_mode(Mode.JOURNAL)
	else:
		_set_mode(Mode.PLAY)
		_refresh_focus_after_change()


func _on_comparison_closed() -> void:
	if mode != Mode.COMPARE:
		return
	if _overlay_return_mode == Mode.JOURNAL:
		mode = Mode.JOURNAL
		journal.visible = true
		journal.open(Journal.TAB_PHOTOGRAPHS)
		_set_mode(Mode.JOURNAL)
	else:
		_set_mode(Mode.PLAY)
		_refresh_focus_after_change()


func _on_deduction_confirmed(puzzle: PuzzleDefinition, result: Dictionary) -> void:
	if puzzle == null:
		return
	if puzzle.id == "puzzle_chair":
		_trigger_environment_change_with_delay(1.9)
	elif puzzle.id == "puzzle_portrait":
		# The portrait deduction only files evidence; nothing in the room changes.
		pass


func _on_puzzle_solved(puzzle_id: String) -> void:
	# Registration of evidence is done by the comparison screen; here we only
	# act on world consequences.
	if puzzle_id == "puzzle_chair":
		_trigger_environment_change_with_delay(1.9)


func _trigger_environment_change_with_delay(delay: float) -> void:
	if _door_tween_scheduled:
		return
	_door_tween_scheduled = true
	# The comparison overlay stays open while this timer runs on the main loop;
	# timers created on a paused node would not advance, so use an always-process
	# timer node added to the tree root.
	var t := Timer.new()
	t.one_shot = true
	t.wait_time = delay
	t.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(t)
	t.timeout.connect(_apply_environment_change)
	t.start()


func _apply_environment_change() -> void:
	if GameState.get_flag("environment_changed"):
		return
	GameState.set_flag("environment_changed", true)     # portrait swaps to three figures
	EvidenceManager.surface("ev_door_open")
	AudioManager.play("knock.wav", -3.0)
	GameState.set_flag("door_unlocked", true)
	# The door shudders when the lock turns.
	if world.door != null:
		world.door.shudder()
	_say("The wall behind you shifts. The portrait is no longer the picture you compared.", 4.6)
	# if the player is back in the room (comparison closed) this toast shows in the HUD


func _on_door_opened() -> void:
	_say("The study door is open.", 2.4)


# =============================================================================
# Evidence / hints
# =============================================================================

func _on_evidence_discovered(item: EvidenceItem, is_new: bool) -> void:
	if mode == Mode.TITLE or item == null:
		return
	if is_new:
		hud.show_toast("NEW EVIDENCE — %s   ·   open the journal [TAB]" % item.title, 3.4)
	elif mode != Mode.READER and mode != Mode.JOURNAL:
		hud.show_toast("Evidence filed — %s" % item.title, 2.6)


func _on_evidence_changed() -> void:
	pass


# =============================================================================
# Pause menu + save / load
# =============================================================================

func _open_pause() -> void:
	if mode != Mode.PLAY:
		return
	previous_mode = Mode.PLAY
	AudioManager.play("ui_open.wav", -8.0)
	_set_mode(Mode.PAUSE)
	pause_menu.open()


func _on_pause_resume() -> void:
	pause_menu.close()
	_set_mode(Mode.PLAY)


func _on_pause_save() -> void:
	var ok := GameState.save_game(player.get_save_transform(), _export_world_state())
	if ok:
		pause_menu.set_status("Investigation saved — %s" % GameState.last_saved_at)
		AudioManager.play("ui_click.wav", -6.0)
	else:
		pause_menu.set_status("Could not write the save file.")


func _on_pause_load() -> void:
	pause_menu.close()
	_load_from_disk()


func _on_pause_new_game() -> void:
	pause_menu.close()
	get_tree().paused = false
	GameState.boot_mode = "new"
	get_tree().reload_current_scene()


func _export_world_state() -> Dictionary:
	return {"door_open": world.door != null and world.door.is_open}


func _load_from_disk() -> void:
	var data := GameState.read_save()
	if data.is_empty():
		_say("No valid save found.")
		return
	var state := GameState.apply_save(data)
	if state.is_empty():
		_say("The save file could not be read.")
		return
	_title_close_quiet()
	player.teleport(world.spawn_position, world.spawn_yaw, 0.0)
	var p: Dictionary = state.get("player", {})
	if not p.is_empty():
		player.teleport(Vector3(float(p.get("x", 0.0)), float(p.get("y", 0.05)), float(p.get("z", 0.0))), float(p.get("yaw", 0.0)), float(p.get("pitch", 0.0)))
	# Re-apply world state from flags.
	if GameState.get_flag("environment_changed") and world.portrait != null:
		world.portrait.apply_environment_change(true)
	var ws: Dictionary = state.get("world", {})
	if bool(ws.get("door_open", false)) and world.door != null and GameState.get_flag("door_unlocked"):
		world.door.open_instantly()
	_door_tween_scheduled = GameState.get_flag("door_unlocked")
	_intro_pending_reset()
	_set_mode(Mode.PLAY)
	_refresh_hud_after_load()
	_say("Investigation restored.", 2.2)


func _intro_pending_reset() -> void:
	GameState.intro_pending = false


func _refresh_hud_after_load() -> void:
	# Force the HUD/prompt to re-evaluate the current target.
	player.call_deferred("_update_focus")


func _title_close_quiet() -> void:
	if title_screen.is_open():
		title_screen.close()


func _on_quit() -> void:
	get_tree().quit()


# =============================================================================
# Ending
# =============================================================================

func _on_exit_area_entered(body: Node) -> void:
	if body != player:
		return
	if mode != Mode.PLAY:
		return
	if not GameState.get_flag("door_unlocked"):
		return
	_show_ending()


func _show_ending() -> void:
	GameState.complete_game()
	AudioManager.play("discovery_cue.wav", -4.0)
	ending_screen.open()
	_set_mode(Mode.ENDING)


func _on_ending_restart() -> void:
	ending_screen.close()
	get_tree().paused = false
	GameState.boot_mode = "new"
	get_tree().reload_current_scene()
