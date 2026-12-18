class_name ComparisonScreen
extends Control
## Photograph comparison interface (puzzle screen).
##
## Flow:
##  1. Two photographs side by side (A = archive / gallery, B = comparison
##     exposure). Either side can be replaced via "CHANGE…" so any two gallery
##     photographs can be laid together.
##  2. A list of candidate details. Selecting one shows a NEUTRAL observation
##     (it points the eye at the feature but never reveals the answer). The
##     player must ACCEPT at least `approval_threshold` details; only then does
##     "CONFIRM DEDUCTION" unlock — so the puzzle cannot be brute-forced with a
##     single guess.
##  3. Confirming checks the accepted set against the puzzle definition in
##     data/puzzles/*.json. A wrong detail is ruled out with its verdict; when
##     every accepted detail is correct the deduction is filed as evidence and
##     `deduction_confirmed` is emitted so main.gd can trigger world events.

signal closed()
signal deduction_confirmed(puzzle: PuzzleDefinition, result: Dictionary)

var _root: Control
var _open: bool = false
var _left_id: String = ""
var _right_id: String = ""
var _puzzle: PuzzleDefinition = null

var _left_image: TextureRect
var _right_image: TextureRect
# Shared view (Phase 2.5.6): both prints zoom and pan together, and both are
# fitted with the SAME scale factor, so a difference the player sees is a
# difference in the photographs and not in their presentation.
var _left_mount: Control = null
var _right_mount: Control = null
var _zoom_step: int = 0
var _pan: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _drag_from: Vector2 = Vector2.ZERO
var _zoom_label: Label = null
var _left_name: Label
var _right_name: Label
var _left_caption: Label
var _right_caption: Label
var _choice_list: VBoxContainer
var _choice_rows: Dictionary = {}     # choice_id -> {button, accept_button, label}
var _verdict_title: Label
var _verdict_body: Label
var _requirement: Label
var _confirm_button: Button
var _extra_holder: VBoxContainer
var _hint_label: Label

var _accepted: Dictionary = {}       # choice_id -> true
var _ruled_out: Dictionary = {}      # choice_id -> true
var _shown_verdict: String = ""      # text for the "verdict" presentation mode
var _shown_verdict_is_error: bool = false
var _last_verdict_text: String = ""
var _attempts: int = 0

var _picker_open: bool = false
var _picker_slot: String = ""
var _picker_overlay: Control = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)


func is_open() -> bool:
	return _open


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	# Keyboard access to the shared view: same zoom on both prints, no mouse.
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).keycode:
			KEY_EQUAL, KEY_KP_ADD:
				get_viewport().set_input_as_handled()
				zoom_by(1)
				return
			KEY_MINUS, KEY_KP_SUBTRACT:
				get_viewport().set_input_as_handled()
				zoom_by(-1)
				return
			KEY_R:
				get_viewport().set_input_as_handled()
				reset_view()
				return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("journal"):
		get_viewport().set_input_as_handled()
		if _picker_open:
			_close_picker()
		else:
			close()
		return
	if event.is_action_pressed("interact") and not _picker_open and _puzzle != null and _puzzle.solved:
		# [E] reads the filed deduction back into the analysis column.
		get_viewport().set_input_as_handled()
		_read_solved_deduction()


## Opens the comparison for a specific pair of photographs.
func open_pair(left_id: String, right_id: String) -> void:
	_left_id = left_id
	_right_id = right_id
	_open_screen()


## Opens the comparison for a puzzle definition (respecting its canonical sides).
func open_puzzle(puzzle: PuzzleDefinition) -> void:
	_left_id = puzzle.left_id
	_right_id = puzzle.right_id
	_open_screen()


func _open_screen() -> void:
	_open = true
	visible = true
	AudioManager.play("ui_open.wav", -6.0)
	_resolve_puzzle()
	_clear_case_state()
	_rebuild()


## Clears all per-case selection state (ticked details, ruled-out details, the
## verdict text). Called whenever the screen opens or the pair/puzzle changes,
## so nothing leaks from one comparison into another.
func _clear_case_state(_unused: int = 0) -> void:
	_accepted.clear()
	_ruled_out.clear()
	_shown_verdict = ""
	_shown_verdict_is_error = false
	_verdict_title_text = "Select a detail to inspect it."
	_attempts = 0
	if _verdict_body != null and is_instance_valid(_verdict_body):
		_verdict_body.text = ""
	if _verdict_title != null and is_instance_valid(_verdict_title):
		_verdict_title.text = _verdict_title_text
		_verdict_title.add_theme_color_override("font_color", GameSettings.COL_ACCENT)


var _locked_right_hint: String = ""

func _resolve_puzzle() -> void:
	_puzzle = null
	_locked_right_hint = ""
	for p in GameState.puzzles.values():
		var pd := p as PuzzleDefinition
		if (pd.left_id == _left_id and pd.right_id == _right_id) or (pd.left_id == _right_id and pd.right_id == _left_id):
			_puzzle = pd
			if pd.locked_right:
				_locked_right_hint = pd.right_locked_hint
			return


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	AudioManager.play("ui_click.wav", -6.0)
	closed.emit()


# =============================================================================
# Layout
# =============================================================================

func _rebuild() -> void:
	for c in _root.get_children():
		c.queue_free()
	_choice_rows.clear()
	_left_image = null
	_right_image = null
	_left_name = null
	_right_name = null
	_left_caption = null
	_right_caption = null
	_hint_label = null
	_picker_overlay = null
	_picker_open = false
	_root.add_child(UiTheme.scrim(0.95))
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 16)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(margin)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	margin.add_child(outer)
	# --- header
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	outer.add_child(header)
	var title_text := "PHOTOGRAPH COMPARISON"
	var sub_text := "Two photographs side by side. Any two photographs in your journal can be brought here."
	if _puzzle != null:
		title_text = _puzzle.title
		sub_text = _puzzle.prompt
	header.add_child(UiTheme.title_label(title_text, 24, GameSettings.COL_TEXT))
	header.add_child(UiTheme.spacer())
	header.add_child(UiTheme.body_label("[ESC] close", 13, GameSettings.COL_TEXT_FAINT))
	var prompt_lbl := UiTheme.body_label(sub_text, 14, GameSettings.COL_TEXT_DIM)
	prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	outer.add_child(prompt_lbl)
	outer.add_child(UiTheme.hsep(GameSettings.COL_BORDER_SOFT))
	# --- main columns
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 16)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(cols)
	cols.add_child(_build_photo_column("A", true))
	cols.add_child(_build_photo_column("B", false))
	var analysis := UiTheme.panel(Color(0.075, 0.075, 0.085, 0.98), GameSettings.COL_BORDER_SOFT, 1, 16)
	analysis.custom_minimum_size = Vector2(392, 0)
	analysis.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_child(analysis)
	_build_analysis(analysis)
	# --- footer
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	outer.add_child(footer)
	footer.add_child(UiTheme.body_label("Nothing is marked until you confirm it. Both photographs stay in your journal.", 12, GameSettings.COL_TEXT_FAINT))
	footer.add_child(UiTheme.spacer())
	var swap_btn := UiTheme.button("SWAP  A ⇄ B", Vector2(150, 36), 13)
	swap_btn.pressed.connect(_swap_sides)
	footer.add_child(swap_btn)
	var back_btn := UiTheme.button("CLOSE", Vector2(110, 36), 13)
	back_btn.pressed.connect(close)
	footer.add_child(back_btn)
	_refresh_photo_labels()
	_refresh_analysis()


func _build_photo_column(slot: String, is_left: bool) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	col.add_child(top)
	var side_title := "A — FIXED REFERENCE" if is_left else "B — COMPARISON"
	var side_lbl := UiTheme.body_label(side_title, 12, GameSettings.COL_ACCENT_DIM)
	side_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(side_lbl)
	top.add_child(UiTheme.spacer())
	var change_btn := UiTheme.button("CHANGE…", Vector2(96, 30), 12)
	change_btn.pressed.connect(_open_picker.bind("A" if is_left else "B"))
	top.add_child(change_btn)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", GameSettings.make_panel_style(Color(0.025, 0.025, 0.03, 1.0), GameSettings.COL_BORDER, 1, 5))
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(frame)
	var mount := Control.new()
	mount.clip_contents = true
	mount.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mount.mouse_filter = Control.MOUSE_FILTER_STOP
	frame.add_child(mount)
	var tr := TextureRect.new()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mount.add_child(tr)
	var name_lbl := UiTheme.body_label("", 15, GameSettings.COL_TEXT)
	name_lbl.clip_text = true
	col.add_child(name_lbl)
	var cap := UiTheme.body_label("", 12, GameSettings.COL_TEXT_FAINT)
	cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cap.custom_minimum_size = Vector2(0, 36)
	col.add_child(cap)
	if is_left:
		_left_mount = mount
		_left_image = tr
		_left_name = name_lbl
		_left_caption = cap
	else:
		_right_mount = mount
		_right_image = tr
		_right_name = name_lbl
		_right_caption = cap
	return col


func _texture_for(rec: PhotoRecord) -> Texture2D:
	if rec == null:
		return null
	var path := rec.resolve_image_path(GameState.get_flag("environment_changed"))
	if path != "" and ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _refresh_photo_labels() -> void:
	var left := PhotoLibrary.get_photo(_left_id)
	var right := PhotoLibrary.get_photo(_right_id)
	if _left_image != null:
		_left_image.texture = _texture_for(left)
	if _right_image != null:
		_right_image.texture = _texture_for(right)
	if _left_name != null:
		_left_name.text = left.photo_name if left != null else "—"
	if _right_name != null:
		_right_name.text = right.photo_name if right != null else "—"
	if _left_caption != null:
		_left_caption.text = _caption_for(left, true)
	if _right_caption != null:
		_right_caption.text = _caption_for(right, false)
	if _right_name != null and _right_name.text == "—" and _locked_right_hint != "":
		_right_name.text = "No exposure yet — see the analysis column"


func _caption_for(rec: PhotoRecord, is_left: bool) -> String:
	if rec == null:
		return ""
	var lines: Array[String] = []
	if rec.capture_point_id != "":
		lines.append("Your exposure" + ((" · " + rec.captured_time) if rec.captured_time != "" else ""))
	elif rec.source == "archive":
		lines.append("Print found in Blackwood House")
	else:
		lines.append("Gallery photograph")
	if rec.location != "":
		lines.append(rec.location)
	if _puzzle != null:
		var in_puzzle := rec.id == _puzzle.left_id or rec.id == _puzzle.right_id
		if not in_puzzle:
			lines.append("Not the photograph this case file calls for.")
	return "  ·  ".join(lines)


const VIEW_ZOOMS := [1.0, 1.5, 2.2, 3.0]


func zoom() -> float:
	return float(VIEW_ZOOMS[clampi(_zoom_step, 0, VIEW_ZOOMS.size() - 1)])


func zoom_by(direction: int) -> void:
	var before := _zoom_step
	_zoom_step = clampi(_zoom_step + direction, 0, VIEW_ZOOMS.size() - 1)
	if _zoom_step != before:
		AudioManager.play("ui_click.wav", -14.0)
	if _zoom_step == 0:
		_pan = Vector2.ZERO
	_apply_view()


func reset_view() -> void:
	_zoom_step = 0
	_pan = Vector2.ZERO
	AudioManager.play("ui_click.wav", -14.0)
	_apply_view()


func pan_by(delta: Vector2) -> void:
	_pan += delta
	_apply_view()


## One fit factor for both prints: the smaller of the two fits, so neither
## photograph is shown at a scale the other cannot match.
func _shared_fit() -> float:
	var fits: Array = []
	for pair in [[_left_mount, _left_image], [_right_mount, _right_image]]:
		var mount: Control = pair[0]
		var img: TextureRect = pair[1]
		if mount == null or img == null or img.texture == null:
			continue
		var avail := mount.size
		if avail.x <= 1.0 or avail.y <= 1.0:
			continue
		var ts := Vector2(img.texture.get_width(), img.texture.get_height())
		if ts.x <= 0.0 or ts.y <= 0.0:
			continue
		fits.append(minf(avail.x / ts.x, avail.y / ts.y))
	if fits.is_empty():
		return 1.0
	var best: float = float(fits[0])
	for f in fits:
		best = minf(best, float(f))
	return best


func _apply_view() -> void:
	var fit := _shared_fit()
	var limit := Vector2.ZERO
	for pair in [[_left_mount, _left_image], [_right_mount, _right_image]]:
		var mount: Control = pair[0]
		var img: TextureRect = pair[1]
		if mount == null or img == null or img.texture == null:
			continue
		var ts := Vector2(img.texture.get_width(), img.texture.get_height())
		var shown := ts * fit * zoom()
		# Clamp the shared pan to the tighter of the two overscans, so neither
		# print is ever dragged past its own edge.
		var over := (shown - mount.size) * 0.5
		if limit == Vector2.ZERO:
			limit = over
		else:
			limit = Vector2(minf(limit.x, over.x), minf(limit.y, over.y))
	if _zoom_label != null:
		_zoom_label.position = Vector2(maxf(0.0, size.x - 300.0), 12.0)
	for pair in [[_left_mount, _left_image], [_right_mount, _right_image]]:
		var mount: Control = pair[0]
		var img: TextureRect = pair[1]
		if mount == null or img == null or img.texture == null:
			continue
		var ts := Vector2(img.texture.get_width(), img.texture.get_height())
		var shown := ts * fit * zoom()
		var p := Vector2(clampf(_pan.x, -maxf(limit.x, 0.0), maxf(limit.x, 0.0)),
			clampf(_pan.y, -maxf(limit.y, 0.0), maxf(limit.y, 0.0)))
		img.size = shown
		img.position = (mount.size - shown) * 0.5 + p
	if _zoom_label == null or not is_instance_valid(_zoom_label):
		_zoom_label = UiTheme.mono_label("", GameSettings.FS_MICRO, GameSettings.COL_TEXT_FAINT)
		_zoom_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_zoom_label)
	# Visible state, not just a working feature: the player has to be able to see
	# what scale they are comparing at.
	_zoom_label.text = "ZOOM %.1f×    ·    [+/−] zoom   [R] reset" % zoom()


func _gui_input(event: InputEvent) -> void:
	if not is_open():
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			zoom_by(1)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			zoom_by(-1)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
			_drag_from = mb.position
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		pan_by(mm.position - _drag_from)
		_drag_from = mm.position


func _build_analysis(panel: PanelContainer) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	v.add_child(UiTheme.body_label("ANALYSIS", 12, GameSettings.COL_ACCENT_DIM))
	_verdict_title = UiTheme.body_label("Select a detail to inspect it.", 14, GameSettings.COL_ACCENT)
	_verdict_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_verdict_title)
	_verdict_body = UiTheme.body_label("", 14, GameSettings.COL_TEXT)
	_verdict_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_verdict_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_verdict_body.custom_minimum_size = Vector2(0, 64)
	v.add_child(_verdict_body)
	v.add_child(UiTheme.hsep(GameSettings.COL_BORDER_SOFT))
	var hint := UiTheme.body_label("Tick the details that changed, then confirm. At least %d must be ticked." % maxi(1, _approval_threshold()), 12, GameSettings.COL_TEXT_FAINT)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.name = "AnalysisHint"
	v.add_child(hint)
	_hint_label = hint
	_choice_list = VBoxContainer.new()
	_choice_list.add_theme_constant_override("separation", 3)
	v.add_child(_choice_list)
	_extra_holder = VBoxContainer.new()
	_extra_holder.add_theme_constant_override("separation", 4)
	v.add_child(_extra_holder)
	v.add_child(UiTheme.spacer(false, true))
	v.add_child(UiTheme.hsep(GameSettings.COL_BORDER_SOFT))
	_requirement = UiTheme.body_label("", 12, GameSettings.COL_TEXT_FAINT)
	_requirement.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_requirement.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(_requirement)
	_confirm_button = UiTheme.button("CONFIRM DEDUCTION", Vector2(0, 44), 15)
	_confirm_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_button.pressed.connect(_on_confirm_pressed)
	v.add_child(_confirm_button)


func _approval_threshold() -> int:
	if _puzzle == null:
		return 1
	# Never demand more ticked details than there are details still in play:
	# once wrong ones are ruled out the requirement shrinks so the puzzle can
	# always be completed by elimination.
	var base: int = maxi(1, _puzzle.approval_threshold)
	var remaining := 0
	for ch in _puzzle.choices:
		if not _ruled_out.has(str(ch.get("id", ""))):
			remaining += 1
	return clampi(mini(base, remaining), 1, base)


## True when the case file records a contradiction rather than a deduction
## (puzzle_portraits: the screen reports CONTRADICTION RECORDED, not a solution).
func _is_contradiction_case() -> bool:
	if _puzzle == null:
		return false
	if _puzzle.id == "puzzle_portraits":
		return true
	return str(_puzzle.get_correct_choice().get("evidence_id", "")) == "ev_contradiction_portraits"


func _set_analysis_hint(text: String) -> void:
	# Prefer the label built by the current layout: after a rebuild the previous
	# layout's nodes are only queue_free()'d and would be found first by a name search.
	var hint_lbl := _hint_label
	if hint_lbl == null or not is_instance_valid(hint_lbl) or not hint_lbl.is_inside_tree():
		hint_lbl = _root.find_child("AnalysisHint", true, false) as Label
	if hint_lbl != null:
		hint_lbl.text = text


## Rebuilds the candidate-detail rows and the confirm button state from the
## current puzzle / selection / verdict state.
func _refresh_analysis() -> void:
	if _choice_list == null:
		return
	for c in _choice_list.get_children():
		c.queue_free()
	_choice_rows.clear()
	for c in _extra_holder.get_children():
		c.queue_free()
	# --- no puzzle matched
	if _puzzle == null:
		var none := UiTheme.body_label("No case file matches this pair.\n\nYou can still lay any two photographs side by side and study them. Only a pair the investigation has registered can produce a formal deduction — check the photographs you have found and taken against each other.", 13, GameSettings.COL_TEXT_DIM)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_choice_list.add_child(none)
		_confirm_button.disabled = true
		_confirm_button.text = "NO DEDUCTION REGISTERED FOR THIS PAIR"
		_requirement.text = ""
		_set_analysis_hint("No case file is attached to this pair — study the two photographs freely.")
		return
	# --- solved: read-only summary
	if _puzzle.solved:
		var correct := _puzzle.get_correct_choice()
		var solved_lbl := UiTheme.body_label("■  %s   ✓" % str(correct.get("label", "—")), 15, GameSettings.COL_OK)
		solved_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_choice_list.add_child(solved_lbl)
		var verdict_lbl := UiTheme.body_label(str(correct.get("verdict", "")), 13, GameSettings.COL_TEXT_DIM)
		verdict_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		verdict_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_choice_list.add_child(verdict_lbl)
		var solved_is_contra := _is_contradiction_case()
		if _shown_verdict == "":
			# Solved before this screen opened (reopened from the journal): show
			# the filed verdict text and its standing title straight away.
			_shown_verdict = str(correct.get("verdict", ""))
			_shown_verdict_is_error = false
			_verdict_title_text = "CONTRADICTION RECORDED" if solved_is_contra else "DEDUCTION CONFIRMED"
		_verdict_title.text = _verdict_title_text
		_verdict_title.add_theme_color_override("font_color", GameSettings.COL_OK)
		_verdict_body.text = _shown_verdict
		_confirm_button.disabled = true
		_confirm_button.text = "RECORDED" if solved_is_contra else "CONFIRMED"
		_requirement.text = ("Filed in the journal under CONTRADICTIONS — recorded, not resolved.  [E] read the record." if solved_is_contra else "Filed in the journal under DEDUCTION.  [E] read the deduction.")
		_set_analysis_hint("This comparison is already filed — nothing further needs ticking. Press [E] to read it again.")
		return
	# --- the right-hand photograph is the player's own exposure and does not exist yet
	if _locked_right_hint != "" and not PhotoLibrary.has_photo(_puzzle.right_id):
		var lk := UiTheme.body_label("MISSING EXPOSURE\n\n" + _locked_right_hint, 14, GameSettings.COL_ACCENT)
		lk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_choice_list.add_child(lk)
		_confirm_button.disabled = true
		_confirm_button.text = "NO EXPOSURE TO COMPARE YET"
		_requirement.text = ""
		_set_analysis_hint("This case file needs your own exposure of the subject before the pair can be compared.")
		return
	# --- active puzzle: selectable detail rows
	for ch in _puzzle.choices:
		var cid := str(ch.get("id", ""))
		var label := str(ch.get("label", cid))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.name = "ChoiceRow_" + cid
		_choice_list.add_child(row)
		var ruled := _ruled_out.has(cid)
		var accepted := _accepted.has(cid)
		var mark := "□"
		var col := GameSettings.COL_TEXT_DIM
		if accepted:
			mark = "■"
			col = GameSettings.COL_ACCENT
		elif ruled:
			mark = "×"
			col = GameSettings.COL_TEXT_FAINT
		# The detail label wraps onto as many lines as it needs (no clipping, no
		# ellipsis) so every detail is readable in full; the tick control stays in
		# its own fixed-width column, aligned with the first line of the label.
		var b := UiTheme.text_button("%s  %s" % [mark, label], 15, col)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.clip_text = false
		b.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		b.disabled = ruled
		b.pressed.connect(_inspect_choice.bind(cid))
		b.focus_entered.connect(_inspect_choice.bind(cid))
		row.add_child(b)
		var acc_btn := UiTheme.text_button("TICK  ✓" if not accepted else "UNTICK", 12, GameSettings.COL_TEXT_FAINT if not accepted else GameSettings.COL_ACCENT)
		acc_btn.custom_minimum_size = Vector2(84, 26)
		acc_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		acc_btn.disabled = ruled
		acc_btn.pressed.connect(_toggle_accept.bind(cid))
		row.add_child(acc_btn)
		_choice_rows[cid] = {"button": b, "accept": acc_btn, "row": row}
	# --- verdict text takes priority over the inspection text once one exists
	if _shown_verdict != "":
		_verdict_title.text = _verdict_title_text
		_verdict_title.add_theme_color_override("font_color", GameSettings.COL_DANGER if _shown_verdict_is_error else GameSettings.COL_ACCENT)
		_verdict_body.text = _shown_verdict
	# --- requirement + confirm
	var threshold := _approval_threshold()
	_set_analysis_hint("Tick the details that changed, then confirm. At least %d must be ticked." % threshold)
	_confirm_button.disabled = _accepted.size() < threshold
	_confirm_button.text = "CONFIRM DEDUCTION"
	if _accepted.is_empty():
		_requirement.text = "Ticked: 0 of %d required before you can confirm." % threshold
	else:
		var names: Array[String] = []
		for cid in _accepted.keys():
			names.append(str(_puzzle.get_choice(str(cid)).get("label", cid)))
		_requirement.text = "Your notes: %s\nTicked %d / %d minimum." % [", ".join(names), _accepted.size(), threshold]

var _verdict_title_text: String = ""


func _inspect_choice(choice_id: String) -> void:
	if _puzzle == null:
		return
	if _ruled_out.has(choice_id):
		return
	if _shown_verdict != "":
		# A standing verdict (confirmed deduction, rule-out) stays on screen until
		# the player ticks or unticks something: inspecting another row must not
		# replace its title or text.
		return
	AudioManager.play("ui_click.wav", -10.0)
	var ch := _puzzle.get_choice(choice_id)
	_shown_verdict_is_error = false
	_verdict_title_text = "OBSERVATION — " + str(ch.get("label", choice_id)).to_upper()
	_verdict_title.text = _verdict_title_text
	_verdict_title.add_theme_color_override("font_color", GameSettings.COL_ACCENT)
	_verdict_body.text = _neutral_observation(ch)


## Neutral pointer text: names where to look, never whether it changed.
func _neutral_observation(ch: Dictionary) -> String:
	var hint := str(ch.get("hint", "")).strip_edges()
	var text := "Where to look: %s\nKeep both exposures in view before you tick this detail." % hint
	if _accepted.has(str(ch.get("id", ""))):
		text += "\n\nTicked in your notes. Untick it if you change your mind."
	return text


func _toggle_accept(choice_id: String) -> void:
	if _puzzle == null or _puzzle.solved or _ruled_out.has(choice_id):
		return
	if not _choice_rows.has(choice_id):
		return
	AudioManager.play("ui_click.wav", -8.0)
	if _accepted.has(choice_id):
		_accepted.erase(choice_id)
	else:
		_accepted[choice_id] = true
	# changing the notes supersedes whatever verdict was standing
	_shown_verdict = ""
	_shown_verdict_is_error = false
	_verdict_title_text = "Select a detail to inspect it."
	_refresh_analysis()
	_inspect_choice(choice_id)


func _on_confirm_pressed() -> void:
	if _puzzle == null or _puzzle.solved:
		return
	if _accepted.size() < _approval_threshold():
		return
	_attempts += 1
	var wrong: Array[String] = []
	var right: Array[String] = []
	for cid in _accepted.keys():
		var c := str(cid)
		if _puzzle.get_choice(c).is_empty():
			continue
		if bool(_puzzle.get_choice(c).get("correct", false)):
			right.append(c)
		else:
			wrong.append(c)
	if wrong.is_empty() and not right.is_empty():
		var correct_id: String = right[0]
		# File the deduction in the central state first (this unlocks the journal
		# entry and marks the puzzle solved), then register evidence and notify.
		var res := GameState.submit_choice(_puzzle.id, correct_id)
		var ev_id := str(res.get("evidence_id", ""))
		if ev_id != "":
			EvidenceManager.surface(ev_id)
		_shown_verdict = str(res.get("verdict", ""))
		_shown_verdict_is_error = false
		# A comparison that records a contradiction without resolving anything
		# (puzzle_portraits) is filed as a contradiction, not a deduction.
		var is_contradiction := _is_contradiction_case() or str(res.get("evidence_id", "")) == "ev_contradiction_portraits"
		_verdict_title_text = "CONTRADICTION RECORDED" if is_contradiction else "DEDUCTION CONFIRMED"
		_verdict_body.text = _shown_verdict
		AudioManager.play("discovery_cue.wav", -3.0)
		_refresh_analysis()
		# reaction line + new evidence note under the list
		var reaction := str(res.get("reaction", ""))
		if reaction != "":
			var rl := UiTheme.label(reaction, GameSettings.FONT_BODY_ITALIC, 14, GameSettings.COL_ACCENT)
			rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_extra_holder.add_child(rl)
		if ev_id != "" and EvidenceManager.exists(ev_id):
			var note := UiTheme.body_label("✎ New evidence filed: " + EvidenceManager.get_item(ev_id).title, 13, GameSettings.COL_TEXT_DIM)
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_extra_holder.add_child(note)
		deduction_confirmed.emit(_puzzle, res)
		return
	# Wrong deduction: rule out every wrongly ticked detail.
	for cid in wrong:
		_ruled_out[cid] = true
	_accepted.clear()
	var first_wrong := _puzzle.get_choice(wrong[0])
	_shown_verdict = str(first_wrong.get("verdict", "")) + "\n\nThe deduction was not accepted. That detail is ruled out. (Attempt %d)" % _attempts
	_shown_verdict_is_error = true
	_verdict_title_text = "NOT PROVEN — " + str(first_wrong.get("label", "")).to_upper()
	AudioManager.play("ui_click.wav", -14.0)
	_refresh_analysis()


## Shows the confirmed deduction again (the verdict text the puzzle filed).
func _read_solved_deduction() -> void:
	if _puzzle == null or not _puzzle.solved:
		return
	var correct := _puzzle.get_correct_choice()
	var verdict := str(correct.get("verdict", ""))
	var prefix := "CONTRADICTION RECORDED" if _is_contradiction_case() else "DEDUCTION CONFIRMED"
	_shown_verdict = verdict
	_shown_verdict_is_error = false
	_verdict_title_text = prefix + " — " + str(correct.get("label", "")).to_upper()
	_verdict_title.text = _verdict_title_text
	_verdict_title.add_theme_color_override("font_color", GameSettings.COL_OK)
	_verdict_body.text = _shown_verdict
	AudioManager.play("ui_click.wav", -10.0)


func _swap_sides() -> void:
	var tmp := _left_id
	_left_id = _right_id
	_right_id = tmp
	_resolve_puzzle()
	_clear_case_state()
	_rebuild()


# =============================================================================
# Photograph picker overlay ("CHANGE…")
# =============================================================================

func _open_picker(slot: String) -> void:
	if _picker_open:
		return
	_picker_slot = slot
	_picker_open = true
	AudioManager.play("ui_click.wav", -8.0)
	_picker_overlay = Control.new()
	_picker_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_picker_overlay)
	_picker_overlay.add_child(UiTheme.scrim(0.93))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picker_overlay.add_child(center)
	var panel := UiTheme.panel(Color(0.08, 0.08, 0.09, 0.99), GameSettings.COL_BORDER, 1, 24)
	panel.custom_minimum_size = Vector2(600, 430)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var t := UiTheme.title_label("CHOOSE A PHOTOGRAPH FOR SIDE %s" % _picker_slot, 20, GameSettings.COL_ACCENT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var x := UiTheme.button("CANCEL", Vector2(90, 30), 12)
	x.pressed.connect(_close_picker)
	head.add_child(x)
	v.add_child(UiTheme.body_label("Photographs currently in the journal:", 13, GameSettings.COL_TEXT_FAINT))
	v.add_child(UiTheme.hsep(GameSettings.COL_BORDER_SOFT))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for rec in PhotoLibrary.get_all():
		var current := (rec.id == _left_id) if _picker_slot == "A" else (rec.id == _right_id)
		var other := (rec.id == _right_id) if _picker_slot == "A" else (rec.id == _left_id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		list.add_child(row)
		var thumb := TextureRect.new()
		thumb.texture = _texture_for(rec)
		thumb.custom_minimum_size = Vector2(88, 66)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		row.add_child(thumb)
		var b := UiTheme.text_button(rec.photo_name + ("   · in this slot" if current else ""), 14, GameSettings.COL_ACCENT if current else GameSettings.COL_TEXT)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.disabled = other
		b.pressed.connect(_pick_photo.bind(rec.id))
		row.add_child(b)


func _pick_photo(photo_id: String) -> void:
	AudioManager.play("ui_click.wav", -8.0)
	if _picker_slot == "A":
		_left_id = photo_id
	else:
		_right_id = photo_id
	_close_picker()
	if _left_id == _right_id:
		return
	_resolve_puzzle()
	_clear_case_state()
	_rebuild()


func _close_picker() -> void:
	_picker_open = false
	if _picker_overlay != null and is_instance_valid(_picker_overlay):
		_picker_overlay.queue_free()
	_picker_overlay = null



func _process(_delta: float) -> void:
	# The view is four assignments; re-applying it each frame keeps zoom and pan
	# correct after a texture swap, a resolution change or a picker close, which
	# is cheaper and far more robust than signalling every one of those paths.
	# Unconditionally: the prints now live in clipped mounts, which do not size
	# themselves from their texture the way a bare TextureRect did. Without this
	# running every frame after a texture swap the mounts render black.
	if _open:
		_apply_view()
