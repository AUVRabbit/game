extends Area2D

# ===== 安全圈 =====
# 固定位置固定大小，倒计时消失或玩家跨出立即消失
# 视觉：双层光环 + 圈内渐变发光 + 脉动 + 能量网格

signal shield_disappeared(reason: String)

@export var radius: float = 180.0
@export var duration: float = 180.0

var timer: float = 0.0
var is_active: bool = true
var is_disappeared: bool = false
var center: Vector2 = Vector2.ZERO
var pulse_phase: float = 0.0

# 视觉组件（动态创建，避免 .tscn 节点管理）
var outer_ring: Line2D
var inner_ring: Line2D
var glow_ring: Line2D
var inside_fill: ColorRect
var grid_container: Node2D
var warning_ring: Line2D

# 颜色主题
const COLOR_NORMAL_RING := Color(1.0, 0.85, 0.2, 1.0)
const COLOR_NORMAL_GLOW := Color(1.0, 0.75, 0.1, 0.25)
const COLOR_FILL := Color(1.0, 0.82, 0.2, 0.08)
const COLOR_WARN_RING := Color(1.0, 0.25, 0.25, 1.0)
const COLOR_WARN_GLOW := Color(1.0, 0.15, 0.1, 0.35)

func _ready():
    center = position
    timer = duration
    add_to_group("shield")
    build_visuals()

func setup(c: Vector2, r: float, dur: float = 180.0):
    """外部初始化（WorldManager 调用）"""
    center = c
    radius = r
    duration = dur
    timer = dur
    position = c
    if not inside_fill:
        # 如果已经 build 过，只更新几何
        _update_geometry()

func _update_geometry():
    """重建环形几何（setup 调用）"""
    var segs = 64
    var outer_pts: Array = []
    var inner_pts: Array = []
    for i in range(segs + 1):
        var a = (TAU * i) / segs
        outer_pts.append(Vector2(cos(a), sin(a)) * radius)
        inner_pts.append(Vector2(cos(a), sin(a)) * (radius - 6))
    if glow_ring: glow_ring.points = outer_pts
    if outer_ring: outer_ring.points = outer_pts
    if inner_ring: inner_ring.points = inner_pts
    if warning_ring: warning_ring.points = outer_pts
    if inside_fill:
        inside_fill.offset_left = -radius
        inside_fill.offset_top = -radius
        inside_fill.offset_right = radius
        inside_fill.offset_bottom = radius
    # 重建网格
    if grid_container:
        for child in grid_container.get_children():
            child.queue_free()
        var step: float = 40.0
        var r2: float = radius * radius
        for x in range(-int(radius), int(radius) + 1, int(step)):
            for y in range(-int(radius), int(radius) + 1, int(step)):
                if float(x*x + y*y) <= r2:
                    var dot = ColorRect.new()
                    dot.size = Vector2(4, 4)
                    dot.color = Color(1.0, 0.85, 0.2, 0.35)
                    dot.position = Vector2(float(x) - 2, float(y) - 2)
                    dot.z_index = 0
                    grid_container.add_child(dot)

func build_visuals():
    # 双层光环：外层发光 + 内层实色
    var segs = 64
    var outer_pts: Array = []
    var inner_pts: Array = []
    for i in range(segs + 1):
        var a = (TAU * i) / segs
        outer_pts.append(Vector2(cos(a), sin(a)) * radius)
        inner_pts.append(Vector2(cos(a), sin(a)) * (radius - 6))
    
    # 外层（发光，更粗，半透明）
    glow_ring = Line2D.new()
    glow_ring.points = outer_pts
    glow_ring.default_color = COLOR_NORMAL_GLOW
    glow_ring.width = 16.0
    glow_ring.z_index = 9
    add_child(glow_ring)
    
    # 中层（实色光环）
    outer_ring = Line2D.new()
    outer_ring.points = outer_pts
    outer_ring.default_color = COLOR_NORMAL_RING
    outer_ring.width = 4.0
    outer_ring.z_index = 10
    add_child(outer_ring)
    
    # 内层（精致小圈，增加层次）
    inner_ring = Line2D.new()
    inner_ring.points = inner_pts
    inner_ring.default_color = COLOR_NORMAL_RING
    inner_ring.width = 1.5
    inner_ring.z_index = 10
    add_child(inner_ring)
    
    # 圈内渐变填充（用 ColorRect + mask 模拟圆形发光）
    inside_fill = ColorRect.new()
    inside_fill.color = COLOR_FILL
    inside_fill.offset_left = -radius
    inside_fill.offset_top = -radius
    inside_fill.offset_right = radius
    inside_fill.offset_bottom = radius
    inside_fill.z_index = 0
    add_child(inside_fill)
    
    # 能量网格点（圈内散布的发光小点）
    grid_container = Node2D.new()
    grid_container.z_index = 5
    add_child(grid_container)
    var step = 40.0
    var r2 = radius * radius
    for x in range(-int(radius), int(radius) + 1, int(step)):
        for y in range(-int(radius), int(radius) + 1, int(step)):
            if float(x*x + y*y) <= r2:
                var dot = ColorRect.new()
                dot.size = Vector2(4, 4)
                dot.color = Color(1.0, 0.85, 0.2, 0.35)
                dot.position = Vector2(x - 2, y - 2)
                dot.z_index = 0
                grid_container.add_child(dot)
    
    # 警告环（最后 30 秒显示）
    warning_ring = Line2D.new()
    warning_ring.points = outer_pts
    warning_ring.default_color = COLOR_WARN_RING
    warning_ring.width = 8.0
    warning_ring.z_index = 12
    warning_ring.visible = false
    add_child(warning_ring)

func _process(delta):
    if not is_active:
        return
    
    timer -= delta
    pulse_phase += delta
    
    # 脉动效果
    var pulse = 0.85 + 0.15 * sin(pulse_phase * 2.5)
    
    if timer > 30.0:
        # 正常状态：金色脉动
        outer_ring.default_color = COLOR_NORMAL_RING
        glow_ring.default_color = Color(COLOR_NORMAL_GLOW.r, COLOR_NORMAL_GLOW.g, COLOR_NORMAL_GLOW.b, COLOR_NORMAL_GLOW.a * pulse)
        outer_ring.default_color = Color(COLOR_NORMAL_RING.r, COLOR_NORMAL_RING.g, COLOR_NORMAL_RING.b, 1.0 * pulse)
        warning_ring.visible = false
        inside_fill.color = Color(COLOR_FILL.r, COLOR_FILL.g, COLOR_FILL.b, COLOR_FILL.a * pulse)
    else:
        # 警告状态：红色闪烁
        var warn_a = 0.5 + 0.5 * sin(pulse_phase * 12.0)
        outer_ring.default_color = Color(COLOR_WARN_RING.r, COLOR_WARN_RING.g, COLOR_WARN_RING.b, warn_a)
        glow_ring.default_color = Color(COLOR_WARN_GLOW.r, COLOR_WARN_GLOW.g, COLOR_WARN_GLOW.b, warn_a * 0.6)
        warning_ring.visible = true
        warning_ring.modulate.a = warn_a
        inside_fill.color = Color(1.0, 0.3, 0.2, 0.06 * pulse)
    
    # 网格点也微微闪烁
    var idx = 0
    for child in grid_container.get_children():
        child.modulate.a = 0.6 + 0.4 * sin(pulse_phase * 2.0 + idx * 0.5)
        idx += 1
    
    if timer <= 0:
        disappear("timer")

func is_point_inside(point: Vector2) -> bool:
    return point.distance_to(center) <= radius

func on_player_exit():
    """玩家跨出圈立即消失"""
    disappear("crossed")

func disappear(reason: String):
    if not is_active:
        return
    is_active = false
    is_disappeared = true
    shield_disappeared.emit(reason)
    # 视觉淡出
    if outer_ring: outer_ring.modulate = Color(1,1,1,0)
    if glow_ring: glow_ring.modulate = Color(1,1,1,0)
    if inner_ring: inner_ring.modulate = Color(1,1,1,0)
    if inside_fill: inside_fill.modulate = Color(1,1,1,0)
    if grid_container: grid_container.modulate = Color(1,1,1,0)
    if warning_ring: warning_ring.modulate = Color(1,1,1,0)
    # 不立即 queue_free，让 WorldManager 还能读到状态
