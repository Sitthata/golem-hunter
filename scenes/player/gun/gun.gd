extends Node2D

@export_group("Gun")
@export var bullet: PackedScene
@export var bullet_count: int = 5       # pellet count
@export var arc: float = 30.0           # spread in degrees
@export var fire_rate: float = 1.5      # shots per second

@export_group("Bullet")
@export var bullet_speed := 800.0
@export var bullet_damage := 10
@export var bullet_lifetime := 2.0

var can_shoot: bool = true


func shoot() -> void:
	if not can_shoot:
		return
	can_shoot = false

	for i in bullet_count:
		var b = bullet.instantiate()
		b.speed = bullet_speed
		b.damage = bullet_damage
		b.lifetime = bullet_lifetime
		b.position = $MuzzlePoint.global_position

		if bullet_count == 1:
			b.rotation = global_rotation
		else:
			var arc_rad = deg_to_rad(arc)
			var increment = arc_rad / (bullet_count - 1)
			b.global_rotation = (
				global_rotation +
				increment * i -
				arc_rad / 2
			)

		get_tree().root.call_deferred("add_child", b)

	await get_tree().create_timer(1.0 / fire_rate).timeout
	can_shoot = true
