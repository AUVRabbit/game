extends Area2D

# ===== 掉落的材料 =====
# 玩家走过去自动拾取

@export var material_id: String = "wood_stick"
@export var count: int = 1
@export var rare: bool = false

func _ready():
    body_entered.connect(_on_body_entered)
    # 发光标识
    if rare:
        modulate = Color(1.0, 0.8, 0.2)
        z_index = 3
    else:
        modulate = Color(0.9, 0.9, 0.9)
        z_index = 2

func _on_body_entered(body: Node):
    if body.is_in_group("player"):
        var gm = get_tree().get_root().get_node("GameManager")
        gm.add_material(material_id, count)
        queue_free()
