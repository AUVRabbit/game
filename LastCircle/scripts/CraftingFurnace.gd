extends Area2D

# ===== 炼金炉 =====
# 玩家走近按 E 打开炼金界面

signal furnace_interacted(player)

@onready var visual: ColorRect = $Visual
var is_open: bool = false

func _ready():
    body_entered.connect(_on_body_entered)
    body_exited.connect(_on_body_exited)

var nearby_player: Node = null

func _on_body_entered(body: Node):
    if body.is_in_group("player"):
        nearby_player = body

func _on_body_exited(body: Node):
    if body.is_in_group("player"):
        nearby_player = null

func _process(delta):
    if nearby_player and Input.is_action_just_pressed("interact"):
        open_furnace()

func on_interact(player: Node):
    open_furnace()

func open_furnace():
    furnace_interacted.emit(self)
