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
var pixel_sprite: Sprite2D
var auto_attack: Node = null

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
    build_pixel_sprite()
    build_ui()
    update_weapon_display()

func build_pixel_sprite():
    # 清除旧精灵
    var old_sprite = get_node_or_null("Sprite")
    if old_sprite:
        old_sprite.queue_free()
    
    pixel_sprite = Sprite2D.new()
    var tex := load("res://assets/sprites/player.png")
    if tex:
        pixel_sprite.texture = tex
        # AI 生成的图尺寸大，需要缩放适配游戏
        pixel_sprite.scale = Vector2(0.15, 0.15)
        pixel_sprite.centered = true
    add_child(pixel_sprite)
    pixel_sprite.z_index = 1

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
    # HP 条位置（头顶 + 偏移）
    hp_bg.position = Vector2(-24, -36)
    hp_fill.position = Vector2(-24, -36)
    hp_fill.size.x = 48 * (float(hp) / float(MAX_HP))
    hp_fill.color = Color(0.2 + 0.5 * (1 - float(hp)/MAX_HP), 0.9 * (float(hp)/MAX_HP), 0.3, 1.0)
    
    # HP 条边框位置
    hp_border_top.position = Vector2(-24, -37)
    hp_border_bottom.position = Vector2(-24, -30)
    
    # 武器面板位置
    weapon_slot_bg.position = Vector2(-50, 30)
    weapon_text.position = Vector2(-45, 32)
    weapon_indicator.position = Vector2(-50, 33)

func _physics_process(delta):
    var input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
    velocity = input_dir * move_speed
    move_and_slide()
    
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
    
    if Input.is_action_just_pressed("switch_weapon") and player_weapons.size() > 1:
        current_weapon_index = (current_weapon_index + 1) % player_weapons.size()
        if auto_attack:
            auto_attack.equip_weapon(get_current_recipe())
        update_weapon_display()
    
    if Input.is_action_just_pressed("interact"):
        try_interact()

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

func take_damage(amount: int):
    if invulnerable > 0:
        return
    if shield and shield.is_active and is_inside_shield:
        return
    hp -= amount
    invulnerable = 0.5
    
    # 闪白 0.1s
    pixel_sprite.modulate = Color(1.5, 1.5, 1.5, 1.0)
    await get_tree().create_timer(0.1).timeout
    pixel_sprite.modulate = Color.WHITE
    
    if hp <= 0:
        die()

func die():
    GameManager.game_over()

func heal(amount: int):
    hp = min(MAX_HP, hp + amount)
