class_name Journal
extends Control
## The investigation journal (TAB): five sections —
##   PHOTOGRAPHS   gallery: archive prints + the player's exposures (compare A/B)
##   DOCUMENTS     letter, blueprint, cards, notes, files the player has read
##   AUDIO RECORDS recordings (dictaphone cylinders, spool reels) — replay transcript
##   CONNECTIONS   evidence records E001.. / O.. / N.. / P.. / D.. with reliability
##   CONTRADICTIONS evidence records that record a disagreement (C..), unresolved
##
## A pure view over PhotoLibrary / DocumentLibrary / EvidenceManager; it never
## owns data. Every evidence record shows: evidence ID, name, description, type,
## discovery state and reliability (Verified / Contradicted / Unresolved /
## Manipulated). Reliability can be changed by the player; "Manipulated" is only
## ever set by an explicit player choice.

signal closed()
signal open_document_requested(doc_id: String)
signal compare_requested(left_id: String, right_id: String)
signal photo_viewer_requested(photo_id: String)

const TAB_PHOTOGRAPHS := "photographs"
const TAB_DOCUMENTS := "documents"
const TAB_AUDIO := "audio"
const TAB_CONNECTIONS := "connections"
const TAB_CONTRADICTIONS := "contradictions"

var current_tab: String = TAB_CONNECTIONS
var _selected_photo_id: String = ""
var _selected_doc_id: String = ""
var _selected_evidence_id: String = ""
var _marked_left_id: String = ""
var _marked_right_id: String = ""
var _tab_buttons: Dictionary = {}
var _left_list: VBoxContainer
var _right_pane: PanelContainer
var _status_label: Label
var _root: Control
var _open: bool = false
var _rebuilding: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	EvidenceManager.evidence_changed.connect(_on_data_changed)
	PhotoLibrary.gallery_changed.connect(_on_data_changed)
	DocumentLibrary.document_read.connect(func(_r: DocumentRecord) -> void: _on_data_changed())
	GameState.puzzle_solved.connect(func(_id: String) -> void: _on_data_changed())


func is_open() -> bool:
	return _open


func _on_data_changed() -> void:
	# Data can change mid-rebuild (e.g. filing an item emits evidence_changed);
	# defer so we never free controls from inside a signal they triggered.
	if _open and not _rebuilding:
		call_deferred("_deferred_rebuild")


func _deferred_rebuild() -> void:
	if _open and is_inside_tree():
		_rebuild()


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("journal") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func open(tab: String = "") -> void:
	if tab != "":
		current_tab = tab
	_open = true
	visible = true
	AudioManager.play("paper_rattle.wav", -8.0)
	_rebuild()


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	AudioManager.play("ui_click.wav", -8.0)
	closed.emit()


func _switch_tab(tab: String) -> void:
	current_tab = tab
	AudioManager.play("ui_click.wav", -8.0)
	_rebuild()


func _contradiction_items() -> Array[EvidenceItem]:
	var out: Array[EvidenceItem] = []
	for it in EvidenceManager.get_all_items():
		if it.journal_state == "hidden":
			continue
		if it.type == "contradiction":
			out.append(it)
	return out


func _connection_items() -> Array[EvidenceItem]:
	var out: Array[EvidenceItem] = []
	for it in EvidenceManager.get_all_items():
		if it.journal_state == "hidden":
			continue
		if it.type != "contradiction":
			out.append(it)
	return out


func _rebuild() -> void:
	_rebuilding = true
	for c in _root.get_children():
		c.queue_free()
	_tab_buttons.clear()
	_root.add_child(UiTheme.scrim(0.94))
	# margin frame
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 44)
	margin.add_theme_constant_override("margin_right", 44)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 26)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(margin)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	margin.add_child(outer)
	# --- header
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 18)
	outer.add_child(header)
	var head_box := VBoxContainer.new()
	head_box.add_theme_constant_override("separation", 2)
	head_box.add_child(UiTheme.tracked_label("BLACKWOOD HOUSE  ·  INVESTIGATION FILE", GameSettings.FS_MICRO, GameSettings.COL_ACCENT_DIM, 3))
	head_box.add_child(UiTheme.title_label("JOURNAL", GameSettings.FS_HEAD, GameSettings.COL_TEXT))
	header.add_child(head_box)
	var sub := UiTheme.body_label("Chapter 01 — The Assignment  ·  first floor", GameSettings.FS_SMALL, GameSettings.COL_TEXT_FAINT)
	sub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(sub)
	header.add_child(UiTheme.spacer())
	header.add_child(UiTheme.tracked_label("[TAB]  CLOSE", GameSettings.FS_MICRO, GameSettings.COL_TEXT_FAINT, 2))
	# --- tab bar
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	outer.add_child(tabs)
	var pending := EvidenceManager.pending_count()
	var conn := _connection_items()
	var contra := _contradiction_items()
	var docs := DocumentLibrary.get_discovered("document")
	var recs := DocumentLibrary.get_discovered("recording")
	var tab_defs := [
		[TAB_PHOTOGRAPHS, "PHOTOGRAPHS (%d)" % PhotoLibrary.count()],
		[TAB_DOCUMENTS, "DOCUMENTS (%d)" % docs.size()],
		[TAB_AUDIO, "AUDIO RECORDS (%d)" % recs.size()],
		[TAB_CONNECTIONS, "CONNECTIONS (%d)%s" % [conn.size(), ("  ·  %d NEW" % pending) if pending > 0 else ""]],
		[TAB_CONTRADICTIONS, "CONTRADICTIONS (%d)" % contra.size()],
	]
	for def in tab_defs:
		var tab_id := str(def[0])
		var b := UiTheme.text_button(str(def[1]), GameSettings.FS_SMALL, GameSettings.COL_TEXT_DIM)
		b.custom_minimum_size = Vector2(212, 38)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.focus_mode = Control.FOCUS_ALL
		if tab_id == current_tab:
			b.add_theme_color_override("font_color", GameSettings.COL_ACCENT)
			b.add_theme_font_override("font", GameSettings.load_ttf(GameSettings.FONT_UI_BOLD))
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.14, 0.13, 0.115, 1.0)
			sb.border_color = GameSettings.COL_ACCENT_DIM
			sb.border_width_bottom = 2
			sb.set_content_margin_all(6)
			b.add_theme_stylebox_override("normal", sb)
		b.pressed.connect(_switch_tab.bind(tab_id))
		tabs.add_child(b)
		_tab_buttons[tab_id] = b
	tabs.add_child(UiTheme.spacer())
	var compare_note := UiTheme.body_label("", 13, GameSettings.COL_TEXT_FAINT)
	compare_note.name = "CompareNote"
	tabs.add_child(compare_note)
	outer.add_child(UiTheme.hsep(GameSettings.COL_BORDER_SOFT))
	# --- body: left list + right detail
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 20)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(body)
	var left_scroll := ScrollContainer.new()
	left_scroll.custom_minimum_size = Vector2(480, 0)
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(left_scroll)
	_left_list = VBoxContainer.new()
	_left_list.add_theme_constant_override("separation", 4)
	_left_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.add_child(_left_list)
	body.add_child(UiTheme.vsep(GameSettings.COL_BORDER_SOFT))
	_right_pane = UiTheme.panel(Color(0.075, 0.075, 0.085, 0.98), GameSettings.COL_BORDER_SOFT, 1, 22)
	_right_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_right_pane)
	# --- status footer
	_status_label = UiTheme.body_label("", 13, GameSettings.COL_TEXT_FAINT)
	outer.add_child(_status_label)
	match current_tab:
		TAB_PHOTOGRAPHS:
			_build_photographs()
		TAB_DOCUMENTS:
			_build_documents("document")
		TAB_AUDIO:
			_build_documents("recording")
		TAB_CONTRADICTIONS:
			_build_evidence_list(true)
		_:
			_build_evidence_list(false)
	_rebuilding = false


func _clear_list() -> void:
	for c in _left_list.get_children():
		c.queue_free()


func _clear_pane() -> void:
	for c in _right_pane.get_children():
		c.queue_free()


func _set_selected_highlight(button: Button, selected: bool) -> void:
	if selected:
		button.add_theme_color_override("font_color", GameSettings.COL_ACCENT)
		button.add_theme_font_override("font", GameSettings.load_ttf(GameSettings.FONT_BODY_BOLD))


# =============================================================================
# PHOTOGRAPHS TAB
# =============================================================================

func _build_photographs() -> void:
	var photos := PhotoLibrary.get_all()
	_clear_list()
	_clear_pane()
	if photos.is_empty():
		_left_list.add_child(UiTheme.body_label("No photographs yet.", 15, GameSettings.COL_TEXT_DIM))
		_show_empty_pane("Take an exposure with [F] and LMB, or pick up a print you find in the house.")
		_status_label.text = ""
		_update_compare_note()
		return
	if _selected_photo_id == "" or not PhotoLibrary.has_photo(_selected_photo_id):
		_selected_photo_id = photos[photos.size() - 1].id
	for rec in photos:
		var b := UiTheme.text_button(_photo_row_title(rec), 15, GameSettings.COL_TEXT_DIM)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.pressed.connect(_select_photo.bind(rec.id))
		b.focus_entered.connect(func() -> void: _select_photo(rec.id))
		_left_list.add_child(b)
		_set_selected_highlight(b, rec.id == _selected_photo_id)
	_show_photo_detail(PhotoLibrary.get_photo(_selected_photo_id))
	_update_compare_note()


func _photo_row_title(rec: PhotoRecord) -> String:
	var t := ("▸ " if rec.source == "capture" else "") + rec.photo_name
	if rec.captured_time != "":
		t += "  ·  " + rec.captured_time
	return t


func _select_photo(id: String) -> void:
	if _selected_photo_id == id:
		return
	_selected_photo_id = id
	_build_photographs()


func _show_photo_detail(rec: PhotoRecord) -> void:
	_clear_pane()
	if rec == null:
		_show_empty_pane("Select a photograph.")
		return
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_right_pane.add_child(v)
	# The pane is a contact sheet, not a light table: full size lives in the
	# viewer (Phase 2.5.4), which the player opens from here or with [V].
	var open_row := HBoxContainer.new()
	open_row.add_theme_constant_override("separation", GameSettings.SP_S)
	v.add_child(open_row)
	var b_full := UiTheme.text_button("VIEW FULL SIZE  [V]", GameSettings.FS_SMALL, GameSettings.COL_ACCENT)
	b_full.pressed.connect(func() -> void: photo_viewer_requested.emit(rec.id))
	open_row.add_child(b_full)
	open_row.add_child(UiTheme.spacer())
	var tex := _load_photo_texture(rec)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", GameSettings.make_panel_style(Color(0.03, 0.03, 0.035, 1.0), GameSettings.COL_BORDER, 1, 6))
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(frame)
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(440, 330)
	frame.add_child(tr)
	v.add_child(UiTheme.title_label(rec.photo_name, 21, GameSettings.COL_ACCENT))
	var loc := "Location: " + (rec.location if rec.location != "" else "—")
	if rec.captured_time != "":
		loc += "   ·   Taken at " + rec.captured_time
	v.add_child(UiTheme.body_label(loc, 13, GameSettings.COL_TEXT_FAINT))
	var desc := UiTheme.body_label(rec.description, 15, GameSettings.COL_TEXT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(440, 0)
	v.add_child(desc)
	# Evidence link (if any)
	if rec.evidence_id != "" and EvidenceManager.exists(rec.evidence_id):
		var ev := EvidenceManager.get_item(rec.evidence_id)
		if ev != null:
			v.add_child(UiTheme.body_label("Evidence: %s — %s" % [ev.code, ev.title], 13, GameSettings.COL_TEXT_DIM))
	# Actions: mark COMPARE A / COMPARE B
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	if _marked_left_id == rec.id:
		var b := UiTheme.button("A  ✓", Vector2(104, 36), 13)
		b.pressed.connect(func() -> void: _toggle_mark(rec.id, "A"))
		row.add_child(b)
	else:
		var b2 := UiTheme.button("COMPARE  A", Vector2(124, 36), 13)
		b2.disabled = _marked_right_id == rec.id
		b2.pressed.connect(func() -> void: _toggle_mark(rec.id, "A"))
		row.add_child(b2)
	if _marked_right_id == rec.id:
		var b3 := UiTheme.button("B  ✓", Vector2(104, 36), 13)
		b3.pressed.connect(func() -> void: _toggle_mark(rec.id, "B"))
		row.add_child(b3)
	else:
		var b4 := UiTheme.button("COMPARE  B", Vector2(124, 36), 13)
		b4.disabled = _marked_left_id == rec.id
		b4.pressed.connect(func() -> void: _toggle_mark(rec.id, "B"))
		row.add_child(b4)
	row.add_child(UiTheme.spacer())
	var open_btn := UiTheme.button("OPEN  →", Vector2(150, 36), 13)
	open_btn.disabled = _marked_left_id == "" or _marked_right_id == ""
	open_btn.pressed.connect(_on_compare_pressed)
	row.add_child(open_btn)


func _load_photo_texture(rec: PhotoRecord) -> Texture2D:
	var path := rec.resolve_image_path(false)
	if path != "" and ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _toggle_mark(photo_id: String, slot: String) -> void:
	AudioManager.play("ui_click.wav", -8.0)
	if slot == "A":
		if _marked_left_id == photo_id:
			_marked_left_id = ""
		else:
			_marked_left_id = photo_id
			if _marked_right_id == photo_id:
				_marked_right_id = ""
	else:
		if _marked_right_id == photo_id:
			_marked_right_id = ""
		else:
			_marked_right_id = photo_id
			if _marked_left_id == photo_id:
				_marked_left_id = ""
	_build_photographs()


func _on_compare_pressed() -> void:
	if _marked_left_id == "" or _marked_right_id == "":
		return
	compare_requested.emit(_marked_left_id, _marked_right_id)


func _update_compare_note() -> void:
	var note := _root.find_child("CompareNote", true, false)
	if note is Label:
		if _marked_left_id != "" and _marked_right_id != "":
			(note as Label).text = "A: %s    B: %s" % [_short_name(_marked_left_id), _short_name(_marked_right_id)]
		elif _marked_left_id != "":
			(note as Label).text = "A marked — choose a photograph for B."
		elif _marked_right_id != "":
			(note as Label).text = "B marked — choose a photograph for A."
		else:
			(note as Label).text = "Mark two photographs to compare them."


func _short_name(photo_id: String) -> String:
	var rec := PhotoLibrary.get_photo(photo_id)
	if rec == null:
		return "?"
	if rec.photo_name.length() > 26:
		return rec.photo_name.substr(0, 24) + "…"
	return rec.photo_name


# =============================================================================
# DOCUMENTS TAB / AUDIO RECORDS TAB
# =============================================================================

func _build_documents(kind: String) -> void:
	var docs := DocumentLibrary.get_discovered(kind)
	_clear_list()
	_clear_pane()
	if docs.is_empty():
		if kind == "recording":
			_left_list.add_child(UiTheme.body_label("No recordings yet.", 15, GameSettings.COL_TEXT_DIM))
			_show_empty_pane("Dictaphone cylinders and spool reels you listen to will be kept here.")
		else:
			_left_list.add_child(UiTheme.body_label("No documents yet.", 15, GameSettings.COL_TEXT_DIM))
			_show_empty_pane("Letters, cards, notes and files you read will be kept here.")
		_status_label.text = ""
		return
	if _selected_doc_id == "" or not DocumentLibrary.is_discovered(_selected_doc_id) or DocumentLibrary.get_record(_selected_doc_id).kind != kind:
		_selected_doc_id = docs[0].id
	for rec in docs:
		var prefix := "▸ " if rec.kind == "recording" else ""
		var b := UiTheme.text_button(prefix + rec.title, 15, GameSettings.COL_TEXT_DIM)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.pressed.connect(_select_doc.bind(rec.id))
		b.focus_entered.connect(func() -> void: _select_doc(rec.id))
		_left_list.add_child(b)
		_set_selected_highlight(b, rec.id == _selected_doc_id)
	_show_doc_detail(DocumentLibrary.get_record(_selected_doc_id))


func _select_doc(id: String) -> void:
	if _selected_doc_id == id:
		return
	_selected_doc_id = id
	var rec := DocumentLibrary.get_record(id)
	_build_documents(rec.kind if rec != null else "document")


func _show_doc_detail(rec: DocumentRecord) -> void:
	_clear_pane()
	if rec == null:
		_show_empty_pane("Select a document.")
		return
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_right_pane.add_child(v)
	v.add_child(UiTheme.title_label(rec.title, 22, GameSettings.COL_ACCENT))
	if rec.subtitle != "":
		v.add_child(UiTheme.body_label(rec.subtitle, 13, GameSettings.COL_TEXT_FAINT))
	v.add_child(UiTheme.hsep(GameSettings.COL_BORDER_SOFT))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var text_col := VBoxContainer.new()
	text_col.add_theme_constant_override("separation", 8)
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(text_col)
	var lines := rec.lines if rec.kind == "recording" else rec.body
	for line in lines:
		if line == "":
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(0, 6)
			text_col.add_child(gap)
			continue
		var lbl := UiTheme.body_label(line, 15, GameSettings.COL_TEXT)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_col.add_child(lbl)
	if rec.signature != "":
		var s := UiTheme.body_label(rec.signature, 15, GameSettings.COL_TEXT_DIM)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		text_col.add_child(s)
	if rec.handwritten != "":
		var hw := UiTheme.body_label("[" + rec.handwritten + "]", 15, GameSettings.COL_ACCENT)
		hw.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_col.add_child(hw)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	var view_btn := UiTheme.button("LISTEN AGAIN" if rec.kind == "recording" else "VIEW ORIGINAL", Vector2(190, 38), 13)
	view_btn.pressed.connect(func() -> void: open_document_requested.emit(rec.id))
	row.add_child(view_btn)
	row.add_child(UiTheme.spacer())
	var ev_id := rec.evidence_id
	if ev_id != "" and EvidenceManager.exists(ev_id):
		if EvidenceManager.is_pending(ev_id):
			var mark_btn := UiTheme.button("MARK EVIDENCE AS READ  [NEW]", Vector2(290, 38), 13)
			mark_btn.pressed.connect(func() -> void:
				EvidenceManager.mark_read(ev_id)
				AudioManager.play("ui_click.wav", -6.0)
				_build_documents(rec.kind)
			)
			row.add_child(mark_btn)
		elif EvidenceManager.is_discovered(ev_id):
			row.add_child(UiTheme.body_label("✓ evidence logged", 13, GameSettings.COL_OK))
	if rec.evidence_id != "" and EvidenceManager.exists(rec.evidence_id):
		var ev := EvidenceManager.get_item(rec.evidence_id)
		if ev != null:
			v.add_child(UiTheme.body_label("Evidence %s — %s  ·  %s  ·  reliability: %s" % [ev.code, ev.title, _type_tag(ev.type), EvidenceItem.reliability_label(EvidenceManager.get_reliability(ev.id))], 13, GameSettings.COL_TEXT_DIM))
			var open_ev := UiTheme.text_button("Open in " + ("Contradictions" if ev.type == "contradiction" else "Connections") + "  →", 13, GameSettings.COL_ACCENT)
			open_ev.pressed.connect(func() -> void:
				_selected_evidence_id = ev.id
				_switch_tab(TAB_CONTRADICTIONS if ev.type == "contradiction" else TAB_CONNECTIONS)
			)
			v.add_child(open_ev)


# =============================================================================
# CONNECTIONS / CONTRADICTIONS TABS (evidence records)
# =============================================================================

func _build_evidence_list(contradictions_only: bool) -> void:
	_clear_list()
	_clear_pane()
	var items: Array[EvidenceItem] = _contradiction_items() if contradictions_only else _connection_items()
	var pending: Array[EvidenceItem] = []
	var filed: Array[EvidenceItem] = []
	for it in items:
		if EvidenceManager.is_pending(it.id):
			pending.append(it)
		else:
			filed.append(it)
	if pending.is_empty() and filed.is_empty():
		_left_list.add_child(UiTheme.body_label("Nothing recorded here yet.", 15, GameSettings.COL_TEXT_DIM))
		if contradictions_only:
			_show_empty_pane("Contradictions are recorded when two pieces of evidence disagree. Compare photographs, and read what you find; disagreements will be filed here — recorded, never resolved for you.")
		else:
			_show_empty_pane("Everything you inspect, read, listen to or photograph is logged here with its evidence ID and reliability.")
		_status_label.text = ""
		return
	var all_ids: Array[String] = []
	if not pending.is_empty():
		_left_list.add_child(_section_label("NEW — OPEN TO FILE"))
		for it in pending:
			_add_evidence_row(it, true)
			all_ids.append(it.id)
	if not filed.is_empty():
		_left_list.add_child(_section_label("ON FILE"))
		for it in filed:
			_add_evidence_row(it, false)
			all_ids.append(it.id)
	if _selected_evidence_id == "" or not all_ids.has(_selected_evidence_id):
		_selected_evidence_id = all_ids[0] if not all_ids.is_empty() else ""
	if _selected_evidence_id != "":
		_show_evidence_detail(EvidenceManager.get_item(_selected_evidence_id))
	_status_label.text = "Evidence is logged automatically. Open every NEW item to file it. Reliability is your judgement — the house never marks a record as manipulated for you."


func _section_label(text: String) -> Control:
	var l := UiTheme.body_label(text, 12, GameSettings.COL_ACCENT_DIM)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 6)
	m.add_theme_constant_override("margin_top", 8)
	m.add_theme_constant_override("margin_bottom", 2)
	m.add_child(l)
	return m


func _add_evidence_row(item: EvidenceItem, is_new: bool) -> void:
	var marker := "●  " if is_new else "    "
	var type_tag := _type_tag(item.type)
	var rel_label := EvidenceItem.reliability_label(EvidenceManager.get_reliability(item.id))
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 50)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	b.add_theme_stylebox_override("focus", sb)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 4
	v.offset_right = -4
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var title_lbl := UiTheme.body_label(marker + item.title, 14, GameSettings.COL_TEXT if is_new else GameSettings.COL_TEXT_DIM)
	title_lbl.clip_text = true
	title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(title_lbl)
	var code_txt := (item.code + "  ·  ") if item.code != "" else ""
	var tag_lbl := UiTheme.body_label("      " + code_txt + type_tag + "  ·  " + rel_label, 11, _reliability_color(EvidenceManager.get_reliability(item.id)) if not is_new else GameSettings.COL_ACCENT_DIM)
	tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(tag_lbl)
	b.pressed.connect(_select_evidence.bind(item.id))
	b.focus_entered.connect(func() -> void: _select_evidence(item.id))
	_left_list.add_child(b)
	if item.id == _selected_evidence_id:
		title_lbl.add_theme_color_override("font_color", GameSettings.COL_ACCENT)
		title_lbl.add_theme_font_override("font", GameSettings.load_ttf(GameSettings.FONT_BODY_BOLD))


func _type_tag(t: String) -> String:
	match t:
		"document": return "DOCUMENT"
		"photograph": return "PHOTOGRAPH"
		"audio": return "AUDIO"
		"deduction": return "DEDUCTION"
		"contradiction": return "CONTRADICTION"
		_: return "OBSERVATION"


func _reliability_color(rel: String) -> Color:
	match rel:
		"verified": return GameSettings.COL_OK
		"contradicted": return GameSettings.COL_DANGER
		"manipulated": return Color(0.82, 0.62, 0.28)
		_: return GameSettings.COL_TEXT_FAINT


func _state_tag(item: EvidenceItem) -> String:
	if EvidenceManager.is_pending(item.id):
		return "NEW — not yet filed"
	return "FILED"


func _select_evidence(id: String) -> void:
	if _selected_evidence_id == id:
		return
	_selected_evidence_id = id
	var item := EvidenceManager.get_item(id)
	var is_contra := item != null and item.type == "contradiction"
	_build_evidence_list(is_contra)


func _show_evidence_detail(item: EvidenceItem) -> void:
	_clear_pane()
	if item == null:
		_show_empty_pane("Select an evidence record.")
		return
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_right_pane.add_child(v)
	# top row: code + type
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	v.add_child(top)
	top.add_child(UiTheme.body_label("EVIDENCE " + (item.code if item.code != "" else "—"), 13, GameSettings.COL_ACCENT_DIM))
	top.add_child(UiTheme.body_label("·  " + _type_tag(item.type), 13, GameSettings.COL_TEXT_FAINT))
	top.add_child(UiTheme.body_label("·  " + _state_tag(item), 13, GameSettings.COL_ACCENT if EvidenceManager.is_pending(item.id) else GameSettings.COL_TEXT_FAINT))
	v.add_child(UiTheme.title_label(item.title, 23, GameSettings.COL_ACCENT))
	var desc := UiTheme.body_label(item.description, 16, GameSettings.COL_TEXT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(desc)
	# --- reliability block
	v.add_child(UiTheme.hsep(GameSettings.COL_BORDER_SOFT))
	var rel_row := HBoxContainer.new()
	rel_row.add_theme_constant_override("separation", 10)
	v.add_child(rel_row)
	rel_row.add_child(UiTheme.body_label("RELIABILITY", 12, GameSettings.COL_ACCENT_DIM))
	var cur_rel := EvidenceManager.get_reliability(item.id)
	var rel_val := UiTheme.body_label(EvidenceItem.reliability_label(cur_rel), 14, _reliability_color(cur_rel))
	rel_val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rel_row.add_child(rel_val)
	for rel in EvidenceItem.RELIABILITIES:
		var rb := UiTheme.text_button(EvidenceItem.reliability_label(rel), 11, _reliability_color(rel) if EvidenceManager.get_reliability(item.id) == rel else GameSettings.COL_TEXT_FAINT)
		rb.custom_minimum_size = Vector2(86, 0)
		rb.alignment = HORIZONTAL_ALIGNMENT_CENTER
		rb.pressed.connect(func() -> void:
			EvidenceManager.set_reliability(item.id, rel)
			AudioManager.play("ui_click.wav", -10.0)
			_rebuild()
		)
		rel_row.add_child(rb)
	var rel_note := UiTheme.body_label("Reliability is your own judgement. The house never marks a record MANIPULATED for you — only you can choose that, and a contradiction alone never proves which record is false.", 12, GameSettings.COL_TEXT_FAINT)
	rel_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rel_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(rel_note)
	v.add_child(UiTheme.hsep(GameSettings.COL_BORDER_SOFT))
	# related evidence
	var related: Array[EvidenceItem] = []
	for rid in item.related_ids:
		if EvidenceManager.is_discovered(rid) or EvidenceManager.is_pending(rid):
			var r := EvidenceManager.get_item(rid)
			if r != null:
				related.append(r)
	if not related.is_empty():
		v.add_child(UiTheme.body_label("RELATED RECORDS", 12, GameSettings.COL_TEXT_FAINT))
		for r in related:
			var rb2 := UiTheme.text_button("→ %s  %s" % [r.code, r.title], 14, GameSettings.COL_TEXT_DIM)
			rb2.pressed.connect(func() -> void:
				_selected_evidence_id = r.id
				_build_evidence_list(r.type == "contradiction")
			)
			v.add_child(rb2)
	v.add_child(UiTheme.spacer(false, true))
	# footer actions
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	if EvidenceManager.is_pending(item.id):
		var btn := UiTheme.button("MARK AS READ  ·  FILE EVIDENCE", Vector2(310, 40), 14)
		btn.pressed.connect(func() -> void:
			EvidenceManager.mark_read(item.id)
			AudioManager.play("ui_click.wav", -6.0)
			_mark_pending_marked(item)
		)
		row.add_child(btn)
	else:
		row.add_child(UiTheme.body_label("✓ filed", 13, GameSettings.COL_OK))
	row.add_child(UiTheme.spacer())
	if item.source_kind == "photograph" and PhotoLibrary.has_photo(item.source_id):
		var gb := UiTheme.button("VIEW IN PHOTOGRAPHS", Vector2(220, 40), 13)
		gb.pressed.connect(func() -> void:
			_selected_photo_id = item.source_id
			_switch_tab(TAB_PHOTOGRAPHS)
		)
		row.add_child(gb)
	elif (item.source_kind == "document" or item.source_kind == "recording") and DocumentLibrary.is_discovered(item.source_id):
		var db := UiTheme.button("VIEW ORIGINAL", Vector2(180, 40), 13)
		db.pressed.connect(func() -> void:
			_selected_doc_id = item.source_id
			var rec := DocumentLibrary.get_record(item.source_id)
			_switch_tab(TAB_AUDIO if (rec != null and rec.kind == "recording") else TAB_DOCUMENTS)
		)
		row.add_child(db)


func _mark_pending_marked(item: EvidenceItem) -> void:
	# After filing a pending record, keep the same record selected.
	_selected_evidence_id = item.id
	_build_evidence_list(item.type == "contradiction")


func _show_empty_pane(text: String) -> void:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 20)
	m.add_theme_constant_override("margin_top", 20)
	var l := UiTheme.body_label(text, 15, GameSettings.COL_TEXT_FAINT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(360, 0)
	m.add_child(l)
	_right_pane.add_child(m)


## External entry point: open the journal on a specific evidence record.
func focus_evidence(evidence_id: String) -> void:
	_selected_evidence_id = evidence_id
	var item := EvidenceManager.get_item(evidence_id)
	current_tab = TAB_CONTRADICTIONS if (item != null and item.type == "contradiction") else TAB_CONNECTIONS


func mark_photo_pair(left_id: String, right_id: String) -> void:
	_marked_left_id = left_id
	_marked_right_id = right_id
