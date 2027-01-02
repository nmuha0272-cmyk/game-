extends Node3D
## Shows the player's weapon in their hand while it's out (C puts it away), and hides it
## when holstered. The weapon is the item in the active quick slot.
## When it fires: the flash, the bang, the kick, and the empty casing that flies out.
##
## When a monster is nearby, the weapon shakes with fear. Nora (journalist,
## not a soldier) shakes hardest.

## How each weapon is held: [moved by (metres), turned by (degrees)]. Guns point where you look;
## blades are raised across the screen, so you can see them.
const GUN_HOLD := [Vector3(-0.02, 0.05, 0.06), Vector3(3, 25, 0)]
const HOLD := {
	"machete": [Vector3(0.02, 0.0, 0.1), Vector3(38, 62, 8)],
	"improvised_axe": [Vector3(0.04, -0.04, 0.02), Vector3(50, 58, 10)],
	"knife": [Vector3(-0.02, 0.03, 0.02), Vector3(32, 48, 6)],
	"bayonet": [Vector3(-0.02, 0.03, 0.02), Vector3(32, 48, 6)],
	"dagger": [Vector3(-0.02, 0.03, 0.02), Vector3(32, 48, 6)],
	"shovel": [Vector3(0.03, -0.02, 0.06), Vector3(48, 56, 62)],
	"hatchet": [Vector3(0.03, -0.02, 0.06), Vector3(50, 58, 10)],
	"reinforced_pipe": [Vector3(0.04, -0.04, 0.02), Vector3(50, 58, 10)],
	"gear_axe": [Vector3(0.04, -0.06, 0.0), Vector3(50, 58, 10)],
	"shotgun": [Vector3(-0.05, 0.04, 0.16), Vector3(4, 27, 0)],
	"rifle": [Vector3(-0.05, 0.04, 0.16), Vector3(4, 27, 0)],
	"smg": [Vector3(-0.03, 0.05, 0.08), Vector3(4, 27, 0)],
}

@export var controls: Node
@export var inventory: Inventory

var _shown := ""
var _rng := RandomNumberGenerator.new()
var _base_position := Vector3.ZERO
var _weapon: Node3D
var _hold: Array = GUN_HOLD
var _kick := 0.0  # 1 right after a shot, back to 0 in a moment
var _swing := 1.0  # a swing goes from 0 to 1
var _swing_time := 0.5
var _stab := false
var _flash: OmniLight3D
var _flash_left := 0.0
var _fire: MeshInstance3D


func _ready() -> void:
	if inventory:
		inventory.changed.connect(_refresh)
	_rng.randomize()
	_base_position = position
	_refresh()


func _process(_delta: float) -> void:
	_move_kick(_delta)
	_move_swing(_delta)
	# Drawing/holstering doesn't change the inventory, so check each frame
	# (cheap: it only rebuilds when the answer changes).
	_refresh()

	# Shake the weapon with fear when a monster is near.
	var fear: float = inventory.player.get_meta("fear", 0.0)
	if fear > 0.05:
		var shake := fear
		if inventory.player.character == Characters.Id.JOURNALIST:
			shake *= 1.8  # Nora shakes hardest - not trained with guns
		elif inventory.player.character == Characters.Id.SON:
			shake *= 0.6  # Eli's Army Reserve training steadies him
		shake = clampf(shake, 0.0, 1.0)
		var amp := shake * 0.10
		position = _base_position + Vector3(
			_rng.randf_range(-amp, amp),
			_rng.randf_range(-amp, amp),
			_rng.randf_range(-amp, amp))
	else:
		position = _base_position


func _refresh() -> void:
	var item: Dictionary = inventory.get_active_quick() if inventory else {}
	var drawn: bool = controls != null and controls.get("_drawn") == true
	var id: String = Items.weapon_id(item) if drawn else ""
	if id == _shown:
		return
	_shown = id
	_weapon = null
	for child in get_children():
		if child is AudioStreamPlayer3D:
			continue  # (let the bang ring out)
		remove_child(child)
		child.queue_free()
	_flash = null
	_fire = null
	if id.is_empty() or not Weapons.INFO.has(id):
		return
	var weapon := Node3D.new()
	_weapon = weapon
	var hold: Array = HOLD.get(id, GUN_HOLD)
	_hold = hold
	_kick = 0.0
	_swing = 1.0
	weapon.position = hold[0]
	weapon.rotation_degrees = hold[1]
	weapon.add_child(Weapons.make_mesh(id))
	add_child(weapon)
	# A faint shine, so it's never just a black shape (the flashlight is away while it's out).
	var glint := OmniLight3D.new()
	glint.light_color = Color(0.8, 0.88, 1.0)
	glint.light_energy = 0.35
	glint.light_volumetric_fog_energy = 0.0
	glint.omni_range = 0.8
	glint.position = Vector3(-0.15, 0.3, 0.2)
	add_child(glint)


# ------------------------------------------------------------- Swinging

## Everybody runs this when this player swings. result: "hit" (a monster), "wall" or "miss".
func swung(id: String, result: String) -> void:
	_stab = Weapons.INFO.get(id, {}).get("stab", false)
	_swing_time = minf(Weapons.swing_time(id) * 0.9, 0.75)
	_swing = 0.0
	play_sound("melee_swing", -9.0)
	if result != "miss":
		await get_tree().create_timer(_swing_time * 0.38).timeout
		if is_inside_tree():
			play_sound("melee_hit" if result == "hit" else "melee_wall", -2.0 if result == "hit" else -7.0)


## Back a little, then fast through, then home. Each step: [when, moved by, turned by].
const SLASH := [[0.0, Vector3.ZERO, Vector3.ZERO], [0.2, Vector3(0.07, 0.08, 0.07), Vector3(24, -22, -6)],
	[0.45, Vector3(-0.3, -0.1, -0.24), Vector3(-72, 34, 12)], [0.6, Vector3(-0.32, -0.16, -0.18), Vector3(-80, 40, 14)], [1.0, Vector3.ZERO, Vector3.ZERO]]
const STAB := [[0.0, Vector3.ZERO, Vector3.ZERO], [0.18, Vector3(0.04, 0.0, 0.1), Vector3(-10, -22, 0)],
	[0.42, Vector3(-0.16, 0.05, -0.34), Vector3(-26, -40, 0)], [0.55, Vector3(-0.16, 0.04, -0.3), Vector3(-26, -38, 0)], [1.0, Vector3.ZERO, Vector3.ZERO]]


func _move_swing(delta: float) -> void:
	if _swing >= 1.0 or _weapon == null:
		return
	_swing = minf(_swing + delta / _swing_time, 1.0)
	var steps: Array = STAB if _stab else SLASH
	for i in range(1, steps.size()):
		if _swing <= steps[i][0]:
			var t := smoothstep(0.0, 1.0, inverse_lerp(steps[i - 1][0], steps[i][0], _swing))
			_weapon.position = _hold[0] + (steps[i - 1][1] as Vector3).lerp(steps[i][1], t)
			_weapon.rotation_degrees = _hold[1] + (steps[i - 1][2] as Vector3).lerp(steps[i][2], t)
			return


# ------------------------------------------------------------- Shooting

## How hard each gun kicks, and its bang (assets/audio/gun_*.wav, made by tools/make_gun_sounds.py).
const KICK := {"shotgun": 1.7, "rifle": 1.5, "revolver": 1.3, "carbine": 0.6, "assault": 0.8, "service_rifle": 0.9, "pocket": 0.9, "smg": 0.4, "suppressed_9mm": 0.5, "tranq": 0.5}
const BANG := {"shotgun": "gun_shotgun", "rifle": "gun_rifle", "carbine": "gun_rifle", "assault": "gun_rifle", "service_rifle": "gun_rifle", "suppressed_9mm": "gun_quiet", "tranq": "gun_quiet"}
const FLASH_TIME := 0.055


## Everybody runs this when this player fires (see weapon_controls.gd).
func fired(id: String) -> void:
	var quiet: bool = BANG.get(id, "") == "gun_quiet"
	play_sound(BANG.get(id, "gun_pistol"), -4.0 if quiet else 3.0)
	_kick = KICK.get(id, 0.9)
	if _weapon == null:
		return
	if not quiet:
		_show_flash(1.5 if id in ["shotgun", "rifle"] else 1.0)
	if Weapons.THROWS_CASING.has(id):
		var wait: float = Weapons.THROWS_CASING[id]
		if wait > 0.0:
			await get_tree().create_timer(wait).timeout
			if not is_inside_tree() or _weapon == null:
				return
		_throw_casing(id)


func play_sound(sound: String, volume_db := 0.0) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = load("res://assets/audio/%s.wav" % sound)
	player.volume_db = volume_db
	player.pitch_scale = _rng.randf_range(0.96, 1.04)
	player.unit_size = 14.0
	player.max_distance = 90.0
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)


func _move_kick(delta: float) -> void:
	_flash_left -= delta
	if _flash and _flash_left <= 0.0:
		_flash.visible = false
		_fire.visible = false
	if _kick <= 0.0 or _weapon == null:
		return
	_kick = move_toward(_kick, 0.0, delta * (2.0 + _kick * 9.0))
	_weapon.position = _hold[0] + Vector3(0, 0.012, 0.055) * _kick
	_weapon.rotation_degrees = _hold[1] + Vector3(7.0, 0, 0) * _kick


## Where the barrel ends, in the weapon's own space.
func _muzzle() -> Vector3:
	var tip := Vector3(0, 0.015, 0)
	for part: MeshInstance3D in _weapon.find_children("*", "MeshInstance3D", true, false):
		var box := (_weapon.global_transform.affine_inverse() * part.global_transform) * part.get_aabb()
		tip.z = minf(tip.z, box.position.z)
	return tip


func _show_flash(size: float) -> void:
	if _flash == null:
		_flash = OmniLight3D.new()
		_flash.light_color = Color(1.0, 0.72, 0.38)
		_flash.omni_range = 11.0
		_flash.light_volumetric_fog_energy = 0.4
		_fire = MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.24, 0.24)
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		glow.billboard_keep_scale = true
		glow.albedo_color = Color(2.2, 1.5, 0.8)
		glow.albedo_texture = load("res://assets/textures/muzzle_flash.png")
		quad.material = glow
		_fire.mesh = quad
		_fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_flash)
		add_child(_fire)
	var tip := to_local(_weapon.to_global(_muzzle()))
	_flash.position = tip
	_fire.position = tip + Vector3(0, 0, -0.04)
	_fire.scale = Vector3.ONE * size * _rng.randf_range(0.85, 1.2)
	_flash.light_energy = 3.2 * size
	_flash.visible = true
	_fire.visible = true
	_flash_left = FLASH_TIME


func _throw_casing(id: String) -> void:
	var path := Weapons.ammo_model(Weapons.ammo_type(id), "case")
	if path.is_empty():
		return
	var casing := Casing.new()
	casing.add_child((load(path) as PackedScene).instantiate())
	casing.big = id == "shotgun"
	var side := get_parent_node_3d().global_basis
	casing.speed = side.x * _rng.randf_range(1.5, 2.3) + Vector3.UP * _rng.randf_range(1.3, 2.0) + side.z * _rng.randf_range(0.1, 0.6)
	inventory.player.get_parent().add_child(casing)
	casing.global_position = _weapon.to_global(Vector3(0.02, 0.03, 0.0))
