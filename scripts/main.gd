extends Node3D
## REAL DRIVE prototype: world, car and camera.
## The car is the real CarConcept model. Road, buildings and lamps are PLACEHOLDER geometry for now.

const ROAD_LENGTH := 1500.0
const ROAD_WIDTH := 8.0
const SIDEWALK_WIDTH := 3.0

var car: Car
var camera: Camera3D
var first_person := false
var _rng := RandomNumberGenerator.new()
var _window_tex: ImageTexture
var _hud: CanvasLayer
var _speed_label: Label


func _ready() -> void:
	_rng.seed = 7
	_window_tex = _make_window_texture()
	_build_environment()
	_build_road()
	_build_city()

	car = Car.new()
	car.name = "Car"
	car.position = Vector3(0.0, 0.8, 0.0)
	add_child(car)

	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = 65.0
	camera.far = 3000.0
	add_child(camera)
	camera.make_current()

	_build_touch_controls()


func _build_touch_controls() -> void:
	_hud = CanvasLayer.new()
	add_child(_hud)
	_speed_label = Label.new()
	_speed_label.add_theme_font_size_override("font_size", 28)
	_speed_label.position = Vector2(20, 16)
	_hud.add_child(_speed_label)

	var specs := [
		["LeftButton", Color(1, 1, 1), "touch_left"],
		["RightButton", Color(1, 1, 1), "touch_right"],
		["GasButton", Color(0.2, 1.0, 0.4), "touch_gas"],
		["BrakeButton", Color(1.0, 0.3, 0.2), "touch_brake"],
	]
	var tex := _circle_texture()
	for spec in specs:
		var b := TouchScreenButton.new()
		b.name = spec[0]
		b.texture_normal = tex
		b.modulate = spec[1]
		var shape := CircleShape2D.new()
		shape.radius = 80.0
		b.shape = shape
		var flag: String = spec[2]
		b.pressed.connect(func(): car.set(flag, true))
		b.released.connect(func(): car.set(flag, false))
		_hud.add_child(b)
	_layout_touch_controls()
	get_viewport().size_changed.connect(_layout_touch_controls)


func _layout_touch_controls() -> void:
	var size := get_viewport().get_visible_rect().size
	var y := size.y - 170.0
	_hud.get_node("LeftButton").position = Vector2(170, y)
	_hud.get_node("RightButton").position = Vector2(350, y)
	_hud.get_node("BrakeButton").position = Vector2(size.x - 350, y)
	_hud.get_node("GasButton").position = Vector2(size.x - 170, y)


func _circle_texture() -> ImageTexture:
	var s := 160
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var r := s / 2.0
	for y in s:
		for x in s:
			var inside := Vector2(x + 0.5 - r, y + 0.5 - r).length() < r - 2.0
			img.set_pixel(x, y, Color(1, 1, 1, 0.35) if inside else Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(img)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_C:
		first_person = not first_person


func _process(delta: float) -> void:
	_speed_label.text = "%d km/h" % int(car.speed_kmh())
	var xf := car.global_transform
	if first_person:
		camera.global_position = xf * Vector3(0.0, 1.0, 0.2)
		camera.look_at(xf * Vector3(0.0, 0.9, 40.0), Vector3.UP)
	else:
		var target := xf * Vector3(0.0, 2.6, -7.5)
		camera.global_position = camera.global_position.lerp(target, 1.0 - exp(-delta * 8.0))
		camera.look_at(xf * Vector3(0.0, 0.9, 6.0), Vector3.UP)


func _build_environment() -> void:
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color(0.36, 0.55, 0.85)
	sky.sky_horizon_color = Color(0.78, 0.85, 0.92)
	sky.ground_bottom_color = Color(0.2, 0.2, 0.22)
	sky.ground_horizon_color = Color(0.6, 0.6, 0.62)
	var sky_res := Sky.new()
	sky_res.sky_material = sky

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky_res
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.fog_enabled = true
	env.fog_density = 0.0012
	env.fog_light_color = Color(0.78, 0.85, 0.92)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	add_child(sun)


func _build_road() -> void:
	var length := ROAD_LENGTH + 60.0
	var z_centre := (60.0 - ROAD_LENGTH) / 2.0
	_solid(Vector3(1200.0, 0.4, ROAD_LENGTH + 400.0), Vector3(0.0, -0.2, z_centre), _mat(Color(0.32, 0.45, 0.25), 1.0))
	_solid(Vector3(ROAD_WIDTH, 0.1, length), Vector3(0.0, 0.05, z_centre), _mat(Color(0.12, 0.12, 0.13), 0.85))
	for side in [-1.0, 1.0]:
		var x: float = side * (ROAD_WIDTH / 2.0 + SIDEWALK_WIDTH / 2.0)
		_solid(Vector3(SIDEWALK_WIDTH, 0.25, length), Vector3(x, 0.125, z_centre), _mat(Color(0.62, 0.61, 0.58), 0.9))
	# Lane dashes: visual only.
	var dash_mat := _mat(Color(0.95, 0.95, 0.9), 0.6)
	var z := 50.0
	while z > -ROAD_LENGTH:
		_visual(BoxMesh.new(), Vector3(0.15, 0.02, 3.0), Vector3(0.0, 0.11, z), dash_mat, Vector3(0.15, 0.02, 3.0))
		z -= 9.0


func _build_city() -> void:
	var z := 40.0
	while z > -ROAD_LENGTH:
		for side in [-1.0, 1.0]:
			if _rng.randf() < 0.85:
				var w := _rng.randf_range(10.0, 16.0)
				var d := _rng.randf_range(12.0, 18.0)
				var h := _rng.randf_range(8.0, 40.0)
				var x: float = side * (ROAD_WIDTH / 2.0 + SIDEWALK_WIDTH + 4.0 + d / 2.0 + _rng.randf_range(0.0, 10.0))
				_building(Vector3(w, h, d), Vector3(x, h / 2.0, z))
		z -= 25.0
	# Street lamps: visual only.
	var lamp_mat := _mat(Color(0.25, 0.27, 0.3), 0.4)
	z = 30.0
	while z > -ROAD_LENGTH:
		for side in [-1.0, 1.0]:
			var x: float = side * (ROAD_WIDTH / 2.0 + 0.8)
			_visual(CylinderMesh.new(), Vector3(0.12, 7.0, 0.12), Vector3(x, 3.5, z), lamp_mat, Vector3(0.12, 7.0, 0.12))
		z -= 40.0


func _building(size: Vector3, pos: Vector3) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _window_tex
	mat.uv1_scale = Vector3(size.x / 6.0, size.y / 6.0, 1.0)
	mat.roughness = 0.7
	_solid(size, pos, mat)


func _make_window_texture() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	img.fill(Color(0.55, 0.53, 0.5))
	for y in range(6, 60, 16):
		for x in range(6, 60, 14):
			img.fill_rect(Rect2i(x, y, 8, 10), Color(0.14, 0.2, 0.28))
	return ImageTexture.create_from_image(img)


func _solid(size: Vector3, pos: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	add_child(body)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)


func _visual(mesh: Mesh, _size: Vector3, pos: Vector3, mat: Material, _unused: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	if mesh is CylinderMesh:
		(mesh as CylinderMesh).top_radius = 0.06
		(mesh as CylinderMesh).bottom_radius = 0.06
		(mesh as CylinderMesh).height = 7.0
	elif mesh is BoxMesh:
		(mesh as BoxMesh).size = _size
	add_child(mi)


func _mat(color: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m
