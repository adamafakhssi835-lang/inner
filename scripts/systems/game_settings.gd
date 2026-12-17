class_name GameSettings
extends RefCounted
## Central place for tunable constants and the shared UI palette.
## Kept as plain constants so every system reads from one source of truth.

# --- Palette (dark neutral, muted grey and brown, minimal white typography) ---
const COL_BG := Color(0.055, 0.055, 0.063, 1.0)
const COL_PANEL := Color(0.086, 0.086, 0.098, 0.97)
const COL_PANEL_LIGHT := Color(0.137, 0.133, 0.125, 1.0)
const COL_BORDER := Color(0.34, 0.32, 0.29, 1.0)
const COL_BORDER_SOFT := Color(0.24, 0.23, 0.21, 1.0)
const COL_TEXT := Color(0.92, 0.90, 0.86, 1.0)
const COL_TEXT_DIM := Color(0.66, 0.64, 0.60, 1.0)
const COL_TEXT_FAINT := Color(0.56, 0.55, 0.52, 1.0)   # was 3.66:1 on the panel — now ~5.3:1
const COL_ACCENT := Color(0.76, 0.62, 0.40, 1.0)       # warm brass / sepia highlight
const COL_ACCENT_DIM := Color(0.48, 0.40, 0.27, 1.0)
const COL_DANGER := Color(0.80, 0.44, 0.40, 1.0)       # was 3.61:1 — now ~5:1
const COL_OK := Color(0.50, 0.66, 0.48, 1.0)
const COL_SCRIM := Color(0.02, 0.02, 0.025, 0.86)

# --- archival surface + evidence-state tokens (Phase 2.5.3) ----------------
const COL_INK := Color(0.118, 0.110, 0.102, 1.0)        # document text on paper
const COL_INK_SOFT := Color(0.290, 0.270, 0.245, 1.0)
const COL_PAPER := Color(0.858, 0.831, 0.769, 1.0)      # aged stock
const COL_PAPER_SHADE := Color(0.788, 0.757, 0.690, 1.0)
const COL_PAPER_EDGE := Color(0.639, 0.604, 0.533, 1.0)
const COL_STATE_VERIFIED := Color(0.52, 0.68, 0.50, 1.0)
const COL_STATE_CONTRADICTED := Color(0.80, 0.44, 0.40, 1.0)
const COL_STATE_UNRESOLVED := Color(0.76, 0.62, 0.40, 1.0)
const COL_STATE_MANIPULATED := Color(0.62, 0.56, 0.74, 1.0)

# --- Typography (all fonts are OFL/Apache licensed, see assets/fonts) ---
const FONT_BODY := "res://assets/fonts/CourierPrime-Regular.ttf"
const FONT_BODY_BOLD := "res://assets/fonts/CourierPrime-Bold.ttf"
const FONT_BODY_ITALIC := "res://assets/fonts/CourierPrime-Italic.ttf"
const FONT_TITLE := "res://assets/fonts/IMFellEnglishSC-Regular.ttf"
const FONT_TYPEWRITER := "res://assets/fonts/SpecialElite-Regular.ttf"

# --- typography system (Phase 2.5.3): serif for archival titles, sans for every
# piece of interface text, typewriter for documents, Courier only for readouts.
# IBM Plex Sans, SIL Open Font License 1.1 (assets/fonts/OFL-IBMPlexSans.txt).
const FONT_UI := "res://assets/fonts/IBMPlexSans-Regular.woff2"
const FONT_UI_MEDIUM := "res://assets/fonts/IBMPlexSans-Medium.woff2"
const FONT_UI_BOLD := "res://assets/fonts/IBMPlexSans-SemiBold.woff2"

# One scale, used by every screen. Nothing in the interface is smaller than
# FS_MICRO: the audit measured 40 labels at 13 px or under, some at 11 px.
const FS_MICRO := 12
const FS_SMALL := 13
const FS_BODY := 15
const FS_LEAD := 17
const FS_SUBHEAD := 19
const FS_HEAD := 26
const FS_DISPLAY := 46

# Spacing steps (4 px grid).
const SP_XS := 4
const SP_S := 8
const SP_M := 14
const SP_L := 22
const SP_XL := 34

# --- Player ---
const PLAYER_WALK_SPEED := 2.4
const PLAYER_SPRINT_SPEED := 3.7
const PLAYER_ACCELERATION := 14.0
const PLAYER_MOUSE_SENSITIVITY := 0.0022
const PLAYER_PITCH_MIN_DEG := -82.0
const PLAYER_PITCH_MAX_DEG := 82.0
const PLAYER_EYE_HEIGHT := 1.62

# --- Interaction ---
const INTERACT_RANGE := 2.4

# --- Photography ---
const CAMERA_FOV_NORMAL := 72.0
const CAMERA_FOV_DEFAULT := 50.0
const CAMERA_FOV_ZOOMED := 30.0
const CAMERA_FOV_ENTER_SPEED := 9.0
const CAMERA_CAPTURE_COOLDOWN := 0.9

# --- Save data ---
const SETTINGS_PATH := "user://settings.cfg"
const SAVE_PATH := "user://last_frame_save.json"

# --- Settings defaults (persisted to user://settings.cfg) --------------------
const DEFAULT_MOUSE_SENSITIVITY := 1.0     # multiplier on PLAYER_MOUSE_SENSITIVITY
const DEFAULT_MASTER_VOLUME := 0.9         # linear 0..1
const DEFAULT_AMBIENCE_VOLUME := 0.85      # linear 0..1
const DEFAULT_SFX_VOLUME := 0.9            # linear 0..1
const DEFAULT_FULLSCREEN := false
const DEFAULT_SHOW_HINTS := true
const SAVE_VERSION := 2


static func load_ttf(path: String) -> FontFile:
	# Fonts are imported by Godot; load() resolves the imported resource.
	var res: Resource = load(path)
	if res is FontFile:
		return res as FontFile
	# Fallback: a built-in font so UI never breaks.
	return null


static func make_label_settings(font_path: String, size: int, color: Color = COL_TEXT) -> LabelSettings:
	var ls := LabelSettings.new()
	var font := load_ttf(font_path)
	if font != null:
		ls.font = font
	ls.font_size = size
	ls.font_color = color
	return ls


## Builds a flat, dark, border-only StyleBoxFlat used by all panels/buttons.
static func make_panel_style(bg: Color = COL_PANEL, border: Color = COL_BORDER_SOFT, border_width: int = 1, radius: int = 2, pad: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	sb.anti_aliasing = false
	return sb


static func format_time_seconds(total_seconds: float) -> String:
	var s := int(maxf(0.0, total_seconds))
	var m := s / 60
	var r := s % 60
	return "%d:%02d" % [m, r]


# =============================================================================
# Persistent player settings (user://settings.cfg)
# =============================================================================

static func load_settings() -> Dictionary:
	var out := {
		"mouse_sensitivity": DEFAULT_MOUSE_SENSITIVITY,
		"master_volume": DEFAULT_MASTER_VOLUME,
		"ambience_volume": DEFAULT_AMBIENCE_VOLUME,
		"sfx_volume": DEFAULT_SFX_VOLUME,
		"fullscreen": DEFAULT_FULLSCREEN,
		"show_hints": DEFAULT_SHOW_HINTS,
	}
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return out
	for k in out.keys():
		out[k] = cfg.get_value("settings", k, out[k])
	return out


static func save_settings(settings: Dictionary) -> bool:
	var cfg := ConfigFile.new()
	for k in settings.keys():
		cfg.set_value("settings", k, settings[k])
	return cfg.save(SETTINGS_PATH) == OK


## Applies settings to the running game (audio volumes, mouse sensitivity,
## window mode). Safe to call before AudioManager is ready (checks is_instance_valid).
static func apply_settings(settings: Dictionary) -> void:
	var master := clampf(float(settings.get("master_volume", DEFAULT_MASTER_VOLUME)), 0.0, 1.0)
	var amb := clampf(float(settings.get("ambience_volume", DEFAULT_AMBIENCE_VOLUME)), 0.0, 1.0)
	var sfx := clampf(float(settings.get("sfx_volume", DEFAULT_SFX_VOLUME)), 0.0, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master, 0.0001)))
	AudioServer.set_bus_mute(0, master <= 0.001)
	var am = Engine.get_main_loop().root.get_node_or_null("AudioManager") if Engine.get_main_loop() != null else null
	if am != null and am.has_method("set_volumes"):
		am.set_volumes(amb, sfx)
	var want_fullscreen := bool(settings.get("fullscreen", DEFAULT_FULLSCREEN))
	if DisplayServer.get_name() != "headless":
		var cur := DisplayServer.window_get_mode()
		if want_fullscreen and cur != DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif not want_fullscreen and cur == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


static func sensitivity_multiplier(settings: Dictionary) -> float:
	return clampf(float(settings.get("mouse_sensitivity", DEFAULT_MOUSE_SENSITIVITY)), 0.2, 3.0)
