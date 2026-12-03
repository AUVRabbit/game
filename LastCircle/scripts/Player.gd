extends CharacterBody2D

# ===== 玩家 =====
# WASD 移动 + 自动攻击 + Q 切换武器 + E 交互
# 头顶 HP 条动态创建，武器面板实时更新

const SPEED: float = 180.0
const MAX_HP: int = 100

@export var move_speed: float = SPEED
var hp: int = MAX_HP
var player_weapons: Array = []  # [recipe_id, recipe_id]，最多 2 把
var current_weapon_index: int = 0

var shield: Node = null
var is_inside_shield: bool = true
var invulnerable: float = 0.0

# HP 条组件（动态创建）
var hp_bg: ColorRect
var hp_fill: ColorRect
var hp_bar_container: Node2D
# 武器面板（动态创建，在玩家头顶）
var weapon_bar_container: Node2D
var weapon_text: Label

@onready var sprite: ColorRect = $Sprite
@onready var auto_attack: Node = $AutoAttack

func _ready():
    hp = MAX_HP
    player_weapons = []
    current_weapon_index = 0
    build_ui()
    update_weapon_display()

func build_ui():
    # === HP 条 ===
    hp_bar_container = Node2D.new()
    add_child(hp_bar_container)
    
    # 背景（深色底）
    hp_bg = ColorRect.new()
    hp_bg.size = Vector2(36, 5)
    hp_bg.color = Color(0.2, 0.2, 0.25, 0.9)
    hp_bg.position = Vector2(-18, -24)
    hp_bg.z_index = 20
    hp_bar_container.add_child(hp_bg)
    
    # 血量填充
    hp_fill = ColorRect.new()
    hp_fill.size = Vector2(36, 5)
    hp_fill.color = Color(0.2, 0.9, 0.3, 1.0)
    hp_fill.position = Vector2(-18, -24)
    hp_fill.z_index = 21
    hp_bar_container.add_child(hp_fill)
    
    # 边框（2px）
    var hp_border_top = ColorRect.new()
    hp_border_top.size = Vector2(36, 1)
    hp_border_top.color = Color(1, 1, 1, 0.5)
    hp_border_top.position = Vector2(-18, -25)
    hp_border_top.z_index = 22
    hp_bar_container.add_child(hp_border_top)
    
    var hp_border_bottom = hp_border_top.duplicate()
    hp_border_bottom.position = Vector2(-18, -19)
    hp_bar_container.add_child(hp_border_bottom)
    
    # === 武器面板 ===
    weapon_bar_container = Node2D.new()
    add_child(weapon_bar_container)
    
    weapon_text = Label.new()
    weapon_text.position = Vector2(-40, 18)
    weapon_text.z_index = 20
    weapon_text.add_theme_color_override("font_color", Color(1, 1, 0.9))
    weapon_text.add_theme_font_size_override("font_size", 11)
    weapon_bar_container.add_child(weapon_text)
    
    # 当前武器指示条（在名字左边）
    var slot_bg = ColorRect.new()
    slot_bg.size = Vector2(4, 12)
    slot_bg.color = Color(1, 0.85, 0.2, 1)
    slot_bg.position = Vector2(-44, 20)
    slot_bg.z_index = 20
    weapon_bar_container.add_child(slot_bg)
    set_meta("weapon_indicator", slot_bg)

func _process(delta):
    # 更新 HP 条
    var hp_ratio = float(hp) / float(MAX_HP)
    hp_fill.size = Vector2(36 * hp_ratio, 5)
    hp_fill.color = Color(0.2 + 0.5 * (1 - hp_ratio), 0.9 * hp_ratio, 0.3, 1.0)
    hp_fill.position = Vector2(-18, -24)

func _physics_process(delta):
    # 移动
    var input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
    velocity = input_dir * move_speed
    move_and_slide()
    
    # 无敌时间
    if invulnerable > 0:
        invulnerable -= delta
    
    # 检查是否在安全圈内
    check_shield()
    
    # 安全圈逻辑
    if shield and shield.is_active:
        if not is_inside_shield and shield.is_point_inside(global_position):
            is_inside_shield = true
        elif is_inside_shield and not shield.is_point_inside(global_position):
            is_inside_shield = false
            shield.disappear("player_exit")
            shield = null
    
    # 切武器
    if Input.is_action_just_pressed("switch_weapon") and player_weapons.size() > 1:
        current_weapon_index = (current_weapon_index + 1) % player_weapons.size()
        auto_attack.equip_weapon(get_current_recipe())
        update_weapon_display()
    
    # 交互（每次按下都触发，不依赖 Area2D）
    if Input.is_action_just_pressed("interact"):
        try_interact()

func check_shield():
    shield = get_tree().get_first_node_in_group("shield")

func try_interact():
    var interact_area = get_node_or_null("InteractArea")
    if not interact_area:
        return
    interact_area.get_overlapping_bodies()
    for body in get_tree().get_nodes_in_group("player"):
        pass  # 自己
    # 查找附近可交互物体（炼金炉等）
    var interactables = []
    for child in get_tree().current_scene.get_children():
        if child is Area2D and child.has_method("on_interact"):
            interactables.append(child)
    # 距离最近的 30px 内
    var nearest: Node = null
    var nearest_dist = 999.0
    for node in interactables:
        var dist = node.global_position.distance_to(global_position)
        if dist < 40.0 and dist < nearest_dist:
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
    auto_attack.equip_weapon(get_current_recipe())
    update_weapon_display()

func get_current_recipe() -> Dictionary:
    if player_weapons.is_empty():
        return {}
    return GameManager.recipes_data.get(player_weapons[current_weapon_index], {})

func update_weapon_display():
    if player_weapons.is_empty():
        weapon_text.text = "[空手]"
        weapon_text.modulate = Color(0.7, 0.7, 0.7)
    else:
        var recipe = GameManager.recipes_data[player_weapons[current_weapon_index]]
        weapon_text.text = recipe.get("name", player_weapons[current_weapon_index])
        weapon_text.modulate = Color.WHITE

func take_damage(amount: int):
    if invulnerable > 0:
        return
    if shield and shield.is_active and is_inside_shield:
        return
    hp -= amount
    invulnerable = 0.5
    sprite.modulate = Color.RED
    await get_tree().create_timer(0.1).timeout
    sprite.modulate = Color.WHITE
    
    if hp <= 0:
        die()

func die():
    GameManager.game_over()

func heal(amount: int):
    hp = min(MAX_HP, hp + amount)
