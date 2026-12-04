extends CharacterBody2D

# ===== 玩家 =====
# WASD 移动 + 自动攻击 + Q 切换武器 + E 交互
# 像素精灵 + 头顶 HP 条 + 武器面板

const SPEED: float = 180.0
const MAX_HP: int = 100

@export var move_speed: float = SPEED
var hp: int = MAX_HP
var player_weapons: Array = []
var current_weapon_index: int = 0

var shield: Node = null
var is_inside_shield: bool = true
var invulnerable: float = 0.0

# 视觉组件
var body_anim: AnimatedSprite2D
var weapon_sprite: Sprite2D
var weapon_follow_phase: float = 0.0
var auto_attack: Node = null
# 上次移动方向，用于武器翻转
var last_facing_right: bool = true
# 按键 just_pressed 状态（Godot 4.7 没 is_key_just_pressed）
var _q_was_down: bool = false
var _e_was_down: bool = false
# 用 _input 回调收集的方向状态（最底层稳定）
var input_x: float = 0.0
var input_y: float = 0.0

# HP 条
var hp_bg: ColorRect
var hp_fill: ColorRect
var hp_border_top: ColorRect
var hp_border_bottom: ColorRect
# 武器面板
var weapon_slot_bg: ColorRect
var weapon_text: Label
var weapon_indicator: ColorRect

func _ready():
    hp = MAX_HP
    player_weapons = []
    current_weapon_index = 0
    # CharacterBody2D 必须有碰撞形状才能正常 move_and_slide
    build_collision_shape()
    build_pixel_sprite()
    build_weapon_sprite()
    build_ui()
    update_weapon_display()

func build_collision_shape():
    var shape := CollisionShape2D.new()
    shape.shape = RectangleShape2D.new()
    shape.shape.size = Vector2(20, 20)
    add_child(shape)

func build_pixel_sprite():
    body_anim = AnimatedSprite2D.new()
    var frames := SpriteFrames.new()
    frames.add_animation("walk")
    for i in range(4):
        frames.add_frame("walk", load("res://assets/anim/player_walk%d.png" % (i + 1)))
    frames.set_animation_speed("walk", 8.0)
    frames.set_animation_loop("walk", true)
    body_anim.sprite_frames = frames
    body_anim.scale = Vector2(0.15, 0.15)
    body_anim.centered = true
    body_anim.z_index = 1
    body_anim.play("walk")
    add_child(body_anim)

func build_weapon_sprite():
    weapon_sprite = Sprite2D.new()
    weapon_sprite.visible = false  # 空手时隐藏
    add_child(weapon_sprite)
    weapon_sprite.z_index = 2
    # 武器在角色右侧，初始朝向
    weapon_sprite.position = Vector2(20, -4)
    weapon_sprite.scale = Vector2(0.15, 0.15)
    weapon_sprite.centered = true
    # 初始朝向右侧
    weapon_sprite.flip_h = false

func build_ui():
    # === HP 条（头顶上方）===
    hp_bg = ColorRect.new()
    hp_bg.size = Vector2(48, 6)
    hp_bg.color = Color(0.15, 0.15, 0.18, 0.95)
    hp_bg.z_index = 20
    add_child(hp_bg)
    
    hp_fill = ColorRect.new()
    hp_fill.size = Vector2(48, 6)
    hp_fill.color = Color(0.2, 0.9, 0.3, 1.0)
    hp_fill.z_index = 21
    add_child(hp_fill)
    
    # HP 条边框
    hp_border_top = ColorRect.new()
    hp_border_top.size = Vector2(48, 1)
    hp_border_top.color = Color(1, 1, 1, 0.5)
    hp_border_top.z_index = 22
    add_child(hp_border_top)
    hp_border_bottom = ColorRect.new()
    hp_border_bottom.size = Vector2(48, 1)
    hp_border_bottom.color = Color(1, 1, 1, 0.5)
    hp_border_bottom.z_index = 22
    add_child(hp_border_bottom)
    
    # === 武器面板（脚下）===
    weapon_slot_bg = ColorRect.new()
    weapon_slot_bg.size = Vector2(100, 18)
    weapon_slot_bg.color = Color(0.1, 0.08, 0.15, 0.85)
    weapon_slot_bg.z_index = 20
    add_child(weapon_slot_bg)
    
    weapon_text = Label.new()
    weapon_text.z_index = 21
    weapon_text.add_theme_color_override("font_color", Color(1, 1, 0.95))
    weapon_text.add_theme_font_size_override("font_size", 11)
    add_child(weapon_text)
    
    weapon_indicator = ColorRect.new()
    weapon_indicator.size = Vector2(3, 12)
    weapon_indicator.color = Color(1, 0.85, 0.2, 1)
    weapon_indicator.z_index = 21
    add_child(weapon_indicator)

func _process(delta):
    # 直接用 velocity 是否接近 0 判断是否在移动，阈值更低更准确
    var moving: bool = not velocity.is_zero_approx()
    
    # === 动画：移动才循环，静止定格第一帧 ===
    if body_anim:
        if moving and not body_anim.is_playing():
            body_anim.play("walk")
        elif not moving and body_anim.is_playing():
            body_anim.stop()
            body_anim.frame = 0
    
    # HP 条位置（头顶 + 偏移）
    hp_bg.position = Vector2(-24, -36)
    hp_fill.position = Vector2(-24, -36)
    hp_fill.size.x = 48 * (float(hp) / float(MAX_HP))
    hp_fill.color = Color(0.2 + 0.5 * (1 - float(hp)/MAX_HP), 0.9 * (float(hp)/MAX_HP), 0.3, 1.0)
    
    hp_border_top.position = Vector2(-24, -37)
    hp_border_bottom.position = Vector2(-24, -30)
    
    weapon_slot_bg.position = Vector2(-50, 30)
    weapon_text.position = Vector2(-45, 32)
    weapon_indicator.position = Vector2(-50, 33)

    # 武器 sprite 浮动跟随 + 朝向
    if weapon_sprite and weapon_sprite.visible:
        # 静止时不浮动，只有移动时 bob
        if moving:
            weapon_follow_phase += delta * 4.0
        var bob_y: float = sin(weapon_follow_phase) * 1.5 if moving else 0.0
        
        # 根据当前移动方向翻转（用 velocity 而不是输入）
        if not velocity.is_zero_approx():
            last_facing_right = velocity.x >= 0.0
            body_anim.flip_h = not last_facing_right
        weapon_sprite.flip_h = not last_facing_right
        
        var arm_x: float = 20.0 if last_facing_right else -20.0
        weapon_sprite.position = Vector2(arm_x, -4.0 + bob_y)

func _physics_process(delta):
    # === 用 _input 回调收集的按键状态（最底层，跨平台/Web 稳定）===
    velocity = Vector2(input_x, input_y) * move_speed
    # 斜向归一化防止变快
    if velocity.length() > move_speed:
        velocity = velocity.normalized() * move_speed
    move_and_slide()
    
    if Engine.get_physics_frames() <= 60:
        print("[Player physics frame=%d] input=(%.1f,%.1f) vel=%s pos=%s" % [
            Engine.get_physics_frames(), input_x, input_y, str(velocity), str(global_position)])
    
    if invulnerable > 0:
        invulnerable -= delta
    
    check_shield()
    
    if shield and shield.is_active:
        if not is_inside_shield and shield.is_point_inside(global_position):
            is_inside_shield = true
        elif is_inside_shield and not shield.is_point_inside(global_position):
            is_inside_shield = false
            shield.disappear("player_exit")
            shield = null
    
    # 用直接按键代替 action（Web 稳定），自己实现 just_pressed
    var q_down := Input.is_key_pressed(KEY_Q)
    if q_down and not _q_was_down and player_weapons.size() > 1:
        current_weapon_index = (current_weapon_index + 1) % player_weapons.size()
        if auto_attack:
            auto_attack.equip_weapon(get_current_recipe())
        update_weapon_display()
    _q_was_down = q_down
    
    var e_down := Input.is_key_pressed(KEY_E)
    if e_down and not _e_was_down:
        try_interact()
    _e_was_down = e_down

func check_shield():
    shield = get_tree().get_first_node_in_group("shield")

func try_interact():
    var interactables: Array = []
    var main = get_tree().current_scene
    if main:
        for child in main.get_children():
            if child is Area2D and child.has_method("on_interact"):
                interactables.append(child)
    var nearest: Node = null
    var nearest_dist = 999.0
    for node in interactables:
        var dist = node.global_position.distance_to(global_position)
        if dist < 50.0 and dist < nearest_dist:
            nearest_dist = dist
            nearest = node
    if nearest:
        nearest.on_interact(self)

func equip_weapon(recipe_id: String):
    if recipe_id == "":
        return
    if player_weapons.size() >= 2:
        player_weapons[current_weapon_index] = recipe_id
    else:
        player_weapons.append(recipe_id)
    if auto_attack:
        auto_attack.equip_weapon(get_current_recipe())
    update_weapon_display()

func get_current_recipe() -> Dictionary:
    if player_weapons.is_empty():
        return {}
    return GameManager.recipes_data.get(player_weapons[current_weapon_index], {})

func update_weapon_display():
    if player_weapons.is_empty():
        weapon_text.text = "[空手]"
        weapon_text.modulate = Color(0.5, 0.5, 0.5)
        weapon_indicator.color = Color(0.3, 0.3, 0.3)
        weapon_sprite.visible = false
    else:
        var recipe = GameManager.recipes_data[player_weapons[current_weapon_index]]
        weapon_text.text = recipe.get("name", player_weapons[current_weapon_index])
        weapon_text.modulate = Color.WHITE
        # 根据武器稀有度变色
        var rarity = recipe.get("rarity", "basic")
        match rarity:
            "basic": weapon_indicator.color = Color(0.7, 0.7, 0.7)
            "rare": weapon_indicator.color = Color(0.2, 0.8, 1.0)
            "legendary": weapon_indicator.color = Color(1.0, 0.5, 0.9)
            _: weapon_indicator.color = Color(1, 0.85, 0.2)
        # 更新武器立绘
        update_weapon_sprite_texture(recipe)

func update_weapon_sprite_texture(recipe: Dictionary):
    """根据 recipe.auto_attack.attack_type 选武器立绘"""
    var attack_type: String = recipe.get("auto_attack", {}).get("attack_type", "")
    var sprite_path: String = _weapon_sprite_for_type(attack_type)
    var tex := load(sprite_path)
    if tex:
        weapon_sprite.texture = tex
        weapon_sprite.visible = true
        # 不同武器不同缩放（大锤稍微大一点，枪横过来更宽）
        match attack_type:
            "aoe_explosion", "melee_heavy":
                weapon_sprite.scale = Vector2(0.18, 0.18)
            "auto_projectile":
                weapon_sprite.scale = Vector2(0.16, 0.16)
            _:
                weapon_sprite.scale = Vector2(0.15, 0.15)
    else:
        weapon_sprite.visible = false

func _weapon_sprite_for_type(t: String) -> String:
    """attack_type → 武器立绘路径"""
    match t:
        "melee_sweep", "melee_dual_sweep", "place_trap":
            return "res://assets/sprites/weapon_stick.png"
        "melee_heavy", "aoe_ring", "aoe_explosion":
            return "res://assets/sprites/weapon_hammer.png"
        "auto_projectile":
            return "res://assets/sprites/weapon_gun.png"
        _:
            return "res://assets/sprites/weapon_stick.png"

func take_damage(amount: int):
    if invulnerable > 0:
        return
    if shield and shield.is_active and is_inside_shield:
        return
    hp -= amount
    invulnerable = 0.5
    
    # 闪白 0.1s
    body_anim.modulate = Color(1.5, 1.5, 1.5, 1.0)
    await get_tree().create_timer(0.1).timeout
    body_anim.modulate = Color.WHITE
    
    if hp <= 0:
        die()

func die():
    GameManager.game_over()

func heal(amount: int):
    hp = min(MAX_HP, hp + amount)

# ===== 最底层输入回调：Web/桌面跨平台稳定 =====
# 不依赖 input_map，不依赖 is_key_pressed 逐帧扫描
func _input(event: InputEvent) -> void:
    if event is InputEventKey and not event.echo:
        var key: int = event.keycode
        
        # 方向键 / WASD
        if key == KEY_A or key == KEY_LEFT:
            input_x = -1.0 if event.pressed else max(input_x, 0.0)
        elif key == KEY_D or key == KEY_RIGHT:
            input_x = 1.0 if event.pressed else min(input_x, 0.0)
        
        if key == KEY_W or key == KEY_UP:
            input_y = -1.0 if event.pressed else max(input_y, 0.0)
        elif key == KEY_S or key == KEY_DOWN:
            input_y = 1.0 if event.pressed else min(input_y, 0.0)
