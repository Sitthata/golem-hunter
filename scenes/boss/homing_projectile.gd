class_name HomingProjectile
extends Area2D

## Homing Projectile — spawned by GolemBoss during range attack.
## Uses arm_projectile.png as its sprite.
##
## Required node tree:
##   HomingProjectile (Area2D)
##   ├── Sprite2D          ← assign arm_projectile.png
##   └── CollisionShape2D  ← small circle/capsule
##
## Collision layers:
##   • This Area2D should be on the "projectile" layer
##   • Mask should include "player" layer so body_entered fires on the player
##   • Mask should include "world" layer so body_entered fires on terrain


#region Exports
@export_group("Movement")
@export var speed := 220.0
## Radians per second — how fast the projectile curves toward the target
@export var turn_speed := 2.5

@export_group("Combat")
@export var damage := 15
## Seconds before the projectile self-destructs if it misses
@export var lifetime := 6.0
#endregion


#region Internal State
var target: Node2D = null
var _velocity := Vector2.ZERO
var _lifetime_elapsed := 0.0
#endregion


#region Node References
@onready var sprite: Sprite2D = $Sprite2D
#endregion


#region Initialization
func _ready() -> void:
	body_entered.connect(_on_body_entered)


## Called by GolemBoss immediately after instantiation.
func set_target(new_target: Node2D) -> void:
	target = new_target
	# Aim directly at target on spawn; steering takes over each frame
	if target and is_instance_valid(target):
		_velocity = (target.global_position - global_position).normalized() * speed
	else:
		_velocity = Vector2.RIGHT * speed
#endregion


#region Physics Process
func _physics_process(delta: float) -> void:
	_lifetime_elapsed += delta
	if _lifetime_elapsed >= lifetime:
		queue_free()
		return

	_steer_toward_target(delta)

	global_position += _velocity * delta

	# Rotate sprite to face travel direction
	rotation = _velocity.angle()


func _steer_toward_target(delta: float) -> void:
	if not target or not is_instance_valid(target):
		return

	var to_target := (target.global_position - global_position).normalized()
	var current_dir := _velocity.normalized()
	var angle_diff := current_dir.angle_to(to_target)
	var steer := clamp(angle_diff, -turn_speed * delta, turn_speed * delta)

	_velocity = current_dir.rotated(steer) * speed
#endregion


#region Signal Callbacks
func _on_body_entered(body: Node2D) -> void:
	if body.has_method("take_damage"):
		body.take_damage(damage)
	queue_free()
#endregion
