extends Node2D

# ===== 精简视野雾 =====
# 只做一件事：圈外黑暗遮罩 + 已探索灰痕迹
# 砍掉：10 层 arc 内发光、四层大矩形边界判断、多余的金色描边

const VIEW_RADIUS := 220.0
const FOG_COLOR := Color(0.05, 0.06, 0.08, 0.92)
const EXPLORE_SAMPLE := 20.0

var player: Node2D = null
var explored_cells: Dictionary = {}
var _last_sample: Vector2 = Vector2.ZERO

func setup(p: Node2D):
    player = p
    # 初始标记玩家周围为已探索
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
    if player.global_position.distance_to(_last_sample) >= EXPLORE_SAMPLE:
        var cx: int = int(player.global_position.x / 40.0)
        var cy: int = int(player.global_position.y / 40.0)
        var r: int = int(VIEW_RADIUS / 40.0)
        for dy in range(-r, r + 1):
            for dx in range(-r, r + 1):
                if dx*dx + dy*dy <= r*r:
                    explored_cells[str(cx + dx) + "," + str(cy + dy)] = 1
        _last_sample = player.global_position

func _draw():
    if not player:
        return
    var px: float = player.global_position.x
    var py: float = player.global_position.y

    # 1. 已探索区域（灰色半透明格子）—— 视觉痕迹，让玩家知道来过哪
    for key in explored_cells.keys():
        var parts = key.split(",")
        var cx: int = int(parts[0])
        var cy: int = int(parts[1])
        var pos: Vector2 = Vector2(cx * 40.0, cy * 40.0)
        var center: Vector2 = pos + Vector2(20, 20)
        if center.distance_to(player.global_position) <= VIEW_RADIUS:
            continue  # 当前视野内不画灰
        # 只画相机视野内的格子（性能）
        if pos.x < px - 600 or pos.x > px + 600:
            continue
        if pos.y < py - 500 or pos.y > py + 500:
            continue
        draw_rect(Rect2(pos, Vector2(40, 40)), Color(0.12, 0.14, 0.17, 0.45), true)

    # 2. 黑暗遮罩（只用一个大正方形 + 视野圆挖空）
    var big: float = 4000.0
    # 先画全黑覆盖
    draw_rect(Rect2(Vector2(px - big, py - big), Vector2(big * 2, big * 2)), FOG_COLOR)
    # 用 blend 模式挖空视野圆（只画圆内的"反遮罩"透明色）
    draw_circle(player.global_position, VIEW_RADIUS + 20.0, Color(0, 0, 0, 0), false, 1.0, true)
