extends SceneTree
## Run with -- --pit in a scratch project. Give both runs the same upward
## velocity during a turn to isolate the air controls from terrain shape.
var main: Node
var bike: Bike

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	for frame in 6000:
		await process_frame
		if main.get("career_world") and main.career_world.foot and not LoadingScreen.up and main.bike and not main.bike.freeze:
			break
	bike = main.bike
	main._make_test_pad()
	for k in 5:
		await physics_frame
	main.set_physics_process(false)
	main.set_process(false)
	main.career_world.process_mode = Node.PROCESS_MODE_DISABLED
	var failures := 0
	for model in ["fr29", "v10"]:
		bike.set_model(BikeCatalog.index_of(model))
		for turn in [-0.6, 0.6]:
			for enabled in [false, true]:
				main.hud.settings["air_lean"] = enabled
				main.hud.settings_changed.emit()
				bike.aggressive_lean = true
				var at: Transform3D = main._test_pad
				bike.reset_to(at, -at.basis.z * 12.0)
				var hz := Engine.physics_ticks_per_second
				for f in int(0.74 * hz):
					bike.in_steer = turn if f > hz * 0.25 else 0.0
					await physics_frame
				var lip := rad_to_deg(bike.lean)
				bike.linear_velocity += Vector3.UP * 3.1
				for f in int(0.95 * hz):
					await physics_frame
					if f == int(0.30 * hz) and enabled:
						if bike.lean * turn <= 0.0 or absf(rad_to_deg(bike.lean)) < absf(lip) * 0.75:
							failures += 1
					if f == int(0.85 * hz) and enabled and (bike.is_crashed or bike.since_ground > 0.08):
						failures += 1
					if f in [int(0.15 * hz), int(0.30 * hz), int(0.45 * hz), int(0.85 * hz)]:
						var body := bike._rider_body.basis
						print("RUN ",model," ",turn," ",enabled," lip %.1f t %.2f air %.2f roll %.1f rider %.1f carry %.2f crash "%[lip,float(f)/hz,bike.since_ground,rad_to_deg(bike.lean),rad_to_deg(atan2(-body.x.y,body.y.y)),bike._air_lean_weight()],bike.is_crashed)
	# Check the state transitions independently of the shape of the test pad.
	bike.reset_to(main._test_pad)
	bike.air_lean = true
	bike.fwd_speed = 12.0
	bike.lean = 0.45
	bike.in_steer = 0.6
	for input in ["in_pop", "in_whip", "in_rear_whip", "in_pitch", "in_tuck", "in_steer"]:
		bike.since_ground = 0.0
		bike._track_air_lean()
		bike.since_ground = 0.2
		if bike._air_lean_weight() < 0.99:
			failures += 1
		var previous: Variant = bike.get(input)
		bike.set(input, true if previous is bool else -0.8)
		bike._track_air_lean()
		if bike._air_lean_weight() != 0.0:
			failures += 1
		bike.set(input, previous)
	bike.since_ground = 0.0
	bike._track_air_lean()
	bike.since_ground = 0.81
	if bike._air_lean_weight() != 0.0:
		failures += 1
	print("AIR LEAN failures ", failures)
	quit(1 if failures else 0)
