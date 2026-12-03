extends Area2D

# ===== 安全圈 =====
# 固定位置固定大小，倒计时消失或玩家跨出立即消失

signal shield_disappeared(reason: String)  # "timer" 或 "player_exit"

@export var radius: float = 180.0
@export var duration: float = 180.0  # 秒，和 GameManager 一致

var timer: float = 0.0
var is_active: bool = true
var is_player_inside: bool = true
var center: Vector2 = Vector2.ZERO

# 视觉
@onready var ring_mesh: Line2D = $Ring
@onready var warning_ring: Line2D = $WarningRing
@onready var inside_color: Color = Color(1.0, 0.85, 0.3, 0.15)
@onready var ring_color: Color = Color(1.0, 0.85, 0.3, 0.8)
@onready var warning_color: Color = Color(1.0, 0.2, 0.2, 0.6)
@onready var inside_area: Node2D = $InsideArea

func _ready():
    center = position
    timer = duration
    setup_ring()

func setup_ring():
    # 画金色光环
    ring_mesh.points.clear()
    var segments = 48
    for i in range(segments + 1):
        var angle = (TAU * i) / segments
        ring_mesh.points.append(Vector2(cos(angle), sin(angle)) * radius)
    ring_mesh.default_color = ring_color
    ring_mesh.width = 3.0
    ring_mesh.z_index = 10
    
    # 警告环
    warning_ring.points = ring_mesh.points.duplicate()
    warning_ring.default_color = warning_color
    warning_ring.width = 5.0
    warning_ring.visible = false
    warning_ring.z_index = 11

func _process(delta):
    if not is_active:
        return
    
    timer -= delta
    
    # 最后 30 秒警告
    if timer <= 30.0 and timer > 0:
        warning_ring.visible = true
        warning_ring.modulate.a = 0.4 + 0.4 * sin(timer * 10.0)
    
    if timer <= 0:
        disappear("timer")

func is_point_inside(point: Vector2) -> bool:
    return point.distance_to(center) <= radius

func disappear(reason: String):
    if not is_active:
        return
    is_active = false
    shield_disappeared.emit(reason)
    queue_free()
