extends Interactable
## The cord next to a hospital bed: pull it to tell the call board somebody came.

@export var room := 1
@export var board: NurseCall

var _cord := Node3D.new()


func _ready() -> void:
	var kit := ShapeKit.new()
	var plate := ShapeKit.paint(Color(0.55, 0.50, 0.38), 0.6)
	kit.box(Vector3(0, 0.34, 0.01), Vector3(0.14, 0.2, 0.025), plate)
	kit.tube(Vector3(0, 0.38, 0.03), 0.018, 0.03, ShapeKit.paint(Color(0.4, 0.07, 0.05), 0.4), Vector3(PI / 2, 0, 0))
	kit.finish(self)
	add_child(_cord)
	_cord.position = Vector3(0, 0.27, 0.03)
	kit.bar(Vector3.ZERO, Vector3(0, -0.52, 0.02), 0.007, ShapeKit.paint(Color(0.62, 0.56, 0.42), 0.95), 6)
	kit.ball(Vector3(0, -0.55, 0.02), 0.032, ShapeKit.paint(Color(0.42, 0.08, 0.05), 0.5), Vector3(1, 1.5, 1))
	kit.finish(_cord)


func can_interact(_by: Player) -> bool:
	return enabled and board != null and board.ringing > 0


func _on_interact(_by: Player) -> void:
	_pull.rpc()
	board.server_pulled(room)


@rpc("authority", "call_local", "reliable")
func _pull() -> void:
	var tween := create_tween()
	tween.tween_property(_cord, "position:y", 0.17, 0.12)
	tween.tween_property(_cord, "position:y", 0.27, 0.35).set_trans(Tween.TRANS_BACK)
