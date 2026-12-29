class_name Player
extends CharacterBody3D

var camera := Camera3D.new()
var move_input := Vector2.ZERO
var run := false
var crouch := false
var jump_queued := false
var in_water := false
var step_time := 0.0
var shape := CollisionShape3D.new()
var step_pitch := 1.0
var sensitivity := 1.0
var kick := 0.0
var hands := Hands.new()

func _ready() -> void:
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	shape.shape = cap
	shape.position.y = 0.85
	add_child(shape)
	camera.position.y = 1.6
	camera.fov = 72.0
	camera.far = 160.0
	camera.current = true
	add_child(camera)
	camera.near = 0.05
	camera.add_child(hands)
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.4

func look(rel: Vector2) -> void:
	rotate_y(-rel.x * 0.005 * sensitivity)
	camera.rotation.x = clampf(camera.rotation.x - rel.y * 0.005 * sensitivity, -1.4, 1.4)

func running(stats: Survival) -> bool:
	return run and not crouch and stats.energia > 1.0 and move_input.length() > 0.5

func move(delta: float, stats: Survival, sfx: Sfx) -> void:
	in_water = global_position.y < -0.15
	var speed := 6.0 if running(stats) else 3.4
	if crouch:
		speed = 1.8
	if in_water:
		speed *= 0.55
	var dir := global_transform.basis * Vector3(move_input.x, 0, move_input.y)
	velocity.x = move_toward(velocity.x, dir.x * speed, 22.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * speed, 22.0 * delta)
	var swimming := global_position.y < -1.1
	if swimming:
		velocity.y = move_toward(velocity.y, (-1.05 - global_position.y) * 4.0, 12.0 * delta)
	elif not is_on_floor():
		velocity.y -= 14.0 * delta
	if jump_queued and (is_on_floor() or swimming):
		velocity.y = 5.2
		stats.energia = maxf(stats.energia - 4.0, 0.0)
	jump_queued = false
	kick = move_toward(kick, 0.0, delta * 0.12)
	camera.v_offset = -kick
	move_and_slide()
	camera.position.y = lerpf(camera.position.y, 1.0 if crouch else 1.6, delta * 10.0)
	var hspeed := Vector2(velocity.x, velocity.z).length()
	hands.walk(delta, hspeed, swimming)
	if is_on_floor() and hspeed > 0.8:
		step_time += delta * hspeed
		camera.h_offset = sin(step_time * 2.0) * 0.025
		if step_time > 1.8:
			step_time = 0.0
			sfx.step.pitch_scale = (0.55 if in_water else step_pitch) * randf_range(0.9, 1.1)
			sfx.step.play()
