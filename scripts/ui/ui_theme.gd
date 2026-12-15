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


static func body_label(text: String, size: int = 16, color: Color = GameSettings.COL_TEXT) -> Label:
	return label(text, GameSettings.FONT_BODY, size, color)


static func typewriter_label(text: String, size: int = 16, color: Color = GameSettings.COL_TEXT) -> Label:
	return label(text, GameSettings.FONT_TYPEWRITER, size, color)


static func panel(bg: Color = GameSettings.COL_PANEL, border: Color = GameSettings.COL_BORDER_SOFT, border_width: int = 1, pad: int = 16) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", GameSettings.make_panel_style(bg, border, border_width, 2, pad))
	return p


static func button(text: String, min_size: Vector2 = Vector2(220, 40), font_size: int = 15) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_override("font", GameSettings.load_ttf(GameSettings.FONT_BODY_BOLD))
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", GameSettings.COL_TEXT)
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
	b.add_theme_color_override("font_focus_color", Color(1, 1, 1, 1))
	b.add_theme_color_override("font_pressed_color", GameSettings.COL_ACCENT)
	b.add_theme_color_override("font_disabled_color", GameSettings.COL_TEXT_FAINT)
	var normal := GameSettings.make_panel_style(Color(0.10, 0.10, 0.11, 1.0), GameSettings.COL_BORDER_SOFT, 1, 2, 8)
	var hover := GameSettings.make_panel_style(Color(0.15, 0.14, 0.13, 1.0), GameSettings.COL_ACCENT_DIM, 1, 2, 8)
	var pressed := GameSettings.make_panel_style(Color(0.08, 0.08, 0.09, 1.0), GameSettings.COL_ACCENT, 1, 2, 8)
	var focus := GameSettings.make_panel_style(Color(0.13, 0.12, 0.11, 1.0), GameSettings.COL_ACCENT, 1, 2, 8)
	var disabled := GameSettings.make_panel_style(Color(0.07, 0.07, 0.08, 1.0), Color(0.18, 0.17, 0.16, 1.0), 1, 2, 8)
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
