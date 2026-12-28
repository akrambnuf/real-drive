extends SceneTree
## Headless check: the car loads, accelerates forward, steers, and the camera switches.
## Run: godot --headless --path . -s res://tests/smoke.gd

var _frame := 0
var _main: Node
var _start_z := 0.0
var _failed := false
var _speed_before_brake := 0.0


func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frame += 1
	var car: Car = _main.car
	if _frame == 2:
		car.use_keyboard = false
		car.ext_throttle = 1.0
		_start_z = car.global_position.z
		print("wheels: ", car.get_children().filter(func(c): return c is VehicleWheel3D).size())
	if _frame == 240:
		var moved := car.global_position.z - _start_z
		print("after 4s: speed %.1f km/h, moved %.1f m along z" % [car.speed_kmh(), moved])
		_check(car.speed_kmh() > 30.0, "car accelerates to 30+ km/h in 4 s")
		_check(moved > 5.0, "car drives toward +Z (its front)")
		car.ext_steer = 1.0
	if _frame == 300:
		print("steer left: yaw %.2f rad" % car.global_transform.basis.get_euler().y)
		_check(absf(car.global_transform.basis.get_euler().y) > 0.05, "steering changes heading")
		car.ext_throttle = 0.0
		car.ext_steer = 0.0
		_speed_before_brake = car.speed_kmh()
		_check(_speed_before_brake > 20.0, "car is still moving before braking (%.1f)" % _speed_before_brake)
		car.ext_brake = 1.0
		_main.first_person = true
	if _frame == 360:
		_check(car.speed_kmh() < _speed_before_brake * 0.5, "brakes slow the car (%.1f -> %.1f km/h in 2s)" % [_speed_before_brake, car.speed_kmh()])
		print("first-person camera current: ", _main.camera.is_current())
		_check(_main.camera.is_current(), "camera active")
		var gas := _main.find_child("GasButton", true, false) as TouchScreenButton
		_check(gas != null, "touch gas button exists")
		if gas:
			gas.pressed.emit()
			_check(car.touch_gas, "touch gas button sets the car flag")
			gas.released.emit()
			_check(not car.touch_gas, "releasing gas clears the flag")
		print("RESULT: ", "FAILED" if _failed else "PASSED")
		quit(1 if _failed else 0)
	return false


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_failed = true
