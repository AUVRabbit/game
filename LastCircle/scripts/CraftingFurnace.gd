extends Area2D

# ===== 炼金炉（AI 立绘版）=====
# 玩家走近按 E 打开炼金界面

signal furnace_interacted(player)

var is_open: bool = false
var nearby_player: Node = null
var phase: float = 0.0

# 视觉组件
var sprite: Sprite2D
var glow_ring: Line2D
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
        sprite.texture.filter = CanvasItem.TEXTURE_FILTER_NEAREST
    sprite.z_index = 3
    add_child(sprite)

    # 外部光晕（脉动，AI 立绘自带火焰光晕 → 额外加互动提示）
    glow_ring = Line2D.new()
    glow_ring.default_color = Color(0.3, 0.8, 1.0, 0.5)
    glow_ring.width = 3.0
    glow_ring.z_index = 1
    var segs: int = 32
    for i in range(segs + 1):
        var a: float = (TAU * float(i)) / float(segs)
        glow_ring.points.append(Vector2(cos(a), sin(a)) * 50.0)
    add_child(glow_ring)

func _process(delta):
    phase += delta
    glow_pulse += delta

    # 光晕脉动（蓝色调，和炼金炉立绘的蓝火焰一致）
    var g: float = 0.2 + 0.4 * sin(glow_pulse * 2.5)
    glow_ring.default_color = Color(0.3, 0.8, 1.0, g)

    # 玩家走近时，光晕变大 + 亮度增加
    if nearby_player:
        glow_ring.scale = Vector2(1.25, 1.25)
        glow_ring.default_color = Color(0.3, 0.9, 1.0, g * 1.5)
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
