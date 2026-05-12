class_name GolemBoss
extends CharacterBody2D

## Golem Boss — enum FSM for 2D side-scroller (POC)
## Uses Sprite2D + AnimationPlayer.
##
## Required node tree:
##   GolemBoss (CharacterBody2D)
##   ├── Sprite2D
##   ├── AnimationPlayer
##   ├── CollisionShape2D
##   ├── StateTimer         (Timer, one_shot = true)
##   ├── AttackCooldownTimer (Timer, one_shot = true)
##   ├── Hitboxes/
##   │   └── DashHitbox     (Area2D + CollisionShape2D)
##   ├── Hurtbox            (Area2D + CollisionShape2D)
##   └── ProjectileSpawnPoint (Marker2D)
##
## AnimationPlayer animation names to map:
##   "idle", "walk", "dash_windup", "dash", "dash_recovery",
##   "range_windup", "range_attack", "range_recovery", "hurt", "death"
##
## AnimationPlayer method call tracks needed:
##   "range_attack" → call spawn_projectile() at the frame the arm fires


#region State Machine
enum State {
	IDLE,
	FOLLOW,
	DASH_WINDUP,
	DASHING,
	DASH_RECOVERY,
	RANGE_WINDUP,
	RANGE_ATTACK,
	RANGE_RECOVERY,
	HURT,
	DEAD,
}

var state: State = State.IDLE : set = set_state
var previous_state: State = State.IDLE
#endregion


#region Exports
@export_group("Movement")
@export var follow_speed := 80.0
@export var gravity := 980.0

@export_group("Dash")
@export var dash_speed := 500.0
## How long the dash lasts if no wall is hit
@export var dash_duration := 0.35
## Player distance threshold — closer triggers dash, farther triggers range
@export var dash_range := 200.0
@export var dash_windup_duration := 0.4
@export var dash_recovery_duration := 0.45
@export var dash_damage := 20

@export_group("Range Attack")
@export var range_windup_duration := 0.6
@export var range_recovery_duration := 0.8
@export var projectile_scene: PackedScene

@export_group("Combat")
## Detection range — boss ignores player outside this distance
@export var detection_range := 500.0
## Minimum seconds between attacks
@export var attack_cooldown := 1.5

@export_group("Health")
@export var max_health := 100
#endregion


#region Internal State
var health: int
var player: CharacterBody2D = null
var dash_direction := Vector2.RIGHT
var _dash_elapsed := 0.0
#endregion


#region Node References
@onready var sprite: Sprite2D = $Sprite2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var state_timer: Timer = $StateTimer
@onready var attack_cooldown_timer: Timer = $AttackCooldownTimer
@onready var dash_hitbox: Area2D = $Hitboxes/DashHitbox
@onready var hurtbox: Area2D = $Hurtbox
@onready var projectile_spawn: Marker2D = $ProjectileSpawnPoint
#endregion


#region Initialization
func _ready() -> void:
	health = max_health
	dash_hitbox.monitoring = false

	state_timer.timeout.connect(_on_state_timer_timeout)
	attack_cooldown_timer.timeout.connect(_on_attack_cooldown_timeout)
	animation_player.animation_finished.connect(_on_animation_finished)
	dash_hitbox.body_entered.connect(_on_dash_hit)
	hurtbox.area_entered.connect(_on_hurtbox_area_entered)

	player = get_tree().get_first_node_in_group("player")
	set_state(State.IDLE)
#endregion


#region Physics Process
func _physics_process(delta: float) -> void:
	match state:
		State.IDLE, State.FOLLOW:
			velocity.y += gravity * delta
			_handle_follow_physics()
		State.DASHING:
			_handle_dash_physics(delta)
		_:
			# All other states: apply gravity, brake horizontally
			velocity.y += gravity * delta
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)

	move_and_slide()


func _handle_follow_physics() -> void:
	if not _has_player():
		velocity.x = 0.0
		return

	var dist := global_position.distance_to(player.global_position)

	if dist > detection_range:
		velocity.x = 0.0
		if state == State.FOLLOW:
			set_state(State.IDLE)
		return

	# Enter FOLLOW as soon as player is in range
	if state == State.IDLE:
		set_state(State.FOLLOW)
		return

	var direction: float = sign(player.global_position.x - global_position.x)
	velocity.x = direction * follow_speed
	sprite.flip_h = direction < 0.0


func _handle_dash_physics(delta: float) -> void:
	_dash_elapsed += delta

	if is_on_wall() or _dash_elapsed >= dash_duration:
		set_state(State.DASH_RECOVERY)
		return

	velocity.x = dash_direction.x * dash_speed
	velocity.y = 0.0  # No gravity mid-dash
#endregion


#region State Management
func set_state(new_state: State) -> void:
	if state == new_state:
		return

	_exit_state(state)
	previous_state = state
	state = new_state
	_enter_state(state)

	if OS.is_debug_build():
		print("[GolemBoss] %s → %s" % [State.keys()[previous_state], State.keys()[state]])


func _enter_state(new_state: State) -> void:
	match new_state:
		State.IDLE:
			animation_player.play("idle")
			velocity.x = 0.0

		State.FOLLOW:
			animation_player.play("walk")
			# Begin attack cooldown only when we start following
			if attack_cooldown_timer.is_stopped():
				attack_cooldown_timer.start(attack_cooldown)

		State.DASH_WINDUP:
			animation_player.play("dash_windup")
			_face_player()
			state_timer.start(dash_windup_duration)

		State.DASHING:
			animation_player.play("dash")
			dash_hitbox.monitoring = true
			_dash_elapsed = 0.0
			# Lock direction at dash start — always toward player
			if _has_player():
				dash_direction = Vector2(sign(player.global_position.x - global_position.x), 0.0)
			else:
				dash_direction = Vector2(-1.0 if sprite.flip_h else 1.0, 0.0)

		State.DASH_RECOVERY:
			animation_player.play("dash_recovery")
			velocity.x = 0.0
			state_timer.start(dash_recovery_duration)

		State.RANGE_WINDUP:
			animation_player.play("range_windup")
			_face_player()
			state_timer.start(range_windup_duration)

		State.RANGE_ATTACK:
			animation_player.play("range_attack")
			# spawn_projectile() is called by AnimationPlayer method call track

		State.RANGE_RECOVERY:
			animation_player.play("range_recovery")
			state_timer.start(range_recovery_duration)

		State.HURT:
			animation_player.play("hurt")
			velocity.x = 0.0

		State.DEAD:
			animation_player.play("death")
			set_physics_process(false)


func _exit_state(old_state: State) -> void:
	match old_state:
		State.DASHING:
			dash_hitbox.monitoring = false
			velocity.x = 0.0
#endregion


#region Attack Selection
func _try_attack() -> void:
	if not _has_player():
		return

	var dist := global_position.distance_to(player.global_position)
	if dist <= dash_range:
		set_state(State.DASH_WINDUP)
	else:
		set_state(State.RANGE_WINDUP)
#endregion


#region Helpers
func _has_player() -> bool:
	return player != null and is_instance_valid(player)


func _face_player() -> void:
	if _has_player():
		sprite.flip_h = player.global_position.x < global_position.x


func take_damage(amount: int) -> void:
	if state == State.DEAD:
		return

	health = max(0, health - amount)

	if health == 0:
		set_state(State.DEAD)
		return

	if state not in [State.HURT, State.DEAD]:
		set_state(State.HURT)
#endregion


#region Animation Method Tracks
## Add a Call Method track in the "range_attack" animation at the
## exact frame the arm fires, calling this function.
func spawn_projectile() -> void:
	if not projectile_scene:
		push_warning("GolemBoss: projectile_scene is not assigned in the Inspector!")
		return

	var projectile := projectile_scene.instantiate()
	get_parent().add_child(projectile)
	projectile.global_position = projectile_spawn.global_position

	if projectile.has_method("set_target"):
		projectile.set_target(player)
	elif "target" in projectile:
		projectile.target = player
#endregion


#region Signal Callbacks
func _on_state_timer_timeout() -> void:
	match state:
		State.DASH_WINDUP:
			set_state(State.DASHING)
		State.DASH_RECOVERY:
			set_state(State.IDLE)
			# Restart cooldown after each attack
			attack_cooldown_timer.start(attack_cooldown)
		State.RANGE_WINDUP:
			set_state(State.RANGE_ATTACK)
		State.RANGE_RECOVERY:
			set_state(State.IDLE)
			attack_cooldown_timer.start(attack_cooldown)


func _on_attack_cooldown_timeout() -> void:
	# Only trigger if still following/idling near the player
	if state not in [State.FOLLOW, State.IDLE]:
		return
	if not _has_player():
		return
	var dist := global_position.distance_to(player.global_position)
	if dist <= detection_range:
		_try_attack()


func _on_animation_finished(anim_name: String) -> void:
	match anim_name:
		"range_attack":
			set_state(State.RANGE_RECOVERY)
		"hurt":
			set_state(State.FOLLOW if _has_player() else State.IDLE)
		"death":
			queue_free()


func _on_dash_hit(body: Node2D) -> void:
	# Dash passes through the player — deals damage but does NOT stop
	if body.has_method("take_damage"):
		body.take_damage(dash_damage)


func _on_hurtbox_area_entered(area: Area2D) -> void:
	if area.has_method("get_damage"):
		take_damage(area.get_damage())
#endregion
