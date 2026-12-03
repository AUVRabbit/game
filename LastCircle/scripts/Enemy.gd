extends CharacterBody2D

# ===== 敌人基类 =====

signal enemy_died

const SPEED_NORMAL: float = 60.0
const SPEED_FAST: float = 120.0
const MAX_HP_DEFAULT: int = 30

@export var enemy_type: String = "spider"
@export var move_speed: float = SPEED_NORMAL
@export var max_hp: int = MAX_HP_DEFAULT
@export var contact_damage: int = 10
@export var attack_range: float = 32.0
@export var attack_cd: float = 1.0

var hp: int = MAX_HP_DEFAULT
var attack_timer: float = 0.0
var stun_timer: float = 0.0
var dot_timer: float = 0.0
var dot_damage: int = 0
var is_knocked: bool = false
var knockback_dir: Vector2 = Vector2.ZERO
var shield_node: Node = null

func _ready():
    hp = max_hp
    add_to_group("enemy")
    shield_node = get_tree().get_first_node_in_group("shield")

func _physics_process(delta):
    attack_timer -= delta
    
    # 击退
    if is_knocked:
        position += knockback_dir * 300.0 * delta
        knockback_dir *= 0.9
        if knockback_dir.length() < 5.0:
            is_knocked = false
        return
    
    # 麻痹
    if stun_timer > 0:
        stun_timer -= delta
        velocity = Vector2.ZERO
        move_and_slide()
        return
    
    # 持续掉血
    if dot_timer > 0:
        dot_timer -= delta
        hp -= dot_damage * delta
        if hp <= 0:
            die()
            return
    
    # AI 行为
    var player = find_player()
    if player:
        update_ai(player, delta)
    
    move_and_slide()

func find_player() -> Node:
    var players = get_tree().get_nodes_in_group("player")
    if players.size() > 0:
        return players[0]
    return null

func update_ai(player: Node, delta: float):
    var dist = player.global_position.distance_to(global_position)
    
    # 安全圈隔离逻辑
    if shield_node and shield_node.is_active:
        var enemy_in = shield_node.is_point_inside(global_position)
        var player_in = shield_node.is_point_inside(player.global_position)
        
        if player_in and not enemy_in:
            # 玩家在圈内，敌人在圈外 → 敌人打不到玩家，但可以朝圈边移动
            # 但炮塔例外：固定射击
            if enemy_type == "turret":
                # 炮塔固定不动，但圈外射不到圈内 → 停着
                velocity = Vector2.ZERO
                return
            # 走向圈边等待
            var dir_to_center = (shield_node.center - global_position).normalized()
            velocity = dir_to_center * move_speed * 0.5
            return
    
    # 普通追击
    if dist <= attack_range:
        # 攻击
        if attack_timer <= 0:
            if player.has_method("take_damage"):
                player.take_damage(contact_damage)
            attack_timer = attack_cd
        velocity = Vector2.ZERO
    else:
        # 追
        var dir = (player.global_position - global_position).normalized()
        velocity = dir * move_speed

func take_damage(amount: int, effects: Array = []):
    # 破甲效果：无视敌人防御（简化版直接加伤害）
    var final_damage = amount
    if "armor_pierce" in effects:
        final_damage = amount
    
    hp -= final_damage
    
    for effect in effects:
        match effect:
            "knockback":
                is_knocked = true
                var player = find_player()
                if player:
                    knockback_dir = (global_position - player.global_position).normalized()
                stun_timer = 0.15
            "paralyze":
                stun_timer = max(stun_timer, 1.0)
            "dot":
                dot_timer = 3.0
                dot_damage = max(dot_damage, 2)  # 每秒 2 点持续掉血
    
    if hp <= 0:
        die()

func die():
    enemy_died.emit(self)
    GameManager.kill_count += 1
    queue_free()
