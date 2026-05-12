class_name GolemProjectile
extends Area2D

## Homing projectile fired by GolemBoss during RANGE_ATTACK.
##
## Node tree:
##   GolemProjectile (Area2D)
##   ├── Sprite2D
##   ├── CollisionShape2D
##   └── LifetimeTimer   (Timer, one_shot = true)
##
## Set `target` before adding to the scene tree, or assign via the Inspector.


# ─────────────────────────────────────────────
#  EXPORTS
# ─────────────────────────────────────────────
@export_group("Movement")
## Projectile travel speed in pixels/second.
@export var speed := 180.0
## How quickly the projectile steers toward the target (radians/second).
## Lower = lazier homing arc; higher = tighter tracking.
@export var turn_speed := 2.5
## Seconds of homing before the projectile flies straight.
@export var homing_duration := 1.0

@export_group("Combat")
@export var damage := 15
## Seconds before the projectile disappears if it never hits.
@export var lifetime := 4.0


# ─────────────────────────────────────────────
#  STATE
# ─────────────────────────────────────────────
## Assigned by GolemBoss.spawn_projectile() before adding to the tree.
var target: Node2D = null

var _velocity := Vector2.ZERO
var _homing_elapsed := 0.0


# ─────────────────────────────────────────────
#  NODE REFERENCES
# ─────────────────────────────────────────────
@onready var lifetime_timer: Timer = $LifetimeTimer


# ─────────────────────────────────────────────
#  INITIALIZATION
# ─────────────────────────────────────────────
func _ready() -> void:
	body_entered.connect(_on_body_entered)
	lifetime_timer.wait_time = lifetime
	lifetime_timer.timeout.connect(queue_free)
	lifetime_timer.start()

	# Launch toward target (or straight right if none).
	if target and is_instance_valid(target):
		_velocity = (target.global_position - global_position).normalized() * speed
	else:
		_velocity = Vector2.RIGHT * speed


# ─────────────────────────────────────────────
#  PHYSICS
# ─────────────────────────────────────────────
func _physics_process(delta: float) -> void:
	# Steer toward target while homing window is open.
	if _homing_elapsed < homing_duration and target and is_instance_valid(target):
		_homing_elapsed += delta
		var desired := (target.global_position - global_position).normalized() * speed
		_velocity = _velocity.rotated(
			_angle_toward(_velocity, desired, turn_speed * delta)
		)

	global_position += _velocity * delta

	# Rotate sprite to match travel direction (optional — delete if your art is static).
	rotation = _velocity.angle()


# ─────────────────────────────────────────────
#  HELPERS
# ─────────────────────────────────────────────
## Returns the signed angle delta (clamped to max_step) needed to rotate
## `from` toward `to`. Both vectors must be non-zero.
func _angle_toward(from: Vector2, to: Vector2, max_step: float) -> float:
	var diff := from.angle_to(to)
	return clampf(diff, -max_step, max_step)


# ─────────────────────────────────────────────
#  SIGNAL CALLBACKS
# ─────────────────────────────────────────────
func _on_body_entered(body: Node2D) -> void:
	if body.has_method("take_damage"):
		body.take_damage(damage)
	queue_free()
