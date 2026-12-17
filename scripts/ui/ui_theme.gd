class_name UiTheme
extends RefCounted
## Small factory of styled controls so every screen shares one visual language
## (dark neutral, muted grey/brown, minimal white typography).

static func label(text: String, font_path: String, size: int, color: Color = GameSettings.COL_TEXT, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.label_settings = GameSettings.make_label_settings(font_path, size, color)
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func title_label(text: String, size: int = 34, color: Color = GameSettings.COL_TEXT) -> Label:
	return label(text, GameSettings.FONT_TITLE, size, color)


static func body_label(text: String, size: int = GameSettings.FS_BODY, color: Color = GameSettings.COL_TEXT) -> Label:
	# Interface text. Sans since Phase 2.5.3: the whole UI used to be monospace,
	# which read as a terminal rather than as an investigation archive.
	return label(text, GameSettings.FONT_UI, size, color)


static func medium_label(text: String, size: int = GameSettings.FS_BODY, color: Color = GameSettings.COL_TEXT) -> Label:
	return label(text, GameSettings.FONT_UI_MEDIUM, size, color)


static func bold_label(text: String, size: int = GameSettings.FS_BODY, color: Color = GameSettings.COL_TEXT) -> Label:
	return label(text, GameSettings.FONT_UI_BOLD, size, color)


static func mono_label(text: String, size: int = GameSettings.FS_SMALL, color: Color = GameSettings.COL_TEXT_DIM) -> Label:
	# Courier survives only where the content is mechanical: clock, counters,
	# file identifiers.
	return label(text, GameSettings.FONT_BODY, size, color)


## Wide-tracked small caps for kickers, tab labels and section eyebrows. Godot
## has no letter-spacing on Label, so this wraps the face in a FontVariation.
static func tracked_label(text: String, size: int = GameSettings.FS_MICRO, color: Color = GameSettings.COL_TEXT_DIM, tracking: int = 2, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	var ls := GameSettings.make_label_settings(GameSettings.FONT_UI_MEDIUM, size, color)
	var base := GameSettings.load_ttf(GameSettings.FONT_UI_MEDIUM)
	if base != null:
		var fv := FontVariation.new()
		fv.base_font = base
		fv.spacing_glyph = tracking
		ls.font = fv
	l.label_settings = ls
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func typewriter_label(text: String, size: int = 16, color: Color = GameSettings.COL_TEXT) -> Label:
	return label(text, GameSettings.FONT_TYPEWRITER, size, color)


static func panel(bg: Color = GameSettings.COL_PANEL, border: Color = GameSettings.COL_BORDER_SOFT, border_width: int = 1, pad: int = 16) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", GameSettings.make_panel_style(bg, border, border_width, 2, pad))
	return p


static func button(text: String, min_size: Vector2 = Vector2(260, 46), font_size: int = GameSettings.FS_BODY) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_override("font", GameSettings.load_ttf(GameSettings.FONT_UI_MEDIUM))
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", GameSettings.COL_TEXT)
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
	b.add_theme_color_override("font_focus_color", Color(1, 1, 1, 1))
	b.add_theme_color_override("font_pressed_color", GameSettings.COL_ACCENT)
	b.add_theme_color_override("font_disabled_color", GameSettings.COL_TEXT_FAINT)
	var normal := GameSettings.make_panel_style(Color(0.098, 0.098, 0.106, 1.0), GameSettings.COL_BORDER_SOFT, 1, 2, 10)
	var hover := GameSettings.make_panel_style(Color(0.155, 0.147, 0.137, 1.0), GameSettings.COL_ACCENT_DIM, 1, 2, 10)
	var pressed := GameSettings.make_panel_style(Color(0.075, 0.075, 0.082, 1.0), GameSettings.COL_ACCENT, 1, 2, 10)
	# Keyboard focus must be unmistakable at 1280x720: a 2 px brass ring, not a
	# shade change that disappears against a dark room.
	var focus := GameSettings.make_panel_style(Color(0.118, 0.112, 0.104, 1.0), GameSettings.COL_ACCENT, 2, 2, 10)
	var disabled := GameSettings.make_panel_style(Color(0.068, 0.068, 0.074, 1.0), Color(0.20, 0.19, 0.18, 1.0), 1, 2, 10)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", focus)
	b.add_theme_stylebox_override("disabled", disabled)
	return b


static func text_button(text: String, font_size: int = 15, color: Color = GameSettings.COL_TEXT_DIM) -> Button:
	# Borderless button used for tabs / list rows / "back" affordances.
	var b := Button.new()
	b.text = text
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_override("font", GameSettings.load_ttf(GameSettings.FONT_BODY))
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", color)
	b.add_theme_color_override("font_hover_color", GameSettings.COL_TEXT)
	b.add_theme_color_override("font_focus_color", GameSettings.COL_ACCENT)
	b.add_theme_color_override("font_pressed_color", GameSettings.COL_ACCENT)
	var empty := StyleBoxEmpty.new()
	empty.set_content_margin_all(6)
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(1, 1, 1, 0.045)
	hover.border_color = GameSettings.COL_ACCENT_DIM
	hover.border_width_left = 2
	hover.set_content_margin_all(6)
	b.add_theme_stylebox_override("normal", empty)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("focus", hover)
	return b


static func hsep(color: Color = GameSettings.COL_BORDER_SOFT) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.custom_minimum_size = Vector2(0, 1)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return r


static func vsep(color: Color = GameSettings.COL_BORDER_SOFT) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.custom_minimum_size = Vector2(1, 0)
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return r


static func scrim(alpha: float = 0.86) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0.02, 0.02, 0.025, alpha)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	return r


static func spacer(expand_h: bool = true, expand_v: bool = false) -> Control:
	var c := Control.new()
	if expand_h:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if expand_v:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func rich_text(text: String, size: int = 15, color: Color = GameSettings.COL_TEXT) -> RichTextLabel:
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.text = text
	rt.add_theme_font_override("normal_font", GameSettings.load_ttf(GameSettings.FONT_BODY))
	rt.add_theme_font_override("bold_font", GameSettings.load_ttf(GameSettings.FONT_BODY_BOLD))
	rt.add_theme_font_override("italics_font", GameSettings.load_ttf(GameSettings.FONT_BODY_ITALIC))
	rt.add_theme_font_size_override("normal_font_size", size)
	rt.add_theme_font_size_override("bold_font_size", size)
	rt.add_theme_font_size_override("italics_font_size", size)
	rt.add_theme_color_override("default_color", color)
	rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rt


## Primary menu row: the one action a screen wants you to take. Wider, with a
## brass hairline on the left edge that appears on hover and focus.
static func menu_button(text: String, primary: bool = false, width: float = 320.0, font_size: int = GameSettings.FS_BODY) -> Button:
	var b := button(text, Vector2(width, 48), font_size)
	if primary:
		b.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		var n := GameSettings.make_panel_style(Color(0.145, 0.132, 0.113, 1.0), GameSettings.COL_ACCENT_DIM, 1, 2, 12)
		n.border_width_left = 3
		n.border_color = GameSettings.COL_ACCENT_DIM
		b.add_theme_stylebox_override("normal", n)
		var h := GameSettings.make_panel_style(Color(0.196, 0.176, 0.146, 1.0), GameSettings.COL_ACCENT, 1, 2, 12)
		h.border_width_left = 3
		b.add_theme_stylebox_override("hover", h)
	return b


## Section eyebrow: tracked small caps over a hairline. Used to head journal
## columns, the document reader and the settings groups.
static func section_header(text: String, color: Color = GameSettings.COL_ACCENT) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", GameSettings.SP_S)
	var l := tracked_label(text, GameSettings.FS_MICRO, color, 3)
	box.add_child(l)
	box.add_child(hsep(GameSettings.COL_BORDER_SOFT))
	return box


## Evidence state chip: a small bordered tag with a colour-coded edge. The four
## states keep the colours they are referenced by everywhere else.
static func state_chip(text: String, color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := GameSettings.make_panel_style(Color(color.r * 0.16, color.g * 0.16, color.b * 0.16, 0.9), Color(color.r, color.g, color.b, 0.55), 1, 2, 5)
	sb.border_width_left = 2
	sb.border_color = color
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var l := tracked_label(text.to_upper(), GameSettings.FS_MICRO - 1, color, 1)
	p.add_child(l)
	return p


## Paper surface for archival material: aged stock, a darker cut edge, and a
## soft drop shadow so it sits above the desk rather than being a flat rectangle.
static func paper_panel(pad: int = GameSettings.SP_XL) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = GameSettings.COL_PAPER
	sb.border_color = GameSettings.COL_PAPER_EDGE
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(1)
	sb.set_content_margin_all(pad)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0, 4)
	p.add_theme_stylebox_override("panel", sb)
	return p


## Ink label for text printed on paper.
static func ink_label(text: String, size: int = GameSettings.FS_BODY, color: Color = GameSettings.COL_INK) -> Label:
	return label(text, GameSettings.FONT_UI, size, color)


static func paper_typewriter(text: String, size: int = GameSettings.FS_LEAD, color: Color = GameSettings.COL_INK) -> Label:
	return label(text, GameSettings.FONT_TYPEWRITER, size, color)


## Hairline rule of a given thickness (0.5 px reads as a true hairline at 720p).
static func rule(color: Color = GameSettings.COL_BORDER_SOFT, thickness: float = 1.0) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.custom_minimum_size = Vector2(0, thickness)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
