extends Area3D

var gc

func _ready() -> void:
	gc = get_tree().current_scene

func _on_body_entered(body: Node3D) -> void:
	gc.loadObstacleCourse()
