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
const COL_TEXT_FAINT := Color(0.45, 0.44, 0.41, 1.0)
const COL_ACCENT := Color(0.76, 0.62, 0.40, 1.0)       # warm brass / sepia highlight
const COL_ACCENT_DIM := Color(0.48, 0.40, 0.27, 1.0)
const COL_DANGER := Color(0.70, 0.32, 0.28, 1.0)
const COL_OK := Color(0.50, 0.66, 0.48, 1.0)
const COL_SCRIM := Color(0.02, 0.02, 0.025, 0.86)

# --- Typography (all fonts are OFL/Apache licensed, see assets/fonts) ---
const FONT_BODY := "res://assets/fonts/CourierPrime-Regular.ttf"
const FONT_BODY_BOLD := "res://assets/fonts/CourierPrime-Bold.ttf"
const FONT_BODY_ITALIC := "res://assets/fonts/CourierPrime-Italic.ttf"
const FONT_TITLE := "res://assets/fonts/IMFellEnglishSC-Regular.ttf"
const FONT_TYPEWRITER := "res://assets/fonts/SpecialElite-Regular.ttf"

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
const SAVE_VERSION := 1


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
