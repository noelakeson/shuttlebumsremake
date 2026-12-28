extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var main := preload("res://scripts/main.gd").new()
	main._setup_input()
	var bike := Bike.new()
	main.bike = bike
	var hud := Hud.new()
	assert(not hud.settings.split_stick_pitch)
	hud.free()
	for left_setting in [false, true]:
		main._lean_stick(left_setting)
		for y in [-1.0, 0.0, 1.0]:
			for flip in [-1.0, 0.0, 1.0]:
				for action in ["body_up", "body_down", "flip_up", "flip_down", "lean_back", "lean_forward"]:
					Input.action_release(action)
					for event in InputMap.action_get_events(action):
						if event is InputEventJoypadMotion:
							var axis_value: float = y if event.axis == JOY_AXIS_LEFT_Y else flip
							assert(event.axis in [JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_Y])
							if event.axis_value * axis_value > 0.0:
								Input.action_press(action, absf(axis_value))
				for inv in [-1.0, 1.0]:
					bike.since_ground = 0.0
					main._read_pitch(true, left_setting, false, inv)
					assert(is_equal_approx(bike.in_pitch, y * inv) and bike.in_weight == 0.0, str([y, flip, inv, bike.in_pitch, bike.in_weight]))
					assert(is_equal_approx(bike._throw_pitch(), flip * inv))
					assert(bike.td_stick == 0.0)
					bike.since_ground = 0.6
					bike.in_throttle = 1.0
					for beta in [true, false]:
						bike.beta_whip = beta
						main._read_pitch(true, left_setting, false, inv)
						assert(is_equal_approx(bike.air_pitch_input(), flip * inv))
					main._read_pitch(false, left_setting, false, inv)
					assert(is_equal_approx(bike.in_pitch, (y if left_setting else flip) * inv))
					assert(not bike.split_pitch and bike.in_flip == 0.0)
	bike.free()
	main.free()
	print("STICK SPLIT PASS")
	quit()
