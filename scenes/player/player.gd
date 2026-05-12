class_name Player
extends CharacterBody2D

# ─────────────────────────────────────────────
#  NODE REFERENCES
# ─────────────────────────────────────────────
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var health_label: Label = $HealthLabel
@onready var camera: Camera2D = $Camera2D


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
enum State { IDLE, RUN, JUMP_START, JUMP_MIDAIR, JUMP_FALL, ATTACK_1, ATTACK_2 }

var state: State = State.IDLE : set = set_state
var previous_state: State = State.IDLE


# ─────────────────────────────────────────────
#  INTERNAL VARS
# ─────────────────────────────────────────────
var attack_queued := false
var health: int
var is_invincible := false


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

	move_and_slide()
	_check_state_transitions(direction)


func _handle_input(direction: float) -> void:
	# Jump — only from ground, not during attacks
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		if state not in [State.ATTACK_1, State.ATTACK_2]:
			velocity.y = jump_velocity
			set_state(State.JUMP_START)

	# Attack — queue if already in ATTACK_1, otherwise start
	if Input.is_action_just_pressed("attack"):
		if state == State.ATTACK_1:
			attack_queued = true
		elif state != State.ATTACK_2:
			set_state(State.ATTACK_1)

	# Flip sprite to face movement direction (not during attacks)
	if direction != 0 and state not in [State.ATTACK_1, State.ATTACK_2]:
		animated_sprite_2d.flip_h = direction < 0


func _handle_physics(delta: float, direction: float) -> void:
	match state:
		State.ATTACK_1, State.ATTACK_2:
			velocity.y += gravity * delta
			velocity.x = 0
		_:
			velocity.y += gravity * delta
			velocity.x = direction * speed


func _check_state_transitions(direction: float) -> void:
	# Attacks transition via animation_finished — don't interrupt them here
	if state in [State.ATTACK_1, State.ATTACK_2]:
		return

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
		State.ATTACK_1:
			attack_queued = false
			animated_sprite_2d.play("attack_moveset_1")
		State.ATTACK_2:
			animated_sprite_2d.play("attack_moveset_2")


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
	match state:
		State.ATTACK_1:
			set_state(State.ATTACK_2 if attack_queued else State.IDLE)
		State.ATTACK_2:
			attack_queued = false
			set_state(State.IDLE)
