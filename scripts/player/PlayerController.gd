class_name PlayerController
extends CharacterBody3D
## Modern DOOM / Quake 3D Dungeon FPS Controller:
## Quake air-strafe momentum, Dash (i-frames + FOV kick), Double-Jump, Rocket-Jumping,
## [E] Dungeon Puzzle Interaction & Physical Soul Core Carrying, Co-op Revive Beacons,
## Camera Screen Shake, and Steam Deck Gamepad + Gyro support.

signal stats_changed(hp: float, max_hp: float, armor: float, dash_ratio: float, quad_timer: float, adrenaline_timer: float)
signal interact_prompt_changed(prompt_text: String)
signal player_died(peer_id: int)
signal player_downed_changed(peer_id: int, downed: bool)
signal hitmarker_flash(is_kill: bool)
signal hurt_flash()
signal heal_flash()

const BASE_SPEED: float = 11.2
const GROUND_ACCEL: float = 14.0
const GROUND_FRICTION: float = 8.5
const AIR_ACCEL: float = 4.2
const AIR_WISH_CAP: float = 16.5
const BASE_JUMP: float = 8.4
const GRAVITY: float = 21.5
const DASH_SPEED: float = 27.0
const DASH_DURATION: float = 0.16
const DASH_BASE_CD: float = 1.45
const REVIVE_DURATION: float = 2.5
const REVIVE_RADIUS: float = 3.4
const INTERACT_RADIUS: float = 4.2

@export var peer_id: int = 1
@export var callsign: String = "SLAYER"

var hp: float = 100.0
var max_hp: float = 100.0
var armor: float = 40.0
var is_dead: bool = false
var is_downed: bool = false
var revive_progress: float = 0.0
var carried_core: Node3D = null

var dash_cd: float = 0.0
var dash_timer: float = 0.0
var dash_dir: Vector3 = Vector3.ZERO
var coyote_timer: float = 0.0
var jump_buffer: float = 0.0
var air_jumps_left: int = 0
var quad_timer: float = 0.0
var adrenaline_timer: float = 0.0
var bob_phase: float = 0.0
var look_pitch: float = 0.0
var shake_strength: float = 0.0

var _revive_beacon: Node3D = null
var _last_prompt: String = ""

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

	var bonuses: Dictionary = SaveManager.get_meta_bonuses()
	max_hp = maxf(60.0, 100.0 + float(RunState.mods.get("max_hp_bonus", 0.0)))
	hp = max_hp
	armor = minf(100.0, 40.0 + float(bonuses.get("start_armor_bonus", 0.0)))

	_build_revive_beacon()

	var local: bool = is_multiplayer_authority()
	camera.current = local
	weapon_rig.visible = local
	third_person_body.visible = not local
	nameplate.visible = not local
	nameplate.text = callsign

	if local:
		weapon_rig.hit_confirmed.connect(_on_hit_confirmed)
		weapon_rig.shake_requested.connect(add_shake)
		RunState.relics_changed.connect(_on_relics_changed)
		camera.fov = RunState.base_fov
		_emit_stats()


func add_shake(amount: float) -> void:
	if not RunState.screen_shake_enabled:
		return
	shake_strength = minf(0.55, maxf(shake_strength, amount))


func _build_revive_beacon() -> void:
	_revive_beacon = Node3D.new()
	_revive_beacon.visible = false
	add_child(_revive_beacon)

	var pillar := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.14
	cm.bottom_radius = 0.45
	cm.height = 7.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.22, 0.78, 0.98, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pillar.mesh = cm
	pillar.material_override = mat
	pillar.position = Vector3(0.0, 3.5, 0.0)
	_revive_beacon.add_child(pillar)


func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority() or is_dead or is_downed or not RunState.in_run:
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
	elif event.is_action_pressed("weapon_4"):
		weapon_rig.select_weapon(3)
	elif event.is_action_pressed("weapon_next"):
		weapon_rig.select_weapon(weapon_rig.current_weapon + 1)


func _physics_process(delta: float) -> void:
	if not RunState.in_run:
		return

	if not is_downed and not is_dead:
		_help_revive_nearby_teammates(delta)

	if not is_multiplayer_authority() or is_dead:
		return

	if is_downed:
		head.position.y = lerpf(head.position.y, 0.65, minf(1.0, delta * 8.0))
		weapon_rig.visible = false
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
		var crawl_2d := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var crawl_dir: Vector3 = (transform.basis * Vector3(crawl_2d.x, 0.0, crawl_2d.y)).normalized()
		velocity.x = crawl_dir.x * 2.2
		velocity.z = crawl_dir.z * 2.2
		move_and_slide()
		return

	head.position.y = lerpf(head.position.y, 1.55, minf(1.0, delta * 10.0))
	weapon_rig.visible = true

	# Steam Deck / Gamepad right-stick look + optional Gyro
	var joy_x: float = Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	var joy_y: float = Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if absf(joy_x) > 0.14:
		rotate_y(-joy_x * 3.1 * delta)
	if absf(joy_y) > 0.14:
		look_pitch = clampf(look_pitch - joy_y * 2.4 * delta, -1.42, 1.42)
		head.rotation.x = look_pitch
	if RunState.gyro_aim_enabled:
		var gyro: Vector3 = Input.get_gyroscope()
		if gyro.length_squared() > 0.0004:
			rotate_y(gyro.y * 0.45 * delta)
			look_pitch = clampf(look_pitch + gyro.x * 0.45 * delta, -1.42, 1.42)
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

	var input_2d := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish_dir: Vector3 = (transform.basis * Vector3(input_2d.x, 0.0, input_2d.y)).normalized()

	if Input.is_action_just_pressed("dash") and dash_cd <= 0.0:
		trigger_dash(wish_dir)

	if is_on_floor():
		coyote_timer = 0.11
		air_jumps_left = int(mods.get("extra_air_jumps", 0))
	else:
		coyote_timer = maxf(0.0, coyote_timer - delta)

	if Input.is_action_just_pressed("jump"):
		if coyote_timer > 0.0:
			velocity.y = BASE_JUMP + float(mods.get("jump_boost", 0.0))
			coyote_timer = 0.0
			jump_buffer = 0.0
		elif air_jumps_left > 0:
			trigger_air_jump(wish_dir)
		else:
			jump_buffer = 0.12
	else:
		jump_buffer = maxf(0.0, jump_buffer - delta)
		if jump_buffer > 0.0 and coyote_timer > 0.0:
			velocity.y = BASE_JUMP + float(mods.get("jump_boost", 0.0))
			jump_buffer = 0.0
			coyote_timer = 0.0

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

	# Hold carried Soul Core visibly in left hand lighting dark catacombs!
	if carried_core != null and is_instance_valid(carried_core):
		var hold_pos: Vector3 = camera.global_position - camera.global_transform.basis.z * 1.15 - camera.global_transform.basis.x * 0.45 - camera.global_transform.basis.y * 0.25
		carried_core.global_position = carried_core.global_position.lerp(hold_pos, minf(1.0, delta * 18.0))

	# Check nearby [E] dungeon interactables (Soul Core, Pedestals, Rune Switches, Relic Altars, Exit Portal)
	_poll_interactables()

	# Camera tilt, head-bob & screen shake
	var target_tilt: float = -input_2d.x * 0.030
	camera.rotation.z = lerpf(camera.rotation.z, target_tilt, minf(1.0, delta * 14.0))
	var target_fov: float = RunState.base_fov + (10.0 if dash_timer > 0.0 else 0.0)
	camera.fov = lerpf(camera.fov, target_fov, minf(1.0, delta * 12.0))

	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and horiz_speed > 1.0:
		bob_phase += delta * horiz_speed * 1.15
	var shake_off := Vector3.ZERO
	if shake_strength > 0.001:
		shake_off = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * (shake_strength * 0.18)
		shake_strength = maxf(0.0, shake_strength - delta * 2.4)
	camera.position = Vector3(shake_off.x, sin(bob_phase) * (0.05 if is_on_floor() and horiz_speed > 1.0 else 0.0) + shake_off.y, 0.0)

	# Weapons
	weapon_rig.tick(delta, bob_phase, horiz_speed)
	if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var dmg_mult: float = 2.5 if quad_timer > 0.0 else 1.0
		var rof_mult: float = 0.70 if adrenaline_timer > 0.0 else 1.0
		if Input.is_action_just_pressed("alt_fire"):
			weapon_rig.fire(camera, peer_id, get_parent(), dmg_mult, rof_mult, true, self)
		elif Input.is_action_pressed("fire"):
			weapon_rig.fire(camera, peer_id, get_parent(), dmg_mult, rof_mult, false, self)

	_emit_stats()


func _poll_interactables() -> void:
	var best: Node3D = null
	var best_d: float = INTERACT_RADIUS
	for node in get_tree().get_nodes_in_group("interactables"):
		if not is_instance_valid(node) or not (node is Node3D):
			continue
		var n3: Node3D = node as Node3D
		if n3 == carried_core:
			continue
		var d: float = global_position.distance_to(n3.global_position)
		if d < best_d and n3.has_method("get_interact_prompt"):
			var pr: String = str(n3.call("get_interact_prompt"))
			if not pr.is_empty():
				best_d = d
				best = n3

	var prompt: String = str(best.call("get_interact_prompt")) if best != null else ""
	if prompt != _last_prompt:
		_last_prompt = prompt
		interact_prompt_changed.emit(prompt)

	if best != null and Input.is_action_just_pressed("interact") and best.has_method("interact"):
		best.call("interact", self)


func pickup_soul_core(core: Node3D) -> bool:
	if carried_core != null:
		return false
	carried_core = core
	return true


func deliver_soul_core() -> Node3D:
	if carried_core == null or not is_instance_valid(carried_core):
		carried_core = null
		return null
	var c: Node3D = carried_core
	carried_core = null
	return c


func trigger_dash(wish_dir: Vector3) -> void:
	var mods: Dictionary = RunState.mods
	dash_cd = DASH_BASE_CD * float(mods.get("dash_cd_mult", 1.0))
	dash_timer = DASH_DURATION
	dash_dir = wish_dir if wish_dir.length_squared() > 0.01 else -transform.basis.z
	AudioSynth.play("dash")
	var tesla_dmg: float = float(mods.get("tesla_dash_dmg", 0.0))
	if tesla_dmg > 0.0 and get_parent():
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e is Node3D and (e as Node3D).global_position.distance_to(global_position) <= 6.5:
				HitBeam3D.spawn(get_parent(), global_position + Vector3.UP, (e as Node3D).global_position + Vector3.UP, Color(0.28, 0.86, 1.0), 0.04, 0.25)
				if e.has_method("apply_damage"):
					e.call("apply_damage", tesla_dmg, Vector3.ZERO, peer_id, true)


func trigger_air_jump(wish_dir: Vector3) -> void:
	air_jumps_left = maxi(0, air_jumps_left - 1)
	velocity.y = BASE_JUMP * 0.96 + float(RunState.mods.get("jump_boost", 0.0))
	if wish_dir.length_squared() > 0.01:
		velocity.x = wish_dir.x * BASE_SPEED
		velocity.z = wish_dir.z * BASE_SPEED
	AudioSynth.play("dash", 0.15)


func _help_revive_nearby_teammates(delta: float) -> void:
	var rev_mult: float = float(SaveManager.get_meta_bonuses().get("revive_speed_mult", 1.0))
	for other in get_tree().get_nodes_in_group("players"):
		if other == self or not is_instance_valid(other) or not (other is PlayerController):
			continue
		var ally: PlayerController = other as PlayerController
		if ally.is_downed and global_position.distance_to(ally.global_position) <= REVIVE_RADIUS:
			ally.tick_revive(delta * rev_mult)


func tick_revive(delta: float) -> void:
	if not is_downed:
		return
	revive_progress = minf(1.0, revive_progress + delta / REVIVE_DURATION)
	nameplate.text = "REVIVING %s (%d%%)" % [callsign, int(revive_progress * 100.0)]
	if revive_progress >= 1.0:
		_rpc_complete_revive.rpc()


@rpc("any_peer", "call_local", "reliable")
func _rpc_complete_revive() -> void:
	is_downed = false
	is_dead = false
	revive_progress = 0.0
	hp = max_hp * 0.5
	if _revive_beacon:
		_revive_beacon.visible = false
	nameplate.text = callsign
	AudioSynth.play("pickup")
	RunState.trigger_callout("%s REVIVED!" % callsign)
	SaveManager.unlock_achievement("ACH_FIELD_MEDIC")
	player_downed_changed.emit(peer_id, false)
	_emit_stats()


func _has_living_ally() -> bool:
	for other in get_tree().get_nodes_in_group("players"):
		if other == self or not is_instance_valid(other) or not (other is PlayerController):
			continue
		var ally: PlayerController = other as PlayerController
		if not ally.is_downed and not ally.is_dead:
			return true
	return false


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


func apply_rocket_jump(impulse: Vector3, self_dmg: float) -> void:
	velocity += impulse
	velocity.y = maxf(velocity.y, impulse.y)
	SaveManager.unlock_achievement("ACH_ROCKET_MAN")
	if self_dmg > 0.0 and hp > 15.0:
		hp = maxf(10.0, hp - self_dmg)
		hurt_flash.emit()
		_emit_stats()
	RunState.trigger_callout("ROCKET JUMP!")


func apply_damage(amount: float) -> void:
	if is_dead or is_downed or dash_timer > 0.01:
		return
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
		if _has_living_ally():
			is_downed = true
			revive_progress = 0.0
			if _revive_beacon:
				_revive_beacon.visible = true
			nameplate.visible = true
			nameplate.text = "DOWNED: %s — REVIVE!" % callsign
			RunState.trigger_callout("%s DOWN! STAND NEAR TO REVIVE" % callsign)
			player_downed_changed.emit(peer_id, true)
		else:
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
			RunState.trigger_callout("QUAD DAMAGE x2.5!")
			_emit_stats()
			return true
	return false


func _on_hit_confirmed(is_kill: bool) -> void:
	hitmarker_flash.emit(is_kill)
	if is_kill:
		var vamp: float = float(RunState.mods.get("vamp_heal", 0.0))
		if vamp > 0.0:
			heal(vamp)
		var arm_kill: float = float(RunState.mods.get("armor_on_kill", 0.0))
		if arm_kill > 0.0:
			armor = minf(100.0, armor + arm_kill)
			_emit_stats()
		if int(RunState.mods.get("adrenaline_level", 0)) > 0:
			adrenaline_timer = 3.5


func _on_relics_changed(_owned: Array[String]) -> void:
	var target_max: float = maxf(60.0, 100.0 + float(RunState.mods.get("max_hp_bonus", 0.0)))
	if target_max > max_hp:
		var diff: float = target_max - max_hp
		max_hp = target_max
		hp = minf(max_hp, hp + diff + 10.0)
		armor = minf(100.0, armor + 50.0)
	elif target_max < max_hp:
		max_hp = target_max
		hp = minf(hp, max_hp)
	_emit_stats()


func _emit_stats() -> void:
	var cd_total: float = maxf(0.1, DASH_BASE_CD * float(RunState.mods.get("dash_cd_mult", 1.0)))
	var dash_ratio: float = clampf(1.0 - (dash_cd / cd_total), 0.0, 1.0)
	stats_changed.emit(hp, max_hp, armor, dash_ratio, quad_timer, adrenaline_timer)
