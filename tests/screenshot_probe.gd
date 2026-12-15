extends Node3D

var _frames := 0

func _ready() -> void:
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.4, 3)
	add_child(cam)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45, 30, 0)
	add_child(light)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	mesh.mesh = box
	add_child(mesh)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(8, 8)
	floor_mesh.mesh = plane
	add_child(floor_mesh)
	print("PROBE: ready, renderer=", RenderingServer.get_video_adapter_name(), " api=", RenderingServer.get_video_adapter_api_version())

func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 12:
		var img := get_viewport().get_texture().get_image()
		var err := img.save_png("res://screenshots/probe.png")
		print("PROBE: saved screenshot err=", err, " size=", img.get_size())
		get_tree().quit(0)
	if _frames == 40:
		print("PROBE: no frame produced in time")
		get_tree().quit(1)
