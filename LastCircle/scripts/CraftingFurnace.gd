extends Area2D

# ===== 炼金炉 =====
# 玩家走近按 E 打开炼金界面
# 视觉：橙色方块 + 燃烧动画 + 脉动光晕

signal furnace_interacted(player)

var is_open: bool = false
var nearby_player: Node = null
var phase: float = 0.0

# 视觉组件
var base_block: ColorRect
var flame_1: ColorRect
var flame_2: ColorRect
var glow_ring: Line2D
var glow_pulse: float = 0.0

func _ready():
    body_entered.connect(_on_body_entered)
    body_exited.connect(_on_body_exited)
    build_visuals()

func build_visuals():
    # 炉身（橙色方块）
    base_block = ColorRect.new()
    base_block.size = Vector2(44, 44)
    base_block.color = Color(1.0, 0.45, 0.1, 1.0)
    base_block.position = Vector2(-22, -22)
    base_block.z_index = 2
    add_child(base_block)
    
    # 炉身内圈（更亮）
    var inner = ColorRect.new()
    inner.size = Vector2(32, 32)
    inner.color = Color(1.0, 0.65, 0.25, 1.0)
    inner.position = Vector2(-16, -16)
    inner.z_index = 3
    add_child(inner)
    
    # 核心（白光点）
    var core = ColorRect.new()
    core.size = Vector2(10, 10)
    core.color = Color(1.0, 1.0, 0.7, 1.0)
    core.position = Vector2(-5, -5)
    core.z_index = 4
    add_child(core)
    
    # 火焰 1（小）
    flame_1 = ColorRect.new()
    flame_1.size = Vector2(8, 14)
    flame_1.color = Color(1.0, 0.9, 0.2, 0.9)
    flame_1.position = Vector2(-4, -30)
    flame_1.z_index = 5
    add_child(flame_1)
    
    # 火焰 2（大，稍微偏移）
    flame_2 = ColorRect.new()
    flame_2.size = Vector2(10, 18)
    flame_2.color = Color(1.0, 0.5, 0.1, 0.9)
    flame_2.position = Vector2(-2, -34)
    flame_2.z_index = 5
    add_child(flame_2)
    
    # 外部光晕（Line2D 圆，脉动）
    glow_ring = Line2D.new()
    glow_ring.default_color = Color(1.0, 0.6, 0.1, 0.4)
    glow_ring.width = 6.0
    glow_ring.z_index = 1
    var segs = 32
    for i in range(segs + 1):
        var a = (TAU * i) / segs
        glow_ring.points.append(Vector2(cos(a), sin(a)) * 40)
    add_child(glow_ring)
    
    # 交互提示文字（只有玩家走近时才显示，用节点方式）

func _process(delta):
    phase += delta
    glow_pulse += delta
    
    # 火焰高度动画
    var h1 = 12 + 6 * abs(sin(phase * 8.0))
    flame_1.size.y = h1
    flame_1.modulate.a = 0.7 + 0.3 * sin(phase * 10.0)
    
    var h2 = 16 + 8 * abs(sin(phase * 6.0 + 0.5))
    flame_2.size.y = h2
    flame_2.modulate.a = 0.6 + 0.4 * sin(phase * 8.0 + 1.0)
    
    # 光晕脉动
    var g = 0.3 + 0.3 * sin(glow_pulse * 2.0)
    glow_ring.default_color = Color(1.0, 0.6, 0.1, g)
    
    # 玩家走近时，光晕变大
    if nearby_player:
        glow_ring.scale = Vector2(1.15, 1.15)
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
