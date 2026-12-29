extends Decal
## A stain that uses a better picture when it's there. The picture may not be in the
## public project (see .gitignore); then the drawn one stays.

@export var picture := ""


func _ready() -> void:
	if not ResourceLoader.exists(picture + ".png"):
		return
	texture_albedo = load(picture + ".png")
	if ResourceLoader.exists(picture + "_orm.png"):
		texture_orm = load(picture + "_orm.png")
