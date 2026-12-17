extends MultiMeshInstance3D
## Drifts the dust motes slowly so the window light feels alive. Cheap: 46 instances.

var _base: Array[Transform3D] = []
var _phase: Array[float] = []
var _t: float = 0.0
var _acc: float = 0.0


func _ready() -> void:
	if multimesh == null:
		return
	_base.clear()
	_phase.clear()
	for i in multimesh.instance_count:
		_base.append(multimesh.get_instance_transform(i))
		_phase.append(randf() * TAU)


func _process(delta: float) -> void:
	_t += delta
	if multimesh == null or _base.is_empty():
		return
	# Update at ~15 Hz: the drift is sub-millimetre, so a per-frame rebuild of
	# 46 transforms per window is wasted CPU in the software-GL test run.
	_acc += delta
	if _acc < 0.066:
		return
	_acc = 0.0
	for i in _base.size():
		var b: Transform3D = _base[i]
		var ph: float = _phase[i]
		var o := b.origin
		o.y += sin(_t * 0.22 + ph) * 0.0015
		o.x += cos(_t * 0.17 + ph * 1.3) * 0.0009
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, o))
