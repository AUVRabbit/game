extends Node2D

# ===== 精简视野雾（v2 修复） =====
# 问题：之前用 draw_circle 透明色"挖空"遮罩，但 _draw() 没有 blend 模式，无效
# 修法：draw_polygon 画一个**环形**（外圈大、内圈挖空），天然只有视野圆外是黑

const VIEW_RADIUS := 220.0
const FOG_COLOR := Color(0.05, 0.06, 0.08, 0.92)
const EXPLORE_SAMPLE := 20.0
const OUTER := 2500.0      # 外半径（足够覆盖整个相机）
const RING_SEG := 96       # 环形多边形精度

var player: Node2D = null
var explored_cells: Dictionary = {}
var _last_sample: Vector2 = Vector2.ZERO

func setup(p: Node2D):
    player = p
    var cx: int = int(player.global_position.x / 40.0)
    var cy: int = int(player.global_position.y / 40.0)
    var r: int = int(VIEW_RADIUS / 40.0)
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            if dx*dx + dy*dy <= r*r:
                explored_cells[str(cx + dx) + "," + str(cy + dy)] = 1
    _last_sample = player.global_position

func is_in_view(target: Node2D) -> bool:
    if not player or not is_instance_valid(target):
        return false
    return player.global_position.distance_to(target.global_position) <= VIEW_RADIUS

func _process(_delta: float):
    if not player:
        return
    # 让 _draw() 重绘
    queue_redraw()

func _draw():
    if not player:
        return
    var center := player.global_position

    # === 1. 环形遮罩（外圈OUTER → 内圈VIEW_RADIUS，中间黑） ===
    # 做法：外圈 0→TAU 逆时针 + 内圈 TAU→0 顺时针 → 形成环
    var pts: PackedVector2Array = PackedVector2Array()
    # 外圈（OUTER）
    for i in range(RING_SEG + 1):
        var a := (TAU * float(i)) / float(RING_SEG)
        pts.append(center + Vector2(cos(a), sin(a)) * OUTER)
    # 内圈（VIEW_RADIUS，反向绕）
    for i in range(RING_SEG + 1):
        var a := TAU - (TAU * float(i)) / float(RING_SEG)  # 反向
        pts.append(center + Vector2(cos(a), sin(a)) * VIEW_RADIUS)
    draw_colored_polygon(pts, FOG_COLOR)

    # === 2. 已探索痕迹（灰色半透明格子） ===
    var px: float = center.x
    var py: float = center.y
    for key in explored_cells.keys():
        var parts = key.split(",")
        var cx: int = int(parts[0])
        var cy: int = int(parts[1])
        var pos: Vector2 = Vector2(cx * 40.0, cy * 40.0)
        # 视野内的格子不画灰（保持地面可见）
        var cc := pos + Vector2(20, 20)
        if cc.distance_to(center) <= VIEW_RADIUS:
            continue
        # 只画相机附近（性能）
        if pos.x < px - 800 or pos.x > px + 800:
            continue
        if pos.y < py - 600 or pos.y > py + 600:
            continue
        draw_rect(Rect2(pos, Vector2(40, 40)), Color(0.18, 0.2, 0.22, 0.5), true)

    # === 3. 视野边界高光（一圈淡淡的金边，提示玩家视野范围） ===
    draw_arc(center, VIEW_RADIUS, 0.0, TAU, 48, Color(1.0, 0.85, 0.2, 0.25), 2.0, true)
