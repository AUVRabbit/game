extends Area2D

# ===== 精简安全圈 =====
# 只保留：金色外光环（1 条 Line2D）+ 圈内淡淡光晕（1 个 ColorRect）
# 砍掉：内层光环、能量网格（几十+节点）、每帧脉动循环更新

signal shield_disappeared(reason: String)

@export var radius: float = 180.0
@export var duration: float = 180.0

var timer: float = 0.0
var is_active: bool = true
var is_disappeared: bool = false
var center: Vector2 = Vector2.ZERO

# 视觉：只有 2 层
var ring: Line2D
var inside_fill: ColorRect

const COLOR_RING := Color(1.0, 0.85, 0.2, 1.0)
const COLOR_RING_WARN := Color(1.0, 0.25, 0.25, 1.0)
const COLOR_FILL := Color(1.0, 0.82, 0.2, 0.06)

func _ready():
    center = position
    timer = duration
    add_to_group("shield")
    build_visuals()

func setup(c: Vector2, r: float, dur: float = 180.0):
    center = c
    radius = r
    duration = dur
    timer = dur
    position = c
    _rebuild_geometry()

# WorldManager 调这个，内部走自己的 _process
func update(delta):
    # 自己 _process 已经在跑了，这里什么都不用做
    # 保留接口兼容 WorldManager.gd:53
    pass

func _rebuild_geometry():
    var pts: Array = []
    for i in range(65):
        var a = (TAU * i) / 64
        pts.append(Vector2(cos(a), sin(a)) * radius)
    ring.points = pts
    inside_fill.offset_left = -radius
    inside_fill.offset_top = -radius
    inside_fill.offset_right = radius
    inside_fill.offset_bottom = radius

func build_visuals():
    # 唯一的光环
    ring = Line2D.new()
    var pts: Array = []
    for i in range(65):
        var a = (TAU * i) / 64
        pts.append(Vector2(cos(a), sin(a)) * radius)
    ring.points = pts
    ring.default_color = COLOR_RING
    ring.width = 5.0
    ring.z_index = 10
    add_child(ring)
    
    # 圈内淡淡光晕（半透明，增加空间感）
    inside_fill = ColorRect.new()
    inside_fill.color = COLOR_FILL
    inside_fill.offset_left = -radius
    inside_fill.offset_top = -radius
    inside_fill.offset_right = radius
    inside_fill.offset_bottom = radius
    inside_fill.z_index = 1
    add_child(inside_fill)

func _process(delta):
    if not is_active:
        return
    timer -= delta
    
    # 状态切换（不做每帧脉动循环，省 CPU）
    if timer <= 30.0:
        if ring.default_color != COLOR_RING_WARN:
            ring.default_color = COLOR_RING_WARN
            inside_fill.color = Color(1.0, 0.3, 0.2, 0.05)
            # 警告时才轻微脉动
            _start_warn_pulse()
    
    if timer <= 0:
        disappear("timer")

func _start_warn_pulse():
    # 轻量警告闪烁：只变透明度，不变颜色（避免每帧重建 Line2D）
    var t := create_tween()
    t.set_loops()
    t.tween_property(ring, "modulate:a", 0.3, 0.4).as_ease()
    t.tween_property(ring, "modulate:a", 1.0, 0.4).as_ease()

func is_point_inside(point: Vector2) -> bool:
    return point.distance_to(center) <= radius

func on_player_exit():
    disappear("crossed")

func disappear(reason: String):
    if not is_active:
        return
    is_active = false
    is_disappeared = true
    shield_disappeared.emit(reason)
    # 直接隐藏视觉（不用淡出动画，简洁）
    if ring: ring.visible = false
    if inside_fill: inside_fill.visible = false
