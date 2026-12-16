class_name WorldKit
extends RefCounted
## Small procedural-geometry kit shared by the Chapter 01 world builder.
## Everything is built from primitive meshes, generated textures and
## StandardMaterial3D so the whole house stays lightweight (boxes, quads,
## a few cylinders, shadowless omnis, no external 3D assets).

var _mats: Dictionary = {}


func tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


## Textured material with a UV scale, tint and roughness. Cached by key.
func mat(name: String, tex_path: String, uv_scale: Vector2, tint: Color = Color.WHITE, rough: float = 0.95, unshaded: bool = false) -> StandardMaterial3D:
	var key := "m|" + name + "|" + str(uv_scale) + "|" + str(tint) + "|" + str(unshaded)
	if _mats.has(key):
		return _mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	if tex_path != "":
		m.albedo_texture = tex(tex_path)
	m.uv1_scale = Vector3(uv_scale.x, uv_scale.y, 1.0)
	m.albedo_color = tint
	m.roughness = rough
	m.metallic = 0.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED if unshaded else BaseMaterial3D.SPECULAR_SCHLICK_GGX
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mats[key] = m
	return m


## Flat colour material, optional emission.
func flat(name: String, color: Color, rough: float = 0.9, emission: Color = Color.BLACK, emission_energy: float = 0.0, unshaded: bool = false) -> StandardMaterial3D:
	var key := "f|" + name + "|" + str(color) + "|" + str(emission) + "|" + str(emission_energy) + "|" + str(unshaded)
	if _mats.has(key):
		return _mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = 0.0
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = emission_energy
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mats[key] = m
	return m


## Material for a photograph / print quad (kept unlit-safe: full rough, no specular).
func photo_mat(tex_path: String, brightness: float = 1.0) -> StandardMaterial3D:
	var key := "p|" + tex_path + "|" + str(brightness)
	if _mats.has(key):
		return _mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(tex_path)
	m.albedo_color = Color(brightness, brightness, brightness, 1.0)
	m.roughness = 0.92
	m.metallic = 0.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mats[key] = m
	return m


## Translucent decal material (chalk marks, small paper labels).
func decal_mat(tex_path: String, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(tex_path)
	m.albedo_color = tint
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.95
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func box(parent: Node, node_name: String, size: Vector3, pos: Vector3, material: Material, rot_deg: Vector3 = Vector3.ZERO, cast_shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func cyl(parent: Node, node_name: String, radius_top: float, radius_bottom: float, height: float, pos: Vector3, material: Material, rot_deg: Vector3 = Vector3.ZERO, segments: int = 10, cast_shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius_top
	mesh.bottom_radius = radius_bottom
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func quad(parent: Node, node_name: String, size: Vector2, pos: Vector3, material: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := QuadMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Static collision box on physics layer 1 ("world").
func static_box(parent: Node, node_name: String, size: Vector3, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, layer: int = 1) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = layer
	body.collision_mask = 0
	body.position = pos
	body.rotation_degrees = rot_deg
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	parent.add_child(body)
	return body


## Collision + interactable area shape for an Interactable node.
func attach_area(target: Interactable, size: Vector3, offset: Vector3 = Vector3.ZERO) -> void:
	target.collision_layer = 2
	target.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position = offset
	target.add_child(cs)


## Builds a camera capture point (Area3D on layer 8) that the viewfinder's
## capture ray can hit while the player frames the subject.
func capture_point(parent: Node, node_name: String, point_id: String, label: String, pos: Vector3, size: Vector3) -> CapturePoint:
	var cp := CapturePoint.new()
	cp.name = node_name
	cp.point_id = point_id
	cp.display_name = label
	cp.position = pos
	cp.collision_layer = 8
	cp.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cp.add_child(cs)
	parent.add_child(cp)
	return cp


## Omni light (shadowless by default — cheap).
func omni(parent: Node, node_name: String, pos: Vector3, color: Color, energy: float, radius: float, attenuation: float = 1.3, shadows: bool = false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = node_name
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = radius
	l.omni_attenuation = attenuation
	l.shadow_enabled = shadows
	l.light_specular = 0.2
	parent.add_child(l)
	return l


# =============================================================================
# Walls with openings
# =============================================================================

const WALL_TEX := "res://assets/textures/wallpaper.jpg"
const WALL_TILE := 1.9   # metres covered by one wallpaper tile


func _wall_mat(tex_path: String, length: float, height: float, tint: Color) -> StandardMaterial3D:
	return mat("wall_" + tex_path + "_" + str(int(length * 20)) + "_" + str(int(height * 20)) + "_" + str(tint),
		tex_path, Vector2(maxf(length, 0.2) / WALL_TILE, maxf(height, 0.2) / WALL_TILE), tint)


func _solid_x(parent: Node, node_name: String, z: float, xa: float, xb: float, ya: float, yb: float, t: float, tex_path: String, tint: Color, collide: bool) -> void:
	var size := Vector3(xb - xa, yb - ya, t)
	var pos := Vector3((xa + xb) * 0.5, (ya + yb) * 0.5, z)
	box(parent, node_name, size, pos, _wall_mat(tex_path, xb - xa, yb - ya, tint))
	if collide:
		static_box(parent, node_name + "_Col", size, pos)


func _solid_z(parent: Node, node_name: String, x: float, za: float, zb: float, ya: float, yb: float, t: float, tex_path: String, tint: Color, collide: bool) -> void:
	var size := Vector3(t, yb - ya, zb - za)
	var pos := Vector3(x, (ya + yb) * 0.5, (za + zb) * 0.5)
	box(parent, node_name, size, pos, _wall_mat(tex_path, zb - za, yb - ya, tint))
	if collide:
		static_box(parent, node_name + "_Col", size, pos)


## Wall along the X axis: plane z = const, spanning x0..x1, height h, thickness t.
## `openings` is an Array of Dictionaries {a, b, y0, y1} (x-range and height range).
func wall_x(parent: Node, name: String, z: float, x0: float, x1: float, h: float, t: float, tint: Color, openings: Array = [], collide: bool = true, tex_path: String = "") -> void:
	var tp := tex_path if tex_path != "" else WALL_TEX
	var sorted_o: Array = openings.duplicate()
	sorted_o.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("a", 0.0)) < float(b.get("a", 0.0)))
	var cursor := x0
	var idx := 0
	for o in sorted_o:
		var a := float(o.get("a", 0.0))
		var b := float(o.get("b", 0.0))
		var y0 := float(o.get("y0", 0.0))
		var y1 := float(o.get("y1", h))
		if a > cursor + 0.001:
			_solid_x(parent, "%s_S%d" % [name, idx], z, cursor, a, 0.0, h, t, tp, tint, collide)
		if y0 > 0.001:
			_solid_x(parent, "%s_B%d" % [name, idx], z, a, b, 0.0, y0, t, tp, tint, collide)
		if y1 < h - 0.001:
			_solid_x(parent, "%s_T%d" % [name, idx], z, a, b, y1, h, t, tp, tint, collide)
		cursor = b
		idx += 1
	if cursor < x1 - 0.001:
		_solid_x(parent, "%s_S%d" % [name, idx], z, cursor, x1, 0.0, h, t, tp, tint, collide)


## Wall along the Z axis: plane x = const, spanning z0..z1, height h, thickness t.
## `openings` items are {a, b, y0, y1} where a, b are z-coordinates.
func wall_z(parent: Node, name: String, x: float, z0: float, z1: float, h: float, t: float, tint: Color, openings: Array = [], collide: bool = true, tex_path: String = "") -> void:
	var tp := tex_path if tex_path != "" else WALL_TEX
	var sorted_o: Array = openings.duplicate()
	sorted_o.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("a", 0.0)) < float(b.get("a", 0.0)))
	var cursor := z0
	var idx := 0
	for o in sorted_o:
		var a := float(o.get("a", 0.0))
		var b := float(o.get("b", 0.0))
		var y0 := float(o.get("y0", 0.0))
		var y1 := float(o.get("y1", h))
		if a > cursor + 0.001:
			_solid_z(parent, "%s_S%d" % [name, idx], x, cursor, a, 0.0, h, t, tp, tint, collide)
		if y0 > 0.001:
			_solid_z(parent, "%s_B%d" % [name, idx], x, a, b, 0.0, y0, t, tp, tint, collide)
		if y1 < h - 0.001:
			_solid_z(parent, "%s_T%d" % [name, idx], x, a, b, y1, h, t, tp, tint, collide)
		cursor = b
		idx += 1
	if cursor < z1 - 0.001:
		_solid_z(parent, "%s_S%d" % [name, idx], x, cursor, z1, 0.0, h, t, tp, tint, collide)
