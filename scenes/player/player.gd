class_name Player
extends CharacterBody2D

# ─────────────────────────────────────────────
#  NODE REFERENCES
# ─────────────────────────────────────────────
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var health_label: Label = $HealthLabel
@onready var camera: Camera2D = $Camera2D
@onready var gun_pivot: Node2D = $GunPivot

# ─────────────────────────────────────────────
#  EXPORTS
# ─────────────────────────────────────────────
@export_group("Movement")
@export var speed := 220.0
@export var jump_velocity := -400.0
@export var gravity := 980.0

@export_group("Camera")
@export var camera_zoom := 2.5

@export_group("Health")
@export var max_health := 200
@export var i_frame_duration := 1.0


# ─────────────────────────────────────────────
#  STATE MACHINE
# ─────────────────────────────────────────────
enum State { IDLE, RUN, JUMP_START, JUMP_MIDAIR, JUMP_FALL }

var state: State = State.IDLE : set = set_state
var previous_state: State = State.IDLE


# ─────────────────────────────────────────────
#  INTERNAL VARS
# ─────────────────────────────────────────────
var attack_queued := false
var health: int
var is_invincible := false
var facing_direction := 1


# ─────────────────────────────────────────────
#  INITIALIZATION
# ─────────────────────────────────────────────
func _ready() -> void:
	health = max_health
	health_label.text = str(health)
	camera.zoom = Vector2(camera_zoom, camera_zoom)
	animated_sprite_2d.animation_finished.connect(_on_animation_finished)
	_enter_state(state)


# ─────────────────────────────────────────────
#  PHYSICS
# ─────────────────────────────────────────────
func _physics_process(delta: float) -> void:
	var direction := Input.get_axis("ui_left", "ui_right")

	_handle_input(direction)
	_handle_physics(delta, direction)
	_update_aim()
	_on_shoot_input()

	move_and_slide()
	_check_state_transitions(direction)


func _handle_input(direction: float) -> void:
	# Jump — only from ground, not during attacks
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = jump_velocity
		set_state(State.JUMP_START)

	# Flip sprite to face movement directio
	if direction != 0:
		facing_direction = int(sign(direction))
		animated_sprite_2d.flip_h = direction < 0


func _handle_physics(delta: float, direction: float) -> void:
	match state:
		_:
			velocity.y += gravity * delta
			velocity.x = direction * speed


func _check_state_transitions(direction: float) -> void:
	var new_state: State
	if is_on_floor():
		new_state = State.RUN if direction != 0 else State.IDLE
	elif velocity.y < -100:
		new_state = State.JUMP_START
	elif velocity.y < 100:
		new_state = State.JUMP_MIDAIR
	else:
		new_state = State.JUMP_FALL

	set_state(new_state)
	
func _update_aim() -> void:
	# aim is in facing-local space: x=1 always forward, scale.x handles world flip
	var aim := Vector2(1.0, 0.0)
	if Input.is_action_pressed("ui_up"):
		aim.y = -1.0
	elif Input.is_action_pressed("ui_down"):
		aim.y = 1.0
	
	gun_pivot.scale.x = facing_direction
	gun_pivot.rotation = aim.angle() * facing_direction


func _on_shoot_input() -> void:
	if Input.is_action_just_pressed("shoot"):
		gun_pivot.get_node("Shotgun").shoot()


# ─────────────────────────────────────────────
#  STATE MANAGEMENT
# ─────────────────────────────────────────────
func set_state(new_state: State) -> void:
	if state == new_state:
		return
	_exit_state(state)
	previous_state = state
	state = new_state
	_enter_state(state)


func _enter_state(new_state: State) -> void:
	match new_state:
		State.IDLE:
			animated_sprite_2d.play("idle")
		State.RUN:
			animated_sprite_2d.play("run")
		State.JUMP_START:
			animated_sprite_2d.play("jump_start")
		State.JUMP_MIDAIR:
			animated_sprite_2d.play("jump_midair")
		State.JUMP_FALL:
			animated_sprite_2d.play("jump_fall")


func _exit_state(_old_state: State) -> void:
	pass


# ─────────────────────────────────────────────
#  HEALTH & I-FRAMES
# ─────────────────────────────────────────────
func take_damage(amount: int) -> void:
	if is_invincible:
		return
	health = max(0, health - amount)
	health_label.text = str(health)
	_start_i_frames()
	if health == 0:
		print("[Player] Dead")
		# TODO: handle player death


func _start_i_frames() -> void:
	is_invincible = true
	var tween := create_tween().set_loops(int(i_frame_duration / 0.15))
	tween.tween_property(animated_sprite_2d, "modulate:a", 0.2, 0.075)
	tween.tween_property(animated_sprite_2d, "modulate:a", 1.0, 0.075)
	await get_tree().create_timer(i_frame_duration).timeout
	is_invincible = false
	animated_sprite_2d.modulate.a = 1.0


# ─────────────────────────────────────────────
#  SIGNAL CALLBACKS
# ─────────────────────────────────────────────
func _on_animation_finished() -> void:
	pass
