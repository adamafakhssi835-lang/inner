extends RefCounted
## AREA C — THE PHOTOGRAPHY STUDY (x 2.4 .. 6.4, z -1.4 .. 1.9).
## The room prepared for the photographer. Story objects:
##   N1  OPERATING CARD — FIELD CAMERA   (inside the camera case on the desk)
##   N2  PHOTOGRAPHY NOTE                 (under the lens cap on the desk)
##       the field camera itself          (flavour)
##   capture point cp_photo_study → exposure "The Study Is Prepared" (ev_study_ready)
## Entered from the main hall through the doorway in its west wall.

const X0 := 2.4
const X1 := 6.4
const Z0 := -1.4
const Z1 := 1.9
const H := 3.0
const T := 0.16
# Doorway on the west wall (must match hall_builder STU_Z0..STU_Z1)
const DOOR_Z0 := -0.40
const DOOR_Z1 := 0.60
const DOOR_H := 2.12


func build(w: HouseWorld) -> void:
	var kit: WorldKit = w.kit
	var root := Node3D.new()
	root.name = "Area_PhotoStudy"
	w.add_child(root)

	_build_walls(w, kit, root)
	_build_desk_and_camera(w, kit, root)
	_build_dressing(w, kit, root)
	_build_capture_point(w, kit, root)
	_build_lights(w, kit, root)


func _build_walls(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	var tint := Color(0.64, 0.64, 0.60)
	# West wall (shared with the hall): doorway.
	kit.wall_z(root, "StuWest", X0 - T * 0.5, Z0, Z1, H, T, Color(0.64, 0.63, 0.59),
		[{"a": DOOR_Z0, "b": DOOR_Z1, "y0": 0.0, "y1": DOOR_H}])
	# East wall (x = X1) with one sash window.
	kit.wall_z(root, "StuEast", X1 + T * 0.5, Z0 - T, Z1 + T, H, T, tint,
		[{"a": -0.30, "b": 0.80, "y0": 1.05, "y1": 2.45}])
	# North wall (z = Z0), solid.
	kit.wall_x(root, "StuNorth", Z0 - T * 0.5, X0 - T, X1 + T, H, T, Color(0.62, 0.62, 0.58))
	# South wall (z = Z1), solid.
	kit.wall_x(root, "StuSouth", Z1 + T * 0.5, X0, X1 + T, H, T, Color(0.66, 0.65, 0.61))

	# Casing around the hall doorway (hall side visible through the opening).
	var casing := kit.flat("casing", Color(0.15, 0.115, 0.085), 0.85)
	kit.box(root, "StuDoorCasingA", Vector3(0.18, DOOR_H + 0.06, 0.09), Vector3(X0 - T, (DOOR_H + 0.06) * 0.5, DOOR_Z0 - 0.045), casing)
	kit.box(root, "StuDoorCasingB", Vector3(0.18, DOOR_H + 0.06, 0.09), Vector3(X0 - T, (DOOR_H + 0.06) * 0.5, DOOR_Z1 + 0.045), casing)
	kit.box(root, "StuDoorCasingT", Vector3(0.18, 0.10, DOOR_Z1 - DOOR_Z0 + 0.18), Vector3(X0 - T, DOOR_H + 0.08, (DOOR_Z0 + DOOR_Z1) * 0.5), casing)

	# Skirting.
	var skirt := kit.flat("skirting", Color(0.22, 0.18, 0.14), 0.85)
	kit.box(root, "SkirtN", Vector3(X1 - X0, 0.14, 0.028), Vector3((X0 + X1) * 0.5, 0.07, Z0 + 0.014), skirt, Vector3.ZERO, false)
	kit.box(root, "SkirtS", Vector3(X1 - X0, 0.14, 0.028), Vector3((X0 + X1) * 0.5, 0.07, Z1 - 0.014), skirt, Vector3.ZERO, false)

	# Floor covering: a plain dark study rug.
	var rug := kit.mat("rug", "res://assets/textures/rug.jpg", Vector2(1, 1), Color(0.58, 0.56, 0.54))
	kit.box(root, "StudyRug", Vector3(1.9, 0.012, 1.5), Vector3(4.85, 0.008, 0.1), rug, Vector3.ZERO, false)

	# East window: frame, mullions, exterior, glass, sill.
	var win := Node3D.new()
	win.name = "StuWindow"
	root.add_child(win)
	var frame_mat := kit.flat("win_frame", Color(0.16, 0.13, 0.10), 0.8)
	var wz0 := -0.30
	var wz1 := 0.80
	var wy0 := 1.05
	var wy1 := 2.45
	var wzc := (wz0 + wz1) * 0.5
	var wyc := (wy0 + wy1) * 0.5
	kit.box(win, "FrameA", Vector3(0.13, wy1 - wy0, 0.07), Vector3(X1 + 0.02, wyc, wz0 + 0.035), frame_mat)
	kit.box(win, "FrameB", Vector3(0.13, wy1 - wy0, 0.07), Vector3(X1 + 0.02, wyc, wz1 - 0.035), frame_mat)
	kit.box(win, "FrameT", Vector3(0.13, 0.07, wz1 - wz0), Vector3(X1 + 0.02, wy1 - 0.035, wzc), frame_mat)
	kit.box(win, "FrameBtm", Vector3(0.24, 0.08, wz1 - wz0 + 0.2), Vector3(X1 + 0.0, wy0 - 0.02, wzc), frame_mat)
	kit.box(win, "MullionV", Vector3(0.05, wy1 - wy0 - 0.1, 0.035), Vector3(X1 + 0.02, wyc, wzc), frame_mat, Vector3.ZERO, false)
	kit.box(win, "MullionH", Vector3(0.05, 0.035, wz1 - wz0 - 0.1), Vector3(X1 + 0.02, wyc, wzc), frame_mat, Vector3.ZERO, false)
	var ext_mat := kit.mat("exterior", "res://assets/textures/exterior_dusk.jpg", Vector2(1, 1), Color(1, 1, 1), 1.0, true)
	kit.quad(win, "Exterior", Vector2(5.0, 3.4), Vector3(X1 + 1.15, wyc + 0.05, wzc), ext_mat, Vector3(0, 90, 0))
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.72, 0.78, 0.84, 0.10)
	glass.roughness = 0.1
	kit.quad(win, "Glass", Vector2(wz1 - wz0 - 0.12, wy1 - wy0 - 0.14), Vector3(X1 + 0.03, wyc, wzc), glass, Vector3(0, 90, 0))

	# Hanging darkroom curtain beside the window (cloth, cheap).
	var curtain := kit.mat("curtain", "res://assets/textures/curtain.jpg", Vector2(1.0, 1.0), Color(0.40, 0.36, 0.34))
	kit.box(win, "Curtain", Vector3(0.08, 1.9, 0.5), Vector3(X1 - 0.14, 1.7, wz0 - 0.34), curtain, Vector3(0, 0, 2.0), false)
	kit.cyl(win, "CurtainRod", 0.02, 0.02, 1.9, Vector3(X1 - 0.14, 2.68, wzc), kit.flat("brass_dim", Color(0.36, 0.30, 0.18), 0.5), Vector3(90, 0, 0), 8, false)

	w.make_flavor(win, "StuWindowInteractable", "Look", "Look out of the study window",
		"The same rain, the same lawn, the same chained gate — seen from the side of the house. The path below is wet, and empty, and stays empty while you watch it.",
		Vector3(X1 - 0.18, wyc, wzc), Vector3(0.3, 1.3, 1.0), {"sound": "paper_rattle.wav"})


func _build_desk_and_camera(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# Desk on the north wall (top x 4.05..5.65, z -1.38..-0.72, top y 0.78).
	var desk := Node3D.new()
	desk.name = "PhotoDesk"
	root.add_child(desk)
	var wood := kit.mat("desk_wood", "res://assets/textures/wood_dark.jpg", Vector2(1.3, 0.5), Color(0.62, 0.50, 0.40))
	kit.box(desk, "Top", Vector3(1.60, 0.06, 0.66), Vector3(4.85, 0.75, -1.05), wood)
	kit.box(desk, "PedL", Vector3(0.40, 0.72, 0.58), Vector3(4.25, 0.36, -1.05), wood)
	kit.box(desk, "PedR", Vector3(0.40, 0.72, 0.58), Vector3(5.45, 0.36, -1.05), wood)
	kit.box(desk, "DrawerFront", Vector3(0.54, 0.16, 0.03), Vector3(4.85, 0.56, -0.745), kit.flat("desk_trim", Color(0.15, 0.115, 0.085), 0.85), Vector3.ZERO, false)
	kit.cyl(desk, "DrawerKnob", 0.018, 0.018, 0.04, Vector3(4.85, 0.56, -0.72), kit.flat("brass", Color(0.55, 0.45, 0.24), 0.4), Vector3(90, 0, 0), 8, false)
	kit.static_box(desk, "DeskCol", Vector3(1.62, 0.80, 0.68), Vector3(4.85, 0.40, -1.05))

	# Pulled-out wooden chair facing the desk.
	var chair := Node3D.new()
	chair.name = "PhotoChair"
	chair.position = Vector3(4.85, 0.0, -0.42)
	chair.rotation_degrees = Vector3(0, 14, 0)
	root.add_child(chair)
	var chair_wood := kit.mat("chair_wood", "res://assets/textures/wood_dark.jpg", Vector2(0.4, 0.5), Color(0.50, 0.40, 0.32))
	kit.box(chair, "Seat", Vector3(0.44, 0.05, 0.42), Vector3(0, 0.46, 0), chair_wood)
	for lx in [-0.18, 0.18]:
		for lz in [-0.17, 0.17]:
			kit.box(chair, "Leg_%d_%d" % [int(lx * 100), int(lz * 100)], Vector3(0.045, 0.45, 0.045), Vector3(lx, 0.225, lz), chair_wood, Vector3.ZERO, false)
	kit.box(chair, "BackPostL", Vector3(0.045, 0.52, 0.045), Vector3(-0.18, 0.74, -0.18), chair_wood, Vector3.ZERO, false)
	kit.box(chair, "BackPostR", Vector3(0.045, 0.52, 0.045), Vector3(0.18, 0.74, -0.18), chair_wood, Vector3.ZERO, false)
	kit.box(chair, "BackRailTop", Vector3(0.40, 0.07, 0.04), Vector3(0, 0.97, -0.18), chair_wood, Vector3.ZERO, false)
	kit.box(chair, "BackRailMid", Vector3(0.38, 0.05, 0.035), Vector3(0, 0.76, -0.18), chair_wood, Vector3.ZERO, false)
	kit.static_box(chair, "ChairCol", Vector3(0.42, 0.95, 0.40), Vector3(0, 0.475, 0))

	# --- The field camera, lying in its open case on the desk ----------------
	var cam := Node3D.new()
	cam.name = "FieldCamera"
	cam.position = Vector3(4.62, 0.78, -1.04)
	cam.rotation_degrees = Vector3(0, 18, 0)
	desk.add_child(cam)
	var leather := kit.flat("case_leather", Color(0.24, 0.16, 0.10), 0.8)
	var felt := kit.flat("case_felt", Color(0.30, 0.24, 0.16), 0.95)
	kit.box(cam, "CaseBase", Vector3(0.36, 0.05, 0.26), Vector3(0, 0.025, 0), leather)
	kit.box(cam, "CaseFelt", Vector3(0.32, 0.01, 0.22), Vector3(0, 0.052, 0), felt, Vector3.ZERO, false)
	# lid open and standing (hinged at the back).
	kit.box(cam, "CaseLid", Vector3(0.36, 0.26, 0.02), Vector3(0, 0.18, -0.13), leather, Vector3(-8, 0, 0))
	var body := kit.flat("camera_body", Color(0.12, 0.115, 0.11), 0.55)
	var chrome := kit.flat("camera_chrome", Color(0.62, 0.63, 0.64), 0.32)
	kit.box(cam, "Body", Vector3(0.135, 0.085, 0.07), Vector3(-0.02, 0.098, 0.02), body)
	kit.box(cam, "TopPlate", Vector3(0.14, 0.02, 0.075), Vector3(-0.02, 0.148, 0.02), chrome, Vector3.ZERO, false)
	kit.cyl(cam, "Lens", 0.034, 0.036, 0.07, Vector3(-0.02, 0.10, 0.085), body, Vector3(90, 0, 0), 14)
	kit.cyl(cam, "LensGlass", 0.026, 0.026, 0.012, Vector3(-0.02, 0.10, 0.117), kit.flat("lens_glass", Color(0.10, 0.12, 0.16), 0.08), Vector3(90, 0, 0), 14, false)
	kit.cyl(cam, "LensRing", 0.039, 0.039, 0.014, Vector3(-0.02, 0.10, 0.106), chrome, Vector3(90, 0, 0), 14, false)
	kit.cyl(cam, "ReWind", 0.016, 0.016, 0.022, Vector3(0.03, 0.165, 0.02), chrome, Vector3.ZERO, 10, false)
	kit.box(cam, "Shutter", Vector3(0.03, 0.022, 0.03), Vector3(0.03, 0.16, 0.05), chrome, Vector3.ZERO, false)
	kit.box(cam, "Strap", Vector3(0.20, 0.012, 0.03), Vector3(0.15, 0.07, 0.02), leather, Vector3(0, 0, -10), false)
	# The lens cap, set aside on the desk under the note.
	kit.cyl(desk, "LensCap", 0.04, 0.04, 0.02, Vector3(4.92, 0.79, -0.80), kit.flat("cap_black", Color(0.07, 0.07, 0.075), 0.6), Vector3.ZERO, 14, false)
	w.make_flavor(desk, "FieldCameraInteractable", "Inspect", "Examine the field camera",
		"A good 35mm field camera, well kept, one exposure left on the counter. The strap has been shortened for someone else's shoulder. It has not been fired for a long time — or it has been fired and wound back every time.",
		Vector3(4.70, 0.90, -0.86), Vector3(0.36, 0.26, 0.26), {"sound": "ui_click.wav"})

	# --- N1: OPERATING CARD (tucked in the lid of the case) ------------------
	var card := Node3D.new()
	card.name = "OperatingCard"
	card.position = Vector3(4.50, 0.955, -1.165)
	card.rotation_degrees = Vector3(-8, 18, 0)
	desk.add_child(card)
	kit.box(card, "CardStock", Vector3(0.15, 0.10, 0.004), Vector3(0, 0.0, 0), kit.flat("card_stock", Color(0.78, 0.74, 0.62), 0.95), Vector3.ZERO, false)
	w.make_readable(desk, "OperatingCardPickup", "document", "doc_camera_tutorial", "Read", "Read the operating card in the camera case",
		Vector3(4.50, 1.00, -1.10), Vector3(0.30, 0.22, 0.20), "pickup_paper.wav")

	# --- N2: PHOTOGRAPHY NOTE (under the lens cap) ----------------------------
	var note := Node3D.new()
	note.name = "PhotographyNote"
	note.position = Vector3(4.98, 0.79, -0.86)
	note.rotation_degrees = Vector3(0, -10, 0)
	desk.add_child(note)
	kit.box(note, "Paper", Vector3(0.17, 0.004, 0.22), Vector3(0, 0.002, 0), kit.flat("note_paper", Color(0.72, 0.70, 0.62), 0.95), Vector3.ZERO, false)
	w.make_readable(desk, "PhotographyNotePickup", "document", "doc_photo_note", "Read", "Read the note under the lens cap",
		Vector3(4.98, 0.86, -0.86), Vector3(0.34, 0.24, 0.36), "pickup_paper.wav")

	# Desk lamp with green shade (warm pool over the camera).
	var lamp := Node3D.new()
	lamp.name = "DeskLamp"
	lamp.position = Vector3(5.42, 0.78, -1.22)
	desk.add_child(lamp)
	kit.cyl(lamp, "Base", 0.07, 0.08, 0.025, Vector3(0, 0.012, 0), kit.flat("brass", Color(0.55, 0.45, 0.24), 0.4), Vector3.ZERO, 12, false)
	kit.cyl(lamp, "Stem", 0.012, 0.012, 0.30, Vector3(0, 0.17, 0), kit.flat("brass", Color(0.55, 0.45, 0.24), 0.4), Vector3.ZERO, 8, false)
	kit.cyl(lamp, "Shade", 0.055, 0.115, 0.11, Vector3(0, 0.36, 0.03), kit.flat("green_shade", Color(0.16, 0.34, 0.22), 0.8, Color(0.45, 0.85, 0.50), 0.55), Vector3.ZERO, 12, false)


func _build_dressing(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# Shelving unit on the south wall: negative boxes, plate boxes, darkroom jars.
	var shelf := Node3D.new()
	shelf.name = "StudyShelves"
	shelf.position = Vector3(5.5, 0.0, Z1 - 0.18)
	root.add_child(shelf)
	var wood := kit.mat("shelf_wood", "res://assets/textures/wood_dark.jpg", Vector2(1.2, 0.8), Color(0.46, 0.36, 0.29))
	kit.box(shelf, "UprightL", Vector3(0.05, 1.9, 0.32), Vector3(-0.85, 0.95, 0), wood)
	kit.box(shelf, "UprightR", Vector3(0.05, 1.9, 0.32), Vector3(0.85, 0.95, 0), wood)
	for i in 5:
		kit.box(shelf, "Shelf%d" % i, Vector3(1.75, 0.04, 0.32), Vector3(0, 0.12 + i * 0.44, 0), wood)
	var box_cols := [Color(0.46, 0.40, 0.30), Color(0.36, 0.32, 0.26), Color(0.52, 0.46, 0.34), Color(0.28, 0.28, 0.26)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 414
	for row in 4:
		var y := 0.16 + row * 0.44
		var x := -0.76
		while x < 0.70:
			var bw := 0.10 + rng.randf() * 0.13
			var bh := 0.20 + rng.randf() * 0.07
			var bd := 0.24 + rng.randf() * 0.04
			var col: Color = box_cols[rng.randi() % box_cols.size()]
			kit.box(shelf, "Box_%d_%d" % [row, int((x + 1.0) * 100)], Vector3(bw, bh, bd), Vector3(x + bw * 0.5, y + bh * 0.5, 0.02), kit.flat("plate_box_%s" % str(col), col, 0.92))
			if rng.randf() < 0.3:
				kit.cyl(shelf, "Jar_%d_%d" % [row, int((x + 1.0) * 100)], 0.035, 0.04, 0.11, Vector3(x + bw * 0.5, y + bh + 0.055, 0.02), kit.flat("jar_amber", Color(0.28, 0.16, 0.08), 0.3), Vector3.ZERO, 8, false)
			x += bw + 0.03
	kit.static_box(shelf, "ShelfCol", Vector3(1.78, 1.9, 0.34), Vector3(0, 0.95, 0))
	w.make_flavor(shelf, "StudyShelvesInteractable", "Inspect", "Examine the plate boxes",
		"Hundreds of glass negatives in paper boxes, each labelled in a neat hand: PORTRAITS 1920s, STUDIO ARCHIVES, NEGATIVES 1930s. The label on the top box reads 'THE LAST FRAME — 1 PLATE'. The box is empty, and has been cut to hold exactly one.",
		Vector3(0, 1.3, -0.22), Vector3(1.7, 1.4, 0.16), {"sound": "paper_rattle.wav"})

	# A framed print on the north wall (flavour).
	var frame := Node3D.new()
	frame.name = "StudyFramedPrint"
	frame.position = Vector3(3.15, 1.66, Z0 + 0.035)
	root.add_child(frame)
	kit.box(frame, "Frame", Vector3(0.46, 0.58, 0.03), Vector3(0, 0, 0), kit.flat("frame_dark", Color(0.13, 0.10, 0.08), 0.8))
	kit.quad(frame, "Picture", Vector2(0.38, 0.50), Vector3(0, 0, 0.018), kit.photo_mat("res://assets/photographs/photo_family_after.jpg", 0.82))
	w.make_flavor(root, "StudyPrintInteractable", "Inspect", "Inspect the print on the wall",
		"A copy of the family portrait, kept in the photographer's own room. Three figures, the doorway empty. On the mount, in pencil: 'Neg. damaged — figure lost in developing.' It is not a developing fault. Someone has scratched the sentence out.",
		Vector3(3.15, 1.66, Z0 + 0.12), Vector3(0.48, 0.6, 0.14), {"sound": "ui_click.wav"})

	# A tripod folded in the corner (flavour).
	var tripod := Node3D.new()
	tripod.name = "FoldedTripod"
	tripod.position = Vector3(6.02, 0.0, 1.52)
	tripod.rotation_degrees = Vector3(0, 0, -8)
	root.add_child(tripod)
	var t_wood := kit.mat("tripod_wood", "res://assets/textures/wood_dark.jpg", Vector2(0.2, 0.8), Color(0.46, 0.36, 0.28))
	kit.cyl(tripod, "Legs", 0.03, 0.05, 1.35, Vector3(0, 0.68, 0), t_wood, Vector3.ZERO, 8)
	kit.box(tripod, "Head", Vector3(0.11, 0.07, 0.11), Vector3(0, 1.38, 0), kit.flat("iron", Color(0.18, 0.18, 0.19), 0.5), Vector3.ZERO, false)
	kit.static_box(tripod, "TripodCol", Vector3(0.18, 1.4, 0.18), Vector3(0, 0.7, 0))


func _build_capture_point(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# cp_photo_study — the study desk as a whole (camera, card, note, lamp).
	kit.capture_point(root, "CP_PhotoStudy", "cp_photo_study", "the study desk",
		Vector3(4.85, 1.05, -0.95), Vector3(2.1, 1.0, 0.9))


func _build_lights(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# Green desk lamp pool over the camera.
	kit.omni(root, "StudyDeskLight", Vector3(5.30, 1.25, -1.10), Color(1.0, 0.82, 0.56), 1.25, 4.6, 1.4)
	# Cold window light from the east.
	kit.omni(root, "StudyWindowLight", Vector3(5.7, 1.85, 0.25), Color(0.64, 0.74, 0.90), 0.58, 5.0, 1.3)
	# Ceiling fill.
	kit.omni(root, "StudyFill", Vector3(4.4, 2.6, 0.6), Color(0.62, 0.64, 0.72), 0.34, 5.6, 1.2)
