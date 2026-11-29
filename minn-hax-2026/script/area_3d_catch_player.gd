extends Area3D

var gc
var once = false

func _ready() -> void:
	gc = get_tree().current_scene

func _on_body_entered(body: Node3D) -> void:
	if not once:
		once = true
		gc.stopMusic()
		gc.loadFreelancer()
