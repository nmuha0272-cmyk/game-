class_name SkillCheck
extends Control
## The timing bar for long jobs (fixing the generator, developing photos). A needle runs along the
## bar: press Space while it's in the bright part and the job jumps ahead. Miss, and it slips:
## you lose a little work and make a noise that carries. The rules are in interactor.gd, this only draws.

const WIDE := 300.0
const HIGH := 16.0

var interactor: Interactor
var _flash := 0.0
var _flash_color := Color.WHITE


func setup(from: Interactor) -> void:
	interactor = from
	interactor.skill_checked.connect(_on_checked)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER)
	position += Vector2(-WIDE / 2.0, 120.0)


func _on_checked(good: bool) -> void:
	_flash = 1.0
	_flash_color = Color(0.45, 1.0, 0.5) if good else HudStyle.RED


func _process(delta: float) -> void:
	_flash = move_toward(_flash, 0.0, delta * 2.2)
	visible = interactor != null and (interactor.check_needle >= 0.0 or _flash > 0.0)
	if visible:
		queue_redraw()


func _draw() -> void:
	var box := Rect2(0, 0, WIDE, HIGH)
	draw_rect(box.grow(3), Color(0, 0, 0, 0.7))
	if interactor.check_needle >= 0.0:
		draw_rect(Rect2(interactor.check_from * WIDE, 0, Interactor.CHECK_WIDTH * WIDE, HIGH), Color(0.93, 0.9, 0.8))
		draw_rect(Rect2(interactor.check_needle * WIDE - 2.0, -6, 4, HIGH + 12), HudStyle.RED)
		draw_string(HudStyle.HEAD, Vector2(0, HIGH + 32), "SPACE", HORIZONTAL_ALIGNMENT_CENTER, WIDE, 20, Color(0.95, 0.93, 0.85))
	if _flash > 0.0:
		draw_rect(box, Color(_flash_color, _flash * 0.8))
