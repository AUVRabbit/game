extends Node

# ===== 自动攻击 =====
# 土豆兄弟式：完全自动，玩家不用按攻击

var player: CharacterBody2D = null
var current_recipe: Dictionary = {}
var attack_timer: float = 0.0
var is_active: bool = false
var projectiles: Array = []  # 追踪所有投射物

func _ready():
    player = get_parent()

func equip_weapon(recipe: Dictionary):
    current_recipe = recipe
    attack_timer = 0.0
    is_active = recipe.size() > 0

func _process(delta):
    if not is_active or not current_recipe.has("auto_attack"):
        return
    
    # 更新投射物
    update_projectiles(delta)
    
    attack_timer -= delta
    if attack_timer <= 0:
        var atk_params = current_recipe.auto_attack
        var target = find_nearest_enemy()
        
        if target:
            perform_attack(target, atk_params)
            attack_timer = atk_params.get("attack_cd", 0.5)

func find_nearest_enemy() -> Node:
    if not player:
        return null
    
    var enemies = get_tree().get_nodes_in_group("enemy")
    var nearest: Node = null
    var nearest_dist: float = 99999.0
    
    for e in enemies:
        if e.is_queued_for_deletion():
            continue
        var dist = e.global_position.distance_to(player.global_position)
        if dist < nearest_dist:
            nearest_dist = dist
            nearest = e
    
    return nearest

func perform_attack(target: Node, params: Dictionary):
    var range: float = params.get("range", 50.0)
    var atk_type: String = params.get("attack_type", "melee_sweep")
    var effects: Array = params.get("effects", [])
    var damage: int = params.get("damage", 5)
    
    var dist = target.global_position.distance_to(player.global_position)
    if dist > range:
        return
    
    # 安全圈隔离逻辑
    var shield_node = get_tree().get_first_node_in_group("shield")
    if shield_node and shield_node.is_active and player.is_inside_shield:
        if not shield_node.is_point_inside(target.global_position):
            if range < 150 and atk_type != "auto_projectile":
                return
    
    match atk_type:
        "melee_sweep":
            if target.has_method("take_damage"):
                target.take_damage(damage, effects)
        "melee_dual_sweep":
            if target.has_method("take_damage"):
                target.take_damage(damage, effects)
            var enemies = get_tree().get_nodes_in_group("enemy")
            for e in enemies:
                if e == target or e.is_queued_for_deletion():
                    continue
                if e.global_position.distance_to(player.global_position) <= 60:
                    if e.has_method("take_damage"):
                        e.take_damage(damage, effects)
                    break
        "melee_heavy":
            if target.has_method("take_damage"):
                target.take_damage(damage, effects)
        "auto_projectile":
            spawn_projectile(target, damage, effects)
        "aoe_ring", "aoe_explosion":
            var enemies = get_tree().get_nodes_in_group("enemy")
            for e in enemies:
                if e.is_queued_for_deletion():
                    continue
                if e.global_position.distance_to(player.global_position) <= range:
                    if e.has_method("take_damage"):
                        e.take_damage(damage, effects)
        "place_trap":
            spawn_trap(damage, effects)

func spawn_projectile(target: Node, damage: int, effects: Array):
    var proj = {
        "position": player.global_position,
        "target": target,
        "speed": 350.0,
        "damage": damage,
        "effects": effects,
        "lifetime": 2.5
    }
    projectiles.append(proj)

func update_projectiles(delta):
    var to_remove: Array = []
    var enemies = get_tree().get_nodes_in_group("enemy")
    
    for p in projectiles:
        p.lifetime -= delta
        if p.lifetime <= 0:
            to_remove.append(p)
            continue
        
        # 更新位置朝目标移动
        if is_instance_valid(p.target):
            var dir = (p.target.global_position - p.position).normalized()
            p.position += dir * p.speed * delta
        else:
            to_remove.append(p)
            continue
        
        # 碰撞检测
        for e in enemies:
            if e.is_queued_for_deletion():
                continue
            if p.position.distance_to(e.global_position) < 20:
                if e.has_method("take_damage"):
                    e.take_damage(p.damage, p.effects)
                to_remove.append(p)
                break
    
    for p in to_remove:
        projectiles.erase(p)

func spawn_trap(damage: int, effects: Array):
    var trap = Area2D.new()
    trap.set_meta("is_trap", true)
    trap.position = player.global_position
    trap.z_index = 5
    
    var cs = CollisionShape2D.new()
    var shape = CircleShape2D.new()
    shape.radius = 20.0
    cs.shape = shape
    trap.add_child(cs)
    
    trap.body_entered.connect(func(body):
        if body.is_in_group("enemy") and body.has_method("take_damage"):
            body.take_damage(damage, effects)
            trap.queue_free()
    )
    get_tree().current_scene.add_child(trap)
