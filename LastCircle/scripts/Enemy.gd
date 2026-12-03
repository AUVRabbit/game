extends CharacterBody2D

# ===== 敌人基类（含变异吞噬系统）=====
# - 像素精灵 + HP 条 + 状态视觉反馈
# - 变异等级：0=普通，1=变异+，2=变异++
#   吞噬比自己小/同级的敌人 → 升级 → HP/伤害/掉落递增
# - 玩家视野外自动隐藏（FogOfWar 控制）

signal enemy_died
signal enemy_mutated(new_level: int, mutator, target)

const SPEED_NORMAL: float = 60.0

# ===== 基础属性 =====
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

# ===== 变异系统 =====
var mutate_level: int = 0              # 0=普通, 1=变异+，2=变异++
var can_mutate: bool = false           # 本局是否可能变异（由 WorldManager 决定）
var mutate_seed: int = 0               # 变异颜色种子
var is_mutated: bool = false            # 是否已经变异/吞噬过

# 视野内可见标志（由 FogOfWar 设置）
var in_view: bool = true

# 视觉组件
var body_anim: AnimatedSprite2D = null
var hp_bg: ColorRect
var hp_fill: ColorRect
var mutate_badge: Label = null

func _ready():
    hp = max_hp
    add_to_group("enemy")
    shield_node = get_tree().get_first_node_in_group("shield")
    build_body_anim()
    build_hp_bar()
    build_mutate_badge()

func build_body_anim():
    body_anim = AnimatedSprite2D.new()
    var anim_map := {
        "spider": {"path": "res://assets/anim/spider_walk%d.png", "count": 4, "speed": 10.0},
        "slime":  {"path": "res://assets/anim/slime_walk%d.png",  "count": 4, "speed": 6.0},
        "raider": {"path": "res://assets/anim/raider_walk%d.png", "count": 4, "speed": 8.0},
        "turret": {"path": "res://assets/anim/turret_walk%d.png", "count": 2, "speed": 4.0},
    }
    var scale_map := {"spider": 0.15, "turret": 0.18, "slime": 0.12, "raider": 0.15}
    var cfg = anim_map.get(enemy_type, anim_map["spider"])
    var frames := SpriteFrames.new()
    frames.add_animation("walk")
    for i in range(cfg["count"]):
        frames.add_frame("walk", load(str(cfg["path"]) % (i + 1)))
    frames.set_animation_speed("walk", cfg["speed"])
    frames.set_animation_loop("walk", true)
    body_anim.sprite_frames = frames
    body_anim.scale = Vector2(scale_map.get(enemy_type, 0.15), scale_map.get(enemy_type, 0.15))
    body_anim.centered = true
    body_anim.z_index = 2
    body_anim.play("walk")
    add_child(body_anim)

func _rebuild_sprite_with_mutate():
    """变异时改变 modulate + 放大（不再重建纹理）"""
    if mutate_badge:
        mutate_badge.visible = true
    # 变异+ 放大 1.15x，变异++ 放大 1.35x
    var base_scale_map := {
        "spider": 0.15, "turret": 0.18, "slime": 0.12, "raider": 0.15
    }
    var base_s: float = base_scale_map.get(enemy_type, 0.15)
    var mult: float = 1.0 + float(mutate_level) * 0.15
    body_anim.scale = Vector2(base_s * mult, base_s * mult)
    # 变异颜色：深色调 + 微发光
    if mutate_level == 1:
        body_anim.modulate = Color(1.0, 0.7, 0.7, 1.0)
    elif mutate_level >= 2:
        body_anim.modulate = Color(1.0, 0.45, 0.45, 1.0)
        # 额外加一个发光点
        var glow := PointLight2D.new()
        glow.color = Color(1.0, 0.3, 0.3, 1.0)
        glow.energy = 0.5
        glow.texture_scale = 0.3
        add_child(glow)
        if not has_meta("_mutate_glow"):
            set_meta("_mutate_glow", glow)

func build_hp_bar():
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

    set_meta("hp_visible_timer", 0.0)

func build_mutate_badge():
    """变异等级徽章（头顶）"""
    mutate_badge = Label.new()
    mutate_badge.size = Vector2(24, 12)
    mutate_badge.position = Vector2(-12, -40)
    mutate_badge.add_theme_font_size_override("font_size", 12)
    mutate_badge.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2))
    mutate_badge.text = "!!"
    mutate_badge.visible = false
    mutate_badge.z_index = 12
    add_child(mutate_badge)

func _process(delta):
    # HP 条位置
    hp_bg.position = Vector2(-16, -28)
    hp_fill.position = Vector2(-16, -28)
    hp_fill.size.x = 32 * (float(hp) / float(max_hp))

    # 变异 HP 颜色（橙→红）
    if mutate_level >= 1:
        hp_fill.color = Color(1.0, 0.3 + 0.3 * (1 - float(hp)/max_hp), 0.2, 1.0)

    # HP 倒计时
    var timer = get_meta("hp_visible_timer", 0.0)
    if timer > 0:
        timer -= delta
        set_meta("hp_visible_timer", timer)
        hp_bg.visible = true
        hp_fill.visible = true
        if timer <= 0:
            hp_bg.visible = false
            hp_fill.visible = false

    # 视野外隐藏整个敌人（含 HP 条）
    visible = in_view or _is_explored_pos()

    # 麻痹视觉
    if stun_timer > 0 and body_anim:
        body_anim.modulate = Color(0.4, 0.8, 1.0, 1.0)
        body_anim.position.x = sin(Time.get_ticks_msec() / 30.0) * 2
    elif body_anim:
        if mutate_level == 1:
            body_anim.modulate = Color(1.0, 0.85, 0.85, 1.0)  # 微红
        elif mutate_level >= 2:
            body_anim.modulate = Color(1.0, 0.65, 0.65, 1.0)  # 明显红
        else:
            body_anim.modulate = Color.WHITE
        body_anim.position.x = 0

func _is_explored_pos() -> bool:
    """是否在已探索过的区域（灰色轮廓可见）"""
    var fog := get_tree().get_first_node_in_group("fog")
    if fog and fog.has_method("is_explored"):
        return fog.is_explored(global_position)
    return false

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

    # ===== 变异吞噬逻辑 =====
    if mutate_level < 2 and can_mutate and is_mutated:
        # 只有变异后的敌人会尝试吞噬（避免无限递归）
        var nearby := get_tree().get_nodes_in_group("enemy")
        for other in nearby:
            if other == self or not is_instance_valid(other):
                continue
            if other.mutate_level < mutate_level or other.mutate_level == mutate_level:
                if other.global_position.distance_to(global_position) < 28:
                    _devour(other)
                    break

func _devour(target: Node):
    """吞噬同类升级"""
    # 不能吞噬玩家或完全死亡的
    if not target.has_method("take_damage"):
        return
    # 吞噬
    mutate_level = min(mutate_level + 1, 2)
    max_hp += 20
    hp += 15
    contact_damage += 3
    mutate_seed = randi()
    _rebuild_sprite_with_mutate()
    target.enemy_died.emit(target)
    target.queue_free()
    # 吞噬特效（屏幕抖动小）
    emit_signal("enemy_mutated", mutate_level, self, target)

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
    hp -= amount
    set_meta("hp_visible_timer", 3.0)

    if body_anim:
        body_anim.modulate = Color(1.5, 1.5, 1.5, 1.0)
        get_tree().create_timer(0.08).timeout.connect(func():
            if body_anim:
                if stun_timer > 0:
                    body_anim.modulate = Color(0.4, 0.8, 1.0, 1.0)
                elif mutate_level == 1:
                    body_anim.modulate = Color(1.0, 0.85, 0.85, 1.0)
                elif mutate_level >= 2:
                    body_anim.modulate = Color(1.0, 0.65, 0.65, 1.0)
                else:
                    body_anim.modulate = Color.WHITE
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
    # 记录击杀资料（用于 WorldManager 的变异概率）
    GameManager.record_kill(enemy_type, mutate_level)
    queue_free()
