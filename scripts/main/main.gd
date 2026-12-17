extends Node
## Main scene orchestrator for THE LAST FRAME — Chapter 01: The Assignment.
##
## Owns the mode state machine (title / intro / exploration / photography /
## overlays), routes player signals to the world and the systems, and reacts to
## puzzle + evidence events. World geometry lives in HouseWorld; UI lives in the
## Ui CanvasLayer; persistent data lives in the autoloads.

enum Mode { TITLE, INTRO, PLAY, FOCUS_NOTE, PHOTO, JOURNAL, COMPARE, READER, PAUSE, SETTINGS, ENDING }

const CLOCK_START_HOUR := 20
const CLOCK_START_MINUTE := 40
const DOOR_SPLIT_DELAY := 1.7
const INTRO_LINES := [
	"Blackwood House — condemned. One night to photograph the first floor before the survey.",
	"Everything you find is kept in your journal [TAB]. Any two photographs can be laid side by side there — and compared.",
	"Some things you will only see through a camera. Raise it with [F], frame the subject, take the exposure with LMB.",
	"Trust the room, or trust the pictures. In this house, they will not agree.",
]

var mode: Mode = Mode.TITLE
var previous_mode: Mode = Mode.PLAY
var _overlay_return_mode: Mode = Mode.PLAY

@onready var world: HouseWorld = $World
@onready var player: Player = $Player
@onready var hud: Hud = $UI/Hud
@onready var viewfinder: Viewfinder = $UI/Viewfinder
@onready var focus_message: FocusMessage = $UI/FocusMessage
@onready var journal: Journal = $UI/Journal
@onready var comparison: ComparisonScreen = $UI/ComparisonScreen
@onready var reader: Reader = $UI/Reader
@onready var pause_menu: PauseMenu = $UI/PauseMenu
@onready var title_screen: TitleScreen = $UI/TitleScreen
@onready var settings_screen: SettingsScreen = $UI/SettingsScreen
@onready var chapter_screen: ChapterCompleteScreen = $UI/ChapterCompleteScreen
# Created in _ready (see the journal wiring): an overlay added last to the UI
# layer, so it takes input before the screens it covers.
var photo_viewer: PhotoViewer = null

var settings: Dictionary = {}

var _intro_card: Control = null
var _intro_line: int = 0
var _capture_cooldown: float = 0.0
var _door_split_scheduled: bool = false
var _door_split_notice: bool = false
var _ending_pending: bool = false
var _announced_areas: Dictionary = {}
var _corner_area: String = ""
var _corner_clock: String = ""


func _ready() -> void:
	# Main must keep processing while the tree is paused so it can route input
	# for overlays (journal, comparison, reader, pause, intro, ending).
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_and_apply_settings()
	# --- wire player
	player.focus_changed.connect(_on_focus_changed)
	player.interact_requested.connect(_on_interact_requested)
	player.capture_focus_changed.connect(_on_capture_focus_changed)
	# --- wire UI
	journal.closed.connect(_on_journal_closed)
	journal.open_document_requested.connect(_on_journal_open_document)
	journal.compare_requested.connect(_on_journal_compare_requested)
	# The photo viewer is created in code rather than in main.tscn so the scene
	# file stays exactly as it was: it is a screen overlay, not a world node.
	photo_viewer = PhotoViewer.new()
	photo_viewer.name = "PhotoViewer"
	$UI.add_child(photo_viewer)
	photo_viewer.closed.connect(_on_photo_viewer_closed)
	journal.photo_viewer_requested.connect(_open_photo_viewer)
	# Room acoustics follow the same signal the HUD uses, so there is exactly one
	# definition of "which room am I in".
	GameState.area_changed.connect(_on_area_changed_audio)
	comparison.closed.connect(_on_comparison_closed)
	comparison.deduction_confirmed.connect(_on_deduction_confirmed)
	reader.closed.connect(_on_reader_closed)
	pause_menu.resume_requested.connect(_on_pause_resume)
	pause_menu.save_requested.connect(_on_pause_save)
	pause_menu.load_requested.connect(_on_pause_load)
	pause_menu.new_game_requested.connect(_on_pause_new_game)
	pause_menu.settings_requested.connect(_on_pause_settings)
	pause_menu.journal_requested.connect(_on_pause_journal)
	pause_menu.main_menu_requested.connect(_on_pause_main_menu)
	pause_menu.quit_requested.connect(_on_quit)
	title_screen.new_game_requested.connect(_on_title_new_game)
	title_screen.continue_requested.connect(_on_title_continue)
	title_screen.settings_requested.connect(_on_title_settings)
	title_screen.quit_requested.connect(_on_quit)
	settings_screen.closed.connect(_on_settings_closed)
	settings_screen.settings_changed.connect(_on_settings_changed)
	chapter_screen.restart_requested.connect(_on_chapter_restart)
	chapter_screen.quit_requested.connect(_on_quit)
	# --- wire world + systems
	if world.hidden_door != null:
		world.hidden_door.opened.connect(_on_hidden_door_opened)
	GameState.puzzle_solved.connect(_on_puzzle_solved)
	GameState.toast.connect(func(msg: String) -> void: _say(msg))
	PhotoLibrary.photo_added.connect(_on_photo_added)
	EvidenceManager.evidence_discovered.connect(_on_evidence_discovered)
	AudioManager.start_ambience()
	AudioManager.set_room(GameState.current_area)
	# --- boot mode chosen before a scene reload
	var boot := GameState.boot_mode
	GameState.boot_mode = "title"
	match boot:
		"new":
			_begin_new_investigation(true)
		"load":
			# A failed load at launch used to leave a screen with no menu on it.
			if not _load_from_disk():
				_show_title()
				title_screen.set_status("That save could not be read. Start a new investigation.")
		"continue", "title":
			_show_title()


# =============================================================================
# Settings
# =============================================================================

func _load_and_apply_settings() -> void:
	settings = GameSettings.load_settings()
	GameSettings.apply_settings(settings)
	player.mouse_sensitivity = GameSettings.PLAYER_MOUSE_SENSITIVITY * GameSettings.sensitivity_multiplier(settings)


func _on_settings_changed(new_settings: Dictionary) -> void:
	settings = new_settings
	GameSettings.save_settings(settings)
	GameSettings.apply_settings(settings)
	player.mouse_sensitivity = GameSettings.PLAYER_MOUSE_SENSITIVITY * GameSettings.sensitivity_multiplier(settings)


func _on_settings_closed() -> void:
	if mode == Mode.SETTINGS:
		# Return to whichever menu opened settings.
		if _overlay_return_mode == Mode.TITLE:
			title_screen.visible = true
			mode = Mode.TITLE
			_refresh_input_and_ui()
		elif _overlay_return_mode == Mode.PAUSE:
			mode = Mode.PAUSE
			_refresh_input_and_ui()
			pause_menu.visible = true
			pause_menu.open()
		else:
			_set_mode(Mode.PLAY)


func _open_settings(from_mode: Mode) -> void:
	_overlay_return_mode = from_mode
	if from_mode == Mode.TITLE:
		title_screen.visible = false
	elif from_mode == Mode.PAUSE:
		pause_menu.visible = false
	mode = Mode.SETTINGS
	_refresh_input_and_ui()
	settings_screen.open(settings)


# =============================================================================
# Mode plumbing
# =============================================================================

func _set_mode(new_mode: Mode) -> void:
	mode = new_mode
	_refresh_input_and_ui()


func _refresh_input_and_ui() -> void:
	var playing := mode == Mode.PLAY
	var in_photo := mode == Mode.PHOTO
	var overlay_open := mode in [Mode.JOURNAL, Mode.COMPARE, Mode.READER, Mode.PAUSE, Mode.SETTINGS, Mode.TITLE, Mode.ENDING, Mode.INTRO]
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
		viewfinder.set_hint("")
	# The viewfinder owns the top and bottom letterbox bars: the engine clock /
	# location line would ghost through the black bar behind the exposure counter.
	hud.set_corner_visible(not in_photo)
	if mode != Mode.PLAY and mode != Mode.PHOTO:
		hud.hide_prompt()
	if mode == Mode.FOCUS_NOTE:
		_refresh_focus_visuals()


## Player-facing message. The HUD is hidden while an overlay owns the screen, so
## a toast raised on the title or pause screen would be drawn into a control the
## player cannot see — those modes get the message on their own status line.
func _say(message: String, seconds: float = 3.0) -> void:
	match mode:
		Mode.TITLE:
			title_screen.set_status(message)
		Mode.PAUSE:
			pause_menu.set_status(message)
		_:
			hud.show_toast(message, seconds)


# =============================================================================
# Title / intro / new game
# =============================================================================

func _show_title() -> void:
	player.teleport(world.spawn_position, world.spawn_yaw, 0.0)
	GameState.current_area = "entrance"
	GameState.session_active = false
	title_screen.open()
	_set_mode(Mode.TITLE)


func _on_title_new_game() -> void:
	AudioManager.play("ui_click.wav", -4.0)
	_begin_new_investigation(true)


func _on_title_continue() -> void:
	AudioManager.play("ui_click.wav", -4.0)
	if not GameState.has_loadable_save():
		title_screen.set_status("That save cannot be read by this build.")
		return
	_load_from_disk()


func _on_title_settings() -> void:
	AudioManager.play("ui_click.wav", -4.0)
	_open_settings(Mode.TITLE)


func _begin_new_investigation(_from_title: bool) -> void:
	title_screen.close()
	chapter_screen.close()
	GameState.start_new_session()
	_announced_areas.clear()
	_door_split_scheduled = false
	_door_split_notice = false
	world.apply_world_state()
	player.teleport(world.spawn_position, world.spawn_yaw, 0.0)
	player.set_controls_enabled(false)
	GameState.set_area("entrance")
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
	panel.custom_minimum_size = Vector2(780, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.name = "VBox"
	panel.add_child(v)
	var head := UiTheme.body_label("BLACKWOOD HOUSE  ·  CHAPTER 01  ·  12 NOVEMBER  ·  20:40", 13, GameSettings.COL_ACCENT_DIM)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)
	var t := UiTheme.title_label("THE ASSIGNMENT", 44, GameSettings.COL_TEXT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	v.add_child(UiTheme.hsep(GameSettings.COL_BORDER_SOFT))
	var body := UiTheme.body_label("", 18, GameSettings.COL_TEXT)
	body.name = "Line"
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(700, 56)
	v.add_child(body)
	var controls := UiTheme.body_label("WASD move  ·  MOUSE look  ·  E interact  ·  F camera  ·  LMB capture  ·  RMB lower camera  ·  TAB journal  ·  ESC pause", 13, GameSettings.COL_TEXT_FAINT)
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.custom_minimum_size = Vector2(700, 0)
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
		_say("The entrance. Read what was left for you — [E] interacts, [F] raises the camera.", 5.0)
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
		return
	if mode == Mode.PHOTO:
		if event.is_action_pressed("camera_mode") or event.is_action_pressed("camera_lower") or event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_exit_photo_mode()
		elif event.is_action_pressed("capture_photo"):
			get_viewport().set_input_as_handled()
			_try_capture()
		elif event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			_exit_photo_mode()
			_open_pause()
		elif event.is_action_pressed("journal"):
			get_viewport().set_input_as_handled()
			_exit_photo_mode()
			_open_journal()
		return


func _process(delta: float) -> void:
	if _capture_cooldown > 0.0:
		_capture_cooldown = maxf(0.0, _capture_cooldown - delta)
	if mode == Mode.PLAY or mode == Mode.FOCUS_NOTE or mode == Mode.PHOTO:
		_update_current_area()
		# Rebuild the corner line only when it can have changed (area or minute),
		# instead of allocating a new string every frame.
		var area_id := GameState.current_area
		if area_id != _corner_area or _clock_string() != _corner_clock:
			_corner_area = area_id
			_corner_clock = _clock_string()
			var area_name := str(GameState.AREA_NAMES.get(area_id, "BLACKWOOD HOUSE"))
			hud.set_corner_text("BLACKWOOD HOUSE  ·  %s  ·  %s" % [area_name, _corner_clock])
	# Refresh the viewfinder's in-frame state while the camera is raised.
	if mode == Mode.PHOTO:
		_refresh_viewfinder_state()


func _clock_string() -> String:
	var total_minutes := CLOCK_START_HOUR * 60 + CLOCK_START_MINUTE + int(GameState.play_time / 60.0)
	total_minutes = total_minutes % (24 * 60)
	return "%02d:%02d" % [total_minutes / 60, total_minutes % 60]


# =============================================================================
# Areas
# =============================================================================

## Determines which room the player is standing in from the layout rectangles
## (exact, so a doorway never reports the room on the far side of the wall).
func _update_current_area() -> void:
	var area_id := world.get_area_at(player.global_position)
	if area_id == "" or area_id == GameState.current_area:
		return
	GameState.set_area(area_id)
	if not _announced_areas.has(area_id):
		_announced_areas[area_id] = true
		var label := str(GameState.AREA_NAMES.get(area_id, ""))
		if label != "":
			_say(label, 2.4)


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
	if target is WallDoor:
		_interact_wall_door(target as WallDoor)
	elif target is ChapterEndInteractable:
		_interact_chapter_end(target as ChapterEndInteractable)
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
	player._update_focus()
	_on_focus_changed(player.get_focus())


func _interact_wall_door(wd: WallDoor) -> void:
	wd.interact(player)
	var lines: Array[String] = [wd.get_text()]
	_show_focus_note("The Hall Wall, Left of the Radiator", lines)
	EvidenceManager.surface("ev_wall_markings")


func _interact_chapter_end(ender: ChapterEndInteractable) -> void:
	ender.refresh_from_state()
	ender.interact(player)
	if ender.is_ready:
		_show_focus_note("The Last Frame", [ender.ready_text])
		_finish_chapter()
	else:
		var lines: Array[String] = [ender.not_ready_text]
		lines.append_array(ender.missing_lines())
		_show_focus_note("The Plate Camera", lines)


func _interact_flavor(item: FlavorInteractable) -> void:
	item.interact(player)
	# Photograph attached to a framed picture enters the gallery when seen.
	if item.photo_id != "":
		var added := PhotoLibrary.add_fixed_photo(item.photo_id)
		if added != null and item.evidence_id != "":
			EvidenceManager.surface(item.evidence_id)
	if item.on_inspect_flag != "":
		var had_flag := GameState.get_flag(item.on_inspect_flag)
		GameState.set_flag(item.on_inspect_flag, true)
		if item.on_inspect_flag == "portrait_inspected":
			world.reveal_portrait_note()
			if not had_flag:
				_say("A folded corner of paper is taped behind the frame's lower edge.", 3.4)
	if item.has_changed_state() and item.alt_evidence_id != "":
		EvidenceManager.surface(item.alt_evidence_id)
	elif item.evidence_id != "":
		EvidenceManager.surface(item.evidence_id)
	_show_focus_note(item.get_prompt_text(), [item.get_current_text()])
	_hint_available_puzzles_later(item)


func _hint_available_puzzles_later(_item: FlavorInteractable) -> void:
	# Availability hints are announced when the observation note closes.
	pass


func _interact_readable(item: ReadableInteractable) -> void:
	item.interact(player)
	match item.kind:
		"document", "recording":
			var rec := DocumentLibrary.get_record(item.data_id)
			if rec == null:
				_say("The page is too faded to read.")
				return
			DocumentLibrary.read(item.data_id)
			if item.hide_on_take:
				item.take_down()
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
			_show_focus_note(photo.photo_name, [photo.description])
			_refresh_focus_after_change()
		_:
			pass


# =============================================================================
# Focus note (observation text for scenery)
# =============================================================================

var _focus_title: String = ""
var _focus_lines: Array[String] = []
var _focus_index: int = 0


func _show_focus_note(title: String, lines: Array[String]) -> void:
	_focus_title = title
	_focus_lines = lines
	_focus_index = 0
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
		var tail: Array[String] = []
		for i in range(_focus_index, _focus_lines.size()):
			tail.append(_focus_lines[i])
		focus_message.show_lines(_focus_title, tail)
		AudioManager.play("ui_click.wav", -12.0)
		_refresh_focus_visuals()
	else:
		_close_focus_note(false)


func _close_focus_note(_cancelled: bool) -> void:
	focus_message.close()
	if _ending_pending:
		# The last frame has been taken: the chapter-complete card replaces gameplay.
		_ending_pending = false
		_on_chapter_completed()
		return
	_set_mode(Mode.PLAY)
	hud.hide_prompt()
	_refresh_focus_after_change()
	_announce_new_comparisons()


## After any inspect/capture, point the player at a comparison that just became possible.
func _announce_new_comparisons() -> void:
	# The settings screen's "Interaction hints" toggle gates these nudges.
	if not bool(settings.get("show_hints", true)):
		return
	if GameState.is_puzzle_solved("puzzle_missing_door") or _door_split_scheduled:
		pass
	elif GameState.is_puzzle_available(GameState.get_puzzle("puzzle_missing_door")):
		_say("Two pictures of the same wall: the 1974 print and your own exposure. Compare them in the journal [TAB].", 4.6)
		return
	if not GameState.is_puzzle_solved("puzzle_portraits") and GameState.is_puzzle_available(GameState.get_puzzle("puzzle_portraits")):
		_say("Two portraits of the same family — and they disagree. Compare them in the journal [TAB].", 4.6)


# =============================================================================
# Photography mode
# =============================================================================

func _enter_photo_mode() -> void:
	if mode != Mode.PLAY:
		return
	AudioManager.play("ui_open.wav", -8.0)
	_set_mode(Mode.PHOTO)
	player.capture_settle_frames = 3
	hud.hide_prompt()
	_refresh_viewfinder_state()


func _exit_photo_mode() -> void:
	if mode != Mode.PHOTO:
		return
	AudioManager.play("ui_click.wav", -10.0)
	viewfinder.set_target("")
	viewfinder.set_hint("")
	_set_mode(Mode.PLAY)


func _on_capture_focus_changed(_point_id: String) -> void:
	if mode != Mode.PHOTO:
		return
	_refresh_viewfinder_state()


## Computes what the viewfinder shows right now: subject label, or a reposition /
## unavailable hint when the point is in frame but cannot be captured from here.
func _refresh_viewfinder_state() -> void:
	var point_id := player.get_capture_focus()
	if point_id == "":
		viewfinder.set_target("")
		viewfinder.set_hint("")
		return
	if not PhotoLibrary.is_point_unlocked(point_id):
		viewfinder.set_target("")
		viewfinder.set_hint("Nothing to photograph on that wall. Yet.")
		return
	var xz := Vector2(player.global_position.x, player.global_position.z)
	if not PhotoLibrary.is_position_valid(point_id, xz):
		var hint := PhotoVariants.get_position_hint(point_id)
		viewfinder.set_target("")
		viewfinder.set_hint("REPOSITION — " + (hint if hint != "" else "move closer to where this subject was first recorded."))
		return
	viewfinder.set_hint("")
	viewfinder.set_target(PhotoVariants.get_capture_point_label(point_id))


func _try_capture() -> void:
	if mode != Mode.PHOTO or _capture_cooldown > 0.0:
		return
	var point_id := player.get_capture_focus()
	if point_id == "":
		_refuse_capture("Nothing worth an exposure in frame. Aim at a subject the viewfinder names.", 3.0)
		return
	if not PhotoLibrary.is_point_unlocked(point_id):
		_refuse_capture("Nothing to photograph on that wall. Yet.", 2.6)
		return
	var xz := Vector2(player.global_position.x, player.global_position.z)
	if not PhotoLibrary.is_position_valid(point_id, xz):
		var hint := PhotoVariants.get_position_hint(point_id)
		_refuse_capture(hint if hint != "" else "Reposition — this subject must be photographed from where it was first recorded.", 4.0)
		return
	# Past this point the exposure is real: only now do the shutter and the
	# mirror flash fire. A refused capture used to sound and look like a taken
	# photograph, which read as a bug rather than as a refusal.
	_capture_cooldown = GameSettings.CAMERA_CAPTURE_COOLDOWN
	AudioManager.play("shutter.wav", -1.0)
	viewfinder.trigger_flash()
	var stamp := _clock_string()
	var rec := PhotoLibrary.capture(point_id, stamp)
	if rec == null:
		_say("The frame slipped. Try again.")
		return
	AudioManager.play("photo_reveal.wav", -6.0)
	AudioManager.play("capture_cue.wav", -10.0)
	_award_capture_evidence(point_id, rec)
	viewfinder.confirm("RECORDED  ·  %s  ·  %s" % [rec.captured_time, rec.photo_name])
	_say("Exposure taken: %s" % rec.photo_name, 2.6)


## A refused exposure: no shutter, no flash, just the dry click of a camera
## that is not going to fire from here.
func _refuse_capture(message: String, seconds: float) -> void:
	_capture_cooldown = 0.45
	AudioManager.play("ui_click.wav", -14.0)
	_say(message, seconds)


func _award_capture_evidence(point_id: String, _rec: PhotoRecord) -> void:
	match point_id:
		"cp_hall":
			EvidenceManager.surface("ev_contradiction_door")
		"cp_room17":
			EvidenceManager.surface("ev_contradiction_camera")
		"cp_photo_study":
			EvidenceManager.surface("ev_study_ready")


func _on_photo_added(rec: PhotoRecord, is_new: bool) -> void:
	if is_new and rec.capture_point_id != "":
		# First time this point has been captured: surface its evidence as pending.
		if rec.evidence_id != "" and not EvidenceManager.is_discovered(rec.evidence_id) and not EvidenceManager.is_pending(rec.evidence_id):
			EvidenceManager.surface(rec.evidence_id)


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
	_overlay_return_mode = Mode.JOURNAL
	_set_mode(Mode.READER)
	reader.open(rec)
	journal.visible = false


func _on_area_changed_audio(area_id: String) -> void:
	AudioManager.set_room(area_id)


func _open_photo_viewer(photo_id: String) -> void:
	if not PhotoLibrary.has_photo(photo_id):
		_say("That print is not in the archive yet.")
		return
	photo_viewer.open_photo(photo_id)


func _on_photo_viewer_closed() -> void:
	# Returns to whatever was underneath: the journal, which is where the player
	# opened it. Mode is untouched, so the journal's own state survives.
	if not journal.is_open():
		_refresh_input_and_ui()


func _on_journal_compare_requested(left_id: String, right_id: String) -> void:
	_overlay_return_mode = Mode.JOURNAL
	_set_mode(Mode.COMPARE)
	comparison.open_pair(left_id, right_id)
	journal.visible = false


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
		journal.visible = true
		journal.open(Journal.TAB_AUDIO if (record != null and record.kind == "recording") else Journal.TAB_DOCUMENTS)
		_set_mode(Mode.JOURNAL)
	else:
		_set_mode(Mode.PLAY)
		_refresh_focus_after_change()
		_announce_new_comparisons()
	_refresh_plate_camera()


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
		_announce_new_comparisons()


func _on_deduction_confirmed(puzzle: PuzzleDefinition, _result: Dictionary) -> void:
	if puzzle == null:
		return
	_refresh_plate_camera()
	if puzzle.id == "puzzle_missing_door":
		_schedule_missing_door_split(DOOR_SPLIT_DELAY)


func _on_puzzle_solved(puzzle_id: String) -> void:
	if puzzle_id == "puzzle_missing_door":
		_schedule_missing_door_split(DOOR_SPLIT_DELAY)


func _schedule_missing_door_split(delay: float) -> void:
	if _door_split_scheduled:
		return
	_door_split_scheduled = true
	if GameState.get_flag("room17_open"):
		return
	# The comparison overlay stays open while this timer runs on the main loop;
	# timers created on a paused node would not advance, so use an always-process
	# timer node added to the tree.
	var t := Timer.new()
	t.one_shot = true
	t.wait_time = delay
	t.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(t)
	t.timeout.connect(_apply_missing_door_split)
	t.start()


func _apply_missing_door_split() -> void:
	if GameState.get_flag("room17_open"):
		return
	_door_split_notice = true
	GameState.set_flag("room17_open", true)
	AudioManager.play("whisper_swell.wav", -8.0, 0.8)
	if world.hidden_door != null:
		world.hidden_door.split_open()
	_refresh_viewfinder_state()


func _on_hidden_door_opened() -> void:
	_say("The hall wall has let go. Room 17 is open — left of the radiator.", 5.0)


# =============================================================================
# Evidence / hints
# =============================================================================

func _on_evidence_discovered(item: EvidenceItem, is_new: bool) -> void:
	if mode == Mode.TITLE or item == null:
		return
	if is_new:
		hud.show_toast("NEW EVIDENCE — %s   ·   open the journal [TAB]" % item.title, 3.4)
	elif mode != Mode.READER and mode != Mode.JOURNAL and mode != Mode.COMPARE:
		hud.show_toast("Evidence filed — %s" % item.title, 2.6)


func _refresh_plate_camera() -> void:
	if world.plate_camera != null:
		world.plate_camera.refresh_from_state()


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


func _on_pause_journal() -> void:
	# Journal is reachable from the pause menu without leaving the pause state's
	# bookkeeping to chance: close the menu, then open the journal the normal way.
	pause_menu.close()
	_open_journal(Journal.TAB_CONNECTIONS)


func _on_pause_main_menu() -> void:
	# Leaving for the menu saves first: the player has been told the only way to
	# keep an investigation is to write it down, and a menu exit is not an
	# exception. If the write fails, the menu stays open and says so.
	if not GameState.save_game(player.get_save_transform(), _export_world_state()):
		pause_menu.set_status("Could not write the save file.")
		return
	pause_menu.close()
	_show_title()
	_say("Investigation saved. Continue from the main menu.")


func _on_pause_resume() -> void:
	pause_menu.close()
	_set_mode(Mode.PLAY)


func _on_pause_settings() -> void:
	AudioManager.play("ui_click.wav", -4.0)
	pause_menu.visible = false
	_open_settings(Mode.PAUSE)


func _on_pause_save() -> void:
	var ok := GameState.save_game(player.get_save_transform(), _export_world_state())
	if ok:
		pause_menu.set_status("Investigation saved — %s" % GameState.last_saved_at)
		AudioManager.play("ui_click.wav", -6.0)
	else:
		pause_menu.set_status("Could not write the save file.")


func _on_pause_load() -> void:
	# Validate before tearing the menu down. Closing first left the player in a
	# paused world with no UI and a dead ESC when the file could not be read.
	if not GameState.has_loadable_save():
		AudioManager.play("ui_click.wav", -8.0)
		pause_menu.set_status("No readable save file. Save the investigation first.")
		return
	if not _load_from_disk():
		pause_menu.set_status("That save could not be read. Nothing was changed.")
		return
	pause_menu.close()


func _on_pause_new_game() -> void:
	pause_menu.close()
	get_tree().paused = false
	GameState.boot_mode = "new"
	get_tree().reload_current_scene()


func _export_world_state() -> Dictionary:
	return {
		"hidden_door_open": world.hidden_door != null and world.hidden_door.is_open,
		"area": GameState.current_area,
	}


## Loads the save on disk. Returns false (leaving the current screen intact)
## when there is nothing usable to load, so callers never have to undo a
## half-finished transition.
func _load_from_disk() -> bool:
	var data := GameState.read_save()
	if data.is_empty():
		_say("No readable save found.")
		return false
	var state := GameState.apply_save(data)
	if state.is_empty():
		_say("The save file could not be read.")
		return false
	title_screen.close()
	chapter_screen.close()
	_announced_areas.clear()
	for a in GameState.AREAS:
		if GameState.has_visited(a):
			_announced_areas[a] = true
	# Re-apply world state from flags (apply_world_state opens the hidden door
	# when room17_open is set and reveals the note when the portrait was seen).
	_door_split_scheduled = false
	_door_split_notice = false
	world.apply_world_state()
	if GameState.get_flag("room17_open"):
		_door_split_scheduled = true
	elif GameState.is_puzzle_solved("puzzle_missing_door"):
		# Saved inside the split window (deduction filed, wall not yet open):
		# resume the split so the wall still opens on this load.
		_schedule_missing_door_split(DOOR_SPLIT_DELAY)
	# Player position: saved transform, or the area's entry point.
	player.teleport(world.spawn_position, world.spawn_yaw, 0.0)
	var p: Dictionary = state.get("player", {})
	if not p.is_empty():
		player.teleport(Vector3(float(p.get("x", 0.0)), float(p.get("y", 0.05)), float(p.get("z", 0.0))), float(p.get("yaw", 0.0)), float(p.get("pitch", 0.0)))
	else:
		AudioManager.set_room(GameState.current_area)
		var sp := world.get_area_spawn(GameState.current_area)
		player.teleport(sp["position"], float(sp["yaw"]), 0.0)
	GameState.intro_pending = false
	_ending_pending = false
	_refresh_plate_camera()
	if GameState.get_flag("chapter_completed"):
		_set_mode(Mode.ENDING)
		chapter_screen.open()
		return true
	_set_mode(Mode.PLAY)
	call_deferred("_refresh_hud_after_load")
	_say("Investigation restored.", 2.2)
	return true


func _refresh_hud_after_load() -> void:
	player.call_deferred("_update_focus")


func _on_quit() -> void:
	get_tree().quit()


# =============================================================================
# Chapter completion
# =============================================================================

func _finish_chapter() -> void:
	if GameState.get_flag("chapter_completed"):
		return
	GameState.complete_chapter()
	_ending_pending = true
	AudioManager.play("discovery_cue.wav", -4.0)


func _on_chapter_restart() -> void:
	chapter_screen.close()
	get_tree().paused = false
	GameState.boot_mode = "new"
	get_tree().reload_current_scene()


func _on_chapter_completed() -> void:
	# Called from the focus-note close once the chapter-end interaction has run.
	_set_mode(Mode.ENDING)
	chapter_screen.open()
