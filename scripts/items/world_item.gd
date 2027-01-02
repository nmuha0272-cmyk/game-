extends RigidBody3D
## An item lying in the world. Look at it and press E to pick it up.
## The host runs its physics; everyone else just follows its position.

## The item it holds, like {"id": "battery"}. Set by the ItemSpawner.
var item: Dictionary = {}

var _taken := false
var _start: Vector3  # where it began to fall
var _last: Vector3  # where it was a moment ago
var _body: CollisionShape3D
var _body_size: Vector3


## Seconds an item gets to fall and come to rest.
const SETTLE_TIME := 2.0


func _settle() -> void:
	if linear_velocity.length() > 0.15:  # still falling: wait a little longer
		get_tree().create_timer(0.5).timeout.connect(_settle)
	else:
		freeze = true


## The floor is a thin skin, and a small thing can sink through it. So the host looks at the
## way the item came down: if there is a floor or a table on it, the item goes back on top.
func _physics_process(_delta: float) -> void:
	if freeze:
		set_physics_process(false)
		return
	var half := _half_height()
	var ray := PhysicsRayQueryParameters3D.create(_last, global_position + Vector3.DOWN * half, 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit and hit.normal.y > 0.5 and hit.position.y > global_position.y - half + minf(0.02, half * 0.5):
		global_position.y = hit.position.y + half
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
	_last = global_position
	if global_position.y < _start.y - 20.0:  # fell out of the world: it comes back, so nothing is ever lost
		global_position = _start + Vector3.DOWN * 1.0
		freeze = true


## How far the item reaches below its middle, the way it is turned now.
func _half_height() -> float:
	var turned := global_basis * _body.basis
	return (absf(turned.x.y) * _body_size.x + absf(turned.y.y) * _body_size.y + absf(turned.z.y) * _body_size.z) * 0.5


func _ready() -> void:
	# Only the host simulates falling and bouncing.
	freeze = not multiplayer.is_server()
	# Walking into small things must not block you or kick them away into the dark:
	# layer 4 is "can be looked at, can't be bumped into", and once it lies still it stays put.
	collision_layer = 8
	angular_damp = 6.0
	if multiplayer.is_server():
		get_tree().create_timer(SETTLE_TIME).timeout.connect(_settle)
	var mesh := Items.make_mesh(item.id)
	add_child(mesh)
	var shape := BoxShape3D.new()
	shape.size = Items.get_bounds(item.id).max(Vector3(0.05, 0.05, 0.05))
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)
	if Items.is_weapon_item(item.id):
		_lay_flat(mesh, shape)
	elif Items.INFO[item.id].get("lies", false):  # a long thing lies down, it doesn't stand on its end
		mesh.rotation_degrees = Vector3(90, 0, 0)
		collision.rotation_degrees = Vector3(90, 0, 0)
	elif str(item.id).begins_with("ammo_"):  # a box of bullets stays the right way up
		axis_lock_angular_x = true
		axis_lock_angular_z = true
	_body = collision
	_body_size = shape.size
	_last = global_position
	_start = global_position


## A gun or a blade lies flat on its side: never on its edge, never on its end.
## It can still turn around like a compass needle, but it can't tip over.
func _lay_flat(mesh: Node3D, shape: BoxShape3D) -> void:
	mesh.rotation_degrees = Vector3(0, 0, 90)
	var box := AABB()
	var first := true
	for part: MeshInstance3D in mesh.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D.IDENTITY
		var node: Node = part
		while node != self:
			xf = (node as Node3D).transform * xf
			node = node.get_parent()
		var part_box := xf * part.get_aabb()
		box = part_box if first else box.merge(part_box)
		first = false
	# the middle of the weapon is the middle of its body, and its side touches the floor
	shape.size = box.size.max(Vector3(0.05, 0.02, 0.05))
	mesh.position -= box.get_center()
	axis_lock_angular_x = true
	axis_lock_angular_z = true


# The Interactor calls these, like on doors and switches.
func can_interact(_by: Player) -> bool:
	return not _taken


func get_prompt(by: Player) -> String:
	var text := "[E] Pick up %s" % Items.display_name(item)
	var free_result: Array = by.inventory.free_slot()
	if free_result[1] < 0:
		text = "%s  (hands full: drop something with G)" % Items.display_name(item)
	elif Items.is_heavy(item) and by.character != Characters.Id.GUARD:
		text += "  (heavy: you'll move slowly)"
	return text


func interact(by: Player) -> void:
	if multiplayer.is_server():
		_server_pick_up(by)
	else:
		_request_pick_up.rpc_id(1)


@rpc("any_peer", "reliable")
func _request_pick_up() -> void:
	if multiplayer.is_server():
		_server_pick_up(Player.find(get_tree(), multiplayer.get_remote_sender_id()))


func _server_pick_up(by: Player) -> void:
	# _taken stops two players grabbing the same item at the same moment.
	if _taken or by == null or by.is_downed:
		return
	if by.global_position.distance_to(global_position) > 3.5:
		return
	if by.inventory.server_add(item):
		_taken = true
		queue_free()
