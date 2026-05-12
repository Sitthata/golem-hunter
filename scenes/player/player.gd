extends CharacterBody2D

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var attack_hitbox_1: Area2D = $AttackArea
@onready var hitbox_shape_1: CollisionShape2D = $AttackArea/CollisionShape2D
@onready var attack_hitbox_2: Area2D = $AttackArea2
@onready var hitbox_shape_2: CollisionShape2D = $AttackArea2/CollisionShape2D

const SPEED = 220
const JUMP_VELOCITY = -400.0
const GRAVITY = 980.0

const ATTACK_1_ACTIVE_FRAMES := [0]
const ATTACK_2_ACTIVE_FRAMES := [1]

enum State { IDLE, RUN, JUMP_START, JUMP_MIDAIR, JUMP_FALL, ATTACK_1, ATTACK_2 }

var state: State = State.IDLE
var attack_queued := false

func _ready() -> void:
	hitbox_shape_1.disabled = true
	hitbox_shape_2.disabled = true
	animated_sprite_2d.animation_finished.connect(_on_animation_finished)
	animated_sprite_2d.frame_changed.connect(_on_frame_changed)
	attack_hitbox_1.area_entered.connect(_on_hitbox_area_entered)
	attack_hitbox_2.area_entered.connect(_on_hitbox_area_entered)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += GRAVITY * delta

	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		if state == State.ATTACK_1 or state == State.ATTACK_2:
			return
		velocity.y = JUMP_VELOCITY

	if Input.is_action_just_pressed("attack"):
		if state == State.ATTACK_1:
			attack_queued = true
		elif state != State.ATTACK_2:
			_enter_state(State.ATTACK_1)

	var direction := Input.get_axis("ui_left", "ui_right")

	if state in [State.ATTACK_1, State.ATTACK_2]:
		velocity.x = 0
	else:
		velocity.x = direction * SPEED
		if direction != 0:
			animated_sprite_2d.flip_h = direction < 0

	move_and_slide()
	_update_state(direction)

func _update_state(direction: float) -> void:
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

	if new_state != state:
		state = new_state
		_enter_state(state)

func _enter_state(new_state: State) -> void:
	state = new_state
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

func _on_animation_finished() -> void:
	hitbox_shape_1.disabled = true
	hitbox_shape_2.disabled = true
	match state:
		State.ATTACK_1:
			if attack_queued:
				_enter_state(State.ATTACK_2)
			else:
				_enter_state(State.IDLE)
		State.ATTACK_2:
			attack_queued = false
			_enter_state(State.IDLE)

func _on_frame_changed() -> void:
	match state:
		State.ATTACK_1:
			hitbox_shape_1.disabled = animated_sprite_2d.frame not in ATTACK_1_ACTIVE_FRAMES
		State.ATTACK_2:
			hitbox_shape_2.disabled = animated_sprite_2d.frame not in ATTACK_2_ACTIVE_FRAMES
		_:
			hitbox_shape_1.disabled = true
			hitbox_shape_2.disabled = true

func _on_hitbox_area_entered(area: Area2D) -> void:
	if area.has_method("take_damage"):
		area.take_damage(10)
