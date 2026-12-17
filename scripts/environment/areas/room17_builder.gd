extends RefCounted
## AREA E — ROOM 17, the hidden photographic studio (x -6.4 .. -3.0, z -4.4 .. -0.9).
## Reached through the hidden door in the hall's north wall once the missing-door
## deduction has split the paper. Story objects:
##   O2  THE ARCHIVE BOX           (COLE, ADRIAN — ASSIGNMENT)
##   E008 ADRIAN'S FILE            (buff folder in the archive box — "He always trusts what he sees.")
##   P1  ROOM 17 — THE STUDIO, 1974 (previous documentary photograph, archive box)
##   A2  SPOOL RECORDING           ("You were expected, Mr. Cole.")
##       plate camera               (ChapterEndInteractable — chapter ends once file + recording are inspected)
##   capture point cp_room17 → E014 exposure "Room 17, Tonight" (the camera has been turned)

const X0 := -6.4
const X1 := -3.0
const Z0 := -4.4
const Z1 := -0.9
const H := 3.0
const T := 0.16
# Doorway in the south wall (must match hall_builder DOOR_X0..DOOR_X1)
const DOOR_X0 := -5.35
const DOOR_X1 := -4.35
const DOOR_H := 2.12


func build(w: HouseWorld) -> void:
	var kit: WorldKit = w.kit
	var root := Node3D.new()
	root.name = "Area_Room17"
	w.add_child(root)

	_build_walls(w, kit, root)
	_build_archive_box(w, kit, root)
	_build_plate_camera(w, kit, root)
	_build_dressing(w, kit, root)
	_build_capture_point(w, kit, root)
	_build_lights(w, kit, root)


func _build_walls(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# South wall (z = Z1), shared with the hall: doorway (covered by the hidden door).
	kit.wall_x(root, "R17South", Z1 + T * 0.5, X0 - T, X1 + T, H, T, Color(0.64, 0.63, 0.58),
		[{"a": DOOR_X0, "b": DOOR_X1, "y0": 0.0, "y1": DOOR_H}])
	# North wall (z = Z0): dark cloth backdrop.
	kit.wall_x(root, "R17North", Z0 - T * 0.5, X0 - T, X1 + T, H, T, Color(0.52, 0.52, 0.50))
	# West wall (x = X0): exterior, no window (sealed studio).
	kit.wall_z(root, "R17West", X0 - T * 0.5, Z0 - T, Z1 + T, H, T, Color(0.52, 0.52, 0.50))
	# East wall (x = X1): shared with the family room, solid.
	kit.wall_z(root, "R17East", X1 + T * 0.5, Z0 - T, Z1, H, T, Color(0.56, 0.56, 0.53))

	# Dark studio walls: a panelled lower treatment (cheap boxes) on the north wall.
	var panel := kit.flat("r17_wallpanel", Color(0.16, 0.145, 0.13), 0.95)
	kit.box(root, "BackPanel", Vector3(X1 - X0, 1.1, 0.04), Vector3((X0 + X1) * 0.5, 0.55, Z0 + 0.02), panel, Vector3.ZERO, false)
	var skirt := kit.flat("skirting", Color(0.20, 0.17, 0.13), 0.85)
	kit.box(root, "SkirtN", Vector3(X1 - X0, 0.14, 0.028), Vector3((X0 + X1) * 0.5, 0.07, Z0 + 0.014), skirt, Vector3.ZERO, false)

	# The dark cloth backdrop on the north wall (the sitter's place).
	var cloth := kit.flat("backdrop_cloth", Color(0.085, 0.08, 0.085), 1.0)
	kit.box(root, "Backdrop", Vector3(2.3, 2.45, 0.05), Vector3(-4.25, 1.42, Z0 + 0.09), cloth)
	# Cloth folds (a few vertical ribs, subtle).
	for i in 7:
		kit.box(root, "Fold%d" % i, Vector3(0.07, 2.40, 0.03), Vector3(-5.20 + i * 0.32, 1.42, Z0 + 0.125), kit.flat("backdrop_fold", Color(0.11, 0.10, 0.105), 1.0), Vector3.ZERO, false)
	kit.cyl(root, "BackdropRod", 0.025, 0.025, 2.5, Vector3(-4.25, 2.70, Z0 + 0.10), kit.flat("iron", Color(0.18, 0.18, 0.19), 0.5), Vector3(0, 0, 90), 8, false)

	# Old worn floorboards: a bare dark runner.
	var rug := kit.mat("rug", "res://assets/textures/rug.jpg", Vector2(1.2, 1.0), Color(0.46, 0.44, 0.42))
	kit.box(root, "R17Rug", Vector3(1.6, 0.012, 2.2), Vector3(-4.55, 0.008, -2.5), rug, Vector3.ZERO, false)


func _build_archive_box(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# Workbench along the west wall (x -6.38..-5.92, z -3.9..-2.3, top y 0.86).
	var bench := Node3D.new()
	bench.name = "Workbench"
	root.add_child(bench)
	var wood := kit.mat("bench_wood", "res://assets/textures/wood_dark.jpg", Vector2(1.2, 0.5), Color(0.52, 0.42, 0.33))
	kit.box(bench, "Top", Vector3(0.62, 0.06, 1.9), Vector3(X0 + 0.36, 0.83, -3.05), wood)
	kit.box(bench, "LegA", Vector3(0.08, 0.80, 0.08), Vector3(X0 + 0.12, 0.40, -3.92), wood)
	kit.box(bench, "LegB", Vector3(0.08, 0.80, 0.08), Vector3(X0 + 0.12, 0.40, -2.18), wood)
	kit.box(bench, "LegC", Vector3(0.08, 0.80, 0.08), Vector3(X0 + 0.60, 0.40, -3.92), wood)
	kit.box(bench, "LegD", Vector3(0.08, 0.80, 0.08), Vector3(X0 + 0.60, 0.40, -2.18), wood)
	kit.box(bench, "LowerShelf", Vector3(0.54, 0.04, 1.7), Vector3(X0 + 0.36, 0.28, -3.05), wood, Vector3.ZERO, false)
	kit.static_box(bench, "BenchCol", Vector3(0.64, 0.88, 1.92), Vector3(X0 + 0.36, 0.44, -3.05))

	# --- THE ARCHIVE BOX (O2) -------------------------------------------------
	var abox := Node3D.new()
	abox.name = "ArchiveBox"
	abox.position = Vector3(X0 + 0.36, 0.86, -3.30)
	abox.rotation_degrees = Vector3(0, 8, 0)
	bench.add_child(abox)
	var cardboard := kit.flat("cardboard", Color(0.52, 0.44, 0.30), 0.96)
	kit.box(abox, "BoxBody", Vector3(0.40, 0.26, 0.52), Vector3(0, 0.13, 0), cardboard)
	kit.box(abox, "BoxLid", Vector3(0.42, 0.03, 0.54), Vector3(0.02, 0.275, 0), kit.flat("cardboard_lid", Color(0.58, 0.50, 0.35), 0.96), Vector3(0, 0, -16))
	# Twine.
	kit.box(abox, "TwineA", Vector3(0.415, 0.012, 0.53), Vector3(0, 0.13, 0), kit.flat("twine", Color(0.64, 0.55, 0.38), 1.0), Vector3(0, 0, 0), false)
	kit.box(abox, "TwineB", Vector3(0.01, 0.27, 0.53), Vector3(0.0, 0.135, 0), kit.flat("twine", Color(0.64, 0.55, 0.38), 1.0), Vector3.ZERO, false)
	# Label (hand-marked box front).
	kit.box(abox, "Label", Vector3(0.20, 0.09, 0.006), Vector3(0.04, 0.15, 0.262), kit.flat("label_paper", Color(0.80, 0.76, 0.64), 0.96), Vector3.ZERO, false)
	# The box is an inspectable object (flavour) ...
	w.make_flavor(bench, "ArchiveBoxInteractable", "Inspect", "Examine the archive box",
		"A cardboard archive box on the workbench, tied with twine. In marker pen on the front: COLE, ADRIAN — ASSIGNMENT. Inside: a buff folder with a red tape seal, a silver print in a glassine sleeve, and a small spool recorder with the tape wound back to the start. It was packed before you were hired.",
		Vector3(X0 + 0.36, 1.08, -3.30), Vector3(0.5, 0.46, 0.62),
		{"sound": "paper_rattle.wav", "evidence_id": "ev_box_label"})

	# --- E008: ADRIAN'S FILE (buff folder, standing half out of the box) ------
	var folder := Node3D.new()
	folder.name = "AdrianFile"
	folder.position = Vector3(X0 + 0.35, 1.13, -3.30)
	folder.rotation_degrees = Vector3(0, 10, -6)
	bench.add_child(folder)
	kit.box(folder, "Folder", Vector3(0.24, 0.32, 0.02), Vector3(0, 0.16, 0), kit.flat("buff", Color(0.66, 0.56, 0.38), 0.95))
	kit.box(folder, "RedTape", Vector3(0.245, 0.03, 0.024), Vector3(0, 0.25, 0), kit.flat("red_tape", Color(0.50, 0.14, 0.12), 0.8), Vector3.ZERO, false)
	kit.box(folder, "Tab", Vector3(0.09, 0.05, 0.022), Vector3(-0.07, 0.345, 0), kit.flat("buff_tab", Color(0.72, 0.62, 0.44), 0.95), Vector3.ZERO, false)
	kit.box(folder, "Scrawl", Vector3(0.15, 0.012, 0.004), Vector3(0.02, 0.16, 0.012), kit.flat("ink_scrawl", Color(0.20, 0.17, 0.13), 1.0), Vector3.ZERO, false)
	w.make_readable(bench, "AdrianFilePickup", "document", "doc_adrian_file", "Read", "Read the buff folder from the archive box",
		Vector3(X0 + 0.35, 1.34, -3.30), Vector3(0.40, 0.44, 0.36), "pickup_paper.wav")

	# --- P1: ROOM 17 — THE STUDIO, 1974 (silver print in a sleeve) ------------
	var p74 := Node3D.new()
	p74.name = "PrevPhoto1974"
	p74.position = Vector3(X0 + 0.36, 0.87, -2.75)
	p74.rotation_degrees = Vector3(0, -8, 0)
	bench.add_child(p74)
	kit.box(p74, "Sleeve", Vector3(0.30, 0.006, 0.23), Vector3(0, 0.003, 0), kit.flat("glassine", Color(0.70, 0.68, 0.60, 0.9), 0.6), Vector3.ZERO, false)
	kit.box(p74, "Print", Vector3(0.27, 0.004, 0.205), Vector3(0, 0.006, 0), kit.flat("print_paper", Color(0.82, 0.79, 0.72), 0.95), Vector3.ZERO, false)
	w.make_readable(bench, "PrevPhotoPickup", "photo", "photo_room17_prev", "Take", "Take the 1974 studio print",
		Vector3(X0 + 0.36, 0.95, -2.75), Vector3(0.42, 0.24, 0.38), "pickup_paper.wav", "ev_prev_photo")

	# --- A2: SPOOL RECORDER (small portable, tape wound to the start) ----------
	var rec := Node3D.new()
	rec.name = "SpoolRecorder"
	rec.position = Vector3(X0 + 0.44, 0.86, -2.30)
	bench.add_child(rec)
	var dark := kit.flat("rec_body", Color(0.10, 0.10, 0.105), 0.55)
	kit.box(rec, "Body", Vector3(0.16, 0.05, 0.13), Vector3(0, 0.025, 0), dark)
	kit.cyl(rec, "SpoolL", 0.028, 0.028, 0.02, Vector3(-0.035, 0.06, 0), kit.flat("spool_tape", Color(0.16, 0.14, 0.12), 0.5), Vector3.ZERO, 10, false)
	kit.cyl(rec, "SpoolR", 0.028, 0.028, 0.02, Vector3(0.035, 0.06, 0), kit.flat("spool_tape", Color(0.16, 0.14, 0.12), 0.5), Vector3.ZERO, 10, false)
	kit.box(rec, "Grille", Vector3(0.07, 0.03, 0.006), Vector3(0, 0.03, 0.066), kit.flat("grille", Color(0.30, 0.28, 0.24), 0.8), Vector3.ZERO, false)
	w.make_readable(bench, "SpoolRecorderPickup", "recording", "rec_expected", "Listen", "Play the spool recorder from the archive box",
		Vector3(X0 + 0.44, 0.96, -2.30), Vector3(0.36, 0.26, 0.34), "recorder_click.wav")

	# A stack of paper envelopes + darkroom trays at the far end of the bench (flavour + visual weight).
	kit.box(bench, "Tray", Vector3(0.36, 0.04, 0.40), Vector3(X0 + 0.34, 0.88, -3.78), kit.flat("tray_tin", Color(0.28, 0.28, 0.30), 0.45), Vector3(0, 4, 0))
	kit.box(bench, "ChemBottle", Vector3(0.08, 0.20, 0.08), Vector3(X0 + 0.56, 0.98, -3.78), kit.flat("chem_brown", Color(0.22, 0.12, 0.06), 0.3))
	kit.cyl(bench, "ChemCap", 0.025, 0.03, 0.04, Vector3(X0 + 0.56, 1.10, -3.78), kit.flat("chem_cap", Color(0.10, 0.09, 0.08), 0.6), Vector3.ZERO, 8, false)


func _build_plate_camera(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# The plate camera on its tripod in the middle of the studio.
	# It faces the doorway (south) — turned from how the 1974 print records it.
	var rig := Node3D.new()
	rig.name = "PlateCameraRig"
	rig.position = Vector3(-4.35, 0.0, -2.85)
	rig.rotation_degrees = Vector3(0, 0, 0)
	root.add_child(rig)
	var t_wood := kit.mat("tripod_wood", "res://assets/textures/wood_dark.jpg", Vector2(0.2, 0.8), Color(0.50, 0.40, 0.30))
	# Tripod: three splayed legs + centre column.
	for i in 3:
		var ang := 120.0 * i + 30.0
		var rad := deg_to_rad(ang)
		kit.box(rig, "Leg%d" % i, Vector3(0.04, 1.30, 0.04), Vector3(cos(rad) * 0.16, 0.62, sin(rad) * 0.16), t_wood, Vector3(sin(rad) * 13.0, 0, cos(rad) * -13.0))
	kit.cyl(rig, "Column", 0.035, 0.04, 0.20, Vector3(0, 1.30, 0), t_wood, Vector3.ZERO, 10)
	# Camera body (bellows, standard, lens) aimed along -Z... rotated to face +Z (the door).
	var cam := Node3D.new()
	cam.name = "PlateCamera"
	cam.position = Vector3(0, 1.56, 0)
	rig.add_child(cam)
	var body := kit.mat("plate_cam_wood", "res://assets/textures/wood_dark.jpg", Vector2(0.3, 0.3), Color(0.42, 0.30, 0.22))
	var bellows := kit.flat("bellows", Color(0.09, 0.08, 0.075), 1.0)
	var brass := kit.flat("cam_brass", Color(0.58, 0.47, 0.24), 0.38)
	kit.box(cam, "BackStandard", Vector3(0.26, 0.30, 0.04), Vector3(0, 0, -0.18), body)
	kit.box(cam, "Bellows", Vector3(0.20, 0.22, 0.30), Vector3(0, 0, 0.02), bellows, Vector3.ZERO, false)
	kit.box(cam, "FrontStandard", Vector3(0.24, 0.26, 0.04), Vector3(0, 0, 0.20), body)
	kit.cyl(cam, "LensBarrel", 0.05, 0.055, 0.10, Vector3(0, 0, 0.27), brass, Vector3(90, 0, 0), 14, false)
	kit.cyl(cam, "LensGlass", 0.04, 0.04, 0.012, Vector3(0, 0, 0.325), kit.flat("lens_glass", Color(0.10, 0.12, 0.16), 0.08), Vector3(90, 0, 0), 14, false)
	# Dark cloth draped over the back of the camera.
	kit.box(cam, "FocusCloth", Vector3(0.34, 0.36, 0.05), Vector3(0, -0.06, -0.22), kit.flat("focus_cloth", Color(0.05, 0.05, 0.055), 1.0), Vector3(-12, 0, 0), false)
	# Small plate-holder + ground-glass on the shelf of the camera (visual).
	kit.box(cam, "DarkSlide", Vector3(0.16, 0.20, 0.03), Vector3(0.18, 0.28, -0.18), kit.flat("slide_dark", Color(0.14, 0.14, 0.15), 0.6), Vector3(0, 0, 6), false)
	kit.static_box(rig, "PlateCameraCol", Vector3(0.9, 1.5, 0.9), Vector3(0, 0.75, 0))

	# ChapterEndInteractable on the camera body.
	var ender := ChapterEndInteractable.new()
	ender.name = "PlateCameraInteractable"
	ender.position = Vector3(0, 1.56, 0)
	ender.required_evidence = ["ev_adrian_file", "ev_final_audio"]
	ender.sound_file = "shutter.wav"
	rig.add_child(ender)
	kit.attach_area(ender, Vector3(0.7, 0.7, 0.8), Vector3(0, 0, 0.15))
	w.plate_camera = ender

	# The sitter's chair against the backdrop (the empty armchair in the 1974 print).
	var chair := Node3D.new()
	chair.name = "StudioChair"
	chair.position = Vector3(-4.25, 0.0, Z0 + 0.55)
	root.add_child(chair)
	var c_wood := kit.mat("studio_chair_wood", "res://assets/textures/wood_dark.jpg", Vector2(0.4, 0.5), Color(0.46, 0.36, 0.28))
	kit.box(chair, "Seat", Vector3(0.46, 0.06, 0.44), Vector3(0, 0.46, 0), c_wood)
	for lx in [-0.19, 0.19]:
		for lz in [-0.18, 0.18]:
			kit.box(chair, "Leg_%d_%d" % [int(lx * 100), int(lz * 100)], Vector3(0.045, 0.45, 0.045), Vector3(lx, 0.225, lz), c_wood, Vector3.ZERO, false)
	kit.box(chair, "Back", Vector3(0.44, 0.50, 0.05), Vector3(0, 0.74, -0.20), c_wood, Vector3(-8, 0, 0))
	kit.static_box(chair, "StudioChairCol", Vector3(0.48, 0.95, 0.46), Vector3(0, 0.475, 0))
	w.make_flavor(chair, "StudioChairInteractable", "Inspect", "Examine the chair against the cloth",
		"A plain wooden chair placed on the sitter's mark under the backdrop, facing the camera. The seat has been dusted recently — by a hand, or by whoever turned the camera round to face the door.",
		Vector3(0, 0.7, 0.30), Vector3(0.5, 0.9, 0.24), {"sound": "ui_click.wav"})


func _build_dressing(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# Shelving of glass negatives on the north wall's left (flavour + visual).
	var shelf := Node3D.new()
	shelf.name = "NegShelves"
	shelf.position = Vector3(X0 + 0.20, 0.0, -1.75)
	shelf.rotation_degrees = Vector3(0, 90, 0)
	root.add_child(shelf)
	var wood := kit.mat("shelf_wood", "res://assets/textures/wood_dark.jpg", Vector2(1.0, 0.7), Color(0.42, 0.33, 0.26))
	kit.box(shelf, "UprightL", Vector3(0.05, 1.85, 0.30), Vector3(-0.62, 0.92, 0), wood)
	kit.box(shelf, "UprightR", Vector3(0.05, 1.85, 0.30), Vector3(0.62, 0.92, 0), wood)
	for i in 5:
		kit.box(shelf, "Shelf%d" % i, Vector3(1.28, 0.04, 0.30), Vector3(0, 0.10 + i * 0.42, 0), wood)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1717
	for row in 4:
		var y := 0.14 + row * 0.42
		var x := -0.54
		while x < 0.50:
			var bw := 0.11 + rng.randf() * 0.10
			var bh := 0.18 + rng.randf() * 0.08
			var col := Color(0.44 + rng.randf() * 0.08, 0.38, 0.28)
			kit.box(shelf, "Box_%d_%d" % [row, int((x + 1.0) * 100)], Vector3(bw, bh, 0.22), Vector3(x + bw * 0.5, y + bh * 0.5, 0.0), kit.flat("neg_box_%s" % str(col), col, 0.95))
			x += bw + 0.035
	kit.static_box(shelf, "NegShelvesCol", Vector3(1.3, 1.85, 0.32), Vector3(0, 0.92, 0), Vector3(0, 90, 0))

	# A small stool by the workbench.
	var stool := Node3D.new()
	stool.name = "Stool"
	stool.position = Vector3(-3.45, 0.0, -1.30)
	root.add_child(stool)
	var s_wood := kit.mat("stool_wood", "res://assets/textures/wood_dark.jpg", Vector2(0.3, 0.3), Color(0.46, 0.36, 0.28))
	kit.box(stool, "Seat", Vector3(0.36, 0.05, 0.36), Vector3(0, 0.50, 0), s_wood)
	for lx in [-0.14, 0.14]:
		for lz in [-0.14, 0.14]:
			kit.box(stool, "Leg_%d_%d" % [int(lx * 100), int(lz * 100)], Vector3(0.04, 0.49, 0.04), Vector3(lx, 0.245, lz), s_wood, Vector3.ZERO, false)
	kit.static_box(stool, "StoolCol", Vector3(0.38, 0.52, 0.38), Vector3(0, 0.26, 0))


func _build_capture_point(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# cp_room17 — the plate camera on its tripod, framed from the doorway.
	kit.capture_point(root, "CP_Room17", "cp_room17", "the plate camera",
		Vector3(-4.35, 1.35, -2.85), Vector3(1.3, 1.3, 1.2))


func _build_lights(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# Single bare bulb over the studio (warm pool on the camera + archive box).
	var bulb := kit.omni(root, "R17BulbLight", Vector3(-4.6, 2.30, -2.55), Color(1.0, 0.80, 0.55), 1.40, 6.4, 1.3, true)
	w.room17_light = bulb
	# A faint cold fill so the archive box and bench read clearly.
	kit.omni(root, "R17BenchLight", Vector3(X0 + 0.75, 1.55, -3.05), Color(0.74, 0.74, 0.78), 0.62, 3.4, 1.4)
	# Ceiling fill so nothing in the studio is lost to darkness.
	kit.omni(root, "R17Fill", Vector3(-4.4, 2.65, -1.6), Color(0.60, 0.62, 0.70), 0.36, 5.6, 1.2)
	# A faint shaft of hall light spilling through the open hidden door — the
	# studio has no window, so this is the only "daylight" it ever gets.
	var spill := MeshInstance3D.new()
	spill.name = "R17DoorSpill"
	var qm := QuadMesh.new()
	qm.size = Vector2(0.86, 1.9)
	qm.material = kit.shaft_mat()
	spill.mesh = qm
	spill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Local +Y points back at the doorway (light travelling north into the room).
	var spill_y := Vector3(0.12, 0.86, -0.5).normalized()
	var spill_x := (Vector3.RIGHT - spill_y * Vector3.RIGHT.dot(spill_y)).normalized()
	var spill_z := spill_x.cross(spill_y).normalized()
	spill.transform = Transform3D(Basis(spill_x, spill_y, spill_z), Vector3(-4.85, 1.05, -1.85))
	root.add_child(spill)
	# Bare bulb visual (small emissive sphere).
	kit.cyl(root, "BareBulb", 0.035, 0.035, 0.07, Vector3(-4.6, 2.62, -2.55), kit.flat("bulb_glow", Color(1.0, 0.9, 0.7), 0.4, Color(1.0, 0.82, 0.55), 1.6), Vector3.ZERO, 10, false)
	kit.cyl(root, "BulbCord", 0.006, 0.006, 0.36, Vector3(-4.6, 2.83, -2.55), kit.flat("cord", Color(0.08, 0.08, 0.08), 0.8), Vector3.ZERO, 6, false)
