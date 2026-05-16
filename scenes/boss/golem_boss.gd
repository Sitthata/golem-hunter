class_name GolemBoss
extends CharacterBody2D

## Golem Boss — IDLE + FOLLOW + DASH + MELEE
##
## Node tree for this stage:
##   GolemBoss (CharacterBody2D)
##   ├── Sprite2D
##   ├── AnimationPlayer
##   ├── CollisionShape2D
##   ├── MeleeRaycast        (RayCast2D — points forward, detects close player)
##   ├── StateTimer          (Timer, one_shot = true)
##   ├── AttackCooldownTimer (Timer, one_shot = true)
##   ├── HitBoxes/
##   │   ├── BodyHitbox      (Area2D + CollisionShape2D)
##   │   └── MeleeHitbox     (Area2D + CollisionShape2D — fist/slam area)
##   └── DebugLabel          (Label)
##
## Player node must be in the "player" group.


# ─────────────────────────────────────────────
#  STATE MACHINE
# ─────────────────────────────────────────────
enum State {
	IDLE,
	FOLLOW,
	DASH_WINDUP,
	DASHING,
	DASH_RECOVERY,
	RANGE_WINDUP,
	RANGE_ATTACK,
	RANGE_RECOVERY,
	MELEE_ATTACK,

	# -- uncomment when ready --
	#HURT,
	#DEAD,
}

var state: State = State.IDLE : set = set_state
var previous_state: State = State.IDLE


# ─────────────────────────────────────────────
#  EXPORTS
# ─────────────────────────────────────────────
@export_group("Movement")
@export var follow_speed := 80.0
@export var gravity := 980.0

@export_group("Detection")
@export var detection_range := 500.0

@export_group("Dash")
@export var dash_speed := 500.0
@export var dash_duration := 0.35
## Player distance threshold — closer triggers dash, farther triggers range
@export var dash_range := 200.0
@export var dash_windup_duration := 0.4
@export var dash_recovery_duration := 0.45

@export_group("Combat")
@export var attack_cooldown := 1.5
## Damage dealt on contact during IDLE / FOLLOW
@export var contact_damage := 10
## Damage dealt when dashing through the player
@export var dash_damage := 20

@export_group("Melee Attack")
## How far the RayCast2D reaches — also controls the hitbox trigger range
@export var melee_range := 90.0
@export var melee_damage := 30

@export_group("Health")
@export var max_health := 500

@export_group("Range Attack")
@export var range_windup_duration := 0.6
@export var range_recovery_duration := 0.8
@export var projectile_scene: PackedScene


# ─────────────────────────────────────────────
#  INTERNAL VARS
# ─────────────────────────────────────────────
var player: CharacterBody2D = null
var dash_direction := Vector2.RIGHT
var _dash_elapsed := 0.0

var health: int


# ─────────────────────────────────────────────
#  NODE REFERENCES
# ─────────────────────────────────────────────
@onready var sprite: Sprite2D = $Sprite2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var debug_label: Label = $DebugLabel
@onready var state_timer: Timer = $StateTimer
@onready var attack_cooldown_timer: Timer = $AttackCooldownTimer
## Single hitbox — enabled/disabled per state. CollisionShape2D is physics only.
@onready var hitboxes: Node2D = $HitBoxes
@onready var body_hitbox: Area2D = $HitBoxes/BodyHitbox
@onready var melee_hitbox: Area2D = $HitBoxes/MeleeHitbox
@onready var melee_raycast: RayCast2D = $MeleeRaycast

## -- restore with hurtbox --
#@onready var hurtbox: Area2D = $Hurtbox
@onready var projectile_spawn: Marker2D = $ProjectileSpawnPoint


# ─────────────────────────────────────────────
#  INITIALIZATION
# ─────────────────────────────────────────────
func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	health = max_health

	melee_hitbox.body_entered.connect(_on_melee_hitbox_body_entered)

	## -- restore with hurtbox --
	#hurtbox.area_entered.connect(_on_hurtbox_area_entered)

	_enter_state(state)
	debug_label.text = State.keys()[state]


# ─────────────────────────────────────────────
#  PHYSICS
# ─────────────────────────────────────────────
func _physics_process(delta: float) -> void:
	match state:
		State.IDLE, State.FOLLOW:
			velocity.y += gravity * delta
			_handle_follow_physics()
		State.DASHING:
			_handle_dash_physics(delta)
		_:
			# Windup / recovery: apply gravity, brake horizontally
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

	if state == State.IDLE:
		set_state(State.FOLLOW)
		return

	var direction: float = signf(player.global_position.x - global_position.x)
	velocity.x = direction * follow_speed
	sprite.flip_h = direction < 0.0
	hitboxes.scale.x = direction


func _handle_dash_physics(delta: float) -> void:
	_dash_elapsed += delta
	if is_on_wall() or _dash_elapsed >= dash_duration:
		set_state(State.DASH_RECOVERY)
		return
	velocity.x = dash_direction.x * dash_speed
	velocity.y = 0.0  # No gravity mid-dash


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

	debug_label.text = State.keys()[state]


func _enter_state(new_state: State) -> void:
	match new_state:
		State.IDLE:
			animation_player.play("idle")
			velocity.x = 0.0
			body_hitbox.monitoring = true

		State.FOLLOW:
			animation_player.play("idle")
			body_hitbox.monitoring = true
			if attack_cooldown_timer.is_stopped():
				attack_cooldown_timer.start(attack_cooldown)

		State.DASH_WINDUP:
			animation_player.play("dash_windup")
			body_hitbox.monitoring = false  # Safe window — no contact damage during telegraph
			_face_player()
			state_timer.start(dash_windup_duration)

		State.DASHING:
			animation_player.play("dash")
			body_hitbox.monitoring = true   # Hitbox back on — dash deals damage on contact
			_dash_elapsed = 0.0
			if _has_player():
				dash_direction = Vector2(sign(player.global_position.x - global_position.x), 0.0)
			else:
				dash_direction = Vector2(-1.0 if sprite.flip_h else 1.0, 0.0)

		State.DASH_RECOVERY:
			animation_player.play("dash_recovery")
			body_hitbox.monitoring = false  # Vulnerable window after dash
			velocity.x = 0.0
			state_timer.start(dash_recovery_duration)

		State.RANGE_WINDUP:
			animation_player.play("range_windup")
			body_hitbox.monitoring = false
			_face_player()
			state_timer.start(range_windup_duration)

		State.RANGE_ATTACK:
			animation_player.play("range_attack")
			body_hitbox.monitoring = false
			# spawn_projectile() is called by AnimationPlayer at the release frame

		State.RANGE_RECOVERY:
			animation_player.play("range_recovery")
			body_hitbox.monitoring = false
			state_timer.start(range_recovery_duration)

		State.MELEE_ATTACK:
			animation_player.play("melee_attack")
			body_hitbox.monitoring = false
			_face_player()
			# MeleeHitbox is enabled/disabled by AnimationPlayer method tracks

		## -- restore with hurt/dead --
		#State.HURT:
		#	animation_player.play("hurt")
		#	velocity.x = 0.0
		#
		#State.DEAD:
		#	animation_player.play("death")
		#	set_physics_process(false)


func _exit_state(old_state: State) -> void:
	match old_state:
		State.DASHING:
			velocity.x = 0.0
		State.MELEE_ATTACK:
			pass  # CollisionShape2D.disabled is managed by AnimationPlayer


# ─────────────────────────────────────────────
#  HELPERS
# ─────────────────────────────────────────────
func _has_player() -> bool:
	return player != null and is_instance_valid(player)


func _face_player() -> void:
	if _has_player():
		sprite.flip_h = player.global_position.x < global_position.x
		var dir := -1.0 if sprite.flip_h else 1.0
		hitboxes.scale.x = dir
		projectile_spawn.position.x = absf(projectile_spawn.position.x) * dir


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
func _on_state_timer_timeout() -> void:
	match state:
		State.DASH_WINDUP:
			set_state(State.DASHING)
		State.DASH_RECOVERY:
			set_state(State.IDLE)
			attack_cooldown_timer.start(attack_cooldown)
		State.RANGE_WINDUP:
			set_state(State.RANGE_ATTACK)
		State.RANGE_RECOVERY:
			set_state(State.IDLE)
			attack_cooldown_timer.start(attack_cooldown)


func _on_attack_cooldown_timeout() -> void:
	if state not in [State.FOLLOW, State.IDLE]:
		return
	if not _has_player():
		return
	if global_position.distance_to(player.global_position) <= detection_range:
		_try_attack()


func _try_attack() -> void:
	if not _has_player():
		return

	# Point raycast toward player and check for close-range contact
	var to_player := signf(player.global_position.x - global_position.x)
	melee_raycast.target_position = Vector2(melee_range * to_player, 0.0)
	melee_raycast.force_raycast_update()

	if melee_raycast.is_colliding() and melee_raycast.get_collider() == player:
		set_state(State.MELEE_ATTACK)
		return

	var dist := global_position.distance_to(player.global_position)
	if dist <= dash_range:
		set_state(State.DASH_WINDUP)
	else:
		set_state(State.RANGE_WINDUP)


func _on_body_hitbox_entered(body: Node2D) -> void:
	if not body.has_method("take_damage"):
		return
	print("HIT")
	# Damage amount depends on what state caused the contact
	var damage := dash_damage if state == State.DASHING else contact_damage
	body.take_damage(damage)


func _on_animation_finished(_anim_name: String) -> void:
	match _anim_name:
		"range_attack":
			set_state(State.RANGE_RECOVERY)
		"melee_attack":
			set_state(State.IDLE)
			attack_cooldown_timer.start(attack_cooldown)
		## -- restore with hurt/dead --
		#"hurt": set_state(State.FOLLOW if _has_player() else State.IDLE)
		#"death": queue_free()


## -- restore with hurtbox --
#func _on_hurtbox_area_entered(area: Area2D) -> void:
#	if area.has_method("get_damage"):
#		take_damage(area.get_damage())

func _on_melee_hitbox_body_entered(body: Node2D) -> void:
	if body.has_method("take_damage"):
		body.take_damage(melee_damage)


## Called by AnimationPlayer at the projectile release frame.
func spawn_projectile() -> void:
	if not projectile_scene:
		push_warning("GolemBoss: projectile_scene is not assigned!")
		return
	var projectile := projectile_scene.instantiate()
	projectile.global_position = projectile_spawn.global_position
	projectile.target = player
	get_parent().add_child(projectile)
