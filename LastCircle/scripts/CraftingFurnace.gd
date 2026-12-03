extends Area2D

# ===== 炼金炉（AI 立绘版）=====
# 玩家走近按 E 打开炼金界面

signal furnace_interacted(player)

var is_open: bool = false
var nearby_player: Node = null
var phase: float = 0.0

# 视觉组件
var sprite: Sprite2D
var glow_ring: Node2D
var glow_pulse: float = 0.0

func _ready():
    body_entered.connect(_on_body_entered)
    body_exited.connect(_on_body_exited)
    build_visuals()

func build_visuals():
    # AI 生成的炼金炉立绘
    sprite = Sprite2D.new()
    var tex := load("res://assets/sprites/crafting_furnace.png")
    if tex:
        sprite.texture = tex
        sprite.scale = Vector2(0.18, 0.18)
        sprite.centered = true
    sprite.z_index = 3
    add_child(sprite)

    # 外部光晕（脉动光圈）
    glow_ring = Node2D.new()
    glow_ring.z_index = 1
    add_child(glow_ring)
    # 用 SubViewport 或简单 ColorRect 做光晕
    var halo := ColorRect.new()
    halo.size = Vector2(100, 100)
    halo.color = Color(0.3, 0.8, 1.0, 0.15)
    halo.position = Vector2(-50, -50)
    glow_ring.add_child(halo)

func _process(delta):
    phase += delta
    glow_pulse += delta
    if not glow_ring or glow_ring.get_child_count() == 0:
        return
    var halo: ColorRect = glow_ring.get_child(0) as ColorRect
    if not halo:
        return
    var g: float = 0.1 + 0.2 * sin(glow_pulse * 2.5)
    halo.color = Color(0.3, 0.8, 1.0, g)
    if nearby_player:
        glow_ring.scale = Vector2(1.2, 1.2)
    else:
        glow_ring.scale = Vector2(1.0, 1.0)

func _on_body_entered(body: Node):
    if body.is_in_group("player"):
        nearby_player = body

func _on_body_exited(body: Node):
    if body.is_in_group("player"):
        nearby_player = null

func on_interact(player: Node):
    open_furnace()

func open_furnace():
    furnace_interacted.emit(self)
