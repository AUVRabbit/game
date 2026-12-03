extends Node2D

# ===== 世界管理：安全圈 / 敌人生成 / 材料刷新 / 视野雾 / 变异 =====

@onready var player = $Player
@onready var shield = $Shield
@onready var fog = $FogOfWar

const SPAWN_RADIUS_OUTER := 360.0
const SPAWN_RADIUS_INNER := 180.0
const ENEMY_SPAWN_INTERVAL := 4.0
const MATERIAL_SPAWN_INTERVAL := 3.5

var shield_center := Vector2(480, 300)
var shield_radius := 160.0
var timer_elapsed: float = 0.0
var last_enemy_spawn: float = 0.0
var last_material_spawn: float = 0.0
var shield_crossed: bool = false
var survive_timer: float = 0.0
var fog_node: Node = null

func _ready():
    shield.setup(shield_center, shield_radius)
    fog_node = fog
    fog_node.setup(player)

    _spawn_initial_content()
    _spawn_initial_enemies()
    _spawn_initial_materials()

# ===== 初始化 =====
func _spawn_initial_content():
    spawn_furnace()

func _spawn_initial_enemies():
    for _i in range(5):
        spawn_enemy_at_random()

func _spawn_initial_materials():
    for _i in range(6):
        spawn_material_at(random_point_inside_shield(), false)
    # 圈外稀有宝箱
    for _i in range(2):
        spawn_material_at(random_point_outside_shield_close(), true)

# ===== 每帧 =====
func _process(delta):
    if GameManager.current_state != GameManager.State.PLAYING:
        return

    timer_elapsed += delta
    shield.update(delta)
    _update_enemy_view_visibility()

    if shield_crossed and shield.is_disappeared:
        survive_timer += delta
        if survive_timer >= 30.0:
            GameManager.victory()
            return

    # 自动刷新敌人（圈外）
    if timer_elapsed - last_enemy_spawn >= ENEMY_SPAWN_INTERVAL and _count_enemies() < 14:
        spawn_enemy_at_random()
        # 一定概率变异（越早变异概率越低，越晚越高）
        if shield.is_disappeared:
            _maybe_mutate_new_spawn()
        last_enemy_spawn = timer_elapsed

    # 自动刷新圈内材料
    if not shield.is_disappeared and timer_elapsed - last_material_spawn >= MATERIAL_SPAWN_INTERVAL:
        spawn_material_at(random_point_inside_shield(), false)
        last_material_spawn = timer_elapsed

    # 玩家跨出圈 → 圈立即消失
    if not shield_crossed and shield.is_active:
        if player.position.distance_to(shield.center) > shield.radius - 2:
            shield.on_player_exit()
            shield_crossed = true
            survive_timer = 0.0

func _count_enemies() -> int:
    return get_tree().get_nodes_in_group("enemy").size()

# ===== 视野同步 =====
func _update_enemy_view_visibility():
    """每帧更新所有敌人的 in_view 标志"""
    var enemies := get_tree().get_nodes_in_group("enemy")
    for e in enemies:
        if fog_node and fog_node.has_method("is_in_view"):
            e.in_view = fog_node.is_in_view(e)

# ===== 变异生成 =====
func _maybe_mutate_new_spawn():
    """圈消失后刷新的敌人有概率变异（随时间递增）"""
    var seconds_after_shield_gone := survive_timer
    # 基础概率 15% + 每秒 +2%，最高 70%
    var prob := clampf(0.15 + seconds_after_shield_gone * 0.02, 0.15, 0.70)
    if randf() < prob:
        var enemies := get_tree().get_nodes_in_group("enemy")
        if enemies.size() > 0:
            var e: Node = enemies[randi() % enemies.size()]
            e.mutate_level = 1
            e.can_mutate = true
            e.is_mutated = true
            e.mutate_seed = randi()
            e._rebuild_sprite_with_mutate()
            e.max_hp += 15
            e.hp = e.max_hp
            e.contact_damage += 3

# ===== 随机点 =====
func random_point_inside_shield() -> Vector2:
    var angle: float = randf_range(0.0, TAU)
    var r: float = sqrt(randf()) * (shield.radius - 20.0)
    return shield.center + Vector2(cos(angle), sin(angle)) * r

func random_point_outside_shield() -> Vector2:
    var angle: float = randf_range(0.0, TAU)
    var r: float = randf_range(shield.radius + 30.0, shield.radius + SPAWN_RADIUS_OUTER - 60.0)
    return shield.center + Vector2(cos(angle), sin(angle)) * r

func random_point_outside_shield_close() -> Vector2:
    var angle: float = randf_range(0.0, TAU)
    var r: float = randf_range(shield.radius + 15.0, shield.radius + 60.0)
    return shield.center + Vector2(cos(angle), sin(angle)) * r

# ===== 生成实体 =====
func spawn_furnace():
    var furnace_script = preload("res://scripts/CraftingFurnace.gd")
    var furnace := Area2D.new()
    furnace.set_script(furnace_script)
    furnace.name = "CraftingFurnace"
    furnace.position = shield.center + Vector2(60, 0)
    add_child(furnace)

func spawn_material_at(pos: Vector2, is_rare: bool):
    var material_script = preload("res://scripts/MaterialPickup.gd")
    var m := Area2D.new()
    m.set_script(material_script)
    m.position = pos
    m.set_meta("is_rare", is_rare)
    add_child(m)

func spawn_enemy_at_random():
    var types: Array = ["spider", "slime", "turret", "raider", "spider", "slime", "spider", "slime"]
    var type: String = types[randi() % types.size()]
    spawn_enemy(type, random_point_outside_shield())

func spawn_enemy(type: String, pos: Vector2):
    var enemy_script = preload("res://scripts/Enemy.gd")
    var e = CharacterBody2D.new()
    e.set_script(enemy_script)
    e.enemy_type = type
    e.position = pos
    add_child(e)
    # 连接死亡信号（如果已经 ready）
    e.enemy_died.connect(_on_enemy_died.bind(e))

func _on_enemy_died(_ref, dead_enemy: Node):
    if not dead_enemy:
        return
    # 掉落材料
    spawn_material_at(dead_enemy.position, dead_enemy.mutate_level >= 1)
    if dead_enemy.mutate_level >= 2:
        # 变异++额外掉 1 个稀有材料
        spawn_material_at(dead_enemy.position + Vector2(20, 0), true)
