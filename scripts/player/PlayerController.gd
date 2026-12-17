class_name PlayerController
extends CharacterBody3D
## Quake / Ultrakill-inspired 3D FPS Controller with air-strafe momentum, directional Dash
## (with i-frames + FOV kick), coyote time, Steam Deck gamepad look, and MultiplayerSynchronizer.

signal stats_changed(hp: float, max_hp: float, armor: float, dash_ratio: float, quad_timer: float, adrenaline_timer: float)
signal player_died(peer_id: int)
signal hitmarker_flash(is_kill: bool)
signal hurt_flash()
signal heal_flash()

const BASE_SPEED: float = 11.5
const GROUND_ACCEL: float = 14.0
const GROUND_FRICTION: float = 8.5
const AIR_ACCEL: float = 4.2
const AIR_WISH_CAP: float = 16.5
const BASE_JUMP: float = 8.4
const GRAVITY: float = 21.5
const DASH_SPEED: float = 28.0
const DASH_DURATION: float = 0.16
const DASH_BASE_CD: float = 1.45

@export var peer_id: int = 1
@export var callsign: String = "VANGUARD"

var hp: float = 100.0
var max_hp: float = 100.0
var armor: float = 40.0
var is_dead: bool = false

var dash_cd: float = 0.0
var dash_timer: float = 0.0
var dash_dir: Vector3 = Vector3.ZERO
var coyote_timer: float = 0.0
var jump_buffer: float = 0.0
var quad_timer: float = 0.0
var adrenaline_timer: float = 0.0
var bob_phase: float = 0.0
var look_pitch: float = 0.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var weapon_rig: WeaponRig = $Head/Camera3D/WeaponRig
@onready var third_person_body: Node3D = $ThirdPersonBody
@onready var nameplate: Label3D = $Nameplate


func _enter_tree() -> void:
	set_multiplayer_authority(peer_id)


func _ready() -> void:
	add_to_group("players")
	collision_layer = 2
	collision_mask = 1

	var local: bool = is_multiplayer_authority()
	camera.current = local
	weapon_rig.visible = local
	third_person_body.visible = not local
	nameplate.visible = not local
	nameplate.text = callsign

	if local:
		weapon_rig.hit_confirmed.connect(_on_hit_confirmed)
		RunState.relics_changed.connect(_on_relics_changed)
		camera.fov = RunState.base_fov
		_emit_stats()


func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority() or is_dead or not RunState.in_run:
		return

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * RunState.mouse_sensitivity)
		look_pitch = clampf(look_pitch - event.relative.y * RunState.mouse_sensitivity, -1.42, 1.42)
		head.rotation.x = look_pitch
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			weapon_rig.select_weapon(weapon_rig.current_weapon - 1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			weapon_rig.select_weapon(weapon_rig.current_weapon + 1)
	elif event.is_action_pressed("weapon_1"):
		weapon_rig.select_weapon(0)
	elif event.is_action_pressed("weapon_2"):
		weapon_rig.select_weapon(1)
	elif event.is_action_pressed("weapon_3"):
		weapon_rig.select_weapon(2)
	elif event.is_action_pressed("weapon_next"):
		weapon_rig.select_weapon(weapon_rig.current_weapon + 1)


func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority() or is_dead or not RunState.in_run:
		return

	# Steam Deck / Gamepad right-stick look
	var joy_x: float = Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	var joy_y: float = Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if absf(joy_x) > 0.14:
		rotate_y(-joy_x * 3.1 * delta)
	if absf(joy_y) > 0.14:
		look_pitch = clampf(look_pitch - joy_y * 2.4 * delta, -1.42, 1.42)
		head.rotation.x = look_pitch

	# Timers
	if dash_cd > 0.0:
		dash_cd = maxf(0.0, dash_cd - delta)
	if dash_timer > 0.0:
		dash_timer = maxf(0.0, dash_timer - delta)
	if quad_timer > 0.0:
		quad_timer = maxf(0.0, quad_timer - delta)
	if adrenaline_timer > 0.0:
		adrenaline_timer = maxf(0.0, adrenaline_timer - delta)

	var mods: Dictionary = RunState.mods
	var speed_mult: float = float(mods.get("speed_mult", 1.0)) * (1.28 if adrenaline_timer > 0.0 else 1.0)
	var max_speed: float = BASE_SPEED * speed_mult

	# Movement input
	var input_2d := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish_dir: Vector3 = (transform.basis * Vector3(input_2d.x, 0.0, input_2d.y)).normalized()

	# Quake Dash
	if Input.is_action_just_pressed("dash") and dash_cd <= 0.0:
		dash_cd = DASH_BASE_CD * float(mods.get("dash_cd_mult", 1.0))
		dash_timer = DASH_DURATION
		dash_dir = wish_dir if wish_dir.length_squared() > 0.01 else -transform.basis.z
		AudioSynth.play("dash")

	# Coyote time & Jump buffer
	if is_on_floor():
		coyote_timer = 0.11
	else:
		coyote_timer = maxf(0.0, coyote_timer - delta)

	if Input.is_action_just_pressed("jump"):
		jump_buffer = 0.12
	else:
		jump_buffer = maxf(0.0, jump_buffer - delta)

	if jump_buffer > 0.0 and coyote_timer > 0.0:
		velocity.y = BASE_JUMP + float(mods.get("jump_boost", 0.0))
		jump_buffer = 0.0
		coyote_timer = 0.0

	# Quake-style horizontal acceleration (ground vs air-strafe)
	if dash_timer > 0.0:
		velocity.x = dash_dir.x * DASH_SPEED
		velocity.z = dash_dir.z * DASH_SPEED
	elif is_on_floor():
		var horiz := Vector3(velocity.x, 0.0, velocity.z)
		var speed: float = horiz.length()
		if speed > 0.001:
			var drop: float = speed * GROUND_FRICTION * delta
			horiz *= maxf(speed - drop, 0.0) / speed
		horiz = _accelerate(horiz, wish_dir, max_speed, GROUND_ACCEL, delta)
		velocity.x = horiz.x
		velocity.z = horiz.z
	else:
		velocity.y -= GRAVITY * delta
		var horiz_air := Vector3(velocity.x, 0.0, velocity.z)
		horiz_air = _accelerate(horiz_air, wish_dir, minf(AIR_WISH_CAP, max_speed * 1.35), AIR_ACCEL, delta)
		velocity.x = horiz_air.x
		velocity.z = horiz_air.z

	move_and_slide()

	# Camera strafe tilt, head-bob & Dash FOV kick
	var target_tilt: float = -input_2d.x * 0.032
	camera.rotation.z = lerpf(camera.rotation.z, target_tilt, minf(1.0, delta * 14.0))
	var target_fov: float = RunState.base_fov + (12.0 if dash_timer > 0.0 else 0.0) + (4.0 if adrenaline_timer > 0.0 else 0.0)
	camera.fov = lerpf(camera.fov, target_fov, minf(1.0, delta * 12.0))

	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and horiz_speed > 1.0:
		bob_phase += delta * horiz_speed * 1.15
	camera.position.y = sin(bob_phase) * (0.055 if is_on_floor() and horiz_speed > 1.0 else 0.0)

	# Weapon tick & Fire
	weapon_rig.tick(delta, bob_phase, horiz_speed)
	if Input.is_action_pressed("fire") and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var dmg_mult: float = 2.5 if quad_timer > 0.0 else 1.0
		var rof_mult: float = 0.70 if adrenaline_timer > 0.0 else 1.0
		weapon_rig.fire(camera, peer_id, get_parent(), dmg_mult, rof_mult)

	_emit_stats()


func _accelerate(cur_vel: Vector3, wish_dir: Vector3, wish_speed: float, accel: float, delta: float) -> Vector3:
	if wish_dir.length_squared() < 0.001:
		return cur_vel
	var current_speed: float = cur_vel.dot(wish_dir)
	var add_speed: float = wish_speed - current_speed
	if add_speed <= 0.0:
		return cur_vel
	var accel_speed: float = minf(accel * wish_speed * delta, add_speed)
	return cur_vel + wish_dir * accel_speed


func launch_impulse(impulse: Vector3) -> void:
	velocity = Vector3(velocity.x + impulse.x, maxf(velocity.y, impulse.y), velocity.z + impulse.z)
	AudioSynth.play("jumppad")
	RunState.trigger_callout("LAUNCH!")


func apply_damage(amount: float) -> void:
	if is_dead or dash_timer > 0.01:
		return # Dash grants brief invulnerability frames
	AudioSynth.play("hurt")
	hurt_flash.emit()
	var dmg: float = amount
	if armor > 0.0:
		var absorbed: float = minf(armor, ceilf(dmg * 0.6))
		armor -= absorbed
		dmg -= absorbed
	hp = maxf(0.0, hp - dmg)
	_emit_stats()
	if hp <= 0.0:
		is_dead = true
		player_died.emit(peer_id)


func heal(amount: float) -> void:
	hp = minf(max_hp, hp + amount)
	heal_flash.emit()
	_emit_stats()


func collect_pickup(pickup_type: String) -> bool:
	match pickup_type:
		"health":
			if hp >= max_hp:
				return false
			heal(30.0)
			return true
		"armor":
			if armor >= 100.0:
				return false
			armor = minf(100.0, armor + 35.0)
			_emit_stats()
			return true
		"quad":
			quad_timer = 8.0 + float(RunState.mods.get("quad_duration_bonus", 0.0))
			RunState.trigger_callout("OVERDRIVE x2.5 DMG!")
			_emit_stats()
			return true
	return false


func _on_hit_confirmed(is_kill: bool) -> void:
	hitmarker_flash.emit(is_kill)
	if is_kill:
		var vamp: float = float(RunState.mods.get("vamp_heal", 0.0))
		if vamp > 0.0:
			heal(vamp)
		if int(RunState.mods.get("adrenaline_level", 0)) > 0:
			adrenaline_timer = 3.5


func _on_relics_changed(_owned: Array[String]) -> void:
	var target_max: float = 100.0 + float(RunState.mods.get("max_hp_bonus", 0.0))
	if target_max > max_hp:
		var diff: float = target_max - max_hp
		max_hp = target_max
		hp = minf(max_hp, hp + diff + 10.0)
		armor = minf(100.0, armor + 50.0)
	_emit_stats()


func _emit_stats() -> void:
	var cd_total: float = maxf(0.1, DASH_BASE_CD * float(RunState.mods.get("dash_cd_mult", 1.0)))
	var dash_ratio: float = clampf(1.0 - (dash_cd / cd_total), 0.0, 1.0)
	stats_changed.emit(hp, max_hp, armor, dash_ratio, quad_timer, adrenaline_timer)
