class_name GolemBoss
extends CharacterBody2D

## Golem Boss — POC strip: IDLE + FOLLOW only
##
## Minimal node tree for this stage:
##   GolemBoss (CharacterBody2D)
##   ├── Sprite2D
##   ├── AnimationPlayer
##   ├── CollisionShape2D
##   └── DebugLabel   (Label — floats above boss, shows current state)
##
## Player node must be in the "player" group.
##
## Commented-out sections are the full moveset — restore when ready.


# ─────────────────────────────────────────────
#  STATE MACHINE
#  Each enum value = one distinct behaviour.
#  set_state() is the ONLY place state changes.
# ─────────────────────────────────────────────
enum State {
	IDLE,    # standing still, waiting for player to enter range
	FOLLOW,  # walking toward player

	# -- uncomment when ready to test combat --
	#DASH_WINDUP,
	#DASHING,
	#DASH_RECOVERY,
	#RANGE_WINDUP,
	#RANGE_ATTACK,
	#RANGE_RECOVERY,
	#HURT,
	#DEAD,
}

var state: State = State.IDLE : set = set_state
var previous_state: State = State.IDLE


# ─────────────────────────────────────────────
#  EXPORTS  (tune in Inspector)
# ─────────────────────────────────────────────
@export_group("Movement")
@export var follow_speed := 80.0
@export var gravity := 980.0

@export_group("Detection")
@export var detection_range := 500.0

## -- combat exports (restore with states above) --
#@export_group("Dash")
#@export var dash_speed := 500.0
#@export var dash_duration := 0.35
#@export var dash_range := 200.0
#@export var dash_windup_duration := 0.4
#@export var dash_recovery_duration := 0.45
#@export var dash_damage := 20
#
#@export_group("Range Attack")
#@export var range_windup_duration := 0.6
#@export var range_recovery_duration := 0.8
#@export var projectile_scene: PackedScene
#
#@export_group("Combat")
#@export var attack_cooldown := 1.5
#
#@export_group("Health")
#@export var max_health := 100


# ─────────────────────────────────────────────
#  INTERNAL VARS
# ─────────────────────────────────────────────
var player: CharacterBody2D = null

## -- combat vars (restore with states above) --
#var health: int
#var dash_direction := Vector2.RIGHT
#var _dash_elapsed := 0.0


# ─────────────────────────────────────────────
#  NODE REFERENCES
# ─────────────────────────────────────────────
@onready var sprite: Sprite2D = $Sprite2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var debug_label: Label = $DebugLabel

## -- combat nodes (add to scene + restore when ready) --
#@onready var state_timer: Timer = $StateTimer
#@onready var attack_cooldown_timer: Timer = $AttackCooldownTimer
#@onready var dash_hitbox: Area2D = $Hitboxes/DashHitbox
#@onready var hurtbox: Area2D = $Hurtbox
#@onready var projectile_spawn: Marker2D = $ProjectileSpawnPoint


# ─────────────────────────────────────────────
#  INITIALIZATION
# ─────────────────────────────────────────────
func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	animation_player.animation_finished.connect(_on_animation_finished)

	## -- restore with combat nodes --
	#health = max_health
	#dash_hitbox.monitoring = false
	#state_timer.timeout.connect(_on_state_timer_timeout)
	#attack_cooldown_timer.timeout.connect(_on_attack_cooldown_timeout)
	#dash_hitbox.body_entered.connect(_on_dash_hit)
	#hurtbox.area_entered.connect(_on_hurtbox_area_entered)

	# Bootstrap: call _enter_state directly so the initial state
	# runs its setup even though state hasn't "changed" yet.
	_enter_state(state)
	debug_label.text = State.keys()[state]


# ─────────────────────────────────────────────
#  PHYSICS — runs every frame
#  Routes to the right handler per state.
# ─────────────────────────────────────────────
func _physics_process(delta: float) -> void:
	match state:
		State.IDLE, State.FOLLOW:
			velocity.y += gravity * delta
			_handle_follow_physics()

		## -- restore with combat states --
		#State.DASHING:
		#	_handle_dash_physics(delta)
		#_:
		#	velocity.y += gravity * delta
		#	velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)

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

	if state == State.IDLE:
		set_state(State.FOLLOW)
		return

	var direction: float = sign(player.global_position.x - global_position.x)
	velocity.x = direction * follow_speed
	sprite.flip_h = direction < 0.0


## -- restore with DASHING state --
#func _handle_dash_physics(delta: float) -> void:
#	_dash_elapsed += delta
#	if is_on_wall() or _dash_elapsed >= dash_duration:
#		set_state(State.DASH_RECOVERY)
#		return
#	velocity.x = dash_direction.x * dash_speed
#	velocity.y = 0.0


# ─────────────────────────────────────────────
#  STATE MANAGEMENT
#  set_state  → _exit_state → _enter_state
#  This is the heartbeat of the whole FSM.
# ─────────────────────────────────────────────
func set_state(new_state: State) -> void:
	if state == new_state:
		return

	_exit_state(state)
	previous_state = state
	state = new_state
	_enter_state(state)

	# Debug label — shows active state above the boss in-game
	debug_label.text = State.keys()[state]
	print("[GolemBoss] %s → %s" % [State.keys()[previous_state], State.keys()[state]])


func _enter_state(new_state: State) -> void:
	match new_state:
		State.IDLE:
			animation_player.play("idle")
			velocity.x = 0.0

		State.FOLLOW:
			animation_player.play("idle")

		## -- restore with combat states --
		#State.DASH_WINDUP:
		#	animation_player.play("dash_windup")
		#	_face_player()
		#	state_timer.start(dash_windup_duration)
		#
		#State.DASHING:
		#	animation_player.play("dash")
		#	dash_hitbox.monitoring = true
		#	_dash_elapsed = 0.0
		#	if _has_player():
		#		dash_direction = Vector2(sign(player.global_position.x - global_position.x), 0.0)
		#	else:
		#		dash_direction = Vector2(-1.0 if sprite.flip_h else 1.0, 0.0)
		#
		#State.DASH_RECOVERY:
		#	animation_player.play("dash_recovery")
		#	velocity.x = 0.0
		#	state_timer.start(dash_recovery_duration)
		#
		#State.RANGE_WINDUP:
		#	animation_player.play("range_windup")
		#	_face_player()
		#	state_timer.start(range_windup_duration)
		#
		#State.RANGE_ATTACK:
		#	animation_player.play("range_attack")
		#
		#State.RANGE_RECOVERY:
		#	animation_player.play("range_recovery")
		#	state_timer.start(range_recovery_duration)
		#
		#State.HURT:
		#	animation_player.play("hurt")
		#	velocity.x = 0.0
		#
		#State.DEAD:
		#	animation_player.play("death")
		#	set_physics_process(false)


func _exit_state(_old_state: State) -> void:
	pass
	## -- restore with DASHING --
	#match _old_state:
	#	State.DASHING:
	#		dash_hitbox.monitoring = false
	#		velocity.x = 0.0


# ─────────────────────────────────────────────
#  HELPERS
# ─────────────────────────────────────────────
func _has_player() -> bool:
	return player != null and is_instance_valid(player)


func _face_player() -> void:
	if _has_player():
		sprite.flip_h = player.global_position.x < global_position.x


## -- restore with health system --
#func take_damage(amount: int) -> void:
#	if state == State.DEAD:
#		return
#	health = max(0, health - amount)
#	if health == 0:
#		set_state(State.DEAD)
#		return
#	if state not in [State.HURT, State.DEAD]:
#		set_state(State.HURT)


# ─────────────────────────────────────────────
#  SIGNAL CALLBACKS
# ─────────────────────────────────────────────
func _on_animation_finished(_anim_name: String) -> void:
	pass
	## -- restore with combat states --
	#match _anim_name:
	#	"range_attack":
	#		set_state(State.RANGE_RECOVERY)
	#	"hurt":
	#		set_state(State.FOLLOW if _has_player() else State.IDLE)
	#	"death":
	#		queue_free()


## -- restore with combat nodes --
#func _on_state_timer_timeout() -> void:
#	match state:
#		State.DASH_WINDUP:   set_state(State.DASHING)
#		State.DASH_RECOVERY: set_state(State.IDLE);  attack_cooldown_timer.start(attack_cooldown)
#		State.RANGE_WINDUP:  set_state(State.RANGE_ATTACK)
#		State.RANGE_RECOVERY:set_state(State.IDLE);  attack_cooldown_timer.start(attack_cooldown)
#
#func _on_attack_cooldown_timeout() -> void:
#	if state not in [State.FOLLOW, State.IDLE]:
#		return
#	if not _has_player():
#		return
#	if global_position.distance_to(player.global_position) <= detection_range:
#		_try_attack()
#
#func _try_attack() -> void:
#	if not _has_player():
#		return
#	var dist := global_position.distance_to(player.global_position)
#	if dist <= dash_range:
#		set_state(State.DASH_WINDUP)
#	else:
#		set_state(State.RANGE_WINDUP)
#
#func _on_dash_hit(body: Node2D) -> void:
#	if body.has_method("take_damage"):
#		body.take_damage(dash_damage)
#
#func _on_hurtbox_area_entered(area: Area2D) -> void:
#	if area.has_method("get_damage"):
#		take_damage(area.get_damage())
#
#func spawn_projectile() -> void:
#	if not projectile_scene:
#		push_warning("GolemBoss: projectile_scene is not assigned!")
#		return
#	var projectile := projectile_scene.instantiate()
#	get_parent().add_child(projectile)
#	projectile.global_position = projectile_spawn.global_position
#	if projectile.has_method("set_target"):
#		projectile.set_target(player)
#	elif "target" in projectile:
#		projectile.target = player
