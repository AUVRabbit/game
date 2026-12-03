extends Node2D

# ===== 游戏世界管理 =====
# 负责生成安全圈、炼金炉、敌人、材料、宝箱

const SHIELD_CLASS = preload("res://scenes/world/Shield.tscn")
const PLAYER_CLASS = preload("res://scenes/player/Player.tscn")
const FURNACE_CLASS = preload("res://scenes/crafting/CraftingFurnace.tscn")
const CRAFTUI_CLASS = preload("res://scenes/ui/CraftingUI.tscn")
const MATERIAL_CLASS = preload("res://scenes/world/MaterialPickup.tscn")
const ENEMY_SPIDER = preload("res://scenes/enemies/EnemySpider.tscn")
const ENEMY_TURRET = preload("res://scenes/enemies/EnemyTurret.tscn")
const ENEMY_SLIME = preload("res://scenes/enemies/EnemySlime.tscn")
const ENEMY_RAIDER = preload("res://scenes/enemies/EnemyRaider.tscn")

const WORLD_SIZE: float = 1200.0
const SPAWN_BOUNDARY: float = 500.0

var shield: Node = null
var player: Node = null
var craft_ui: Node = null
var material_spawn_timer: float = 0.0
var enemy_spawn_timer: float = 0.0
var rarespawn_timer: float = 0.0

func _ready():
    GameManager.start_game()
    GameManager.state_changed.connect(on_state_changed)
    
    spawn_shield()
    spawn_player()
    spawn_furnace()
    spawn_initial_materials()
    spawn_initial_enemies()
    
    craft_ui = CRAFTUI_CLASS.instantiate()
    add_child(craft_ui)

func spawn_shield():
    shield = SHIELD_CLASS.instantiate()
    shield.position = Vector2.ZERO
    shield.shield_disappeared.connect(on_shield_disappeared)
    add_child(shield)

func spawn_player():
    player = PLAYER_CLASS.instantiate()
    player.position = Vector2(0, 0)
    player.add_to_group("player")
    add_child(player)

func spawn_furnace():
    var f = FURNACE_CLASS.instantiate()
    f.position = Vector2(60, 0)
    f.furnace_interacted.connect(_on_furnace_interacted)
    add_child(f)

func spawn_initial_materials():
    # 圈内随机刷基础材料
    for i in range(5):
        var pos = random_point_inside_shield()
        spawn_material(pos, "basic")
    
    # 圈边宝箱
    var treasure_pos = random_point_outside_shield_close()
    spawn_material(treasure_pos, "legendary")

func spawn_initial_enemies():
    for i in range(6):
        spawn_enemy_at_random("spider")
    for i in range(2):
        spawn_enemy_at_random("turret")
    for i in range(3):
        spawn_enemy_at_random("slime")

func random_point_inside_shield() -> Vector2:
    var angle = randf() * TAU
    var dist = randf() * (shield.radius - 30)
    return Vector2(cos(angle) * dist, sin(angle) * dist) + shield.position

func random_point_outside_shield() -> Vector2:
    var angle = randf() * TAU
    var dist = shield.radius + 50 + randf() * SPAWN_BOUNDARY
    return Vector2(cos(angle) * dist, sin(angle) * dist) + shield.position

func random_point_outside_shield_close() -> Vector2:
    var angle = randf() * TAU
    var dist = shield.radius + 30 + randf() * 60
    return Vector2(cos(angle) * dist, sin(angle) * dist) + shield.position

func spawn_material(pos: Vector2, tier: String):
    var mat = MATERIAL_CLASS.instantiate()
    
    var mat_id: String
    var rare = false
    
    if tier == "basic":
        var pool = ["wood_stick", "steel_pipe", "spring", "copper_wire"]
        mat_id = pool.pick_random()
        rare = false
    elif tier == "rare":
        var pool = ["gear", "battery", "corrosive_liquid"]
        mat_id = pool.pick_random()
        rare = true
    elif tier == "legendary":
        var pool = ["ai_core", "fusion_cell", "antimatter"]
        mat_id = pool.pick_random()
        rare = true
    else:
        mat_id = "wood_stick"
    
    mat.material_id = mat_id
    mat.rare = rare
    mat.position = pos
    add_child(mat)

func spawn_enemy_at_random(type: String):
    var enemy: CharacterBody2D
    
    match type:
        "spider":
            enemy = ENEMY_SPIDER.instantiate()
        "turret":
            enemy = ENEMY_TURRET.instantiate()
        "slime":
            enemy = ENEMY_SLIME.instantiate()
        "raider":
            enemy = ENEMY_RAIDER.instantiate()
        _:
            enemy = ENEMY_SPIDER.instantiate()
    
    enemy.enemy_died.connect(func(e): on_enemy_died(e))
    enemy.position = random_point_outside_shield()
    add_child(enemy)

func _process(delta):
    if shield and shield.is_active:
        # 圈内定期刷材料
        material_spawn_timer -= delta
        if material_spawn_timer <= 0:
            material_spawn_timer = 5.0
            if get_tree().get_nodes_in_group("enemy").size() < 20:
                var pos = random_point_inside_shield()
                spawn_material(pos, "basic")
        
        # 每 30 秒刷稀有材料盒
        rarespawn_timer -= delta
        if rarespawn_timer <= 0:
            rarespawn_timer = 30.0
            var pos = random_point_inside_shield()
            spawn_material(pos, "rare")
        
        # 圈外定期刷敌人
        enemy_spawn_timer -= delta
        if enemy_spawn_timer <= 0:
            enemy_spawn_timer = 4.0
            if get_tree().get_nodes_in_group("enemy").size() < 15:
                var types = ["spider", "slime", "turret"]
                spawn_enemy_at_random(types.pick_random())

func on_enemy_died(enemy: Node):
    # 有概率掉落材料
    if randf() < 0.6:
        spawn_material(enemy.position, "basic")

func _on_furnace_interacted(furnace: Node):
    if not player:
        return
    craft_ui.open_for(player)

func on_shield_disappeared(reason: String):
    print("Shield disappeared due to: " + reason)
    # 倒计时 30 秒后检查胜利
    get_tree().create_timer(30.0).timeout.connect(_on_survival_time_up)

func _on_survival_time_up():
    if GameManager.current_state == GameManager.GameState.PLAYING:
        GameManager.victory()

func on_state_changed(new_state: int):
    pass
