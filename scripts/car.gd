class_name Car
extends VehicleBody3D
## Drivable car. Physics is Godot's VehicleBody3D. Wheel positions are read from the real model.

const MODEL_PATH := "res://assets/car/CarConcept.glb"
const CAR_LENGTH := 4.5          # metres; the model is scaled to this length
const GROUND_Y := -0.34          # lowest point of the model, relative to the body origin
const MAX_STEER := 0.55          # radians at standstill
const ENGINE_FORCE := 4800.0     # newtons per driven wheel
const BRAKE_FORCE := 40.0

## When false, the car is driven by ext_throttle, ext_steer and ext_brake (used by tests).
var use_keyboard := true
var ext_throttle := 0.0          # -1 .. 1
var ext_steer := 0.0             # -1 right .. 1 left
var ext_brake := 0.0             # 0 .. 1

# Set by on-screen touch buttons (phones).
var touch_gas := false
var touch_brake := false
var touch_left := false
var touch_right := false

var _steer := 0.0
var _model: Node3D
var _wheels: Array[VehicleWheel3D] = []
var _traction: Array[VehicleWheel3D] = []


func _ready() -> void:
	mass = 1250.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, -0.2, 0.0)
	_build_collision()
	_build_model()


func speed_kmh() -> float:
	return linear_velocity.length() * 3.6


func _physics_process(delta: float) -> void:
	var throttle := ext_throttle
	var steer := ext_steer
	var brake := ext_brake
	var forward_speed := linear_velocity.dot(global_transform.basis.z)

	if use_keyboard:
		var up := Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
		var down := Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
		var left := Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)
		var right := Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)
		steer = float(int(left) - int(right))
		throttle = 0.0
		brake = 0.0
		if up:
			throttle = 1.0
		elif down:
			if forward_speed > 1.0:
				brake = 1.0
			else:
				throttle = -0.5
		if Input.is_physical_key_pressed(KEY_SPACE):
			brake = 1.0

	if touch_gas:
		throttle = 1.0
	if touch_brake:
		brake = 1.0
	steer = clampf(steer + float(int(touch_left) - int(touch_right)), -1.0, 1.0)

	# Less steering lock at speed, so the car stays stable on the highway.
	var lock := MAX_STEER / (1.0 + speed_kmh() / 80.0)
	_steer = move_toward(_steer, steer * lock, delta * 2.5)
	steering = _steer

	for w in _traction:
		w.engine_force = throttle * ENGINE_FORCE
	for w in _wheels:
		w.brake = brake * BRAKE_FORCE


func _build_collision() -> void:
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 0.7, 4.4)
	col.shape = box
	col.position = Vector3(0.0, 0.25, 0.0)
	add_child(col)


func _build_model() -> void:
	_model = (load(MODEL_PATH) as PackedScene).instantiate() as Node3D
	add_child(_model)

	# Wheel centres and radii, measured in model space before any transform.
	var names := {"FL": "WheelFrontL", "FR": "WheelFrontR", "RL": "WheelRearL", "RR": "WheelRearR"}
	var centres := {}
	var radii := {}
	for key in names:
		var w := _model.find_child(names[key], true, false) as Node3D
		var local := _local_aabb(w)
		centres[key] = _relative(w, _model) * local.get_center()
		radii[key] = maxf(local.size.y, local.size.z) * 0.5

	# Forward is +Z for VehicleBody3D in this project (verified by tests/smoke.gd).
	# Turn the model around if its front wheels are at -Z.
	var flip: bool = (centres["FL"].z + centres["FR"].z) < (centres["RL"].z + centres["RR"].z)
	if flip:
		_model.rotate_y(PI)
		for key in centres:
			var c: Vector3 = centres[key]
			centres[key] = Vector3(-c.x, c.y, -c.z)

	var box := _local_aabb(_model)
	var centre := box.get_center()
	if flip:
		centre = Vector3(-centre.x, centre.y, -centre.z)
	var s := CAR_LENGTH / box.size.z
	_model.scale = Vector3.ONE * s
	_model.position = Vector3(-centre.x * s, GROUND_Y - box.position.y * s, -centre.z * s)

	for key in names:
		var p: Vector3 = _model.position + (centres[key] as Vector3) * s
		var w := VehicleWheel3D.new()
		w.name = "Wheel" + key
		var front: bool = key.begins_with("F")
		w.position = Vector3(p.x, p.y + 0.2, p.z)   # the attachment point sits one rest length above the axle
		w.wheel_radius = float(radii[key]) * s
		w.wheel_rest_length = 0.2
		w.suspension_travel = 0.18
		w.suspension_stiffness = 55.0
		w.damping_compression = 0.9
		w.damping_relaxation = 1.1
		w.wheel_friction_slip = 3.0
		w.use_as_steering = front
		w.use_as_traction = not front
		add_child(w)
		_wheels.append(w)
		if not front:
			_traction.append(w)


# Transform of `node` expressed inside `root` (root's own transform excluded).
func _relative(node: Node3D, root: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node3D = node
	while cur != root:
		xf = cur.transform * xf
		cur = cur.get_parent() as Node3D
	return xf


# Bounding box of every mesh under `root`, expressed in root's space.
func _local_aabb(root: Node3D) -> AABB:
	var nodes: Array = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		nodes.append(root)
	var out := AABB()
	var has := false
	for n in nodes:
		var mi := n as MeshInstance3D
		var box: AABB = _relative(mi, root) * mi.get_aabb()
		out = box if not has else out.merge(box)
		has = true
	return out
