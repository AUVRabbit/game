extends CharacterBody2D

# ===== 敌人基类 =====
# 像素精灵 + HP 条 + 状态视觉反馈（被击退/麻痹/掉血）

signal enemy_died

const SPEED_NORMAL: float = 60.0

@export var enemy_type: String = "spider"
@export var move_speed: float = SPEED_NORMAL
@export var max_hp: int = 30
@export var contact_damage: int = 10
@export var attack_range: float = 32.0
@export var attack_cd: float = 1.0

var hp: int = 30
var attack_timer: float = 0.0
var stun_timer: float = 0.0
var dot_timer: float = 0.0
var dot_damage: int = 0
var is_knocked: bool = false
var knockback_dir: Vector2 = Vector2.ZERO
var shield_node: Node = null

# 视觉组件
var pixel_sprite: Sprite2D = null
var hp_bg: ColorRect
var hp_fill: ColorRect

func _ready():
    hp = max_hp
    add_to_group("enemy")
    shield_node = get_tree().get_first_node_in_group("shield")
    build_pixel_sprite()
    build_hp_bar()

func build_pixel_sprite():
    var data: Dictionary = {}
    var ps_data = preload("res://scripts/PixelSprite.gd")
    
    match enemy_type:
        "spider":
            data = ps_data.spider_pattern()
        "turret":
            data = ps_data.turret_pattern()
        "slime":
            data = ps_data.slime_pattern()
        "raider":
            data = ps_data.raider_pattern()
        _:
            data = ps_data.spider_pattern()
    
    pixel_sprite = Sprite2D.new()
    pixel_sprite.set_script(ps_data)
    pixel_sprite.build(data["pattern"], data["palette"])
    add_child(pixel_sprite)
    pixel_sprite.z_index = 2
    
    # 根据敌人类型调整缩放（炮塔稍大）
    if enemy_type == "turret":
        pixel_sprite.scale = Vector2(5, 5)

func build_hp_bar():
    # HP 条默认隐藏，受伤后显示 3s
    hp_bg = ColorRect.new()
    hp_bg.size = Vector2(32, 4)
    hp_bg.color = Color(0.1, 0.1, 0.15, 0.95)
    hp_bg.z_index = 10
    hp_bg.visible = false
    add_child(hp_bg)
    
    hp_fill = ColorRect.new()
    hp_fill.size = Vector2(32, 4)
    hp_fill.color = Color(1.0, 0.85, 0.2, 1.0)
    hp_fill.z_index = 11
    hp_fill.visible = false
    add_child(hp_fill)
    
    # HP 可见倒计时
    set_meta("hp_visible_timer", 0.0)

func _process(delta):
    # HP 条位置（头顶）
    hp_bg.position = Vector2(-16, -28)
    hp_fill.position = Vector2(-16, -28)
    hp_fill.size.x = 32 * (float(hp) / float(max_hp))
    
    # HP 条显示倒计时
    var timer = get_meta("hp_visible_timer", 0.0)
    if timer > 0:
        timer -= delta
        set_meta("hp_visible_timer", timer)
        hp_bg.visible = true
        hp_fill.visible = true
        if timer <= 0:
            hp_bg.visible = false
            hp_fill.visible = false
    
    # 麻痹视觉效果：精灵抖动
    if stun_timer > 0 and pixel_sprite:
        pixel_sprite.modulate = Color(0.4, 0.8, 1.0, 1.0)  # 蓝色调
        pixel_sprite.position.x = sin(Time.get_ticks_msec() / 30.0) * 2
    elif pixel_sprite:
        pixel_sprite.modulate = Color.WHITE
        pixel_sprite.position.x = 0

func _physics_process(delta):
    attack_timer -= delta
    
    if is_knocked:
        position += knockback_dir * 300.0 * delta
        knockback_dir *= 0.9
        if knockback_dir.length() < 5.0:
            is_knocked = false
        return
    
    if stun_timer > 0:
        stun_timer -= delta
        velocity = Vector2.ZERO
        move_and_slide()
        return
    
    if dot_timer > 0:
        dot_timer -= delta
        hp -= dot_damage * delta
        if hp <= 0:
            die()
            return
    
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
    
    if shield_node and shield_node.is_active:
        var enemy_in = shield_node.is_point_inside(global_position)
        var player_in = shield_node.is_point_inside(player.global_position)
        
        if player_in and not enemy_in:
            if enemy_type == "turret":
                velocity = Vector2.ZERO
                return
            var dir_to_center = (shield_node.center - global_position).normalized()
            velocity = dir_to_center * move_speed * 0.5
            return
    
    if dist <= attack_range:
        if attack_timer <= 0:
            if player.has_method("take_damage"):
                player.take_damage(contact_damage)
            attack_timer = attack_cd
        velocity = Vector2.ZERO
    else:
        var dir = (player.global_position - global_position).normalized()
        velocity = dir * move_speed

func take_damage(amount: int, effects: Array = []):
    var final_damage = amount
    hp -= final_damage
    
    # HP 条显示 3s
    set_meta("hp_visible_timer", 3.0)
    
    # 闪白 0.08s
    if pixel_sprite:
        pixel_sprite.modulate = Color(1.5, 1.5, 1.5, 1.0)
        get_tree().create_timer(0.08).timeout.connect(func():
            if pixel_sprite:
                if stun_timer > 0:
                    pixel_sprite.modulate = Color(0.4, 0.8, 1.0, 1.0)
                else:
                    pixel_sprite.modulate = Color.WHITE
        )
    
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
                dot_damage = max(dot_damage, 2)
    
    if hp <= 0:
        die()

func die():
    enemy_died.emit(self)
    GameManager.kill_count += 1
    queue_free()
