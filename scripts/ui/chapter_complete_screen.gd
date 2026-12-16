class_name ChapterCompleteScreen
extends Control
## Chapter 01 completion card. Shown once the player has examined Adrian's file
## and the final recording and then closed the file with the plate camera
## ("Take the last frame"). Reports what the chapter's file contains without
## naming a culprit or explaining the house.

signal restart_requested()
signal quit_requested()

var _root: Control
var _open: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)


func is_open() -> bool:
	return _open


func open() -> void:
	_open = true
	visible = true
	_rebuild()


func close() -> void:
	_open = false
	visible = false


func _rebuild() -> void:
	for c in _root.get_children():
		c.queue_free()
	_root.add_child(UiTheme.scrim(0.96))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel := UiTheme.panel(Color(0.06, 0.06, 0.07, 0.99), GameSettings.COL_BORDER_SOFT, 1, 40)
	panel.custom_minimum_size = Vector2(760, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	var head := UiTheme.body_label("CHAPTER 01 COMPLETE", 13, GameSettings.COL_ACCENT_DIM)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)
	var t := UiTheme.title_label("THE ASSIGNMENT — CLOSED", 36, GameSettings.COL_TEXT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var quote := UiTheme.body_label("“You were expected, Mr. Cole.”", 19, GameSettings.COL_ACCENT)
	quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(quote)
	v.add_child(UiTheme.hsep(GameSettings.COL_BORDER_SOFT))

	# --- Case file statistics ------------------------------------------------
	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 4)
	v.add_child(stats)
	stats.add_child(_stat_row("Time on the assignment", GameSettings.format_time_seconds(GameState.play_time)))
	stats.add_child(_stat_row("Photographs in the journal", "%d  (%d found, %d taken)" % [PhotoLibrary.count(), PhotoLibrary.count() - PhotoLibrary.capture_count(), PhotoLibrary.capture_count()]))
	stats.add_child(_stat_row("Evidence records", "%d of %d" % [EvidenceManager.get_discovered_items().size(), EvidenceManager.get_all_items().size()]))
	stats.add_child(_stat_row("Pending evidence not yet filed", str(EvidenceManager.pending_count())))
	var solved := GameState.solved_puzzle_count()
	var total := GameState.puzzles.size()
	stats.add_child(_stat_row("Puzzles resolved", "%d of %d" % [solved, total]))
	var areas := 0
	for a in GameState.AREAS:
		if GameState.has_visited(a):
			areas += 1
	stats.add_child(_stat_row("Areas explored", "%d of %d" % [areas, GameState.AREAS.size()]))

	v.add_child(UiTheme.hsep(GameSettings.COL_BORDER_SOFT))

	# --- Unresolved threads ---------------------------------------------------
	v.add_child(UiTheme.body_label("THE FILE REMAINS OPEN", 12, GameSettings.COL_ACCENT_DIM))
	var threads: Array[String] = []
	if not GameState.is_puzzle_solved("puzzle_missing_door"):
		threads.append("• The missing door in the main hall was never compared.")
	if not GameState.is_puzzle_solved("puzzle_portraits"):
		threads.append("• The two family portraits were never compared — the contradiction stands on record.")
	threads.append("• The two portraits disagree: four people in one, three in the other. Nothing on file says which was altered.")
	threads.append("• The Contractor's identity is not established. The dictaphone and the spool share one voice.")
	threads.append("• Adrian Cole's connection to Room 17, and to the house, is recorded but not resolved.")
	for th in threads:
		var l := UiTheme.body_label(th, 14, GameSettings.COL_TEXT_DIM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(l)

	v.add_child(UiTheme.hsep(GameSettings.COL_BORDER_SOFT))
	var body := UiTheme.body_label("The last frame is in the holder. The archive box is empty. In the morning the survey will find Room 17 open, and the surveyor will find no one in it. Whatever kept the room kept it for him — and the house has not said whether it was finished with him.", 15, GameSettings.COL_TEXT_DIM)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	var thanks := UiTheme.body_label("Thank you for playing THE LAST FRAME — Chapter 01: The Assignment.", 13, GameSettings.COL_TEXT_FAINT)
	thanks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(thanks)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var b_again := UiTheme.button("PLAY AGAIN", Vector2(210, 44), 14)
	b_again.pressed.connect(func() -> void: restart_requested.emit())
	row.add_child(b_again)
	var b_quit := UiTheme.button("QUIT TO DESKTOP", Vector2(210, 44), 14)
	b_quit.pressed.connect(func() -> void: quit_requested.emit())
	row.add_child(b_quit)


func _stat_row(name_text: String, value_text: String) -> Control:
	var row := HBoxContainer.new()
	var l := UiTheme.body_label(name_text, 15, GameSettings.COL_TEXT_DIM)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	row.add_child(UiTheme.body_label(value_text, 15, GameSettings.COL_TEXT))
	return row
