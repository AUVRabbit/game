extends Node2D

# ===== 视野雾系统 =====
# 玩家视野半径内完全可见；半径外黑色遮罩
# 已探索但不在当前视野：灰色轮廓（玩家可以看到"这里来过"）

const VIEW_RADIUS := 260.0
const FOG_DARKNESS := Color(0.02, 0.03, 0.05, 1.0)
const SAMPLE_INTERVAL := 15.0

var player: Node2D = null
var explored_cells: Dictionary = {}   # "x,y" -> timestamp (millis)
var _last_sample_pos: Vector2 = Vector2.ZERO

func _ready():
    pass  # setup() 会调用

func setup(p: Node2D):
    player = p
    _mark_explored(player.global_position)
    _last_sample_pos = player.global_position

func _process(_delta: float):
    if not player:
        return
    if player.global_position.distance_to(_last_sample_pos) >= SAMPLE_INTERVAL:
        _mark_explored(player.global_position)
        _last_sample_pos = player.global_position

func _mark_explored(world_pos: Vector2):
    var cell_x: int = int(world_pos.x / 40.0)
    var cell_y: int = int(world_pos.y / 40.0)
    var radius_cells: int = int(VIEW_RADIUS / 40.0)
    for dy in range(-radius_cells, radius_cells + 1):
        for dx in range(-radius_cells, radius_cells + 1):
            if dx*dx + dy*dy <= radius_cells*radius_cells:
                explored_cells[str(cell_x + dx) + "," + str(cell_y + dy)] = Time.get_ticks_msec()

func is_in_view(target: Node2D) -> bool:
    if not player or not is_instance_valid(target):
        return false
    return player.global_position.distance_to(target.global_position) <= VIEW_RADIUS

func is_explored(world_pos: Vector2) -> bool:
    var cell_x: int = int(world_pos.x / 40.0)
    var cell_y: int = int(world_pos.y / 40.0)
    return explored_cells.has(str(cell_x) + "," + str(cell_y))

func clear_explored():
    explored_cells.clear()

func _draw():
    if not player:
        return
    var px: float = player.global_position.x
    var py: float = player.global_position.y
    var big: float = 5000.0

    # 1. 先画已探索区域（半透明灰） —— 不在当前视野内的 cell
    for key in explored_cells.keys():
        var parts: PackedStringArray = key.split(",")
        var cx: int = int(parts[0])
        var cy: int = int(parts[1])
        var pos: Vector2 = Vector2(cx * 40.0, cy * 40.0)
        var center: Vector2 = pos + Vector2(20, 20)
        # 超出视野的 cell 才画灰
        if center.distance_to(player.global_position) > VIEW_RADIUS:
            if pos.x + 40 < px - 500 or pos.x > px + 500:
                continue
            if pos.y + 40 < py - 400 or pos.y > py + 400:
                continue
            draw_rect(Rect2(pos, Vector2(40, 40)), Color(0.15, 0.17, 0.2, 0.55), true)

    # 2. 画黑暗遮罩（四个大矩形围绕视野圆）
    draw_rect(Rect2(Vector2(px - big, py - big), Vector2(big * 2, big - VIEW_RADIUS)), FOG_DARKNESS)
    draw_rect(Rect2(Vector2(px - big, py + VIEW_RADIUS), Vector2(big * 2, big * 2)), FOG_DARKNESS)
    draw_rect(Rect2(Vector2(px - big, py - VIEW_RADIUS), Vector2(big, VIEW_RADIUS * 2)), FOG_DARKNESS)
    draw_rect(Rect2(Vector2(px + VIEW_RADIUS, py - VIEW_RADIUS), Vector2(big * 2, VIEW_RADIUS * 2)), FOG_DARKNESS)

    # 3. 视野边缘柔和阴影（内发光，营造光圈感）
    var steps: int = 10
    for i in range(steps):
        var r: float = VIEW_RADIUS - 4.0 - float(i) * 3.0
        var a: float = 0.04 - float(i) * 0.003
        if a > 0:
            draw_arc(player.global_position, r, 0.0, TAU, 64,
                     Color(0.15, 0.18, 0.22, a), 7.0 - float(i) * 0.5, true)

    # 4. 视野圆边缘金色描边（提示）
    draw_arc(player.global_position, VIEW_RADIUS + 2.0, 0.0, TAU, 64,
             Color(0.95, 0.85, 0.3, 0.3), 1.5, true)
