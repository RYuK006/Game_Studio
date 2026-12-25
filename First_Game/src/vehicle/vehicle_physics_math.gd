class_name VehiclePhysicsMath
extends RefCounted
## Pure GDScript port of fuji-drift/src/driving.ts & powertrain.ts (MIT).
## Single-track (bicycle) 120 Hz drift model with friction circle, tanh slip,
## rear-biased AWD, handbrake rear cut, load transfer, and 6-speed auto box.

const STEP_DT: float = 1.0 / 120.0
const GRAVITY: float = 9.81
const WHEELBASE: float = 2.665
const HALF_WHEELBASE: float = WHEELBASE * 0.5
const WHEEL_RADIUS: float = 0.33
const IDLE_RPM: float = 935.0
const GEARS: Array[float] = [3.28, 3.83, 2.36, 1.685, 1.31, 1.0, 0.793]
const FINAL_DRIVE: float = 3.545
const TO_RPM: float = (FINAL_DRIVE * 30.0) / (PI * WHEEL_RADIUS)

const FRICTION_BY_SURFACE: Dictionary = {
	&"asphalt": 1.87,
	&"concrete": 1.73,
	&"gravel": 1.55,
}

# Dynamic state (m/s in rotating chassis frame; rad; RPM)
var forward: float = 0.0
var sideways: float = 0.0
var yaw_rate: float = 0.0
var steering: float = 0.0
var wheel_angle: float = 0.0
var gas: float = 0.0
var transfer: float = 0.0
var lift: float = 0.0
var lock_state: float = 0.0
var skid: float = 0.0
var brake_time: float = 0.0
var braking: bool = false
var gear: int = 1
var rpm: float = IDLE_RPM
var shift_time: float = 0.0
var boost: float = 0.0
var afterfire_age: float = 0.0
var afterfire_strength: float = 0.0
var camera_yaw_rate: float = 0.0


static func smooth_step(edge_val: float, low: float, high: float) -> float:
	var t: float = clampf((edge_val - low) / maxf(high - low, 0.0001), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func approach(value: float, target: float, rate: float, dt: float) -> float:
	return value + clampf(target - value, -rate * dt, rate * dt)


static func tire_lateral_force(angle: float, load_val: float, longitudinal: float, stiffness: float, falloff: float) -> float:
	var capacity: float = sqrt(maxf(0.0, load_val * load_val - longitudinal * longitudinal))
	return capacity * tanh(stiffness * angle) * (1.0 - falloff * smooth_step(absf(angle), 0.14, 0.55))


static func scrape_scrub(impact_speed: float) -> float:
	return maxf(0.48, 1.0 - maxf(impact_speed, 0.0) * 0.085)


func reset_motion() -> void:
	forward = 0.0
	sideways = 0.0
	yaw_rate = 0.0
	steering = 0.0
	wheel_angle = 0.0
	gas = 0.0
	transfer = 0.0
	lift = 0.0
	lock_state = 0.0
	skid = 0.0
	brake_time = 0.0
	braking = false
	gear = 1
	rpm = IDLE_RPM
	shift_time = 0.0
	boost = 0.0
	afterfire_age = 0.0
	afterfire_strength = 0.0
	camera_yaw_rate = 0.0


func get_slip_angle() -> float:
	return atan2(-sideways, forward)


func get_axle_slip(is_front: bool) -> float:
	var v_axle: float = sideways + (HALF_WHEELBASE if is_front else -HALF_WHEELBASE) * yaw_rate
	var steer_term: float = wheel_angle * clampf(forward / 3.0, -1.0, 1.0) if is_front else 0.0
	return steer_term - atan2(v_axle, maxf(3.0, absf(forward)))


func _powertrain_step(dt: float, backing: bool, slide: float) -> float:
	var speed: float = absf(forward)
	var turning: float = speed * TO_RPM
	var g_pedal: float = 0.43 if backing else gas
	var cur_gear: int = gear
	var next_gear: int = cur_gear
	if backing or forward < -0.1:
		next_gear = 0
	elif cur_gear == 0 or speed < 1.0:
		next_gear = 1
	elif shift_time <= 0.0 and lock_state < 0.12:
		var eng_rpm: float = turning * GEARS[cur_gear]
		var up_rpm: float = lerpf(5450.0, 7840.0, g_pedal)
		if eng_rpm > up_rpm and cur_gear < 6 and g_pedal > 0.21 and slide < 0.35:
			next_gear += 1
		elif eng_rpm < 3340.0 + 760.0 * g_pedal and cur_gear > 1 and turning * GEARS[cur_gear - 1] < 7020.0:
			next_gear -= 1

	var cut: bool = next_gear > cur_gear and g_pedal > 0.72
	var lift_pop: bool = lift > 0.7 and g_pedal > 0.8
	if afterfire_strength > 0.0:
		afterfire_age += dt
		if afterfire_age >= 0.42:
			afterfire_strength = 0.0
	elif cur_gear > 0 and forward > 0.0 and shift_time <= 0.0 and (cut or lift_pop) and boost > 0.72 and rpm > 5550.0:
		afterfire_age = -0.025
		afterfire_strength = boost * lerpf(0.38, 1.0, smooth_step(rpm, 5400.0, 7800.0))

	if next_gear != cur_gear:
		gear = next_gear
		if next_gear > 0 and cur_gear > 0:
			shift_time = 0.146 if next_gear > cur_gear else 0.187
		else:
			shift_time = 0.0

	shift_time = maxf(0.0, shift_time - dt)
	var coupling: float = 1.0 - smooth_step(shift_time, 0.0, 0.115)
	var spool: float = smooth_step(rpm, 2100.0, 4970.0) * g_pedal * lerpf(0.54, 1.0, coupling)
	boost += (spool - boost) * dt * (6.1 if spool > boost else 9.5)
	var idle_target: float = IDLE_RPM + (1200.0 if backing else 2420.0) * g_pedal
	var engaged: float = turning * GEARS[next_gear] * (1.0 + 0.21 * slide * g_pedal)
	var launch: float = IDLE_RPM + (idle_target - IDLE_RPM) * (0.66 + 0.34 * clampf(engaged / maxf(idle_target, 1.0), 0.0, 1.0))
	var target_rpm: float = lerpf(maxf(launch, engaged), idle_target, lock_state)
	rpm += (clampf(target_rpm, IDLE_RPM, 8440.0) - rpm) * dt * (15.0 - 6.0 * (1.0 - coupling))
	var torque: float = 0.974 + 0.029 * boost - 0.01 * smooth_step(rpm, 7600.0, 8450.0)
	return torque * (1.0 - 0.27 * (1.0 - coupling))


## Advances the single-track drift state by dt (use STEP_DT = 1/120 for parity).
## Returns Dictionary: {lateral_accel, forward, sideways, yaw_rate, is_finite}.
func integrate_step(
	steer_in: float,
	throttle_in: float,
	brake_in: float,
	handbrake_on: bool,
	surface: StringName = &"asphalt",
	wetness: float = 0.18,
	dt: float = STEP_DT
) -> Dictionary:
	var u: float = forward
	var v: float = sideways
	var speed: float = absf(u)
	var fast: float = smooth_step(Vector2(u, v).length(), 3.0, 8.0)
	var pedal: float = clampf(throttle_in, 0.0, 1.0)
	var pressure: float = clampf(brake_in, 0.0, 1.0)
	var reverse: bool = pressure > 0.0 and pedal <= 0.0 and not handbrake_on
	brake_time = brake_time + dt if (reverse and u <= 0.1) else 0.0
	var backing: bool = brake_time > 0.32 or (reverse and u < -0.1)
	var stopping: bool = u < -0.1 and pedal > 0.0
	var foot_brake: float = 0.0 if (backing or handbrake_on) else (pedal if stopping else pressure)
	braking = handbrake_on or foot_brake > 0.0
	var gas_target: float = 0.0 if (braking or backing) else pedal
	lift = 0.0 if braking else maxf(0.0, maxf(lift - dt * 2.3, gas - gas_target))
	gas = approach(gas, gas_target, 7.0 if gas_target > gas else 6.0, dt)
	lock_state = approach(lock_state, 1.0 if handbrake_on else 0.0, 14.0 if handbrake_on else 6.0, dt)

	var is_gravel: bool = surface == &"gravel"
	var base_mu: float = float(FRICTION_BY_SURFACE.get(surface, 1.87))
	var wet_factor: float = 1.0 - clampf(wetness, 0.0, 1.0) * 0.28
	var grip: float = GRAVITY * base_mu * wet_factor
	var drag: float = 0.34 + 0.0024 * u * u

	var turn_in: float = lerpf(6.2, 4.2, smooth_step(speed, 6.0, 16.0)) if is_gravel else 6.2
	var steer_rate: float = 6.2 if handbrake_on else lerpf(turn_in, 6.2, skid)
	var rate: float = 12.0 if is_zero_approx(steer_in) else (10.0 if steer_in * steering < 0.0 else steer_rate)
	steering = approach(steering, clampf(steer_in, -1.0, 1.0), rate, dt)
	var steer_limit: float = 0.14 + 0.48 / (1.0 + pow(speed / 12.0, 2.0))
	var opposite: float = maxf(0.0, -signf(steering) * get_slip_angle())
	wheel_angle = steering * minf(0.72, steer_limit + 0.88 * smooth_step(u, 6.0, 11.0) * opposite)

	var front_slip: float = get_axle_slip(true)
	var rear_slip: float = get_axle_slip(false)
	var slide: float = fast * smooth_step(absf(rear_slip), 0.115, 0.25)
	skid = maxf(slide, maxf(fast * lock_state, skid - dt * 1.4))

	var bite: float = 1.0 - skid
	var torque: float = _powertrain_step(dt, backing, slide)
	var power: float = lerpf(torque, 1.0, 0.7 * skid) * minf(10.3, (216.0 + 42.0 * smooth_step(speed, 26.0, 40.0)) / maxf(1.0, speed))
	var front_scrub: float = fast * smooth_step(absf(front_slip), 0.09, 0.22)
	var thrust: float = 0.0 if braking else gas * power * (1.0 - 0.8 * bite * front_scrub)
	var brake_force: float = foot_brake * 0.94 * grip
	var coast: float = 0.0 if (backing or handbrake_on) else (1.0 - foot_brake) * (1.0 - smooth_step(gas, 0.0, 0.3))
	var engine_brake: float = coast * (1.25 + 2.0 * fast * bite)

	var unload: float = lift * fast * smooth_step(absf(rear_slip), 0.02, 0.085)
	var demand: float = thrust - brake_force - (engine_brake + 18.0 * unload) * bite - 18.0 * lock_state
	transfer += (clampf(demand * 0.006, -0.08, 0.05) - transfer) * dt * 18.0
	var traction: float = grip * (1.24 - 0.24 * skid)
	var front_load: float = traction * (0.49 - transfer)
	var rear_load: float = traction * (0.51 + transfer)

	# Rear-biased AWD (62.5% -> 70.5% during slides) & 62/38 front/rear braking
	var rear_drive: float = minf(thrust * (0.625 + 0.08 * skid), rear_load)
	var front_drive: float = minf(thrust - rear_drive, front_load)
	var front_brake: float = minf(brake_force * 0.62, front_load)
	var rear_brake: float = minf(brake_force * 0.38 + 5.0 * lock_state, rear_load)
	var front_x: float = front_drive - front_brake
	var rear_x: float = rear_drive - rear_brake
	var stiffness: float = (14.0 - 3.0 * skid) if is_gravel else 16.0
	var front_lat: float = tire_lateral_force(front_slip, front_load, front_x, stiffness, 0.24)
	var rear_lat: float = tire_lateral_force(rear_slip, rear_load, rear_x, stiffness, 0.12) * (1.0 - 0.85 * lock_state)
	var sin_w: float = sin(wheel_angle)
	var cos_w: float = cos(wheel_angle)
	var front_side: float = front_lat * cos_w + front_x * sin_w
	var lateral: float = front_side + rear_lat

	var reverse_drive: float = 4.0 * pressure * smooth_step(u, -8.0, -7.5) if backing else 0.0
	var engine_force: float = rear_drive + front_drive * cos_w - reverse_drive
	var next_fwd: float = u + (engine_force - fast * front_lat * sin_w) * dt
	var resistance: float = drag + front_brake * cos_w + rear_brake + engine_brake
	next_fwd -= clampf(next_fwd, -resistance * dt, resistance * dt)

	# No low-speed crab-walking: lateral velocity converges toward 0 unless drifting/handbraking.
	var lateral_damp: float = 0.0 if (fast < 0.05 and not handbrake_on) else exp(-dt * (2.6 if (handbrake_on or skid > 0.35) else 8.5))
	var rolling: float = clampf((next_fwd * tan(wheel_angle)) / WHEELBASE, -1.35, 1.35)
	var yaw_accel: float = 0.93 * (front_side - rear_lat) - 2.4 * yaw_rate
	yaw_rate = lerpf(rolling, yaw_rate + yaw_accel * dt, fast)
	var turn: float = dt * yaw_rate
	var next_side: float = v * lateral_damp + lateral * dt
	forward = lerpf(next_fwd, next_fwd * cos(turn) + next_side * sin(turn), fast)
	sideways = lerpf(0.0, next_side * cos(turn) - next_fwd * sin(turn), fast)
	if not handbrake_on and skid < 0.25 and absf(forward) < 10.0:
		sideways *= exp(-dt * 12.0)

	# Guard against numerical drift / NaN propagation.
	var finite: bool = is_finite(forward) and is_finite(sideways) and is_finite(yaw_rate)
	if not finite:
		reset_motion()

	return {
		"lateral_accel": lerpf(rolling * next_fwd, lateral, fast),
		"forward": forward,
		"sideways": sideways,
		"yaw_rate": yaw_rate,
		"is_finite": finite,
	}
